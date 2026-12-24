#Requires AutoHotkey v2.0
#NoTrayIcon
#SingleInstance Off
; MenuWheel Silent 1.2 | Ctrl+Alt+Shift+F11 exits this script.
; Adjust rows below to change the scrolling speed.

A_MaxHotkeysPerInterval := 500
rows := 3

; Both editions share a mutex so they cannot scroll the same menu twice.
instance := DllCall("CreateMutexW", "ptr", 0, "int", 0, "str", "Local\MenuWheel_8e6ab03b", "ptr")
if instance && A_LastError = 183 {
    MsgBox("MenuWheel is already running. Exit the tray version from its icon or press Ctrl+Alt+Shift+F11 to exit MenuWheel Silent.", "MenuWheel")
    ExitApp()
}

^!+F11::ExitApp()

; Leave modified wheel gestures and ordinary windows alone.
#HotIf IsMenuTarget()
WheelDown::ScrollMenu(1, A_EventInfo)
WheelUp::ScrollMenu(-1, A_EventInfo)
#HotIf

IsMenuTarget() {
    try {
        return !!ReadMenu()
    }
    return false
}

ReadMenu() {
    ; Per-monitor coordinates, including negative positions on secondary monitors.
    old := DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
    try {
        pt := Buffer(8)
        if !DllCall("GetCursorPos", "ptr", pt)
            return false
        pos := NumGet(pt, 0, "int64")
        win := DllCall("WindowFromPoint", "int64", pos, "ptr")
        if !win || WinGetClass(win) != "#32768"
            return false
        ; Everything hosts its own shell menus, even when they look like Explorer's.
        host := WinGetProcessName(win)
        if !RegExMatch(host, "i)^(?:explorer|Everything(?:32|64|ARM64)?)\.exe$")
            return false
        hm := SendMessage(0x1E1, 0, 0,, win,,,, 40) ; MN_GETHMENU
        if !hm
            return false
        count := DllCall("GetMenuItemCount", "ptr", hm, "int")
        if count < 2
            return false
        rect := Buffer(16)
        if !DllCall("GetWindowRect", "ptr", win, "ptr", rect)
            return false
        left := NumGet(rect, 0, "int")
        right := NumGet(rect, 8, "int")
        top := NumGet(rect, 4, "int")
        bottom := NumGet(rect, 12, "int")
        mid := ((left + right) // 2) & 0xFFFFFFFF
        ; Native overflow arrows return -3 (up) and -4 (down) in hit tests.
        ; Check both before intercepting anything. Skip borders at any DPI.
        first := Edge(hm, mid, top, 1, -3)
        if first < 0
            return false
        last := Edge(hm, mid, bottom - 1, -1, -4)
        if last < first || last >= count || (first = 0 && last = count - 1)
            return false
        return {win: win, hm: hm, count: count, first: first, last: last, pos: pos}
    } finally {
        if old
            DllCall("SetThreadDpiAwarenessContext", "ptr", old, "ptr")
    }
}

Edge(hm, x, y, step, arrow) {
    ; The border comes before the arrow. After the arrow Windows can
    ; leave a blank strip when another full row would not fit. Allow
    ; that space at either end while still requiring a real scroll arrow.
    found := false
    Loop 160 {
        item := Hit(hm, (y << 32) | x)
        if item >= 0
            return found ? item : -1
        if item = arrow
            found := true
        else if item != -1 || (!found && A_Index > 32)
            return -1
        y += step
    }
    return -1
}

Hit(hm, pos) => DllCall("MenuItemFromPoint", "ptr", 0, "ptr", hm, "int64", pos, "int")

IsDivider(hm, item) {
    info := Buffer(A_PtrSize = 8 ? 80 : 48, 0)
    NumPut("uint", info.Size, "uint", 0x100, info) ; MIIM_FTYPE
    if !DllCall("GetMenuItemInfoW", "ptr", hm, "uint", item, "int", true, "ptr", info)
        throw Error("Menu item disappeared")
    return NumGet(info, 8, "uint") & 0x800 ; MFT_SEPARATOR
}

ScrollMenu(direction, delta) {
    static remainder := 0, previous := 0, lastTime := 0, lastDir := 0
    ; Recheck the target in case the menu closed between the hotkey and handler.
    old := DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
    try {
        m := ReadMenu()
        if !m
            return
        ; AutoHotkey v2 reports raw wheel deltas. Accumulate partial notches.
        if previous != m.hm || direction != lastDir || A_TickCount - lastTime > 700
            remainder := 0
        lastTime := A_TickCount
        previous := m.hm
        lastDir := direction
        remainder += Abs(delta)
        amount := rows * Min(10, remainder // 120)
        remainder := Mod(remainder, 120)
        if amount = 0
            return
        if direction > 0 {
            if m.last = m.count - 1
                return
            target := Min(m.count - 1, m.last + amount)
        } else {
            if m.first = 0
                return
            target := Max(0, m.first - amount)
        }
        ; Windows ignores attempts to highlight a separator. Move past it.
        while IsDivider(m.hm, target) {
            target += direction
            if target < 0 || target >= m.count
                return
        }
        ; MN_SELECTITEM brings a hidden row into view, then restores the
        ; highlight to the row now under the mouse. It never invokes a command.
        SendMessage(0x1E5, target, 0,, m.win,,,, 50)
        if SendMessage(0x1E1, 0, 0,, m.win,,,, 40) != m.hm
            return
        pt := Buffer(8)
        if !DllCall("GetCursorPos", "ptr", pt)
            return
        pos := NumGet(pt, 0, "int64")
        hover := Hit(m.hm, pos)
        if hover < 0 || hover >= m.count || IsDivider(m.hm, hover)
            hover := -1
        SendMessage(0x1E5, hover, 0,, m.win,,,, 50)
    } catch {
        ; A dismissed, inaccessible or unresponsive menu needs no further input.
    } finally {
        if old
            DllCall("SetThreadDpiAwarenessContext", "ptr", old, "ptr")
    }
}
