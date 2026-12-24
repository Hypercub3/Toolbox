#Requires AutoHotkey v2.0
#SingleInstance Off
; MenuWheel 1.3.6 | Wheel scrolling for long native Windows menus in any app.
; Run with AutoHotkey v2. Right-click the tray icon to configure scrolling and app exclusions.
; The optional exclusion list is stored in %AppData%\MenuWheel\Exclusions.txt.

A_MaxHotkeysPerInterval := 500
isSample := A_Args.Length && A_Args[1] = "--sample"
if isSample {
    ; A separate process keeps the wheel hotkeys responsive while the menu is open.
    A_IconHidden := true
    sample := Menu()
    Loop 160 {
        if Mod(A_Index, 10) = 1 && A_Index > 1
            sample.Add()
        sample.Add(Format("Sample item {:03}     |     Esc to close", A_Index), (*) => 0)
    }
    sample.Show()
    ExitApp()
}

instance := DllCall("CreateMutexW", "ptr", 0, "int", 0, "str", "Local\MenuWheel_8e6ab03b", "ptr")
if instance && A_LastError = 183 {
    MsgBox("MenuWheel is already running. Exit via its tray icon or press Ctrl+Alt+Shift+F11 for Silent.", "MenuWheel")
    ExitApp()
}
rows := 3
paused := false
exclusionsPath := A_AppData "\MenuWheel\Exclusions.txt"
panel := 0
lastProgram := 0
listReady := true
excluded := ParseExclusions("")
if FileExist(exclusionsPath) {
    try {
        excluded := ParseExclusions(FileRead(exclusionsPath, "UTF-8"))
    } catch as err {
        listReady := false
        paused := true
        MsgBox("Scrolling paused because the exclusion list could not be read.`n`n" err.Message "`n`nCheck " exclusionsPath " before resuming.", "MenuWheel", "Icon!")
    }
}
iconCache := EnvGet("LOCALAPPDATA") "\MenuWheel\IconPaths.txt"
iconPaths := ReadIconPaths()
speedMenu := Menu()
for n in [1, 3, 5]
    speedMenu.Add(n (n = 1 ? " row" : " rows"), SetRows.Bind(n))
A_TrayMenu.Delete()
A_TrayMenu.Add("Try a long menu", TryMenu)
SetCommandIcon(A_TrayMenu, "Try a long menu", "list")
A_TrayMenu.Add("Rows per notch", speedMenu)
SetCommandIcon(A_TrayMenu, "Rows per notch", "speed")
programItem := "3&" ; Third tray item, addressed by position as its caption changes.
A_TrayMenu.Add("No active program", (*) => 0)
A_TrayMenu.Disable(programItem)
SetCommandIcon(A_TrayMenu, programItem, "app")
exclusionMenu := Menu()
A_TrayMenu.Add("Excluded apps", exclusionMenu)
RefreshExclusionMenu()
A_TrayMenu.Add("Pause scrolling", TogglePause)
UpdatePauseState()
A_TrayMenu.Add()
A_TrayMenu.Add("Exit MenuWheel", (*) => ExitApp())
SetCommandIcon(A_TrayMenu, "Exit MenuWheel", "exit")
A_TrayMenu.Default := "Try a long menu"
SetRows(rows)
RememberProgram()
SetTimer(RememberProgram, 125)

SetRows(n, *) {
    global rows
    rows := n
    for pos, value in [1, 3, 5] {
        item := pos "&"
        SetCommandIcon(speedMenu, item, value = n ? "check" : "rows" value)
        if value = n
            speedMenu.Check(item)
        else
            speedMenu.Uncheck(item)
    }
    UpdateTip()
}

TogglePause(*) {
    global paused
    paused := !paused
    UpdatePauseState()
    UpdateTip()
}

UpdatePauseState() {
    A_TrayMenu.Rename("5&", paused ? "Resume scrolling" : "Pause scrolling")
    SetCommandIcon(A_TrayMenu, "5&", paused ? "resume" : "pause")
    try {
        handle := MakeTrayIcon(paused)
        try {
            ; Let AutoHotkey copy the icon before releasing the original handle.
            TraySetIcon("HICON:*" handle)
        } finally {
            DllCall("DestroyIcon", "ptr", handle)
        }
    } catch {
        if paused {
            try TraySetIcon(A_AhkPath, -207)
        } else {
            try TraySetIcon("*")
        }
    }
}

