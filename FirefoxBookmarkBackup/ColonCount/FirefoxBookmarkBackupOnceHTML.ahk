#Requires AutoHotkey v2.0 64-bit
#SingleInstance Ignore
#NoTrayIcon
; Firefox HTML bookmark export | Run once with a normal Firefox window open.
; This script uses English Firefox menus and Windows Save dialogs.
; Avoid typing or changing windows while the backup runs.
;
; Quick edit guide (use Ctrl+F to find each section)
;   BackupFolder below sets the destination. Missing folders are created automatically. Omit the trailing backslash.
;   ColonCount() sets the search text. The match count goes in the filename
;   and serves as a minimum when checking the full export in VerifyHTML().
;   The stem assignment in Backup() sets the output filename.
;   Sleep() uses milliseconds. WinWaitActive() and WinWaitClose() use seconds.
BackupFolder := A_MyDocuments "\Firefox Bookmark Backups"
; Match window titles exactly so keystrokes go to the intended dialog.
SetTitleMatchMode(3)
; Optional offline check, with no Firefox interaction. Example arguments after the script name
;   --check "123 items" "C:\Backups\bookmarks-2026-12-14 (123).html"
; Supply the full path to an existing HTML export.
; The check writes to standard output. Exit code 0 means success and 1 means failure.
if A_Args.Length && A_Args[1] = "--check" {
    try {
        n := ParseCount(A_Args[2])
        FileAppend(VerifyHTML(A_Args[3], n) " links, filename count " n "`n", "*")
        ExitApp(0)
    } catch as err {
        FileAppend(err.Message, "*")
        ExitApp(1)
    }
}
; Normal startup runs one backup and exits with its status code.
ExitApp(Backup())

; Main backup sequence
Backup() {
    global BackupFolder
    try {
        ; Wait up to four seconds per key so a launch shortcut cannot alter the next keystrokes.
        for modifier in ["Ctrl", "Shift", "Alt"] {
            if !KeyWait(modifier, "T4")
                throw Error("Release the shortcut keys and retry.")
        }
        DirCreate(BackupFolder)
        ; Keep a temporary name until the HTML passes verification.
        path := BackupFolder "\pending-" A_Now "-" A_TickCount ".html"
        if FileExist(path)
            throw Error("Temporary filename already exists.")
        library := "Library ahk_class MozillaWindowClass ahk_exe firefox.exe"
        ; Remember whether the Library was already open so we can leave it open afterward.
        opened := !WinExist(library)
        browser := WinExist("ahk_class MozillaWindowClass ahk_exe firefox.exe",, "Library")
        if !browser
            throw Error("Open a normal Firefox window and retry.")
        FocusWindow(browser)
        ; Ctrl+Shift+O opens the Bookmarks Library. Increase the wait below for slow startup.
        SendEvent("^+o")
        lib := WinWaitActive(library,, 12)
        if !lib
            throw Error("Firefox did not open the Bookmarks Library.")
        Sleep(650)
        count := ColonCount(lib)
        ; The search selects items for counting. Firefox still exports the full collection.
        ExportHTML(lib, path)
        VerifyHTML(path, count)
        ; Edit the prefix, date format or count here. Example output for 123 matches
        ;   bookmarks-2026-12-14 (123).html
        ; Leave the extension off. FinishHTML() adds .html after any numeric suffix.
        stem := BackupFolder "\bookmarks-" FormatTime(, "yyyy-MM-dd") " (" count ")"
        FinishHTML(path, stem)
        if opened && WinActive(lib)
            try WinClose(lib)
        return 0
    } catch as err {
        ; Keep the pending file for inspection if the backup fails.
        note := IsSet(path) && FileExist(path) ? "`nCheck pending file at`n" path : ""
        MsgBox(err.Message note, "Bookmark backup incomplete", "Icon!")
        return 1
    }
}

; Window helpers. hwnd is the Windows handle of the target window.
FocusWindow(hwnd) {
    WinActivate(hwnd)
    if !WinWaitActive(hwnd,, 4)
        throw Error("Could not activate Firefox.")
}

; Check focus before each shortcut. Increase Sleep(180) to slow down all Library keystrokes.
Keys(lib, keys) {
    if !WinActive(lib)
        throw Error("Firefox Library lost focus.")
    SendEvent(keys)
    Sleep(180)
}

