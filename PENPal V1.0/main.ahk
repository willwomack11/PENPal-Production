; main.ahk - PENPal WebViewToo Entry Point
#Requires AutoHotkey v2.0
#SingleInstance Off
; ============================================================================
; SINGLE INSTANCE MANAGEMENT (must be before any other code)
; ============================================================================
; We manage single-instance ourselves instead of using #SingleInstance Force

global existingInstance := 0

; Try to find existing PENPal instance
DetectHiddenWindows(true)
SetTitleMatchMode(2)

; Use multiple methods to detect existing instance
if (WinExist("PENPal Native ahk_class AutoHotkeyGUI")) {
    existingInstance := WinExist("PENPal Native ahk_class AutoHotkeyGUI")
} else if (WinExist("PENPal Native ahk_exe AutoHotkey64.exe")) {
    existingInstance := WinExist("PENPal Native ahk_exe AutoHotkey64.exe")
}

; Handle existing instance
if (existingInstance) {
    ; Another PENPal is already running
    MsgBox("PENPal is already running.`n`nOnly one instance can run at a time.", "PENPal", "Icon!")
    WinActivate("ahk_id " . existingInstance)
    ExitApp()  ; Exit this instance
}

; No existing instance - continue with launch
#SingleInstance Off  ; Disable built-in checking since we manage instances manually

; Log startup for debugging
try {
    FileAppend(Format("{}\t{}\tPENPal starting\n", A_Now, A_TickCount), A_ScriptDir . "\data\penpal.log", "UTF-8")
}

; Core libraries
#Include libs\ComVar.ahk
#Include libs\Promise.ahk  
#Include libs\WebView2.ahk
#Include libs\WebViewToo.ahk
#Include libs\SQLite.ahk
#Include libs\JSON.ahk
#Include libs\GuiEnhancerKit.ahk
#Include libs - my tools\RadialMenu.ahk
#Include libs - my tools\ClipboardGuards.ahk
#Include libs - my tools\KBAManager.ahk
#Include libs - my tools\GDIMonitor.ahk

; PENPal modules
#Include ui.ahk
#Include ui_pal_data.ahk
#Include ui_pal_chrome.ahk
#Include ui_pal_app.ahk
#Include ui_pal.ahk
#Include libs - my tools\QuickShare.ahk
#Include updates\UpdateManager.ahk

class PENPal {
    ui := ""
    palDataProvider := ""
    palChromeHelper := ""
    palAppHelper := ""
    palSearchWindow := ""
    radialMenu := ""
    kbaManager := ""
    radialClickStartX := 0
    radialClickStartY := 0
    startTime := 0
    updateManager := ""  ; UpdateManager instance
    updateInfo := Map()  ; Update information from check
    
    /**
     * Destructor - cleanup GDI resources
     * Ensures RadialMenu and other GDI objects are properly destroyed
     */
    __Delete() {
        try {
            this._Log("PENPal.__Delete() - cleaning up resources")
            
            ; Check GDI handle usage before cleanup
            gdiStats := GDIMonitor.Check()
            this._Log("GDI handles at shutdown: " . gdiStats["current"] . " (peak: " . gdiStats["peak"] . ", delta: " . gdiStats["delta"] . ")")
            
            ; RadialMenu has its own __Delete that handles GDI+ cleanup
            ; Just ensure reference is cleared
            if (this.radialMenu) {
                this.radialMenu := ""
                this._Log("RadialMenu reference cleared")
            }
            
            ; KBAManager cleanup
            if (this.kbaManager) {
                this.kbaManager := ""
                this._Log("KBAManager reference cleared")
            }
            
            ; Final GDI check
            Sleep(100)  ; Give time for destructors to run
            gdiStats := GDIMonitor.Check()
            this._Log("GDI handles after cleanup: " . gdiStats["current"] . " (delta from start: " . gdiStats["delta"] . ")")
            
        } catch as e {
            OutputDebug("ERROR in PENPal.__Delete: " . e.Message)
        }
    }
    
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
        
        ; Initialize KBA Manager
        t := A_TickCount
        this.kbaManager := KBAManager(ObjBindMethod(this, "_Log"))
        ; this.kbaManager.debugMode := true  ; Enable for troubleshooting only
        this._Log("STARTUP: KBAManager created in " (A_TickCount - t) "ms")
        
        ; Pass reference to UIHost
        this.ui.kbaManager := this.kbaManager
        
