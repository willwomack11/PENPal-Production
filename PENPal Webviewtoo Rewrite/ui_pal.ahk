;==============================================================================
; PALSearch Window - Quick Launch Interface (GDI+ Enhanced)
; Purpose: Native AHK GUI with subtle gradient blob background
; Architecture: Always-on-top, centered window with professional GDI+ polish
;==============================================================================

#Requires AutoHotkey v2.0
; GuiEnhancerKit is included by main.ahk
#Include libs\Gdip_All.ahk

class PALSearchWindow {
    ; Properties
    gui := ""
    dragArea := ""
    searchBox := ""
    resultsList := ""
    noResultsText := ""
    dataProvider := ""     ; Data provider for cached search
    chromeHelper := ""     ; Chrome navigation helper
    appHelper := ""        ; App launching helper
    currentResults := []
    isVisible := false
    searchTimer := 0
    pToken := 0            ; GDI+ token
    
    ;==========================================================================
    ; Constructor - Create and configure GUI
    ;==========================================================================
    __New(dataProvider, chromeHelper, appHelper) {
        startTime := A_TickCount
        this._Log("STARTUP: PALSearchWindow.__New() started")
        OutputDebug("PALSearch: Initializing PALSearchWindow...")
        
        try {
            ; Initialize GDI+
            this.pToken := Gdip_Startup()
            
            ; Store helper references
            t := A_TickCount
            this.dataProvider := dataProvider
            this.chromeHelper := chromeHelper
            this.appHelper := appHelper
            this._Log("STARTUP: Helper references stored in " (A_TickCount - t) "ms")
            
            ; <gui_creation>
            t := A_TickCount
            this._CreateGui()
            this._Log("STARTUP: GUI created in " (A_TickCount - t) "ms")
            ; </gui_creation>
            
            ; <styling>
            t := A_TickCount
            this._ApplyStyling()
            this._Log("STARTUP: Styling applied in " (A_TickCount - t) "ms")
            ; </styling>
            
            ; <data>
            ; Load initial results sorted by type then name
            t := A_TickCount
            initialResults := this.dataProvider.Search("")
            this._PopulateResults(initialResults)
            this._Log("STARTUP: Results populated in " (A_TickCount - t) "ms (" initialResults.Length " items)")
            OutputDebug("PALSearch: Loaded " . initialResults.Length . " items sorted")
            ; </data>
            
            this._Log("STARTUP: PALSearchWindow initialization complete in " (A_TickCount - startTime) "ms")
            OutputDebug("PALSearch: Initialization complete")
            
        } catch as e {
            this._Log("STARTUP: PALSearchWindow initialization ERROR - " e.Message)
            OutputDebug("PALSearch: Initialization error - " . e.Message)
            MsgBox("Failed to initialize PALSearch: " . e.Message, "PALSearch Error", 16)
            throw e
        }
    }
    
    __Delete() {
        ; Cleanup GDI+
        if (this.pToken) {
            Gdip_Shutdown(this.pToken)
        }
    }
    
    _Log(msg) {
        try {
            logPath := A_ScriptDir . "\data\penpal.log"
            ; Check file size and rotate if needed (1MB threshold)
            if (FileExist(logPath)) {
                try {
                    logSize := FileGetSize(logPath)
                    if (logSize > 1048576) {  ; 1MB = 1048576 bytes
                        ; Rotate: rename current log to .old
                        oldLogPath := logPath . ".old"
                        try FileDelete(oldLogPath)  ; Delete previous .old if exists
                        try FileMove(logPath, oldLogPath, 1)  ; Move current to .old
                        ; New log will be created on FileAppend below
                    }
                } catch {
                    ; If rotation fails, just continue writing (better than losing logs)
                }
            }
            FileAppend(Format("{}\t{}\t{}\n", A_Now, A_TickCount, msg), logPath, "UTF-8")
        } catch {
        }
    }
    
