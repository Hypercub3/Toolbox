#Requires AutoHotkey v2.0 64-bit
#SingleInstance Ignore
#NoTrayIcon
; English Firefox. The period search sets the filename count and the minimum expected link count.
BackupFolder := A_MyDocuments "\Firefox Bookmark Backups"
SetTitleMatchMode(3)
if A_Args.Length && A_Args[1] = "--check" {
    try {
        n := ParseCount(A_Args[2])
        FileAppend(VerifyPair(A_Args[3], n) " links, filename count " n "`n", "*")
        ExitApp(0)
    } catch as err {
        FileAppend(err.Message, "*")
        ExitApp(1)
    }
}
ExitApp(Backup())

Backup() {
    global BackupFolder
    try {
        for modifier in ["Ctrl", "Shift", "Alt"] {
            if !KeyWait(modifier, "T4")
                throw Error("Release the shortcut keys and retry.")
        }
        DirCreate(BackupFolder)
        path := BackupFolder "\pending-" A_Now "-" A_TickCount
        if PairExists(path)
            throw Error("Temporary filename already exists.")
        library := "Library ahk_class MozillaWindowClass ahk_exe firefox.exe"
        opened := !WinExist(library)
        browser := WinExist("ahk_class MozillaWindowClass ahk_exe firefox.exe",, "Library")
        if !browser
            throw Error("Open a normal Firefox window and retry.")
        FocusWindow(browser)
        SendEvent("^+o")
        lib := WinWaitActive(library,, 12)
        if !lib
            throw Error("Firefox did not open the Bookmarks Library.")
        Sleep(650)
        count := DotCount(lib)
        ExportFile(lib, path ".json", true)
        ExportFile(lib, path ".html", false)
        VerifyPair(path, count)
        stem := BackupFolder "\bookmarks-" FormatTime(, "yyyy-MM-dd") " (" count ")"
        FinishPair(path, stem)
        if opened && WinActive(lib)
            try WinClose(lib)
        return 0
    } catch as err {
        note := IsSet(path) && PairExists(path) ? "`nCheck pending files at`n" path ".*" : ""
        MsgBox(err.Message note, "Bookmark backup incomplete", "Icon!")
        return 1
    }
}

FocusWindow(hwnd) {
    WinActivate(hwnd)
    if !WinWaitActive(hwnd,, 4)
        throw Error("Could not activate Firefox.")
}

Keys(lib, keys) {
    if !WinActive(lib)
        throw Error("Firefox Library lost focus.")
    SendEvent(keys)
    Sleep(180)
}

DotCount(lib) {
    Keys(lib, "^f")
    Keys(lib, "^a")
    Keys(lib, "{Text}.")
    Sleep(1100)
    ; Focus the results tree, leaving the search field and clipboard intact.
    focused := false
    try {
        ui := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
        ComCall(6, ui, "ptr", lib, "ptr*", &p := 0)
        root := ComValue(13, p, 1)
        tree := ById(ui, root, "placeContent")
        ComCall(3, tree)
        focused := true
    }
    if !focused {
        Keys(lib, "{Tab}")
        Keys(lib, "{Tab}")
    }
    Keys(lib, "^a")
    Sleep(600)
    ; Firefox displays this selection count in its details pane.
    if IsSet(root) {
        Loop 3 {
            for id in ["editBMPanel_itemsCountText", "itemsCountText"] {
                try {
                    label := ById(ui, root, id)
                    ComCall(23, label, "ptr*", &name := 0)
                    if name {
                        try value := StrGet(name, "UTF-16")
                        finally DllCall("OleAut32\SysFreeString", "ptr", name)
                        return ParseCount(value)
                    }
                }
            }
            Sleep(350)
        }
    }
    result := InputBox("Firefox did not expose the count. Check the Bookmarks search for a single period (.) and enter its item count. Cancel if unsure.", "Firefox search count", "w440 h170")
    if result.Result != "OK"
        throw Error("Backup cancelled.")
    return ParseCount(Trim(result.Value) " items")
}

ById(ui, root, id) {
    ; UIA_AutomationIdPropertyId. On 64-bit Windows VARIANT is passed by reference.
    variant := Buffer(24, 0)
    NumPut("ushort", 8, variant)
    str := DllCall("OleAut32\SysAllocString", "wstr", id, "ptr")
    NumPut("ptr", str, variant, 8)
    try ComCall(23, ui, "int", 30011, "ptr", variant, "ptr*", &c := 0)
    finally DllCall("OleAut32\SysFreeString", "ptr", str)
    condition := ComValue(13, c, 1)
    ComCall(5, root, "int", 4, "ptr", ComObjValue(condition), "ptr*", &element := 0)
    if !element
        throw Error("Missing Firefox field: " id)
    return ComValue(13, element, 1)
}