        ; Check for updates (non-blocking)
        t := A_TickCount
        try {
            configPath := A_ScriptDir . "\config.ini"
            sharedFolderPath := IniRead(configPath, "Updates", "SharedFolderPath", "PENPal_Shared")
            checkOnStartup := IniRead(configPath, "Updates", "CheckOnStartup", "true")
            
            if (checkOnStartup = "true") {
                this.updateManager := UpdateManager(sharedFolderPath)
                
                ; Verify last update succeeded (if any)
                updateSuccess := this.updateManager.VerifyLastUpdate()
                if (!updateSuccess) {
                    this._Log("STARTUP: Previous update may have failed")
                }
                
                ; Check for new updates
                this.updateInfo := this.updateManager.CheckForUpdates()
                
                if (this.updateInfo.Has("available") && this.updateInfo["available"]) {
                    this._Log("STARTUP: Update available - v" . this.updateInfo["version"])
                } else {
                    this._Log("STARTUP: No updates available")
                }
                
                ; Pass update info to UIHost
                this.ui.updateInfo := this.updateInfo
            } else {
                this._Log("STARTUP: Update check disabled")
            }
        } catch as e {
            this._Log("STARTUP: Update check error - " . e.Message)
        }
        this._Log("STARTUP: Update check completed in " (A_TickCount - t) "ms")
        
        ; Initialize Radial Clipboard BEFORE showing UI
        ; This ensures radialMenu exists when InitializeFeatureHotkeys runs
        t := A_TickCount
        this.InitializeRadialClipboard()
        this._Log("STARTUP: RadialClipboard initialized in " (A_TickCount - t) "ms")
        
        ; Initialize QuickShare (after RadialMenu)
        t := A_TickCount
        QuickShare.Initialize(this.ui, this.radialMenu, this.ui)
        QuickShare.Enable()
        this._Log("STARTUP: QuickShare clipboard monitoring enabled in " (A_TickCount - t) "ms")

        ; Show the main window BEFORE initializing PALSearch
        ; This prevents GuiEnhancerKit's OnMessage handlers from interfering with WebViewSizer
        t := A_TickCount
        this.ui.Show()
        this._Log("STARTUP: Main window shown in " (A_TickCount - t) "ms")

        ; Initialize PALSearch components after main window is shown
        t := A_TickCount
        this.InitializePALSearch()
        this._Log("STARTUP: PALSearch initialized in " (A_TickCount - t) "ms")
        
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
    
    InitializeRadialClipboard() {
        this._Log("STARTUP: InitializeRadialClipboard() started")
        OutputDebug("PENPal: Initializing Radial Clipboard...")
        
        try {
            ; Create radial menu (now includes clipboard management via WinClip)
            t := A_TickCount
            this.radialMenu := RadialMenu(210, ObjBindMethod(this, "_Log"))  ; 40% larger (was 150)
            ; Store reference in UIHost so settings can access it
            this.ui.radialMenu := this.radialMenu
            
            ; Set initial theme to match UI
            this.radialMenu.SetTheme(this.ui.currentTheme)
            this._Log("STARTUP: RadialMenu theme set to " . this.ui.currentTheme)
            
            ; NOTE: RadialMenu starts DISABLED by default
            ; It will be enabled by InitializeFeatureHotkeys() based on radialMenuEnabled setting
            
            this._Log("STARTUP: RadialMenu created in " (A_TickCount - t) "ms")
            OutputDebug("PENPal: RadialMenu created (disabled by default, awaiting settings)")
            
            ; Initialize ClipboardGuards with RadialMenu reference
            t := A_TickCount
            ClipboardGuards.Initialize(this.radialMenu, ObjBindMethod(this, "_Log"))
            ; ClipboardGuards.debugMode := true  ; Enable for troubleshooting only
            this._Log("STARTUP: ClipboardGuards initialized in " (A_TickCount - t) "ms")
            
            ; Initialize GDI Monitor to track handle leaks
            GDIMonitor.Initialize(ObjBindMethod(this, "_Log"))
            
            ; Setup activation hotkeys
            this._SetupRadialClipboardHotkeys()
            
        } catch as e {
            this._Log("STARTUP: RadialClipboard initialization ERROR - " . e.Message)
            OutputDebug("PENPal: RadialClipboard initialization error - " . e.Message)
            MsgBox("Warning: Radial Clipboard failed to initialize: " . e.Message . "`n`nThe main app will continue without this feature.", "PENPal Warning", 48)
        }
    }
    
    _SetupRadialClipboardHotkeys() {
        ; Register hotkeys in OFF state - they'll be enabled by InitializeFeatureHotkeys based on settings
        ; Right-click down - start tracking
        Hotkey("~RButton", ObjBindMethod(this, "_OnRadialRButtonDown"), "Off")
        
        ; Right-click up - handle selection  
        Hotkey("~RButton Up", ObjBindMethod(this, "_OnRadialRButtonUp"), "Off")
        
        ; Left-click - also handle selection (paste on left-click too)
        Hotkey("~LButton", ObjBindMethod(this, "_OnRadialLButtonClick"), "Off")
        
        ; Keyboard activation - CapsLock+C
        Hotkey("CapsLock & c", ObjBindMethod(this, "_OnRadialKeyboardActivate"), "Off")
        
        this._Log("Radial clipboard hotkeys configured (disabled, awaiting settings)")
    }
    
