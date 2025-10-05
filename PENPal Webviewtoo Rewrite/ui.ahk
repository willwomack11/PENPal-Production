#Requires AutoHotkey v2.0
#Include libs\WebViewToo.ahk
#Include libs\SQLite.ahk
#Include libs\JSON.ahk
#Include ui\rpc_dispatcher.ahk
#Include ui_welcome.ahk


; Declare built-in AutoHotkey variables to suppress linter warnings
global A_ScriptDir

class UIHost {
    ; File layout:
    ; - ui_utils.ahk: UIHost utilities (logging, JSON).
    ; - ui_database.ahk: database access helpers.
    ; - ui_inputs.ahk: hotstring/hotkey registration logic.
    ; All included within UIHost so methods share class state.
    #Include ui_utils.ahk
    #Include ui_database.ahk
    #Include ui_inputs.ahk
    ; Declare properties
    wv := ""  ; WebView control instance
    gui := ""     ; Gui object
    hwnd := 0     ; Window handle
    db := ""      ; SQLite database instance
    dbPath := ""
    registeredHotkeys := []
    registeredHotstrings := []
    logPath := ""
    palDataProvider := ""  ; PALDataProvider instance (set by PENPal.InitializePALSearch)
    welcomeController := ""  ; WelcomeController instance
    shouldShowWelcome := false  ; Flag to trigger welcome sequence
    ; Modal state tracking
    addKBAModalOpen := false
    addRemapModalOpen := false
    windowStateBeforeModal := 0  ; -1=minimized, 0=normal, 1=maximized

    __New() {
        SetWorkingDir(A_ScriptDir)
        this._t0 := A_TickCount
        this.Log("STARTUP: UIHost.__New() started at t0=" this._t0)

        this.currentTheme := "schwab-pro"

        ; Create data directories
        t := A_TickCount
        userDataDir := A_ScriptDir . "\data"
        DirCreate(userDataDir)
        wv2Dir := userDataDir . "\wv2"
        DirCreate(wv2Dir)
        this.Log("STARTUP: Data directories created in " (A_TickCount - t) "ms")
        
        ; Custom loading screen HTML for PENPal
        loadingHtml := "
        (LTrim
        <div style='display:flex;align-items:center;justify-content:center;height:100vh;background:#0b0d11;color:#e6e9ef;font-family:system-ui,-apple-system,sans-serif;'>
            <div style='text-align:center;'>
                <svg width='100' height='80' viewBox='10 5 80 70' xmlns='http://www.w3.org/2000/svg' style='margin:0 auto 20px;'>
                    <g transform='rotate(0 50 45)'>
                        <rect x='20' y='25' width='60' height='40' rx='10' fill='#5c7cbe' opacity='0.9'/>
                        <path d='M 20 34 L 20 56 C 18 57 15 55 15 52 L 15 38 C 15 35 18 33 20 34 Z' fill='#5c7cbe' opacity='0.9'/>
                        <path d='M 80 34 L 80 56 C 82 57 85 55 85 52 L 85 38 C 85 35 82 33 80 34 Z' fill='#5c7cbe' opacity='0.9'/>
                        <rect x='40' y='20' width='20' height='8' rx='4' fill='#5c7cbe' opacity='0.9'/>
                        <path d='M 50 20 Q 60 5 70 10' fill='none' stroke='#e6b547' stroke-width='3' stroke-linecap='round'/>
                        <circle cx='70' cy='10' r='4' fill='#a78bfa' stroke='#a78bfa' stroke-width='1'/>
                        <rect x='28' y='32' width='44' height='26' rx='6' fill='#d4f4f4' opacity='0.95'/>
                        <rect x='37' y='40' width='6' height='10' rx='3' fill='#2d4a7c'/>
                        <rect x='57' y='40' width='6' height='10' rx='3' fill='#2d4a7c'/>
                    </g>
                </svg>
                <h1 style='font-size:2rem;font-weight:700;margin:0 0 0.5rem;letter-spacing:0.1em;'>P.E.N.P.A.L.</h1>
                <p style='font-size:0.875rem;color:#a7b0bf;margin:0;'>Loading your productivity suite...</p>
                <div style='margin-top:2rem;'>
                    <div style='width:200px;height:4px;background:rgba(255,255,255,0.1);border-radius:2px;overflow:hidden;'>
                        <div style='height:100%;background:#7aa2f7;animation:loading 1.5s ease-in-out infinite;'></div>
                    </div>
                </div>
                <style>
                    @keyframes loading {
                        0% { width: 0%; margin-left: 0%; }
                        50% { width: 75%; margin-left: 12.5%; }
                        100% { width: 0%; margin-left: 100%; }
                    }
                </style>
            </div>
        </div>
        )"
        
        settings := {DataDir: wv2Dir, DefaultWidth: 640, DefaultHeight: 480, Html: loadingHtml}

        ; Create WebView GUI
        t := A_TickCount
        this.gui := WebViewGui("-Caption +Resize +MinSize800x480 +OwnDialogs", "PENPal Native", unset, settings)
        this.Log("STARTUP: WebViewGui created in " (A_TickCount - t) "ms")
        
        this.gui.OnEvent("Close", (*) => this.Close())

        this.hwnd := this.gui.Hwnd
        this.wv := this.gui.Control
        this.userDataDir := userDataDir
        this.logPath := this.userDataDir . "\penpal.log"

        ; Initialize database in user data directory
        t := A_TickCount
        this.InitDatabase()
        this.Log("STARTUP: Database initialized in " (A_TickCount - t) "ms")
        
        ; Initialize welcome controller
        t := A_TickCount
        this.welcomeController := WelcomeController(this)
        this.Log("STARTUP: WelcomeController initialized in " (A_TickCount - t) "ms")

        ; Initialize WebView
        t := A_TickCount
        this.InitWebView()
        this.Log("STARTUP: WebView initialized in " (A_TickCount - t) "ms")
        
        ; Show GUI window
        t := A_TickCount
        this.gui.Show("w640 h480")
        this.Log("STARTUP: GUI shown in " (A_TickCount - t) "ms")

        ; Navigate immediately after init
        t := A_TickCount
        this.NavigateToUI()
        this.Log("STARTUP: NavigateToUI() called in " (A_TickCount - t) "ms")

        ; Build input registrations from DB and initialize feature hotkeys
        this.Log("STARTUP: Scheduling RegisterInputsFromDB() for +200ms")
        SetTimer(() => this.RegisterInputsFromDB(), -200)
        this.Log("STARTUP: Scheduling InitializeFeatureHotkeys() for +250ms")
        SetTimer(() => this.InitializeFeatureHotkeys(), -250)
        
        this.Log("STARTUP: UIHost.__New() completed in " (A_TickCount - this._t0) "ms")
    }