; Command tiles use 16px artwork with the same colors as the tray icon.
SetCommandIcon(ownerMenu, item, glyph) {
    static tiles := Map(
        "list", "0C222222222222C0 C61111111111116C 2111111111111112 211BB12222222112 211BB12222222112 2111111111111112 2111111111111112 211BB12222222112 211BB12222222112 2111111111111112 2111111111111112 211BB12222222112 211BB12222222112 2111111111111112 C61111111111116C 0C222222222222C0",
        "speed", "0C222222222222C0 C61111111111116C 2111111AA1111112 211111B33B111112 21111B3BB3B11112 2118B3B11B3B8112 21193A1111A39112 2111811111181112 2111411111141112 2115261111625112 2114727117274112 2111172772711112 2111117227111112 2111111661111112 C61111111111116C 0C222222222222C0",
        "exclude", "0C222222222222C0 C61111111111116C 2111111111111112 2183333333333812 21A3222222223A12 21A3666666663A12 21A3AAAAAAAA3A12 21A311111455BA12 21A3111152222512 21A3111422222242 21A3111521111252 21A3AAA521111252 2183333B22222242 2111111152222512 C61111111455416C 0C222222222222C0",
        "pause", "0C222222222222C0 C61111111111116C 2111111111111112 2111565115651112 2111222112221112 2111222112221112 2111222112221112 2111222112221112 2111222112221112 2111222112221112 2111222112221112 2111222112221112 2111565115651112 2111111111111112 C61111111111116C 0C222222222222C0",
        "resume", "0C222222222222C0 C61111111111116C 2111141111111112 2111125111111112 2111122611111112 2111122225111112 2111122222611112 2111122222225112 2111122222225112 2111122222611112 2111122225111112 2111122611111112 2111125111111112 2111141111111112 C61111111111116C 0C222222222222C0",
        "exit", "0C222222222222C0 C61111111111116C 2111111771111112 2111471221741112 2114221221224112 2117271221727112 2152711221172512 2162511771152612 2172511111152712 2162611111162612 2152211111122512 2117274114727112 2114722222274112 2111162222611112 C61111144111116C 0C222222222222C0",
        "edit", "0C222222222222C0 C61111111111116C 21111111111B9112 2111111111A33912 21111111151B3B12 211111117261A112 2111111722251112 2111117222711112 2111172227111112 2111722271111112 2118722711111112 2113A77111111112 2183381111111112 2188111111111112 C61111111111116C 0C222222222222C0",
        "app", "0C222222222222C0 C61111111111116C 2111111111111112 2183333333333812 21A3222222223A12 21A3666666663A12 21A3AAAAAAAA3A12 21A3111111113A12 21A3111111113A12 21A3111111113A12 21A3111111113A12 21A3AAAAAAAA3A12 2183333333333812 2111111111111112 C61111111111116C 0C222222222222C0",
        "check", "0C222222222222C0 C61111111111116C 2111111111111112 2111111111111112 2111111111177112 2111111111727112 2111111116224112 2117611162241112 2112261522511112 2115227225111112 2111422261111112 2111142711111112 2111111111111112 2111111111111112 C61111111111116C 0C222222222222C0",
        "rows1", "0C222222222222C0 C61111111111116C 2111111111111112 2111111111111112 2111111111111112 2111111111111112 2111111111111112 2113333333333112 2113333333333112 2111111111111112 2111111111111112 2111111111111112 2111111111111112 2111111111111112 C61111111111116C 0C222222222222C0",
        "rows3", "0C222222222222C0 C61111111111116C 2111111111111112 2119AAAAAAAA9112 2113333333333112 2119AAAAAAAA9112 2111111111111112 2113333333333112 2113333333333112 2111111111111112 2119AAAAAAAA9112 2113333333333112 2119AAAAAAAA9112 2111111111111112 C61111111111116C 0C222222222222C0",
        "rows5", "0C222222222222C0 C61111111111116C 2111111111111112 2113333333333112 2111111111111112 2113333333333112 2111111111111112 2113333333333112 2111111111111112 2113333333333112 2111111111111112 2113333333333112 2111111111111112 2111111111111112 C61111111111116C 0C222222222222C0")
    static mint := [0x00000000, 0xFF070F2B, 0xFF07E8BB, 0xFFF7FBFF, 0xFF073A48, 0xFF076665, 0xFF079181, 0xFF07BD9E, 0xFF373E55, 0xFF676D80, 0xFF979DAA, 0xFFC7CCD5, 0x7007E8BB, 0xC007E8BB]
    static amber := [0x00000000, 0xFF070F2B, 0xFFFFB719, 0xFFF7FBFF, 0xFF393127, 0xFF6A5224, 0xFF9C7420, 0xFFCD951D, 0xFF373E55, 0xFF676D80, 0xFF979DAA, 0xFFC7CCD5, 0x70FFB719, 0xC0FFB719]
    static coral := [0x00000000, 0xFF070F2B, 0xFFFA5260, 0xFFF7FBFF, 0xFF381C36, 0xFF682A40, 0xFF99374B, 0xFFC94555, 0xFF373E55, 0xFF676D80, 0xFF979DAA, 0xFFC7CCD5, 0x70FA5260, 0xC0FA5260]
    try {
        colors := glyph = "pause" ? amber : (glyph = "exit" ? coral : mint)
        handle := BuildIcon(colors, StrSplit(tiles[glyph], " "), 16)
        try {
            ownerMenu.SetIcon(item, "HICON:*" handle)
        } finally {
            DllCall("DestroyIcon", "ptr", handle)
        }
    }
}