    _OnRadialRButtonDown(*) {
        if (this.radialMenu.isVisible)
            return
        
        ; Ensure we're using screen coordinates (not relative to window)
        CoordMode("Mouse", "Screen")
        
        ; Get mouse position (AHK 2.0 compatible)
        MouseGetPos(&x, &y)
        this.radialClickStartX := x
        this.radialClickStartY := y
        
        ; Timer to check if still held after 100ms
        SetTimer(ObjBindMethod(this, "_CheckRadialHold"), -200)
    }
    
    _CheckRadialHold() {
        if (GetKeyState("RButton", "P") && !this.radialMenu.isVisible) {
            ; Still held - show menu (items generated internally now)
            this.radialMenu.Show(this.radialClickStartX, this.radialClickStartY, "right_click")
        }
    }
    
    _OnRadialRButtonUp(*) {
        if (!this.radialMenu.isVisible)
            return
        
        this._HandleRadialMenuSelection("right-click")
    }
    
    _OnRadialLButtonClick(*) {
        if (!this.radialMenu.isVisible)
            return
        
        this._HandleRadialMenuSelection("left-click")
    }
    
    _HandleRadialMenuSelection(clickType) {
        ; Ensure we're using screen coordinates
        CoordMode("Mouse", "Screen")
        
        ; Get current mouse position
        MouseGetPos(&releaseX, &releaseY)
        
        ; Calculate relative position to GUI
        size := (this.radialMenu.radius * 2) + 50
        guiX := this.radialMenu.activationX - (size // 2)
        guiY := this.radialMenu.activationY - (size // 2)
        relX := releaseX - guiX
        relY := releaseY - guiY
        
        ; Get hovered slot
        hoveredSlot := this.radialMenu._GetHoveredSlot(relX, relY)
        
        ; Hide menu first
        this.radialMenu.Hide()
        
        ; Execute paste if valid slot (paste is now internal to RadialMenu)
        if (hoveredSlot > 0 && hoveredSlot <= 8) {
            this.radialMenu.PasteSlot(hoveredSlot)
            this._Log("Selected slot " . hoveredSlot . " via " . clickType)
        } else {
            this._Log("Selection canceled (dead zone or outside)")
        }
    }
    
    _OnRadialKeyboardActivate(*) {
        ; Toggle behavior - close if already open
        if (this.radialMenu.isVisible) {
            this.radialMenu.Hide()
            this._Log("Radial menu toggled off via CapsLock+C")
            return
        }
        
        ; Ensure we're using screen coordinates
        CoordMode("Mouse", "Screen")
        
        ; Get current mouse position
        MouseGetPos(&x, &y)
        
        ; Show menu (items generated internally now)
        this.radialMenu.Show(x, y, "keyboard")
        
        ; NOTE: Number key selection removed to prevent interfering with normal typing
        ; Use CapsLock+1 through CapsLock+8 for direct slot paste instead
        ; Or use mouse to click slots when menu is visible
        
        this._Log("Radial menu shown via CapsLock+C (use mouse or CapsLock+Number to select)")
    }
    
    ; NOTE: _OnRadialNumberKey and _OnRadialEscape removed
    ; These were causing number keys to stop working during normal typing
    ; Use CapsLock+1 through CapsLock+8 instead (always available, doesn't interfere)
    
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
        
        ; CapsLock+1 through CapsLock+8 for direct radial menu slot paste
        Loop 8 {
            slotNum := A_Index
            try {
                Hotkey("CapsLock & " . slotNum, (*) => this.PasteRadialSlot(slotNum))
                OutputDebug("PENPal: Registered CapsLock+" . slotNum . " hotkey for radial menu slot " . slotNum)
            } catch as e {
                OutputDebug("PENPal: Failed to register CapsLock+" . slotNum . " hotkey - " . e.Message)
            }
        }
        
        ; Preserve normal CapsLock functionality
        Hotkey("CapsLock", (*) => SetCapsLockState(!GetKeyState("CapsLock", "T")))
    }
    
    PasteRadialSlot(slotNum) {
        try {
            if (this.radialMenu) {
                this.radialMenu.PasteSlot(slotNum)
                this._Log("Pasted from radial menu slot " . slotNum . " via CapsLock+" . slotNum)
            } else {
                OutputDebug("PENPal: Radial menu not initialized")
            }
        } catch as e {
            OutputDebug("PENPal: Error pasting from radial slot " . slotNum . " - " . e.Message)
        }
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