    ; === Diagnostics ===
    DiagnosticsSelfTest(trigger := ";diagtest", replacement := "OK_DIAG") {
        try {
            this.Log("Diagnostics start")
            res := {}
            res.db_path := this.dbPath
            res.before_count := this._Scalar("SELECT COUNT(*) AS v FROM kbas", 0)
            save := this.DB_SaveKBA(Map("trigger", trigger, "replacement", replacement, "action_type", "text", "action_data", replacement, "enabled", 1))
            res.save_ok := (IsObject(save) && save.Has("ok") ? save.ok : false)
            Sleep(50)
            rows := this._Select("SELECT id, trigger, replacement FROM kbas WHERE trigger = " this._Q(trigger), ["id","trigger","replacement"])
            res.db_found := rows.Length
            this.RegisterInputsFromDB()
            Sleep(100)
            res.fire_ok := this._ProbeHotstring(trigger, replacement, &observed)
            res.observed := observed
            this.Log("Diagnostics end fire_ok=" res.fire_ok)
            return this._OkObj(res)
        } catch as e {
            this.Log("Diagnostics error: " e.Message)
            return this._ErrObj("E_DIAG", e.Message)
        }
    }

    _ProbeHotstring(trigger, replacement, &observed) {
        observed := ""
        try {
            g := Gui("+AlwaysOnTop -Caption", "Probe")
            ed := g.AddEdit("w300 h40 vX")
            g.Show("x-20000 y-20000 w320 h80")
            WinActivate(g.Hwnd)
            ed.Focus()
            ed.Value := ""
            Sleep(50)
            SendText(trigger)
            Sleep(200)
            observed := ed.Value ""
            g.Destroy()
            return observed = replacement
        } catch {
            try g.Destroy()
            return false
        }
    }

    InitWebView() {
        this.Log("STARTUP: InitWebView() started")
        
        if (!this.wv) {
            throw Error("WebView control not initialized")
        }

        ; Essential WebView2 settings for local app
        t := A_TickCount
        this.wv.Settings.IsScriptEnabled := true
        this.wv.Settings.IsWebMessageEnabled := true
        this.wv.Settings.AreDevToolsEnabled := true
        this.wv.Settings.IsStatusBarEnabled := false
        this.Log("STARTUP: WebView settings configured in " (A_TickCount - t) "ms")

        ; Set up RPC dispatcher instead of host object
        t := A_TickCount
        RpcDispatcher.Context := { host: this }
        this.MessageHandlers := RpcDispatcher.Init(this.wv, this.CreateRpcHandlers())
        this.wv.WebMessageReceived(WebView2.Handler(RpcDispatcher.HandleMessage))
        this.Log("STARTUP: RPC dispatcher initialized in " (A_TickCount - t) "ms")

        ; Map local UI folder to virtual host to avoid file:// CORS issues
        t := A_TickCount
        try {
            hostName := "app"
            folderPath := A_ScriptDir . "\ui"
            ; 2 = COREWEBVIEW2_HOST_RESOURCE_ACCESS_KIND_DENY_CORS if needed; use 0 = DENY for default? We'll allow all (1 = Allow), but rely on local files
            ; According to WebView2, accessKind: 0 = Deny, 1 = Allow, 2 = DenyCors
            this.wv.SetVirtualHostNameToFolderMapping(hostName, folderPath, 1)
            this.Log("STARTUP: Virtual host mapping configured in " (A_TickCount - t) "ms")
        } catch as e {
            this.Log("STARTUP: Virtual host mapping failed: " e.Message)
        }

        ; Set up navigation event handlers
        t := A_TickCount
        this.wv.NavigationStarting((wv, args) => (this.Log("NAVIGATION: NavigationStarting at +" (A_TickCount - this._t0) "ms"), 0))
        this.wv.ContentLoading((wv, args) => (this.Log("NAVIGATION: ContentLoading at +" (A_TickCount - this._t0) "ms"), 0))
        this.wv.DOMContentLoaded((wv, args) => (this.Log("NAVIGATION: DOMContentLoaded at +" (A_TickCount - this._t0) "ms"), 0))
        this.wv.NavigationCompleted((wv, args) => this.HandleNavigationCompleted(args))
        this.Log("STARTUP: Navigation event handlers registered in " (A_TickCount - t) "ms")

        ; Set up F12 hotkey for DevTools
        t := A_TickCount
        HotIfWinActive("ahk_id " . this.gui.Hwnd)
        Hotkey("F12", (*) => this.OpenDevTools())
        HotIfWinActive()
        this.Log("STARTUP: F12 hotkey registered in " (A_TickCount - t) "ms")
        
        this.Log("STARTUP: InitWebView() completed")
    }