MakeTrayIcon(isPaused) {
    ; Embedded 32px wheel with mint menu lines or amber pause bars.
    ; Rows mirror vertically. Each character selects a 32-bit ARGB color.
    if isPaused {
        palette := [0x00000000, 0xFF070F2B, 0xFFFFB719, 0xFFF7FBFF, 0x70FFB719, 0xCFFFB719,
            0x10FFB719, 0xFFF0AD1A, 0xFFB2831F, 0xFF836322, 0xFF161E38, 0xFF7F8595,
            0xFFD9DEE5, 0xFFCACFD7, 0xFF644E24, 0xFFACB1BD]
        lines := ["00045222222222222222222222254000", "06527899999999999999999999872560",
            "05291111111111111111111111119250", "42911111111111111111111111111924",
            "57111111111111111111111111111175", "28111111111111111111111111111182",
            "29111ABC3CBA11111111111111111192", "2911AD33333DA1111111111111111192",
            "2911B3333333B111E22E111E22E11192", "2911C3333333C1112222111222211192",
            "29113333333331112222111222211192", "29113333333331112222111222211192",
            "29113F11111F31112222111222211192", "29113F11111F31112222111222211192",
            "29113333333331112222111222211192", "29113333333331112222111222211192"]
    } else {
        palette := [0x00000000, 0xFF070F2B, 0xFF07E8BB, 0xFFF7FBFF, 0x7007E8BB, 0xCF07E8BB,
            0x1007E8BB, 0xFF07DAB2, 0xFF07A48E, 0xFF077C73, 0xFF161E38, 0xFF7F8595,
            0xFFD9DEE5, 0xFFCACFD7, 0xFF076061, 0xFF07BFA0, 0xFF071D34, 0xFFACB1BD]
        lines := ["00045222222222222222222222254000", "06527899999999999999999999872560",
            "05291111111111111111111111119250", "42911111111111111111111111111924",
            "57111111111111111111111111111175", "28111111111111111111111111111182",
            "29111ABC3CBA11111111111111111192", "2911AD33333DA1111111111111111192",
            "2911B3333333B11E22222222222E1192", "2911C3333333C1122222222222221192",
            "291133333333311F22222222222F1192", "291133333333311G99999999999G1192",
            "29113H11111H31111111111111111192", "29113H11111H31111111111111111192",
            "291133333333311E72222222227E1192", "29113333333331172222222222271192"]
    }

    return BuildIcon(palette, lines, 32)
}