ParseCount(label) {
    if Trim(label) = "One item"
        return 1
    if !RegExMatch(Trim(label), "i)^([1-9]\d{0,2}(?:,\d{3})+|[1-9]\d*)\s+items?(?: selected)?\.?$", &m)
        throw Error("Cannot read the period search count.")
    return Integer(StrReplace(m[1], ","))
}

PairExists(stem) {
    return FileExist(stem ".html") || FileExist(stem ".json")
}

FinishPair(path, stem) {
    target := stem
    while PairExists(target)
        target := stem " - " (A_Index + 1)
    FileMove(path ".json", target ".json", 0)
    try FileMove(path ".html", target ".html", 0)
    catch as err {
        try FileMove(target ".json", path ".json", 0)
        catch
            throw Error("HTML rename failed. JSON saved at " target ".json")
        throw err
    }
    return target
}

ExportFile(lib, path, json) {
    FocusWindow(lib)
    Sleep(300)
    title := json ? "Bookmarks backup filename" : "Export Bookmarks File"
    Keys(lib, "!i")
    Sleep(200)
    Keys(lib, json ? "b" : "e")
    dlg := WinWaitActive(title " ahk_class #32770 ahk_exe firefox.exe",, 15)
    if !dlg
        throw Error("Firefox did not open " title)
    SaveDialog(dlg, path)
    Loop 150 {
        Sleep(200)
        if FileExist(path) {
            try {
                if Complete(FileRead(path, "UTF-8"), json)
                    return
            }
        }
    }
    throw Error("Timed out waiting for " path)
}

Complete(data, json := false) {
    if json
        return SubStr(data, 1, 1) = "{" && InStr(data, '"root________"') && RegExMatch(data, "\]\}\s*$")
    return InStr(data, "NETSCAPE-Bookmark-file-1") && RegExMatch(data, "</DL>(?:<p>)?\s*$")
}

VerifyPair(path, count) {
    j := FileRead(path ".json", "UTF-8")
    if !Complete(j, true)
        throw Error("The JSON backup looks incomplete.")
    RegExReplace(j, '"typeCode"\s*:\s*1\b', "", &entries)
    h := FileRead(path ".html", "UTF-8")
    if !Complete(h)
        throw Error("The export looks incomplete.")
    StrReplace(h, "<DT><A HREF=", "", true, &links)
    if links < count
        throw Error("The HTML contains fewer links than the period search.")
    if entries != links
        throw Error("Bookmark counts differ. HTML " links ", JSON " entries ". Retry without editing bookmarks.")
    return links
}



SaveDialog(dlg, path) {
    ; Let the shell finish loading, then verify both the field and Save button.
    Loop 60 {
        if !WinActive(dlg)
            throw Error("The export dialog lost focus.")
        save := DllCall("User32\GetDlgItem", "ptr", dlg, "int", 1, "ptr")
        if save && DllCall("User32\IsWindowVisible", "ptr", save) {
            try {
                edit := ControlGetHwnd("Edit1", dlg)
                if InStr(ControlGetText(save), "Save")
                    break
            }
        }
        Sleep(100)
    }
    if !IsSet(edit) || !save || !InStr(ControlGetText(save), "Save")
        throw Error("Cannot identify the filename field and Save button.")
    Sleep(400)
    ControlFocus(edit)
    ; Select and replace so the shell receives a filename edit notification.
    SendMessage(0xB1, 0, -1, edit)
    SendMessage(0xC2, 1, StrPtr(path), edit)
    Sleep(250)
    if !WinActive(dlg) || ControlGetText(edit) != path || FileExist(path)
        throw Error("Could not verify the new filename.")
    ; IDOK is the actual Save action, regardless of Button1 / Button2 ordering.
    PostMessage(0x00F5, 0, 0, save)
    if WinWaitClose(dlg,, 2)
        return
    ; Some shell dialogs ignore BM_CLICK. Submit from the verified filename field.
    if WinActive(dlg) && !FileExist(path) && ControlGetText(edit) = path {
        ControlFocus(edit)
        Sleep(100)
        if WinActive(dlg) && ControlGetFocus(dlg) = edit && ControlGetText(edit) = path && !FileExist(path)
            SendEvent("{Enter}")
    }
    if !WinWaitClose(dlg,, 12)
        throw Error("Save did not finish. Check the Firefox export dialog.")
}