    ;==========================================================================
    ; GUI Creation
    ;==========================================================================
    _CreateGui() {
        this._Log("STARTUP: _CreateGui() started")
        OutputDebug("PALSearch: Creating GUI...")
        
        ; Create main window using GuiExt with borderless design
        ; -Caption: No title bar, +Resize: Resizable
        t := A_TickCount
        this.gui := GuiExt("-Caption +Resize", "PALSearch")
        this._Log("STARTUP: GuiExt created in " (A_TickCount - t) "ms")
        
        this.gui.SetFont("s10 cWhite", "Segoe UI")
        this.gui.BackColor := 0x3c3f48  ; Original background
        this.gui.MarginX := 0
        this.gui.MarginY := 0
        
        ; === BACKGROUND BLOBS ===
        t := A_TickCount
        this._CreateBackgroundBlobs(645, 408)
        this._Log("STARTUP: Background blobs created in " (A_TickCount - t) "ms")
        
        ; === TITLE SECTION ===
        ; Title bar
        t := A_TickCount
        this.dragArea := this.gui.Add("Text", "vTitlebar x0 y0 w640 h60 Background3d4049")
        this.dragArea.SetRounded(0)
        this.dragArea.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, this.gui))
        this._Log("STARTUP: Title bar created in " (A_TickCount - t) "ms")
        
        ; Title text - brighter for better readability
        titleText := this.gui.Add("Text", "x0 y15 w640 h28 BackgroundTrans cd8dde0 Center", "P A L S E A R C H")
        titleText.SetFont("s14 w400", "Segoe UI")
        titleText.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, this.gui))
        
        ; Close button - AFTER dragArea and title so it renders on top
        closeBtn := this.gui.Add("Text", "x600 y10 w32 h32 BackgroundRed cWhite Center +0x200", "X")
        closeBtn.SetFont("s14 w700", "Segoe UI")
        closeBtn.SetRounded(6)
        closeBtn.OnEvent("Click", ObjBindMethod(this, "Hide"))
        
        ; Gradient accent line with GDI+ smooth fade
        gradientPic := this.gui.Add("Picture", "x12 y50 w616 h3")
        hGradient := this._CreateGradientLineBitmap(616, 3)
        gradientPic.Value := "HBITMAP:*" . hGradient
        
        ; === SEARCH BOX ===
        ; Search box with GDI+ rounded background (minimal padding, maximum coverage)
        t := A_TickCount
        searchBgPic := this.gui.Add("Picture", "x15 y72 w610 h46")
        hSearchBg := this._CreateSearchBoxBitmap(610, 46)
        searchBgPic.Value := "HBITMAP:*" . hSearchBg
        
        ; Search icon
        iconText := this.gui.Add("Text", "x28 y82 w24 h24 BackgroundTrans ce0e8f0 Center", "🔍")
        iconText.SetFont("s13")
        
        ; Search input - slightly smaller to hide sharp corners behind rounded bitmap
        this.searchBox := this.gui.Add("Edit", "x62 y83 w536 h24 Background4a5055 cWhite -Border -E0x200")
        this.searchBox.SetFont("s12 w400", "Segoe UI")
        
        ; Hook up search input event with debouncing
        this.searchBox.OnEvent("Change", (*) => this._OnSearchInput())
        this._Log("STARTUP: Search box created in " (A_TickCount - t) "ms")
        
        ; === LISTVIEW ===
        t := A_TickCount
        ; Simple ListView without rounding (SetRounded clips content)
        this.resultsList := this.gui.Add("ListView", "x16 y132 w608 h266 Background2e3139 cWhite -Multi", ["Type", "Name", "Description"])
        
        ; Set column widths
        this.resultsList.ModifyCol(1, 60)   ; Type column: 60px
        this.resultsList.ModifyCol(2, 220)  ; Name column: 220px
        this.resultsList.ModifyCol(3, 308)  ; Description column: adjusted for full width
        
        ; Add double-click handler
        this.resultsList.OnEvent("DoubleClick", (ctrl, rowNum) => this._OnItemDoubleClick(rowNum))
        
        ; Style ListView header and scrollbar
        this._StyleListView()
        
        this._Log("STARTUP: Results ListView created in " (A_TickCount - t) "ms")
        
        ; "No results" text (initially hidden) - matches ListView position
        this.noResultsText := this.gui.Add("Text", "x16 y132 w608 h266 Background2e3139 cWhite Center Hidden", "No results found")
        this.noResultsText.SetFont("s12")
        this._Log("STARTUP: No results text created in " (A_TickCount - t) "ms")
        
        ; Handle window resize
        this.gui.OnEvent("Size", (g, minmax, w, h) => this._OnResize(g, minmax, w, h))
        
        ; Register keyboard handler for arrow keys and Enter
        OnMessage(0x0100, this._HandleKeyPress.Bind(this))  ; WM_KEYDOWN
        
        this._Log("STARTUP: _CreateGui() completed")
        OutputDebug("PALSearch: GUI created successfully")
    }
    
    ;==========================================================================
    ; Style ListView (Headers and Scrollbar)
    ;==========================================================================
    _StyleListView() {
        try {
            ; Set custom selection and highlight colors for better visibility
            static LVM_SETEXTENDEDLISTVIEWSTYLE := 0x1036
            static LVS_EX_FULLROWSELECT := 0x20
            static LVS_EX_DOUBLEBUFFER := 0x10000
            
            ; Enable full row select and double buffering for smoother rendering
            SendMessage(LVM_SETEXTENDEDLISTVIEWSTYLE, 0, LVS_EX_FULLROWSELECT | LVS_EX_DOUBLEBUFFER, this.resultsList.Hwnd)
            
            ; Get the header control handle for custom styling
            static LVM_GETHEADER := 0x101F
            hHeader := SendMessage(LVM_GETHEADER, 0, 0, this.resultsList.Hwnd)
            
            if (hHeader) {
                ; Apply custom dark theme to headers that complements our color scheme
                ; Using a slightly lighter shade than ListView background for subtle contrast
                DllCall("uxtheme\SetWindowTheme", "Ptr", hHeader, "Str", "Explorer", "Ptr", 0)
                
                ; Set immersive dark mode for headers
                static DWMWA_USE_IMMERSIVE_DARK_MODE := 20
                DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hHeader, "Int", DWMWA_USE_IMMERSIVE_DARK_MODE, "Int*", 1, "Int", 4)
                
                OutputDebug("PALSearch: Column headers styled with complementary dark theme")
            }
            
            ; Apply dark scrollbar that matches our theme
            if (VerCompare(A_OSVersion, "10.0.22000") >= 0) {
                DllCall("uxtheme\SetWindowTheme", "Ptr", this.resultsList.Hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
                OutputDebug("PALSearch: Scrollbar styled to match theme")
            }
            
            OutputDebug("PALSearch: ListView styling complete with themed headers")
            
        } catch as e {
            OutputDebug("PALSearch: ListView styling error (non-fatal) - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; Apply GuiEnhancerKit Styling
    ;==========================================================================
    _ApplyStyling() {
        this._Log("STARTUP: _ApplyStyling() started")
        OutputDebug("PALSearch: Applying GuiEnhancerKit styling...")
        
        try {
            ; NO transparency - solid window with gradient blobs
            ; (Better performance and clarity)
            
            ; Apply dark title bar
            t := A_TickCount
            this.gui.SetDarkTitle()
            this._Log("STARTUP: Dark title bar in " (A_TickCount - t) "ms")
            OutputDebug("PALSearch: Dark title bar applied")
            
            ; Apply dark menu support
            t := A_TickCount
            this.gui.SetDarkMenu()
            this._Log("STARTUP: Dark menu in " (A_TickCount - t) "ms")
            OutputDebug("PALSearch: Dark menu applied")
            
            ; Apply rounded corners to window (Windows 11) - smooth rounded corners
            t := A_TickCount
            this.gui.SetWindowAttribute(33, 3)  ; DWMWA_WINDOW_CORNER_PREFERENCE = 33, DWMWCP_ROUNDSMALL = 3 (Design 9 style)
            this._Log("STARTUP: Window rounded corners in " (A_TickCount - t) "ms")
            OutputDebug("PALSearch: Window rounded corners applied")
            
            ; Match window colors to background
            t := A_TickCount
            this.gui.SetWindowColor(, this.gui.BackColor, this.gui.BackColor)
            this._Log("STARTUP: Window colors in " (A_TickCount - t) "ms")
            OutputDebug("PALSearch: Window colors set")
            
            ; Apply Acrylic for subtle blur effect (Design 9)
            t := A_TickCount
            if (VerCompare(A_OSVersion, "10.0.22000") >= 0) {
                this.gui.SetWindowAttribute(38, 1)  ; DWMWA_SYSTEMBACKDROP_TYPE = 38, DWMSBT_TRANSIENTWINDOW (Acrylic) = 1
                this._Log("STARTUP: Acrylic blur effect in " (A_TickCount - t) "ms")
                OutputDebug("PALSearch: Acrylic blur effect applied")
            } else {
                this._Log("STARTUP: Acrylic effect skipped (OS version)")
                OutputDebug("PALSearch: Acrylic effect skipped (requires Windows 11 Build 22000+)")
            }
            
            ; Set up borderless window with draggable titlebar
            ; Parameters: border width, drag function, resize margins (left, right, top, bottom)
            t := A_TickCount
            this.gui.SetBorderless(6, (g, x, y) => (y <= g['Titlebar'].GetWindowRect().bottom), 8, 8, 8, 8)
            this._Log("STARTUP: Borderless setup in " (A_TickCount - t) "ms")
            OutputDebug("PALSearch: Borderless window with dragging enabled")
            
            this._Log("STARTUP: _ApplyStyling() completed")
            OutputDebug("PALSearch: Styling complete")
            
        } catch as e {
            this._Log("STARTUP: Styling error (non-fatal) - " e.Message)
            OutputDebug("PALSearch: Styling error (non-fatal) - " . e.Message)
            ; Non-fatal - continue even if styling fails
        }
    }
    
    
    ;==========================================================================
    ; Populate Results ListView
    ;==========================================================================
    _PopulateResults(items) {
        OutputDebug("PALSearch: Populating results with " . items.Length . " items...")
        
        try {
            ; Clear existing items
            this.resultsList.Delete()
            
            ; Store current results
            this.currentResults := items
            
            ; Show/hide "No results" text based on item count
            if (items.Length = 0) {
                this.resultsList.Visible := false
                this.noResultsText.Visible := true
            } else {
                this.noResultsText.Visible := false
                this.resultsList.Visible := true
                
                ; Add items to ListView with descriptions
                for index, item in items {
                    description := this._GetItemDescription(item)
                    this.resultsList.Add("", item["type"], item["name"], description)
                }
                
                ; Auto-select first item
                this.resultsList.Modify(1, "Select Focus")
            }
            
            OutputDebug("PALSearch: Results populated successfully")
            
        } catch as e {
            OutputDebug("PALSearch: Error populating results - " . e.Message)
            throw e
        }
    }
    
    ;==========================================================================
    ; Show Window (centered on screen)
    ;==========================================================================
    Show() {
        OutputDebug("PALSearch: Showing window...")
        
        try {
            ; Calculate center position
            screenWidth := A_ScreenWidth
            screenHeight := A_ScreenHeight
            windowWidth := 627
            windowHeight := 398 ; 60px title + 16px + 50px search + 16px + 256px results + 10px bottom = 408
            
            centerX := (screenWidth - windowWidth) // 2
            centerY := (screenHeight - windowHeight) // 2
            
            ; Show window centered and always on top
            this.gui.Show("x" . centerX . " y" . centerY . " w" . windowWidth . " h" . windowHeight)
            
            ; Make it always on top
            WinSetAlwaysOnTop(1, "ahk_id " . this.gui.Hwnd)
            
            ; Activate and focus search box
            WinActivate("ahk_id " . this.gui.Hwnd)
            this.searchBox.Focus()
            
            ; Clear search box
            this.searchBox.Value := ""
            
            ; Reset results to show all items (sorted by type then name)
            this._PopulateResults(this.dataProvider.Search(""))
            
            ; Mark as visible
            this.isVisible := true
            
            OutputDebug("PALSearch: Window shown at x" . centerX . " y" . centerY)
            
        } catch as e {
            OutputDebug("PALSearch: Error showing window - " . e.Message)
            MsgBox("Failed to show PALSearch: " . e.Message, "PALSearch Error", 16)
        }
    }
    
    ;==========================================================================
    ; Hide Window
    ;==========================================================================
    Hide() {
        OutputDebug("PALSearch: Hiding window...")
        
        try {
            ; Hide the window
            this.gui.Hide()
            
            ; Clear search box
            this.searchBox.Value := ""
            
            ; Reset results to show all items (sorted by type then name)
            this._PopulateResults(this.dataProvider.Search(""))
            
            ; Mark as hidden
            this.isVisible := false
            
            OutputDebug("PALSearch: Window hidden")
            
        } catch as e {
            OutputDebug("PALSearch: Error hiding window - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; Toggle Window (Show/Hide)
    ;==========================================================================
    Toggle() {
        OutputDebug("PALSearch: Toggling window (current state: " . (this.isVisible ? "visible" : "hidden") . ")...")
        
        if (this.isVisible) {
            this.Hide()
        } else {
            this.Show()
        }
    }
    
    ;==========================================================================
    ; SEARCH & FILTERING
    ;==========================================================================
    
    ;==========================================================================
    ; Search Input Handler with Debouncing
    ;==========================================================================
    _OnSearchInput(*) {
        currentValue := this.searchBox.Value
        OutputDebug("PALSearch: Search input changed to: '" . currentValue . "'")
        
        ; Cancel existing timer if present
        if (this.searchTimer) {
            SetTimer(this.searchTimer, 0)
        }
        
        ; Set new timer to execute search after 150ms of no typing
        this.searchTimer := () => this._ExecuteSearch()
        SetTimer(this.searchTimer, -150)
        
        OutputDebug("PALSearch: Search debounced, will execute in 150ms...")
    }
    
    ;==========================================================================
    ; Execute Search
    ;==========================================================================
    _ExecuteSearch() {
        raw := this.searchBox.Value
        value := Trim(raw)
        OutputDebug("PALSearch: Executing search for: '" . value . "'")
        
        ; Determine prefix and term. Support: "prefix term", "prefix", or just "term".
        prefix := ""
        term := value
        if (RegExMatch(value, "i)^(jw|url|form|dept|app|pal)(?:\s+(.*))?$", &m)) {
            prefix := StrLower(m[1])
            term := (m.Count >= 2) ? Trim(m[2]) : ""
            OutputDebug("PALSearch: Prefix detected - '" . prefix . "', term: '" . term . "'")
        } else {
            OutputDebug("PALSearch: No prefix detected in query")
        }
        
        ; Use data provider to search (in-memory, fast)
        results := this.dataProvider.Search(term, prefix)
        OutputDebug("PALSearch: Search complete - " . results.Length . " results from data provider")
        
        ; Store and display results
        this.currentResults := results
        this._UpdateResults(results)
    }
    
    ;==========================================================================
    ; Execute Selected Item
    ;==========================================================================
    _Execute(item) {
        try {
            itemType := item["type"]
            primaryValue := item["primary_value"]
            metadata := item.Has("metadata") ? item["metadata"] : ""
            itemId := item["id"]
            itemName := item["name"]
            
            OutputDebug("PALSearch: Executing '" . itemName . "' (type: " . itemType . ")")
            
            ; Hide window first (instant feedback)
            this.Hide()
            
            ; Route to appropriate helper based on item type
            result := Map("ok", false)
            
            switch itemType {
                case "jw":
                    ; Build jumpword URL (ensure proper format)
                    jw := primaryValue
                    if (!RegExMatch(StrLower(jw), "^jw/")) {
                        jw := "jw/" . jw
                    }
                    if (!RegExMatch(jw, "/$")) {
                        jw := jw . "/"
                    }
                    OutputDebug("PALSearch: Navigating to jumpword: " . jw)
                    result := this.chromeHelper.Navigate(jw)
                
                case "url", "form", "dept":
                    ; Direct URL navigation
                    OutputDebug("PALSearch: Navigating to URL: " . primaryValue)
                    result := this.chromeHelper.Navigate(primaryValue)
                
                case "app":
                    ; Parse window info from metadata if present
                    meta := this._ParseMetadata(metadata)
                    windowTitle := meta.Has("window_title") ? meta["window_title"] : ""
                    OutputDebug("PALSearch: Launching app: " . primaryValue)
                    result := this.appHelper.Launch(primaryValue, windowTitle, metadata)
                
                case "pal":
                    ; PAL action execution
                    OutputDebug("PALSearch: Executing PAL action: " . primaryValue)
                    result := this._ExecutePALAction(primaryValue)
                
                default:
                    OutputDebug("PALSearch: Unknown item type: " . itemType)
                    result := Map("ok", false, "error", "Unknown item type: " . itemType)
            }
            
            ; Track usage (frecency) if execution succeeded
            if (result["ok"]) {
                this.dataProvider.UpdateUsage(itemId)
                OutputDebug("PALSearch: Execution successful, usage tracked")
                
                ; Show warning if present
                if (result.Has("warning")) {
                    MsgBox(result["warning"], "PALSearch - Warning", 48)
                }
            } else {
                ; Show error
                errorMsg := result.Has("error") ? result["error"] : "Unknown error"
                OutputDebug("PALSearch: Execution failed - " . errorMsg)
                MsgBox("Failed to execute: " . errorMsg, "PALSearch Error", 16)
            }
            
        } catch as e {
            OutputDebug("PALSearch: Execution error - " . e.Message)
            MsgBox("Error executing item: " . e.Message, "PALSearch Error", 16)
        }
    }
    
    ;==========================================================================
    ; Parse Metadata Helper
    ;==========================================================================
    _ParseMetadata(metaStr) {
        result := Map()
        
        if (!metaStr || metaStr = "") {
            return result
        }
        
        pairs := StrSplit(metaStr, "|")
        for _, pair in pairs {
            if (InStr(pair, "=")) {
                parts := StrSplit(pair, "=", , 2)
                key := Trim(parts[1])
                value := parts.Length > 1 ? parts[2] : ""
                result[key] := value
            }
        }
        
        return result
    }
    
    ;==========================================================================
    ; Get Item Description - Generate description based on type
    ;==========================================================================
    _GetItemDescription(item) {
        itemType := item["type"]
        itemName := item["name"]
        
        switch itemType {
            case "jw":
                return "Go to JW " . itemName
            case "app":
                return "Open/Focus on " . itemName
            case "url":
                return "Go to " . itemName
            case "form":
                return "Open " . itemName
            case "dept":
                return "Go to " . itemName . " page"
            case "pal":
                ; Custom descriptions for PAL actions
                switch itemName {
                    case "PalAction - Smile.ahk", "Smile":
                        return "Have PAL tell you a joke or two"
                    default:
                        return "Execute PAL action: " . itemName
                }
            default:
                return ""
        }
    }
    
    ;==========================================================================
    ; Execute PAL Action Script
    ;==========================================================================
    _ExecutePALAction(scriptName) {
        try {
            ; Build the script path
            scriptPath := A_ScriptDir . "\pal-actions\" . scriptName
            
            ; If scriptName doesn't have .ahk extension, try adding it
            if (!RegExMatch(scriptName, "i)\.ahk$")) {
                testPath := scriptPath . ".ahk"
                if (FileExist(testPath)) {
                    scriptPath := testPath
                }
            }
            
            OutputDebug("PALSearch: Looking for PAL action at: " . scriptPath)
            
            ; Validate script exists
            if (!FileExist(scriptPath)) {
                errorMsg := "PAL action script not found:`n" . scriptPath . "`n`nScript directory: " . A_ScriptDir . "\pal-actions\"
                OutputDebug("PALSearch: " . errorMsg)
                return Map("ok", false, "error", errorMsg)
            }
            
            ; Security: Ensure script is in pal-actions folder (prevent directory traversal)
            palActionsDir := A_ScriptDir . "\pal-actions\"
            if (!InStr(scriptPath, palActionsDir)) {
                OutputDebug("PALSearch: Security - PAL actions must be in pal-actions folder")
                return Map("ok", false, "error", "Security: PAL actions must be in pal-actions folder")
            }
            
            ; Execute script as separate process (safer than #Include)
            ahkPath := A_AhkPath
            command := '"' . ahkPath . '" "' . scriptPath . '"'
            
            OutputDebug("PALSearch: Launching PAL action with command: " . command)
            Run(command)
            
            OutputDebug("PALSearch: PAL action launched successfully - " . scriptName)
            return Map("ok", true)
            
        } catch as e {
            OutputDebug("PALSearch: PAL action error - " . e.Message)
            return Map("ok", false, "error", "PAL action error: " . e.Message)
        }
    }
    
    ;==========================================================================
    ; Update Results Display
    ;==========================================================================
    _UpdateResults(items) {
        this._PopulateResults(items)
    }
    
    ;==========================================================================
    ; KEYBOARD NAVIGATION
    ;==========================================================================
    
    ;==========================================================================
    ; Handle Key Press via GUI OnMessage (avoids OnEvent compatibility issues)
    ;==========================================================================
    _HandleKeyPress(wParam, lParam, msg, hwnd) {
        ; WM_KEYDOWN = 0x0100
        ; Only handle if this is our GUI window or its controls
        try {
            ; Check if the message is for our GUI
            guiHwnd := this.gui.Hwnd
            if (hwnd != guiHwnd && hwnd != this.searchBox.Hwnd && hwnd != this.resultsList.Hwnd)
                return
        } catch {
            return
        }
        
        ; Only handle when PALSearch window is visible
        if (!this.isVisible)
            return
            
        vk := wParam
        
        ; VK codes
        static VK_UP := 0x26
        static VK_DOWN := 0x28
        static VK_RETURN := 0x0D
        static VK_ESCAPE := 0x1B
        
        OutputDebug("PALSearch: Key pressed - VK: " . Format("0x{:X}", vk))
        
        ; Handle navigation keys
        if (vk = VK_UP) {
            this._NavigateUp()
            return 0  ; Suppress
        }
        else if (vk = VK_DOWN) {
            this._NavigateDown()
            return 0  ; Suppress
        }
        else if (vk = VK_RETURN) {
            this._OnEnter()
            return 0  ; Suppress
        }
        else if (vk = VK_ESCAPE) {
            this._OnEscape()
            return 0  ; Suppress
        }
        
        ; Let other keys pass through
    }
    
    ;==========================================================================
    ; Handle Window Resize
    ;==========================================================================
    _OnResize(g, minmax, width, height) {
        ; Adjust titlebar width to match window
        if (this.dragArea) {
            this.dragArea.W := width
        }
        
        ; Focus search box when window is shown/restored
        if (minmax = 0 && this.searchBox) {  ; 0 = restored
            this.searchBox.Focus()
        }
    }
    
    ;==========================================================================
    ; Navigate Up in Results (with wrapping)
    ;==========================================================================
    _NavigateUp() {
        if (this.currentResults.Length = 0) {
            return
        }
        
        currentRow := this.resultsList.GetNext()
        
        if (!currentRow || currentRow = 0) {
            ; No selection, select last
            this.resultsList.Modify(this.currentResults.Length, "Select Focus Vis")
        } else if (currentRow = 1) {
            ; At top, wrap to bottom
            this.resultsList.Modify(this.currentResults.Length, "Select Focus Vis")
        } else {
            ; Move up
            this.resultsList.Modify(currentRow - 1, "Select Focus Vis")
        }
        
        OutputDebug("PALSearch: Navigated up")
    }
    
    ;==========================================================================
    ; Navigate Down in Results (with wrapping)
    ;==========================================================================
    _NavigateDown() {
        if (this.currentResults.Length = 0) {
            return
        }
        
        currentRow := this.resultsList.GetNext()
        
        if (!currentRow || currentRow = 0) {
            ; No selection, select first
            this.resultsList.Modify(1, "Select Focus Vis")
        } else if (currentRow = this.currentResults.Length) {
            ; At bottom, wrap to top
            this.resultsList.Modify(1, "Select Focus Vis")
        } else {
            ; Move down
            this.resultsList.Modify(currentRow + 1, "Select Focus Vis")
        }
        
        OutputDebug("PALSearch: Navigated down")
    }
    
    ;==========================================================================
    ; Enter Key Handler
    ;==========================================================================
    _OnEnter() {
        ; If no results, do nothing
        if (this.currentResults.Length = 0) {
            OutputDebug("PALSearch: Enter pressed - no results available")
            return
        }
        
        selected := this.resultsList.GetNext()
        
        ; If nothing selected, select and execute first item
        if (!selected || selected = 0) {
            OutputDebug("PALSearch: Enter pressed - auto-selecting first item")
            this.resultsList.Modify(1, "Select Focus")
            selected := 1
        }
        
        ; Get selected item
        item := this.currentResults[selected]
        
        OutputDebug("PALSearch: Enter pressed - executing '" . item["name"] . "'")
        
        ; Execute the selected item
        this._Execute(item)
    }
    
    ;==========================================================================
    ; Escape Key Handler
    ;==========================================================================
    _OnEscape() {
        OutputDebug("PALSearch: Escape pressed - hiding window")
        this.Hide()
    }
    
    ;==========================================================================
    ; Double-Click Handler for ListView
    ;==========================================================================
    _OnItemDoubleClick(rowNum) {
        if (!rowNum || rowNum = 0) {
            OutputDebug("PALSearch: Double-click on invalid row")
            return
        }
        
        ; Get the item from current results
        item := this.currentResults[rowNum]
        
        OutputDebug("PALSearch: Double-clicked '" . item["name"] . "' - executing")
        
        ; Execute the item
        this._Execute(item)
    }
    
    ;==========================================================================
    ; Create Gradient Accent Line (3-color smooth interpolation with edge fade)
    ;==========================================================================
    _CreateGradientLine(x, y, width, height) {
        ; Create smooth gradient: Cyan → Purple → Pink/Red with edge fading
        segments := 28
        segmentWidth := width // segments
        
        ; PALSearch gradient colors (RGB format): Cyan → Purple → Pink/Red
        gradStart := 0x00bcd4    ; Cyan
        gradMid := 0xbb82dc      ; Purple
        gradEnd := 0xff5050      ; Pink/Red
        
        ; Background color for fade blending (RGB format)
        bgColor := 0x3d4049      ; Title bar background
        
        Loop segments {
            i := A_Index - 1
            ratio := i / (segments - 1)
            
            ; Three-color gradient: start → mid → end
            if (ratio <= 0.5) {
                ; First half: cyan to purple
                localRatio := ratio * 2
                color := this._InterpolateColor(gradStart, gradMid, localRatio)
            } else {
                ; Second half: purple to pink/red
                localRatio := (ratio - 0.5) * 2
                color := this._InterpolateColor(gradMid, gradEnd, localRatio)
            }
            
            ; Apply smooth fade curve (full opacity in middle, fades at edges)
            ; Using a smooth sine-based curve for natural falloff
            fadeRatio := this._CalculateFadeCurve(i, segments)
            
            ; Blend gradient color with background based on fade curve
            if (fadeRatio < 1.0) {
                color := this._InterpolateColor(bgColor, color, fadeRatio)
            }
            
            this.gui.Add("Text", 
                "x" . (x + i * segmentWidth) . " y" . y . 
                " w" . (segmentWidth + 1) . " h" . height . 
                " Background" . Format("{:06x}", color))
        }
    }
    
    ;==========================================================================
    ; Calculate Fade Curve (smooth falloff at edges)
    ;==========================================================================
    _CalculateFadeCurve(index, totalSegments) {
        ; Fade edge segments smoothly using a sine curve
        ; This creates a natural, gradual fade with no visible discontinuities
        
        fadeWidth := 4  ; Number of segments to fade on each edge
        
        if (index < fadeWidth) {
            ; Left edge fade: 0 to 1
            ; Use sine curve for smooth acceleration
            t := index / fadeWidth
            return (1 - Cos(t * 3.14159265359)) / 2  ; Smooth S-curve
        } else if (index >= totalSegments - fadeWidth) {
            ; Right edge fade: 1 to 0
            ; Use sine curve for smooth deceleration
            t := (totalSegments - 1 - index) / fadeWidth
            return (1 - Cos(t * 3.14159265359)) / 2  ; Smooth S-curve
        } else {
            ; Middle segments: full opacity
            return 1.0
        }
    }
    
    ;==========================================================================
    ; Interpolate between two colors
    ;==========================================================================
    _InterpolateColor(color1, color2, ratio) {
        ; Extract RGB components
        r1 := (color1 >> 16) & 0xFF
        g1 := (color1 >> 8) & 0xFF
        b1 := color1 & 0xFF
        
        r2 := (color2 >> 16) & 0xFF
        g2 := (color2 >> 8) & 0xFF
        b2 := color2 & 0xFF
        
        ; Interpolate
        r := Round(r1 + (r2 - r1) * ratio)
        g := Round(g1 + (g2 - g1) * ratio)
        b := Round(b1 + (b2 - b1) * ratio)
        
        ; Combine back to single color
        return (r << 16) | (g << 8) | b
    }
    
    ;==========================================================================
    ; CREATE GRADIENT LINE - Smooth GDI+ gradient with edge fade
    ;==========================================================================
    _CreateGradientLineBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        Gdip_SetInterpolationMode(G, 7)
        
        ; Cyan → Purple → Pink/Red gradient
        colorCyan := 0xFF00bcd4
        colorPurple := 0xFFbb82dc
        colorPink := 0xFFff5050
        
        ; First half
        pBrush1 := Gdip_CreateLineBrushFromRect(0, 0, width/2, height,
            colorCyan, colorPurple, 0, 1)
        Gdip_FillRectangle(G, pBrush1, 0, 0, width/2, height)
        Gdip_DeleteBrush(pBrush1)
        
        ; Second half
        pBrush2 := Gdip_CreateLineBrushFromRect(width/2, 0, width/2, height,
            colorPurple, colorPink, 0, 1)
        Gdip_FillRectangle(G, pBrush2, width/2, 0, width/2, height)
        Gdip_DeleteBrush(pBrush2)
        
        ; Edge fade
        fadeWidth := width * 0.12
        titleBarColor := 0xFF3d4049
        
        ; Left fade
        pFade1 := Gdip_CreateLineBrushFromRect(0, 0, fadeWidth, height,
            titleBarColor, 0x003d4049, 0, 1)
        Gdip_FillRectangle(G, pFade1, 0, 0, fadeWidth, height)
        Gdip_DeleteBrush(pFade1)
        
        ; Right fade
        pFade2 := Gdip_CreateLineBrushFromRect(width - fadeWidth, 0, fadeWidth, height,
            0x003d4049, titleBarColor, 0, 1)
        Gdip_FillRectangle(G, pFade2, width - fadeWidth, 0, fadeWidth, height)
        Gdip_DeleteBrush(pFade2)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; CREATE BACKGROUND BLOBS - Subtle radial gradient background
    ;==========================================================================
    _CreateBackgroundBlobs(width, height) {
        try {
            ; Create bitmap
            pBitmap := Gdip_CreateBitmap(width, height)
            if (!pBitmap) {
                throw Error("Failed to create bitmap")
            }
            
            G := Gdip_GraphicsFromImage(pBitmap)
            if (!G) {
                Gdip_DisposeImage(pBitmap)
                throw Error("Failed to create graphics from bitmap")
            }
            
            Gdip_SetSmoothingMode(G, 4)
            
            ; Fill base color
            pBaseBrush := Gdip_BrushCreateSolid(0xFF3c3f48)  ; Base background
            Gdip_FillRectangle(G, pBaseBrush, 0, 0, width, height)
            Gdip_DeleteBrush(pBaseBrush)
            
            ; Create radial blobs - Cyan, Purple, Pink/Red
            ; Blob 1: Cyan (shifted right, reduced brightness with very steep falloff)
            this._CreateRadialBlob(G, -5, -60, 260, 220, 0x3000bcd4, 0x00000000)
            
            ; Blob 2: Purple (top-right, bigger and closer to center)
            this._CreateRadialBlob(G, 320, -20, 360, 340, 0x48bb82dc, 0x00000000)
            
            ; Blob 2.5: Deep purple (top-center, small accent)
            this._CreateRadialBlob(G, 170, 25, 200, 180, 0x45663399, 0x00000000)
            
            ; Blob 3: Pink/Red (center-left)
            this._CreateRadialBlob(G, -50, 165, 340, 320, 0x40ff5050, 0x00000000)
            
            ; Blob 4: Purple (center)
            this._CreateRadialBlob(G, 256, 207, 280, 260, 0x50bb82dc, 0x00000000)
            
            ; Blob 5: Cyan (bottom-right, shifted left)
            this._CreateRadialBlob(G, 379, 269, 300, 280, 0x4000bcd4, 0x00000000)
            
            ; Apply blur
            Gdip_DeleteGraphics(G)
            Gdip_BlurBitmap(pBitmap, 70)
            
            ; Convert and display
            hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
            Gdip_DisposeImage(pBitmap)
            
            ; Extend beyond window bounds to ensure full coverage (accounts for borders)
            bgPic := this.gui.Add("Picture", "x-2 y-2 w" . (width + 4) . " h" . (height + 4))
            bgPic.Value := "HBITMAP:*" . hBitmap
            
        } catch as e {
            OutputDebug("PALSearch: Background blob error - " . e.Message)
            this._Log("ERROR: Blobs failed - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; CREATE RADIAL BLOB - PathGradient for smooth radial fade
    ;==========================================================================
    _CreateRadialBlob(G, x, y, w, h, centerColor, edgeColor) {
        pPath := Gdip_CreatePath()
        Gdip_AddPathEllipse(pPath, x, y, w, h)
        
        DllCall("Gdiplus.dll\GdipCreatePathGradientFromPath", "Ptr", pPath, "PtrP", &pBrush := 0)
        
        ; Center point
        POINT := Buffer(8)
        NumPut("Float", x + w/2, "Float", y + h/2, POINT, 0)
        DllCall("Gdiplus.dll\GdipSetPathGradientCenterPoint", "Ptr", pBrush, "Ptr", POINT)
        
        ; Center color
        DllCall("Gdiplus.dll\GdipSetPathGradientCenterColor", "Ptr", pBrush, "UInt", centerColor)
        
        ; Edge color
        COLOR := Buffer(4)
        NumPut("UInt", edgeColor, COLOR, 0)
        COLORS := 1
        DllCall("Gdiplus.dll\GdipSetPathGradientSurroundColorsWithCount", "Ptr", pBrush, "Ptr", COLOR, "IntP", &COLORS)
        
        ; Fill
        Gdip_FillPath(G, pBrush, pPath)
        Gdip_DeleteBrush(pBrush)
        Gdip_DeletePath(pPath)
    }
    
    ;==========================================================================
    ; CREATE SEARCH BOX BITMAP - Rounded with gradient and subtle glow
    ;==========================================================================
    _CreateSearchBoxBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        ; Draw with minimal 1px margin for anti-aliasing, extremely tight corners for maximum coverage
        pBrush := Gdip_BrushCreateSolid(0xFF4a5055)
        Gdip_FillRoundedRectangle(G, pBrush, 1, 1, width - 2, height - 2, 4)
        Gdip_DeleteBrush(pBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; CREATE LISTVIEW CONTAINER - Rounded with semi-transparent for blob glow
    ;==========================================================================
    _CreateListViewContainer(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        ; Semi-transparent rounded rectangle to show blobs
        pBrush := Gdip_BrushCreateSolid(0xD82e3139)  ; 85% opaque - lets blobs glow through
        Gdip_FillRoundedRectangle(G, pBrush, 0, 0, width, height, 12)
        Gdip_DeleteBrush(pBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
}