    NavigateToUI() {
        this.Log("STARTUP: NavigateToUI() started")
        
        uiPath := A_ScriptDir . "\ui"
        
        ; Determine which UI to load based on welcome flag
        targetFile := "index.html"
        targetUrl := "https://app/index.html"
        
        ; Check if welcome sequence should be shown
        if (this.shouldShowWelcome) {
            ; Check if tutorial was already completed
            settings := this.LoadSettings()
            tutorialCompleted := settings.Has("tutorial_completed") && settings["tutorial_completed"]
            
            if (!tutorialCompleted) {
                targetFile := "welcome/welcome.html"
                targetUrl := "https://app/welcome/welcome.html"
                this.Log("STARTUP: Welcome sequence flagged - will load welcome UI")
            } else {
                this.Log("STARTUP: Tutorial already completed - loading normal UI")
            }
        }
        
        if (DirExist(uiPath) && FileExist(uiPath . "\" . targetFile)) {
            ; Use the virtual host mapping to load UI to avoid CORS issues
            this.Log("STARTUP: Starting navigation to " targetUrl)
            t := A_TickCount
            this.wv.Navigate(targetUrl)
            this.Log("STARTUP: Navigate() call completed in " (A_TickCount - t) "ms")
        } else {
            this.Log("STARTUP: ERROR - UI file not found: " targetFile)
            MsgBox("Error: Could not find " . targetFile . " at:`n" . uiPath, "Application Error", "Icon!")
        }
    }


    CreateRpcHandlers() {
        handlers := Map()

        ; System (built-in)
        handlers["system.handshake"] := (args) => Map("ok", true, "version", 1, "server", "PENPal")

        ; KBAs
        handlers["kbas.list"] := (args) => this.DB_ListKBAs()
        handlers["kbas.save"] := (args) => this.DB_SaveKBA(args, args.Has("skipDuplicateCheck") ? args["skipDuplicateCheck"] : false)
        handlers["kbas.toggle"] := (args) => this.DB_ToggleKBA(args["id"])
        handlers["kbas.delete"] := (args) => this.DB_DeleteKBA(args["id"])
        handlers["kbas.search"] := (args) => this._OkObj([])

        ; Remaps
        handlers["remaps.list"] := (args) => this.DB_ListRemaps()
        handlers["remaps.save"] := (args) => this.DB_SaveRemap(args)
        handlers["remaps.toggle"] := (args) => this.DB_ToggleRemap(args["id"])
        handlers["remaps.delete"] := (args) => this.DB_DeleteRemap(args["id"])

        ; PAL
        handlers["pal.list"] := (args) => this.DB_ListPALItems()
        handlers["pal.save"] := (args) => this.RPC_SavePAL(args)
        handlers["pal.toggle"] := (args) => this.RPC_TogglePAL(args)
        handlers["pal.delete"] := (args) => this.RPC_DeletePAL(args)
        handlers["pal.updateUsage"] := (args) => this._ErrObj("E_DB", "Database not available")
        handlers["pal.togglePin"] := (args) => this._ErrObj("E_DB", "Database not available")

        ; Settings
        handlers["settings.get"] := (args) => this.GetSetting(args.Has("key") ? args["key"] : "")
        handlers["settings.set"] := (args) => this.SetSetting(args.Has("key") ? args["key"] : "", args.Has("value") ? args["value"] : "")
        handlers["settings.list"] := (args) => this.ListSettings()
        handlers["settings.testSharing"] := (args) => this.TestSharing(args.Has("path") ? args["path"] : "")

        ; Stats
        handlers["stats.get"] := (args) => this.DB_GetStats(args.Has("range") ? args["range"] : "")

        ; Diagnostics
        handlers["diagnostics.selfTest"] := (args) => this.DiagnosticsSelfTest(
            args.Has("trigger") ? args["trigger"] : ";diagtest",
            args.Has("replacement") ? args["replacement"] : "OK_DIAG"
        )

        ; Theme
        handlers["theme.get"] := (args) => this._OkObj(this.currentTheme)
        handlers["theme.set"] := (args) => (this.SetTheme(args["theme"]), this._OkObj())
        handlers["theme.cycle"] := (args) => this._OkObj(this.CycleTheme())

        ; Window
        handlers["window.minimize"] := (args) => (WinMinimize(this.hwnd), this._OkObj())
        handlers["window.maximize"] := (args) => (this.ToggleMaximize(), this._OkObj())
        handlers["window.close"] := (args) => (this.Close(), this._OkObj())
        handlers["window.startDrag"] := (args) => (this.StartDrag(), this._OkObj())

        ; UI
        handlers["ui.notify"] := (args) => (RpcDispatcher._Emit(args["event"], args.Has("data") ? args["data"] : Map()), this._OkObj())
        handlers["ui.modalClosed"] := (args) => this.HandleModalClosed(args)
        handlers["devtools.open"] := (args) => (this.OpenDevTools(), this._OkObj())

        ; Support
        handlers["support.getLogContent"] := (args) => this.GetLogContent()
        handlers["support.sendEmail"] := (args) => this.SendEmailViaOutlook(args)
        handlers["support.showInExplorer"] := (args) => this.ShowLogInExplorer()
        handlers["support.copyToDesktop"] := (args) => this.CopyLogToDesktop()

        ; Import/Export
        handlers["import.ahk"] := (args) => this._ErrObj("E_DB", "Database not available")
        handlers["export.json"] := (args) => this._ErrObj("E_DB", "Database not available")

        ; Tools
        handlers["tools.exportToAHK"] := (args) => this.ExportToAHK()
        handlers["tools.standardizeKBAs"] := (args) => this.StandardizeKBAs(args.Has("addSpace") ? args["addSpace"] : false)
        handlers["tools.findDuplicates"] := (args) => this.FindDuplicateKBAs()
        handlers["tools.getRunningApps"] := (args) => this.GetRunningApplications()

        ; Welcome sequence
        handlers["welcome.getScene"] := (args) => this.welcomeController.GetScene(args)
        handlers["welcome.nextScene"] := (args) => this.welcomeController.NextScene(args)
        handlers["welcome.previousScene"] := (args) => this.welcomeController.PreviousScene(args)
        handlers["welcome.skipTutorial"] := (args) => this.welcomeController.SkipTutorial(args)
        handlers["welcome.importFile"] := (args) => this.welcomeController.ImportFile(args)
        handlers["welcome.standardizeKBAs"] := (args) => this.welcomeController.StandardizeKBAs(args)
        handlers["welcome.findDuplicates"] := (args) => this.welcomeController.FindDuplicates(args)
        handlers["welcome.complete"] := (args) => this.welcomeController.Complete(args)

        return handlers
    }


    StartDrag() {
        DllCall("ReleaseCapture")
        PostMessage(0x00A1, 2, 0, this.hwnd)
    }

    ToggleMaximize() {
        state := WinGetMinMax(this.hwnd)
        if (state = 1) {
            WinRestore(this.hwnd)
        } else {
            WinMaximize(this.hwnd)
        }
    }

    SetTheme(theme) {
        if !theme {
            return
        }
        this.currentTheme := theme
        ; Note: Theme persistence disabled without database
        themeEscaped := this.JsEscape(theme)
        cssPath := this.JsEscape("themes/" theme ".css")
        script := "(()=>{" .
            "const theme='" themeEscaped "';" .
            "document.documentElement.setAttribute('data-theme',theme);" .
            "var link=document.getElementById('theme-css');" .
            "if(link){link.setAttribute('href','" cssPath "');}" .
            "try{localStorage.setItem('penpal-theme',theme);}catch(e){}" .
            "})();"
        this.ExecuteScript(script)
        RpcDispatcher._Emit("theme.changed", Map())
    }

    CycleTheme() {
        ; Available themes for the static HTML UI (schwab-pro first as default)
        themes := ["schwab-pro", "aurora", "minimalist-dark", "minimalist-light"]
        idx := 0
        for i, name in themes {
            if (name = this.currentTheme) {
                idx := i
                break
            }
        }
        nextIndex := idx ? Mod(idx, themes.Length) + 1 : 1
        this.SetTheme(themes[nextIndex])
        return this.currentTheme
    }

    EmitUIEvent(eventName) {
        RpcDispatcher._Emit(eventName, Map())
    }

    HandleNavigationCompleted(args) {
        this.Log("NAVIGATION: HandleNavigationCompleted at +" (A_TickCount - this._t0) "ms")
        
        if (!args.IsSuccess) {
            this.Log("NAVIGATION: Navigation FAILED")
            MsgBox("Failed to load the application interface.`nPlease check if the ui folder exists and try again.", "Application Error", "Icon!")
            return
        }
        
        this.Log("NAVIGATION: Navigation SUCCESS - UI loaded")
        
        ; Emit AHK boot timing to JS console
        t := A_TickCount
        try this.ExecuteScript("console.log('BOOT: From AHK NavigationCompleted at +' + (performance.now()).toFixed(1) + 'ms');")
        this.Log("NAVIGATION: Console log executed in " (A_TickCount - t) "ms")
        
        t := A_TickCount
        this.OnNavigationCompleted()
        this.Log("NAVIGATION: OnNavigationCompleted() finished in " (A_TickCount - t) "ms")
    }

    OnNavigationCompleted() {
        this.Log("NAVIGATION: OnNavigationCompleted() started")
        ; Debug: Open DevTools (temporary - remove after debugging)
        ; Press F12 to open DevTools manually if needed
        ; this.wv.OpenDevToolsWindow()

        ; Set default theme
        t := A_TickCount
        this.SetTheme(this.currentTheme)
        this.Log("NAVIGATION: Theme set in " (A_TickCount - t) "ms")
    }


    ExecuteScript(script) {
        if (!this.wv) {
            return
        }
        try this.wv.ExecuteScriptAsync(script)
    }

    ExportToAHK() {
        try {
            ; Get all KBAs and remaps from database
            kbasResult := this.DB_ListKBAs()
            remapsResult := this.DB_ListRemaps()
            
            if (!kbasResult.Has("ok") || !kbasResult["ok"]) {
                return this._ErrObj("E_EXPORT", "Failed to retrieve KBAs")
            }
            if (!remapsResult.Has("ok") || !remapsResult["ok"]) {
                return this._ErrObj("E_EXPORT", "Failed to retrieve remaps")
            }
            
            kbas := kbasResult["data"]
            remaps := remapsResult["data"]
            
            ; Export KBAs
            kbaScript := this._GenerateKBAScript(kbas)
            kbaPath := A_ScriptDir . "\KbaPENPalExport.ahk"
            try FileDelete(kbaPath)
            FileAppend(kbaScript, kbaPath, "UTF-8")
            
            ; Export Remaps
            remapScript := this._GenerateRemapScript(remaps)
            remapPath := A_ScriptDir . "\RemapPENPalExport.ahk"
            try FileDelete(remapPath)
            FileAppend(remapScript, remapPath, "UTF-8")
            
            this.Log("Export successful: " kbaPath " and " remapPath)
            return this._OkObj(Map("kbaPath", kbaPath, "remapPath", remapPath))
        } catch as e {
            this.Log("Export error: " e.Message)
            return this._ErrObj("E_EXPORT", e.Message)
        }
    }
    
    _GenerateKBAScript(kbas) {
        script := "; PENPal KBA Export`n"
        script .= "; Generated: " FormatTime(, "yyyy-MM-dd HH:mm:ss") "`n"
        script .= "; AutoHotkey v2`n`n"
        script .= "#Requires AutoHotkey v2.0`n`n"
        
        if (!IsObject(kbas) || kbas.Length = 0) {
            script .= "; No KBAs to export`n"
            return script
        }
        
        for _, kba in kbas {
            trigger := kba.Has("trigger") ? kba["trigger"] : ""
            replacement := kba.Has("replacement") ? kba["replacement"] : ""
            
            if (trigger = "" || replacement = "") {
                continue
            }
            
            ; Format as hotstring with multiline support
            script .= ":OT:" trigger "::`n"
            script .= "(`n"
            script .= replacement
            script .= "`n)`n`n"
        }
        
        return script
    }
    
    _GenerateRemapScript(remaps) {
        script := "; PENPal Remap Export`n"
        script .= "; Generated: " FormatTime(, "yyyy-MM-dd HH:mm:ss") "`n"
        script .= "; AutoHotkey v2`n`n"
        script .= "#Requires AutoHotkey v2.0`n`n"
        
        if (!IsObject(remaps) || remaps.Length = 0) {
            script .= "; No remaps to export`n"
            return script
        }
        
        for _, remap in remaps {
            ; Skip disabled remaps
            enabled := remap.Has("enabled") ? remap["enabled"] : 1
            if (enabled != 1 && enabled != "1") {
                continue
            }
            
            name := remap.Has("name") ? remap["name"] : "Custom Remap"
            sourceChord := remap.Has("source_chord") ? remap["source_chord"] : ""
            targetKeys := remap.Has("target_keys") ? remap["target_keys"] : ""
            actionType := remap.Has("action_type") ? remap["action_type"] : ""
            actionData := remap.Has("action_data") ? remap["action_data"] : ""
            
            if (sourceChord = "") {
                continue
            }
            
            ; Add comment with name
            script .= "; " name "`n"
            
            ; Handle different action types
            if (targetKeys != "" && (actionType = "" || actionType = "keys")) {
                ; Keyboard/mouse shortcut
                script .= sourceChord "::" targetKeys "`n`n"
            }
            else if (actionType = "app" || actionType = "app.launch" || actionType = "program") {
                ; Application launch
                if (actionData != "") {
                    script .= sourceChord "::`n"
                    script .= "(`n"
                    script .= "    Run(`"" actionData "`")`n"
                    script .= ")`n`n"
                }
            }
            else if (actionType = "url" || actionType = "url.open" || actionType = "browser.open") {
                ; URL open
                if (actionData != "") {
                    script .= sourceChord "::`n"
                    script .= "(`n"
                    script .= "    Run(`"" actionData "`")`n"
                    script .= ")`n`n"
                }
            }
        }
        
        return script
    }
    
    StandardizeKBAs(addSpace := false) {
        try {
            ; Get all KBAs from database (including disabled ones)
            if (!this.db) {
                return this._ErrObj("E_DB", "Database not available")
            }
            
            ; Query all KBAs, not just enabled ones
            rows := this._Select(
                "SELECT id, trigger, replacement, enabled, tags FROM kbas ORDER BY id",
                ["id", "trigger", "replacement", "enabled", "tags"]
            )
            
            if (!IsObject(rows) || rows.Length = 0) {
                return this._OkObj(Map("count", 0, "message", "No KBAs to standardize"))
            }
            
            ; Determine hotstring option based on user choice
            ; :T: = text mode (adds space after replacement)
            ; :OT: = omit ending character + text mode (no space after)
            hotstringOption := addSpace ? ":T:" : ":OT:"
            
            count := 0
            this.db.Exec("BEGIN TRANSACTION")
            
            for _, kba in rows {
                id := kba.Has("id") ? kba["id"] : ""
                trigger := kba.Has("trigger") ? kba["trigger"] : ""
                replacement := kba.Has("replacement") ? kba["replacement"] : ""
                enabled := kba.Has("enabled") ? kba["enabled"] : 1
                tags := kba.Has("tags") ? kba["tags"] : ""
                
                if (id = "" || trigger = "") {
                    continue
                }
                
                ; Clean up replacement text (remove trailing whitespace)
                standardized := RTrim(replacement, " `t`r`n")
                
                ; Build the action_data with the chosen hotstring option
                actionData := this._BuildMultilineHotstring(trigger, standardized, hotstringOption)
                
                ; Update the KBA in database
                sql := Format(
                    "UPDATE kbas SET replacement = {1}, action_data = {2}, updated_at = CURRENT_TIMESTAMP WHERE id = {3}",
                    this._Q(standardized), this._Q(actionData), this._Q(id)
                )
                this.db.Exec(sql)
                count++
            }
            
            this.db.Exec("COMMIT")
            
            ; Reload hotstrings from database
            this.RegisterInputsFromDB()
            
            ; Emit event to refresh UI
            RpcDispatcher._Emit("kbas.changed", Map())
            
            this.Log("Standardized " count " KBAs with option " hotstringOption)
            return this._OkObj(Map("count", count, "message", "KBAs standardized successfully"))
            
        } catch as e {
            try this.db.Exec("ROLLBACK")
            this.Log("StandardizeKBAs error: " e.Message)
            return this._ErrObj("E_STANDARDIZE", e.Message)
        }
    }

    GetRunningApplications() {
        try {
            apps := []
            
            ; Get all applications from shell:AppsFolder
            objShell := ComObject("Shell.Application")
            objFolder := objShell.Namespace("shell:AppsFolder")
            
            if (!objFolder) {
                this.Log("GetRunningApplications: Failed to access shell:AppsFolder")
                return this._OkObj([])
            }
            
            ; Iterate through all items in AppsFolder
            items := objFolder.Items()
            loop items.Count {
                try {
                    item := items.Item(A_Index - 1)
                    name := item.Name
                    path := item.Path
                    
                    ; Skip if no name
                    if (!name || name = "")
                        continue
                    
                    ; Try to extract exe name from path or use name
                    exe := ""
                    if (path && InStr(path, ".exe")) {
                        ; Extract exe filename from path
                        SplitPath(path, &exeName)
                        exe := exeName
                    } else {
                        ; Use the app name as fallback
                        exe := name
                    }
                    
                    apps.Push(Map(
                        "name", name,
                        "exe", exe,
                        "path", path
                    ))
                } catch {
                    continue
                }
            }
            
            ; Sort alphabetically by name
            if (apps.Length > 1) {
                Loop apps.Length - 1 {
                    outerIndex := A_Index
                    Loop apps.Length - outerIndex {
                        innerIndex := A_Index
                        if (StrCompare(apps[innerIndex]["name"], apps[innerIndex + 1]["name"]) > 0) {
                            temp := apps[innerIndex]
                            apps[innerIndex] := apps[innerIndex + 1]
                            apps[innerIndex + 1] := temp
                        }
                    }
                }
            }
            
            this.Log("GetRunningApplications: Found " apps.Length " applications from shell:AppsFolder")
            return this._OkObj(apps)
        } catch as e {
            this.Log("GetRunningApplications error: " e.Message)
            return this._ErrObj("E_APPS", e.Message)
        }
    }

    FindDuplicateKBAs() {
        try {
            if (!this.db) {
                return this._ErrObj("E_DB", "Database not available")
            }
            
            ; Get all KBAs (including disabled ones)
            rows := this._Select(
                "SELECT id, trigger, replacement, tags FROM kbas ORDER BY trigger",
                ["id", "trigger", "replacement", "tags"]
            )
            
            if (!IsObject(rows) || rows.Length = 0) {
                return this._OkObj(Map("duplicates", []))
            }
            
            ; Find duplicates by grouping by trigger
            duplicates := []
            triggerMap := Map()
            
            for _, kba in rows {
                trigger := kba.Has("trigger") ? kba["trigger"] : ""
                if (trigger = "") {
                    continue
                }
                
                ; Store KBAs grouped by trigger
                if (!triggerMap.Has(trigger)) {
                    triggerMap[trigger] := []
                }
                triggerMap[trigger].Push(kba)
            }
            
            ; Find triggers with multiple KBAs
            for trigger, kbaList in triggerMap {
                if (kbaList.Length > 1) {
                    ; For each pair of duplicates, create a duplicate entry
                    ; We'll just take the first two for now (user can run again if more exist)
                    kba1 := kbaList[1]
                    kba2 := kbaList[2]
                    
                    duplicates.Push(Map(
                        "trigger", trigger,
                        "kba1", Map(
                            "id", kba1.Has("id") ? kba1["id"] : "",
                            "trigger", kba1.Has("trigger") ? kba1["trigger"] : "",
                            "replacement", kba1.Has("replacement") ? kba1["replacement"] : "",
                            "tags", kba1.Has("tags") ? kba1["tags"] : ""
                        ),
                        "kba2", Map(
                            "id", kba2.Has("id") ? kba2["id"] : "",
                            "trigger", kba2.Has("trigger") ? kba2["trigger"] : "",
                            "replacement", kba2.Has("replacement") ? kba2["replacement"] : "",
                            "tags", kba2.Has("tags") ? kba2["tags"] : ""
                        )
                    ))
                }
            }
            
            this.Log("Found " duplicates.Length " duplicate trigger(s)")
            return this._OkObj(Map("duplicates", duplicates))
            
        } catch as e {
            this.Log("FindDuplicateKBAs error: " e.Message)
            return this._ErrObj("E_FIND_DUPLICATES", e.Message)
        }
    }

    ; Settings management
    LoadSettings() {
        ; Return default settings
        defaults := Map(
            "enablePALSearchShortcut", true,
            "enablePenPalShortcut", true,
            "enableQuickAddKba", true,
            "enableQuickAddRemap", true,
            "enableQuickThemeSwitch", true,
            "openAtLaunch", false,
            "runAtStartup", false,
            "sharedFolderPath", "",
            "theme", "schwab-pro"
        )

        if (!this.db) {
            return defaults
        }

        try {
            ; Load all settings from database
            rows := this._Select("SELECT key, value FROM settings", ["key", "value"])
            
            ; Start with defaults, then override with database values
            settings := defaults.Clone()
            
            for _, row in rows {
                key := row.Has("key") ? row["key"] : ""
                value := row.Has("value") ? row["value"] : ""
                
                if (key != "") {
                    ; Parse boolean values
                    if (value = "true" || value = "1")
                        settings[key] := true
                    else if (value = "false" || value = "0")
                        settings[key] := false
                    else
                        settings[key] := value
                }
            }
            
            return settings
        } catch as e {
            this.Log("Failed to load settings: " e.Message)
            return defaults
        }
    }

    GetSetting(key) {
        try {
            settings := this.LoadSettings()
            if (key = "") {
                return this._OkObj(settings)
            }
            value := settings.Has(key) ? settings[key] : ""
            return this._OkObj(value)
        } catch as e {
            this.Log("GetSetting error: " e.Message)
            return this._ErrObj("E_SETTINGS", e.Message)
        }
    }

    SetSetting(key, value) {
        try {
            if (key = "") {
                return this._ErrObj("E_ARGS", "Setting key is required")
            }

            if (!this.db) {
                return this._ErrObj("E_DB", "Database not available")
            }

            ; Convert boolean to string for storage
            valueStr := String(value)
            if (value = true)
                valueStr := "true"
            else if (value = false)
                valueStr := "false"

            ; Use INSERT OR REPLACE to update or create the setting
            sql := Format(
                "INSERT OR REPLACE INTO settings (key, value, updated_at) VALUES ({1}, {2}, CURRENT_TIMESTAMP)",
                this._Q(key),
                this._Q(valueStr)
            )
            this.db.Exec(sql)

            ; Apply live effects for certain settings
            this._ApplySettingEffect(key, value)

            this.Log("Setting saved: " key " = " valueStr)
            return this._OkObj()
        } catch as e {
            this.Log("SetSetting error: " e.Message)
            return this._ErrObj("E_SETTINGS", e.Message)
        }
    }

    ListSettings() {
        try {
            settings := this.LoadSettings()
            return this._OkObj(settings)
        } catch as e {
            this.Log("ListSettings error: " e.Message)
            return this._ErrObj("E_SETTINGS", e.Message)
        }
    }

    TestSharing(path) {
        try {
            if (path = "") {
                return this._ErrObj("E_ARGS", "Path is required")
            }

            if (!DirExist(path)) {
                return this._ErrObj("E_PATH", "Folder does not exist or is not accessible")
            }

            ; Try to create a test file
            testFile := path . "\penpal_test.tmp"
            try {
                FileAppend("test", testFile)
                FileDelete(testFile)
                return this._OkObj(Map("accessible", true))
            } catch {
                return this._ErrObj("E_ACCESS", "Folder exists but is not writable")
            }
        } catch as e {
            this.Log("TestSharing error: " e.Message)
            return this._ErrObj("E_SHARING", e.Message)
        }
    }

    ; === PAL RPC Handlers ===
    RPC_SavePAL(args) {
        try {
            result := this.DB_SavePALItem(
                args.Has("id") ? args["id"] : "",
                args.Has("type") ? args["type"] : "",
                args.Has("name") ? args["name"] : "",
                args.Has("primary_value") ? args["primary_value"] : "",
                args.Has("metadata") ? args["metadata"] : ""
            )
            if (result.Has("ok") && result["ok"]) {
                this.RegisterInputsFromDB()
                ; Invalidate PALSearch cache so it shows new items immediately
                if (this.palDataProvider) {
                    this.palDataProvider.InvalidateCache()
                }
                RpcDispatcher._Emit("pal.changed", Map())
            }
            return result
        } catch as e {
            this.Log("RPC_SavePAL error: " e.Message)
            return this._ErrObj("E_PAL", e.Message)
        }
    }

    RPC_TogglePAL(args) {
        try {
            result := this.DB_TogglePALItem(args.Has("id") ? args["id"] : "")
            if (result.Has("ok") && result["ok"]) {
                ; Invalidate PALSearch cache so toggle reflects immediately
                if (this.palDataProvider) {
                    this.palDataProvider.InvalidateCache()
                }
                RpcDispatcher._Emit("pal.changed", Map())
            }
            return result
        } catch as e {
            this.Log("RPC_TogglePAL error: " e.Message)
            return this._ErrObj("E_PAL", e.Message)
        }
    }

    RPC_DeletePAL(args) {
        try {
            result := this.DB_DeletePALItem(args.Has("id") ? args["id"] : "")
            if (result.Has("ok") && result["ok"]) {
                ; Invalidate PALSearch cache so deleted item disappears immediately
                if (this.palDataProvider) {
                    this.palDataProvider.InvalidateCache()
                }
                RpcDispatcher._Emit("pal.changed", Map())
            }
            return result
        } catch as e {
            this.Log("RPC_DeletePAL error: " e.Message)
            return this._ErrObj("E_PAL", e.Message)
        }
    }

    _ApplySettingEffect(key, value) {
        ; Apply live effects when settings change
        switch key {
            case "enablePALSearchShortcut":
                try {
                    if (value) {
                        Hotkey("CapsLock & Space", "On")
                    } else {
                        Hotkey("CapsLock & Space", "Off")
                    }
                }
            case "enablePenPalShortcut":
                try {
                    if (value) {
                        Hotkey("CapsLock & p", (*) => this.Toggle(), "On")
                    } else {
                        Hotkey("CapsLock & p", "Off")
                    }
                }
            case "enableQuickAddKba":
                try {
                    if (value) {
                        Hotkey("CapsLock & a", (*) => this.ShowAddKBAModal(), "On")
                    } else {
                        Hotkey("CapsLock & a", "Off")
                        ; Close modal if it's open
                        if (this.addKBAModalOpen) {
                            RpcDispatcher._Emit("ui.closeAddKBA", Map())
                            this.addKBAModalOpen := false
                        }
                    }
                }
            case "enableQuickAddRemap":
                try {
                    if (value) {
                        Hotkey("CapsLock & r", (*) => this.ShowAddRemapModal(), "On")
                    } else {
                        Hotkey("CapsLock & r", "Off")
                        ; Close modal if it's open
                        if (this.addRemapModalOpen) {
                            RpcDispatcher._Emit("ui.closeAddRemap", Map())
                            this.addRemapModalOpen := false
                        }
                    }
                }
            case "enableQuickThemeSwitch":
                try {
                    if (value) {
                        Hotkey("CapsLock & t", (*) => this.CycleTheme(), "On")
                    } else {
                        Hotkey("CapsLock & t", "Off")
                    }
                }
            case "openAtLaunch":
                this._SetStartupShortcut(value)
        }
    }

    InitializeFeatureHotkeys() {
        ; Set up feature hotkeys based on settings
        settings := this.LoadSettings()
        
        if (settings.Has("enablePALSearchShortcut") && settings["enablePALSearchShortcut"]) {
            try Hotkey("CapsLock & Space", "On")
        }
        
        if (settings.Has("enablePenPalShortcut") && settings["enablePenPalShortcut"]) {
            try Hotkey("CapsLock & p", (*) => this.Toggle(), "On")
        }
        
        if (settings.Has("enableQuickAddKba") && settings["enableQuickAddKba"]) {
            try Hotkey("CapsLock & a", (*) => this.ShowAddKBAModal(), "On")
        }
        
        if (settings.Has("enableQuickAddRemap") && settings["enableQuickAddRemap"]) {
            try Hotkey("CapsLock & r", (*) => this.ShowAddRemapModal(), "On")
        }
        
        if (settings.Has("enableQuickThemeSwitch") && settings["enableQuickThemeSwitch"]) {
            try Hotkey("CapsLock & t", (*) => this.CycleTheme(), "On")
        }

        this.Log("Feature hotkeys initialized")
    }

    ShowAddKBAModal() {
        ; Check if feature is enabled in settings
        settings := this.LoadSettings()
        if (!settings.Has("enableQuickAddKba") || !settings["enableQuickAddKba"]) {
            ; Feature is disabled, do nothing
            return
        }
        
        ; Toggle behavior: if modal is already open, close it
        if (this.addKBAModalOpen) {
            RpcDispatcher._Emit("ui.closeAddKBA", Map())
            this.addKBAModalOpen := false
            ; Restore previous window state
            if (this.windowStateBeforeModal = -1) {
                WinMinimize(this.hwnd)
            }
            return
        }
        
        ; Store current window state before showing modal
        this.windowStateBeforeModal := WinGetMinMax(this.hwnd)
        
        ; Always bring window to front and activate it
        if (!DllCall("IsWindowVisible", "ptr", this.hwnd)) {
            this.gui.Show()
        }
        ; Restore if minimized
        if (this.windowStateBeforeModal = -1) {
            WinRestore(this.hwnd)
        }
        ; Always activate/bring to front
        WinActivate(this.hwnd)
        
        ; Mark modal as open
        this.addKBAModalOpen := true
        
        ; Emit event to UI to show add KBA modal
        RpcDispatcher._Emit("ui.showAddKBA", Map())
    }

    ShowAddRemapModal() {
        ; Check if feature is enabled in settings
        settings := this.LoadSettings()
        if (!settings.Has("enableQuickAddRemap") || !settings["enableQuickAddRemap"]) {
            ; Feature is disabled, do nothing
            return
        }
        
        ; Toggle behavior: if modal is already open, close it
        if (this.addRemapModalOpen) {
            RpcDispatcher._Emit("ui.closeAddRemap", Map())
            this.addRemapModalOpen := false
            ; Restore previous window state
            if (this.windowStateBeforeModal = -1) {
                WinMinimize(this.hwnd)
            }
            return
        }
        
        ; Store current window state before showing modal
        this.windowStateBeforeModal := WinGetMinMax(this.hwnd)
        
        ; Always bring window to front and activate it
        if (!DllCall("IsWindowVisible", "ptr", this.hwnd)) {
            this.gui.Show()
        }
        ; Restore if minimized
        if (this.windowStateBeforeModal = -1) {
            WinRestore(this.hwnd)
        }
        ; Always activate/bring to front
        WinActivate(this.hwnd)
        
        ; Mark modal as open
        this.addRemapModalOpen := true
        
        ; Emit event to UI to show add remap modal
        RpcDispatcher._Emit("ui.showAddRemap", Map())
    }

    HandleModalClosed(args) {
        ; Called when UI notifies that a modal was closed
        modalType := args.Has("modalType") ? args["modalType"] : ""
        
        if (modalType = "kba") {
            this.addKBAModalOpen := false
        } else if (modalType = "remap") {
            this.addRemapModalOpen := false
        }
        
        return this._OkObj()
    }

    _SetStartupShortcut(enable) {
        ; Add/remove Windows startup shortcut
        startupPath := A_Startup . "\PENPal.lnk"
        
        if (enable) {
            try {
                FileCreateShortcut(A_ScriptFullPath, startupPath, A_ScriptDir)
                this.Log("Startup shortcut created")
            } catch as e {
                this.Log("Failed to create startup shortcut: " e.Message)
            }
        } else {
            try {
                if (FileExist(startupPath)) {
                    FileDelete(startupPath)
                    this.Log("Startup shortcut removed")
                }
            } catch as e {
                this.Log("Failed to remove startup shortcut: " e.Message)
            }
        }
    }

    Close() {
        ; Log application close with clear separator
        try {
            this.Log("=" . StrReplace(Format("{:80s}", ""), " ", "="))
            this.Log("APPLICATION CLOSING - " . FormatTime(A_Now, "yyyy-MM-dd hh:mm:ss tt"))
            this.Log("=" . StrReplace(Format("{:80s}", ""), " ", "="))
        }
        
        ; Create backup of database before closing
        try {
            if (this.db) {
                t := A_TickCount
                backupSuccess := this._CreateDatabaseBackup()
                this.Log("SHUTDOWN: Database backup " . (backupSuccess ? "completed" : "failed") . " in " . (A_TickCount - t) . "ms")
            }
        } catch as e {
            this.Log("SHUTDOWN: Database backup error - " . e.Message)
        }
        
        ExitApp()
    }
    
    OpenDevTools() {
        if (this.wv) {
            this.wv.OpenDevToolsWindow()
        }
    }

    Show() {
        this.gui.Show()
    }

    Toggle() {
        ; Check if window is minimized or hidden
        try {
            minMaxState := WinGetMinMax(this.hwnd)
            isVisible := DllCall("IsWindowVisible", "ptr", this.hwnd)
            
            if (isVisible && minMaxState != -1) {
                ; Window is visible and not minimized - minimize it to taskbar
                WinMinimize(this.hwnd)
            } else {
                ; Window is hidden or minimized - restore and activate it
                if (!isVisible) {
                    this.gui.Show()
                }
                if (minMaxState = -1) {
                    WinRestore(this.hwnd)
                }
                WinActivate(this.hwnd)
            }
        } catch as e {
            ; Fallback: if any error, just try to show and activate
            this.gui.Show()
            WinActivate(this.hwnd)
        }
    }

    GetLogContent() {
        ; Return the log file path for the user to attach to bug reports
        try {
            if (!FileExist(this.logPath)) {
                return this._ErrObj("E_FILE", "Log file not found")
            }
            
            this.Log("Log file path retrieved for bug report")
            
            return Map("ok", true, "data", Map("path", this.logPath))
        } catch as e {
            this.Log("Failed to get log file path: " . e.Message)
            return this._ErrObj("E_FILE", "Failed to get log file path: " . e.Message)
        }
    }

    ShowLogInExplorer() {
        ; Open Windows Explorer with the log file selected
        try {
            if (!FileExist(this.logPath)) {
                return this._ErrObj("E_FILE", "Log file not found")
            }

            ; Use /select parameter to open Explorer with the file highlighted
            Run('explorer.exe /select,"' . this.logPath . '"')
            
            this.Log("Log file shown in Explorer")
            
            return Map("ok", true, "data", Map("path", this.logPath))
        } catch as e {
            this.Log("Failed to show log in Explorer: " . e.Message)
            return this._ErrObj("E_FILE", "Failed to open Explorer: " . e.Message)
        }
    }

    CopyLogToDesktop() {
        ; Copy the log file to the user's Desktop with a timestamp
        try {
            if (!FileExist(this.logPath)) {
                return this._ErrObj("E_FILE", "Log file not found")
            }

            ; Get Desktop path
            desktopPath := A_Desktop
            
            ; Create filename with timestamp
            timestamp := FormatTime(, "yyyyMMdd_HHmmss")
            filename := "PENPal-Bug-Report-" . timestamp . ".log"
            destPath := desktopPath . "\" . filename
            
            ; Copy the file
            FileCopy(this.logPath, destPath, 1)  ; 1 = overwrite if exists
            
            this.Log("Log file copied to Desktop: " . filename)
            
            return Map("ok", true, "data", Map("path", destPath, "filename", filename))
        } catch as e {
            this.Log("Failed to copy log to Desktop: " . e.Message)
            return this._ErrObj("E_FILE", "Failed to copy to Desktop: " . e.Message)
        }
    }

    SendEmailViaOutlook(args) {
        ; Open Outlook with pre-filled email using mailto protocol
        try {
            if (!args.Has("to") || !args.Has("subject") || !args.Has("body")) {
                return this._ErrObj("E_ARGS", "Missing required email parameters")
            }

            emailTo := args["to"]
            emailSubject := args["subject"]
            emailBody := args["body"]

            ; Build mailto URL - properly encode the parameters
            ; Note: We need to replace newlines with %0D%0A for email body
            emailBody := StrReplace(emailBody, "`n", "%0D%0A")
            emailBody := StrReplace(emailBody, "`r", "")
            
            ; Build the mailto URL
            mailtoUrl := "mailto:" . emailTo . "?subject=" . this._UrlEncode(emailSubject) . "&body=" . emailBody

            ; Launch Outlook with the mailto URL
            ; Using ComObject to ensure Outlook opens
            try {
                Run(mailtoUrl)
                this.Log("Opened Outlook with mailto: " . emailSubject)
            } catch {
                ; Fallback: Try to open Outlook directly and create a new message
                Run("outlook.exe")
                Sleep(1000)
                Run(mailtoUrl)
                this.Log("Opened Outlook via fallback method")
            }

            return this._OkObj()
        } catch as e {
            this.Log("Failed to send email via Outlook: " . e.Message)
            return this._ErrObj("E_EMAIL", "Failed to open Outlook: " . e.Message)
        }
    }

    _UrlEncode(str) {
        ; Simple URL encoding for subject line
        str := StrReplace(str, " ", "%20")
        str := StrReplace(str, "!", "%21")
        str := StrReplace(str, "#", "%23")
        str := StrReplace(str, "$", "%24")
        str := StrReplace(str, "&", "%26")
        str := StrReplace(str, "'", "%27")
        str := StrReplace(str, "(", "%28")
        str := StrReplace(str, ")", "%29")
        str := StrReplace(str, "*", "%2A")
        str := StrReplace(str, "+", "%2B")
        str := StrReplace(str, ",", "%2C")
        str := StrReplace(str, "/", "%2F")
        str := StrReplace(str, ":", "%3A")
        str := StrReplace(str, ";", "%3B")
        str := StrReplace(str, "=", "%3D")
        str := StrReplace(str, "?", "%3F")
        str := StrReplace(str, "@", "%40")
        str := StrReplace(str, "[", "%5B")
        str := StrReplace(str, "]", "%5D")
        return str
    }


}






























