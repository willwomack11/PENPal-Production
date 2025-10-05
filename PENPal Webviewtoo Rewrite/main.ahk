; main.ahk - PENPal WebViewToo Entry Point
#Requires AutoHotkey v2.0
#SingleInstance Force

; Core libraries
#Include libs\ComVar.ahk
#Include libs\Promise.ahk  
#Include libs\WebView2.ahk
#Include libs\WebViewToo.ahk
#Include libs\SQLite.ahk
#Include libs\JSON.ahk
#Include libs\GuiEnhancerKit.ahk

; PENPal modules
#Include ui.ahk
#Include ui_pal_data.ahk
#Include ui_pal_chrome.ahk
#Include ui_pal_app.ahk
#Include ui_pal.ahk

class PENPal {
    ui := ""
    palDataProvider := ""
    palChromeHelper := ""
    palAppHelper := ""
    palSearchWindow := ""
    startTime := 0
    
    __New() {
        ; Track startup time
        this.startTime := A_TickCount
        
        ; Log application start with clear separator
        this._Log("=" . StrReplace(Format("{:80s}", ""), " ", "="))
        this._Log("APPLICATION STARTED - " . FormatTime(A_Now, "yyyy-MM-dd hh:mm:ss tt"))
        this._Log("=" . StrReplace(Format("{:80s}", ""), " ", "="))
        this._Log("STARTUP: PENPal.__New() started")
        
        ; Initialize components
        t := A_TickCount
        this.ui := UIHost()
        this._Log("STARTUP: UIHost created in " (A_TickCount - t) "ms")

        ; Initialize PALSearch components after database is ready
        t := A_TickCount
        this.InitializePALSearch()
        this._Log("STARTUP: PALSearch initialized in " (A_TickCount - t) "ms")

        ; Show the main window
        t := A_TickCount
        this.ui.Show()
        this._Log("STARTUP: Main window shown in " (A_TickCount - t) "ms")
        
        ; Set up global hotkeys
        t := A_TickCount
        this.SetupGlobalHotkeys()
        this._Log("STARTUP: Global hotkeys set up in " (A_TickCount - t) "ms")
        
        this._Log("STARTUP: Total startup time: " (A_TickCount - this.startTime) "ms")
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
    
    InitializePALSearch() {
        this._Log("STARTUP: InitializePALSearch() started")
        OutputDebug("PENPal: Initializing PALSearch...")
        
        try {
            ; Create data provider with cached items
            t := A_TickCount
            this.palDataProvider := PALDataProvider(this.ui)
            ; Store reference in UIHost so RPC handlers can invalidate cache
            this.ui.palDataProvider := this.palDataProvider
            this._Log("STARTUP: PALDataProvider created in " (A_TickCount - t) "ms (" this.palDataProvider.cache.Length " items)")
            OutputDebug("PENPal: PALDataProvider created with " . this.palDataProvider.cache.Length . " items")
            
            ; Create execution helpers
            t := A_TickCount
            this.palChromeHelper := ChromeHelper()
            this._Log("STARTUP: ChromeHelper created in " (A_TickCount - t) "ms")
            
            t := A_TickCount
            this.palAppHelper := AppHelper()
            this._Log("STARTUP: AppHelper created in " (A_TickCount - t) "ms")
            OutputDebug("PENPal: Execution helpers created")
            
            ; Create PALSearch window with all dependencies
            t := A_TickCount
            this.palSearchWindow := PALSearchWindow(
                this.palDataProvider,
                this.palChromeHelper,
                this.palAppHelper
            )
            this._Log("STARTUP: PALSearchWindow created in " (A_TickCount - t) "ms")
            OutputDebug("PENPal: PALSearch window created")
            
            ; Pre-warm GUI (create window hidden for instant first show)
            ; This happens 2 seconds after startup to avoid slowing down launch
            SetTimer(() => this._PreWarmPALSearch(), -2000)
            
        } catch as e {
            this._Log("STARTUP: PALSearch initialization ERROR - " e.Message)
            OutputDebug("PENPal: PALSearch initialization error - " . e.Message)
            MsgBox("Warning: PALSearch failed to initialize: " . e.Message . "`n`nThe main app will continue without PALSearch.", "PENPal Warning", 48)
        }
    }
    
    _PreWarmPALSearch() {
        try {
            ; Show and immediately hide to force full initialization
            this.palSearchWindow.gui.Show("Hide")
            OutputDebug("PENPal: PALSearch pre-warmed and ready")
        } catch as e {
            OutputDebug("PENPal: PALSearch pre-warm error - " . e.Message)
        }
    }
    
    SetupGlobalHotkeys() {
        ; CapsLock+Space for PALSearch (always register, but will be controlled by settings)
        try {
            Hotkey("CapsLock & Space", (*) => this.TogglePALSearch())
            OutputDebug("PENPal: Registered CapsLock+Space hotkey for PALSearch")
            
            ; Check if it should be disabled initially
            settings := this.ui.LoadSettings()
            if (settings.Has("enablePALSearchShortcut") && !settings["enablePALSearchShortcut"]) {
                Hotkey("CapsLock & Space", "Off")
                OutputDebug("PENPal: PALSearch hotkey disabled by settings")
            }
        } catch as e {
            OutputDebug("PENPal: Failed to register PALSearch hotkey - " . e.Message)
        }
        
        ; Preserve normal CapsLock functionality
        Hotkey("CapsLock", (*) => SetCapsLockState(!GetKeyState("CapsLock", "T")))
    }
    
    TogglePALSearch() {
        try {
            if (this.palSearchWindow) {
                this.palSearchWindow.Toggle()
            } else {
                OutputDebug("PENPal: PALSearch not initialized")
            }
        } catch as e {
            OutputDebug("PENPal: Error toggling PALSearch - " . e.Message)
            MsgBox("Error showing PALSearch: " . e.Message, "PENPal Error", 16)
        }
    }

    EmitUIEvent(eventName) {
        ; Use RpcDispatcher to emit UI events from hotkeys
        this.ui.EmitUIEvent(eventName)
    }
}

; Basic error handler
OnError(ErrorHandler)

ErrorHandler(e, mode) {
    if (mode = "Return") {
        return
    }
    MsgBox("Application error: " . e.Message, "PENPal Error", "Icon!")
    return -1
}

; Start the application
global app := PENPal()