BuildIcon(palette, lines, side) {
    ; 16px commands use full rows. The 32px tray art mirrors vertically.
    ; BITMAPINFOHEADER followed by 32-bit color pixels and a 1-bit AND mask.
    ; The height in an icon resource includes both planes.
    maskStart := 40 + side * side * 4
    bits := Buffer(maskStart + side * 4, 0)
    NumPut("uint", 40, "int", side, "int", 2 * side, "ushort", 1, "ushort", 32, bits)
    Loop side {
        y := A_Index - 1
        line := lines[side = 16 ? side - y : Min(y + 1, side - y)]
        Loop side {
            x := A_Index - 1
            color := palette[InStr("0123456789ABCDEFGH", SubStr(line, x + 1, 1))]
            NumPut("uint", color, bits, 40 + (side * y + x) * 4)
            if !color {
                pos := maskStart + 4 * y + (x // 8)
                mask := NumGet(bits, pos, "uchar") | (128 >> Mod(x, 8))
                NumPut("uchar", mask, bits, pos)
            }
        }
    }
    hIcon := DllCall("CreateIconFromResourceEx", "ptr", bits, "uint", bits.Size,
        "int", true, "uint", 0x30000, "int", side, "int", side, "uint", 0, "ptr")
    if !hIcon
        throw OSError()
    return hIcon
}

UpdateTip() {
    state := paused ? "Paused" : rows (rows = 1 ? " row" : " rows") " per notch"
    countText := listReady ? excluded.Count : "unavailable"
    A_IconTip := "MenuWheel 1.3.6 | " state " | Excluded apps: " countText
}

TryMenu(*) {
    Run('"' A_AhkPath '" "' A_ScriptFullPath '" --sample')
}

ParseExclusions(raw) {
    apps := Map()
    apps.CaseSense := "Locale"
    for line in StrSplit(raw, "`n", "`r") {
        name := Trim(line)
        if name = ""
            continue
        if !RegExMatch(name, 'i)^[^\\/:*?"<>|\x00-\x1f]+\.exe$')
            throw ValueError("Enter one executable name per line, such as Example.exe.`n`nCheck line " A_Index ".")
        apps[name] := true
    }
    return apps
}

ExclusionText(apps) {
    names := ""
    for name, _ in apps
        names .= name "`n"
    return RTrim(names, "`n")
}

; Ignore foreground changes caused by opening the tray. Only keep one target.
RememberProgram() {
    global lastProgram
    static previous := 0, ownPID := DllCall("GetCurrentProcessId", "uint")
    win := DllCall("GetForegroundWindow", "ptr")
    if !win || win = previous
        return
    nextApp := 0
    try {
        cls := WinGetClass(win)
        pid := WinGetPID(win)
        previous := win
        if pid = ownPID || cls = "#32768"
            return
        if RegExMatch(cls, "i)^(Shell_TrayWnd|Shell_SecondaryTrayWnd|NotifyIconOverflowWindow|TopLevelWindowForOverflowXamlIsland|XamlExplorerHostIslandWindow)$")
            return
        if cls != "Progman" && cls != "WorkerW" {
            name := WinGetProcessName(win)
            if RegExMatch(name, "i)\.exe$")
                nextApp := {win: win, pid: pid, name: name}
        }
    } catch {
        ; An inaccessible or closed window must not leave the previous app selected.
        nextApp := 0
    }
    lastProgram := nextApp
    RefreshProgramItem()
}

ProgramIsCurrent(target) {
    ; The tray itself may have focus. Validate the original window and process.
    try {
        return target && WinGetPID(target.win) = target.pid && WinGetProcessName(target.win) = target.name
    }
    return false
}

SetProgramIcon(target) {
    ; Clear the last app's image even if the new window has no usable icon.
    try A_TrayMenu.SetIcon(programItem, "")
    if !target {
        SetCommandIcon(A_TrayMenu, programItem, "app")
        return
    }
    ; Copy the window's small icon. The original handle belongs to the app.
    try {
        iconHandle := SendMessage(0x007F, 0, 0,, target.win,,,, 30) ; WM_GETICON, ICON_SMALL
        if iconHandle {
            A_TrayMenu.SetIcon(programItem, "HICON:*" iconHandle)
            return
        }
    }
    ; Apps without a window icon often have one embedded in their executable.
    try {
        if ProgramIsCurrent(target) {
            A_TrayMenu.SetIcon(programItem, WinGetProcessPath(target.win))
            return
        }
    }
    SetCommandIcon(A_TrayMenu, programItem, "app")
}

RefreshProgramItem() {
    target := lastProgram
    if !listReady || !ProgramIsCurrent(target) {
        A_TrayMenu.Disable(programItem)
        SetProgramIcon(0)
        A_TrayMenu.Rename(programItem, listReady ? "No active program" : "Exclusions unavailable")
        return
    }
    ; Bind the menu action to the same program and state used to draw its label.
    include := excluded.Has(target.name)
    action := include ? "Include current program" : "Exclude current program"
    caption := action " (" StrReplace(target.name, "&", "&&") ")"
    A_TrayMenu.Rename(programItem, caption)
    A_TrayMenu.Add(programItem, ToggleProgram.Bind(target, include))
    A_TrayMenu.Enable(programItem)
    SetProgramIcon(target)
    ; Learn the location of an excluded portable app the first time it gains focus.
    if include {
        try {
            path := WinGetProcessPath(target.win)
            if iconPaths.Get(target.name, "") != path && LocalIconPath(path, target.name) {
                SetExclusionIcon(target.name, path)
                SaveIconPaths()
            }
        }
    }
}

ToggleProgram(target, include, *) {
    name := target.name
    if !listReady || !ProgramIsCurrent(target) || excluded.Has(name) != include {
        RefreshProgramItem()
        return
    }
    SetProgramExclusion(name, include)
}

; Icon locations are optional. Exclusions always match by executable name.
LocalIconPath(path, name) {
    if !RegExMatch(path, 'i)^[A-Z]:\\[^:*?"<>|\x00-\x1f]+\.exe$')
        return false
    SplitPath(path, &leaf)
    if StrCompare(leaf, name, "Locale") != 0
        return false
    try {
        kind := DriveGetType(SubStr(path, 1, 3))
        return (kind = "Fixed" || kind = "Removable" || kind = "RAMDisk") && FileExist(path)
    }
    return false
}

ReadIconPaths() {
    paths := Map()
    paths.CaseSense := "Locale"
    try {
        for path in StrSplit(FileRead(iconCache, "UTF-8"), "`n", "`r") {
            SplitPath(path, &name)
            if excluded.Has(name) && LocalIconPath(path, name)
                paths[name] := path
        }
    }
    return paths
}

SaveIconPaths() {
    if !listReady
        return
    ; Save only paths of excluded apps, never a history of foreground windows.
    try {
        data := ""
        for name, _ in excluded {
            if iconPaths.Has(name)
                data .= iconPaths[name] "`n"
        }
        if data = "" && !FileExist(iconCache)
            return
        SplitPath(iconCache, , &folder)
        DirCreate(folder)
        outFile := FileOpen(iconCache, "w", "UTF-8")
        try {
            outFile.Write(data)
        } finally {
            outFile.Close()
        }
    }
}

FindIconPath(name) {
    try {
        path := ProcessGetPath(name)
        if LocalIconPath(path, name)
            return path
    }
    if iconPaths.Has(name) && LocalIconPath(iconPaths[name], name)
        return iconPaths[name]
    for root in ["HKCU", "HKLM"] {
        try {
            path := Trim(RegRead(root "\Software\Microsoft\Windows\CurrentVersion\App Paths\" name, , ""), ' "')
            if LocalIconPath(path, name)
                return path
        }
    }
    for folder in [A_WinDir, A_WinDir "\System32"] {
        if LocalIconPath(folder "\" name, name)
            return folder "\" name
    }
    return ""
}

ExclusionCaption(name) => "Include " StrReplace(name, "&", "&&")

SetExclusionIcon(name, path) {
    caption := ExclusionCaption(name)
    if path != "" {
        try {
            exclusionMenu.SetIcon(caption, path)
            iconPaths[name] := path
            return
        }
    }
    SetCommandIcon(exclusionMenu, caption, "app")
}

RefreshExclusionMenu() {
    exclusionMenu.Delete()
    exclusionMenu.Add("Edit list...", EditExclusions)
    SetCommandIcon(exclusionMenu, "Edit list...", "edit")
    exclusionMenu.Add()
    label := listReady ? "Excluded apps (" excluded.Count ")" : "Excluded apps (unavailable)"
    A_TrayMenu.Rename("4&", label)
    SetCommandIcon(A_TrayMenu, "4&", "exclude")
    if !listReady || !excluded.Count {
        SaveIconPaths()
        status := listReady ? "No excluded apps" : "Could not load exclusions"
        exclusionMenu.Add(status, (*) => 0)
        SetCommandIcon(exclusionMenu, status, "list")
        exclusionMenu.Disable(status)
        return
    }
    ; Use saved names, including programs which are not running.
    for name in StrSplit(Sort(ExclusionText(excluded)), "`n") {
        exclusionMenu.Add(ExclusionCaption(name), SetProgramExclusion.Bind(name, true))
        SetExclusionIcon(name, FindIconPath(name))
    }
    SaveIconPaths()
}

SetProgramExclusion(name, include, *) {
    if !listReady || excluded.Has(name) != include
        return
    ; Change only the named app. ApplyExclusions commits the new list on success.
    apps := excluded.Clone()
    if include
        apps.Delete(name)
    else
        apps[name] := true
    if !ApplyExclusions(ExclusionText(apps))
        return

    ; Mirror only this change in the editor, leaving other unsaved edits intact.
    if panel && DllCall("IsWindowVisible", "ptr", panel.Hwnd) {
        field := panel["Names"]
        if include
            RemoveName(field, name)
        else
            AppendName(field, name)
    }
}

RemoveName(field, name) {
    remaining := ""
    for line in StrSplit(field.Value, "`n", "`r") {
        if StrCompare(Trim(line), name, "Locale") != 0
            remaining .= line "`n"
    }
    field.Value := SubStr(remaining, 1, -1)
}

EditExclusions(*) {
    global panel
    if !panel {
        panel := Gui(, "MenuWheel - Excluded apps")
        panel.SetFont("s10", "Segoe UI")
        panel.AddText("w420", "Skip menus in these apps. Enter one .exe name per line or browse for a program. Clear the list to allow all apps.")
        panel.AddEdit("xm w420 r8 vNames WantReturn")
        panel.AddButton("xm w134", "Browse...").OnEvent("Click", BrowseApp)
        panel.AddButton("x+92 yp w92 Default", "Save").OnEvent("Click", SaveExclusions)
        panel.AddButton("x+10 yp w92", "Cancel").OnEvent("Click", (*) => panel.Hide())
        panel.OnEvent("Escape", (*) => panel.Hide())
    }
    if !DllCall("IsWindowVisible", "ptr", panel.Hwnd)
        panel["Names"].Value := ExclusionText(excluded)
    panel.Show()
    panel["Names"].Focus()
}

BrowseApp(btn, *) {
    btn.Gui.Opt("+OwnDialogs")
    path := FileSelect(3, , "Choose an app to exclude", "Programs (*.exe)")
    if !path
        return
    SplitPath(path, &name)
    if LocalIconPath(path, name)
        iconPaths[name] := path
    AppendName(btn.Gui["Names"], name)
}

AppendName(field, name) {
    for line in StrSplit(field.Value, "`n", "`r") {
        if StrCompare(Trim(line), name, "Locale") = 0
            return
    }
    current := RTrim(field.Value, " `t`r`n")
    field.Value := current = "" ? name : current "`n" name
}

SaveExclusions(btn, *) {
    btn.Gui.Opt("+OwnDialogs")
    if ApplyExclusions(btn.Gui["Names"].Value)
        btn.Gui.Hide()
}

ApplyExclusions(raw) {
    global excluded, listReady
    try {
        apps := ParseExclusions(raw)
        names := ExclusionText(apps)
        ; Replace the old settings only after the complete new file is readable.
        DirCreate(A_AppData "\MenuWheel")
        tempPath := exclusionsPath "." A_TickCount ".tmp"
        if FileExist(tempPath)
            throw Error("Temporary file in use. Please try saving again.")
        try {
            fileOut := FileOpen(tempPath, "w", "UTF-8-RAW")
            try {
                fileOut.Write(names)
            } finally {
                fileOut.Close()
            }
            if !(FileRead(tempPath, "UTF-8") == names)
                throw Error("Could not verify the saved list.")
            FileMove(tempPath, exclusionsPath, 1)
        } finally {
            if FileExist(tempPath)
                try FileDelete(tempPath)
        }
    } catch as err {
        MsgBox(err.Message, "MenuWheel - Exclusions not saved", "Icon!")
        return false
    }
    excluded := apps
    listReady := true
    RefreshExclusionMenu()
    RefreshProgramItem()
    UpdateTip()
    return true
}

; Leave modified wheel gestures and ordinary windows alone.
#HotIf !isSample && !paused && IsMenuTarget()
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
        ; Match the process that owns this popup, including in Open/Save As dialogs.
        if excluded.Count {
            host := WinGetProcessName(win)
            if host = "" || excluded.Has(host)
                return false
        }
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