; Read the number of matching bookmarks
ColonCount(lib) {
    ; Ctrl+F focuses Search and Ctrl+A selects any previous query.
    Keys(lib, "^f")
    Keys(lib, "^a")
    ; Change only the text after {Text} on the next line. For example, use "{Text}." for a period.
    ; If you change it, update the InputBox prompt and the two colon search errors too.
    Keys(lib, "{Text}:")
    ; Allow Firefox to finish filtering before selecting results. Increase this for large collections.
    Sleep(1100)
    ; Focus the results tree, leaving the search field and clipboard intact.
    focused := false
    try {
        ; Windows UI Automation gets the Library window's root element from its handle.
        ; The two GUIDs identify the automation class and interface. They are unrelated to Firefox profiles.
        ui := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
        ComCall(6, ui, "ptr", lib, "ptr*", &p := 0)
        root := ComValue(13, p, 1)
        tree := ById(ui, root, "placeContent")
        ; SetFocus moves keyboard focus to the results tree.
        ComCall(3, tree)
        focused := true
    }
    ; If UI Automation failed, try reaching the results with two Tab presses.
    if !focused {
        Keys(lib, "{Tab}")
        Keys(lib, "{Tab}")
    }
    ; Ctrl+A now selects all matching rows. Wait for Firefox to refresh the selection count.
    Keys(lib, "^a")
    Sleep(600)
    ; Firefox displays this selection count in its details pane.
    if IsSet(root) {
        ; Try both known label IDs up to three times while the details pane updates.
        Loop 3 {
            for id in ["editBMPanel_itemsCountText", "itemsCountText"] {
                try {
                    label := ById(ui, root, id)
                    ; Read the label's accessible name and release the Windows string after copying it.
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
    ; Manual fallback. Enter just the number shown by Firefox, without the word items.
    result := InputBox("Firefox did not expose the count. Check the Bookmarks search for a single colon (:) and enter its item count. Cancel if unsure.", "Firefox search count", "w440 h170")
    if result.Result != "OK"
        throw Error("Backup cancelled.")
    return ParseCount(Trim(result.Value) " items")
}

; Find a descendant by its Windows UI Automation ID.
; The numeric constants below belong to the Windows API. To change which Firefox
; control is located, edit the ID passed to ById() in ColonCount().
ById(ui, root, id) {
    ; UIA_AutomationIdPropertyId. On 64-bit Windows VARIANT is passed by reference.
    variant := Buffer(24, 0)
    ; 8 is VT_BSTR, a Windows string. Its pointer starts at byte offset 8.
    NumPut("ushort", 8, variant)
    str := DllCall("OleAut32\SysAllocString", "wstr", id, "ptr")
    NumPut("ptr", str, variant, 8)
    ; Create a condition for property 30011 (AutomationId). Free the temporary string even on error.
    try ComCall(23, ui, "int", 30011, "ptr", variant, "ptr*", &c := 0)
    finally DllCall("OleAut32\SysFreeString", "ptr", str)
    condition := ComValue(13, c, 1)
    ; FindFirst searches descendants (scope 4). ComValue wraps the returned interface pointer.
    ComCall(5, root, "int", 4, "ptr", ComObjValue(condition), "ptr*", &element := 0)
    if !element
        throw Error("Missing Firefox field: " id)
    return ComValue(13, element, 1)
}

; Convert English labels such as "1,234 items selected" to an integer.
; Reject zero and unrecognized labels so an unreadable count cannot silently become zero.
ParseCount(label) {
    if Trim(label) = "One item"
        return 1
    if !RegExMatch(Trim(label), "i)^([1-9]\d{0,2}(?:,\d{3})+|[1-9]\d*)\s+items?(?: selected)?\.?$", &m)
        throw Error("Cannot read the colon search count.")
    return Integer(StrReplace(m[1], ","))
}

; If the filename exists, add " - 2", " - 3" and so on before the extension.
FinishHTML(path, stem) {
    target := stem
    while FileExist(target ".html")
        target := stem " - " (A_Index + 1)
    ; The final 0 prevents overwriting existing files.
    FileMove(path, target ".html", 0)
    return target ".html"
}

; Start one export from the Firefox Library
ExportHTML(lib, path) {
    FocusWindow(lib)
    Sleep(300)
    ; For a different Firefox language, check the exact dialog title, the menu keys
    ; below, the Save button text in SaveDialog() and the labels in ParseCount().
    title := "Export Bookmarks File"
    ; Alt+I opens Import and Backup. E selects Export Bookmarks to HTML.
    Keys(lib, "!i")
    Sleep(200)
    Keys(lib, "e")
    dlg := WinWaitActive(title " ahk_class #32770 ahk_exe firefox.exe",, 15)
    if !dlg
        throw Error("Firefox did not open " title)
    SaveDialog(dlg, path)
    ; Poll every 200 ms for about 30 seconds. A file may appear before Firefox finishes writing it.
    Loop 150 {
        Sleep(200)
        if FileExist(path) {
            try {
                if Complete(FileRead(path, "UTF-8"))
                    return
            }
        }
    }
    throw Error("Timed out waiting for " path)
}

; Check the bookmark format marker and closing tag before renaming the export.
Complete(data) {
    return InStr(data, "NETSCAPE-Bookmark-file-1") && RegExMatch(data, "</DL>(?:<p>)?\s*$")
}

; Verify that the full export contains at least as many links as the search found.
VerifyHTML(path, count) {
    h := FileRead(path, "UTF-8")
    if !Complete(h)
        throw Error("The export looks incomplete.")
    ; StrReplace reports the number of link tags without changing the file.
    StrReplace(h, "<DT><A HREF=", "", true, &links)
    ; Some bookmarks may not match the query, so the export can contain more links than the search.
    if links < count
        throw Error("The HTML contains fewer links than the colon search.")
    return links
}

; Fill in the Windows Save dialog without using the clipboard.
SaveDialog(dlg, path) {
    ; Let the shell finish loading, then verify both the field and Save button.
    Loop 60 {
        if !WinActive(dlg)
            throw Error("The export dialog lost focus.")
        ; Look up the default action by control ID 1, then confirm its caption contains Save.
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
    ; EM_SETSEL (0xB1) selects the entire field. EM_REPLACESEL (0xC2) inserts the full path.
    SendMessage(0xB1, 0, -1, edit)
    SendMessage(0xC2, 1, StrPtr(path), edit)
    Sleep(250)
    ; Stop if focus changed, the path differs or a file already exists at that path.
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