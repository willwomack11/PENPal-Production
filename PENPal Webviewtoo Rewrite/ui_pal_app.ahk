; ui_pal_app.ahk
; App Helper - Handles application launching and activation for PALSearch
; Activates running apps or launches them if not running

#Requires AutoHotkey v2.0

/**
 * AppHelper - Manages application launching and window activation
 * 
 * This class provides reliable app launching with defensive coding:
 * - Activates existing windows if app already running
 * - Launches app if not running
 * - Handles minimized windows (restores before activating)
 * - Special handling for Explorer and system apps
 * - Timeout protection to prevent hanging
 */
class AppHelper {
    
    maxActivateTimeout := 500   ; 500ms to wait for window activation
    maxLaunchTimeout := 3000    ; 3 seconds to wait for app to launch
    
    /**
     * Launch or activate an application
     * Activates if already running, launches if not
     * 
     * @param exePath - Path to executable (e.g., "chrome.exe" or "C:\Program Files\...")
     * @param windowTitle - Optional window title to find (empty = use exe name)
     * @param metadata - Optional metadata string (key=value pairs)
     * @return Map with "ok" (boolean) and optional "error" (message)
     */
    Launch(exePath, windowTitle := "", metadata := "") {
        startTime := A_TickCount
        
        try {
            ; Validate input
            exePath := Trim(exePath)
            if (exePath = "") {
                OutputDebug("AppHelper: Empty exe path provided")
                return Map("ok", false, "error", "No executable path provided")
            }
            
            OutputDebug("AppHelper: Launch called - exePath: '" exePath "', title: '" windowTitle "'")
            
            ; Parse metadata if present
            meta := this._ParseMetadata(metadata)
            windowClass := meta.Has("window_class") ? meta["window_class"] : ""
            launchArgs := meta.Has("launch_args") ? meta["launch_args"] : ""
            
            ; Extract exe name from path
            exeName := ""
            if (InStr(exePath, "\") || InStr(exePath, "/")) {
                SplitPath(exePath, , , , &exeName)
                exeName := exeName ".exe"
            } else {
                exeName := exePath
            }
            
            OutputDebug("AppHelper: Extracted exe name: '" exeName "'")
            
            ; Special case: Explorer
            if (StrLower(exeName) = "explorer.exe") {
                return this._HandleExplorer()
            }
            
            ; Try to find and activate existing window
            windowId := 0
            
            ; Strategy 1: Try by window class (most reliable if available)
            if (windowClass != "") {
                OutputDebug("AppHelper: Trying to find by class: " windowClass)
                try windowId := WinExist("ahk_class " windowClass)
            }
            
            ; Strategy 2: Try by exe name
            if (!windowId) {
                OutputDebug("AppHelper: Trying to find by exe: " exeName)
                try windowId := WinExist("ahk_exe " exeName)
            }
            
            ; Strategy 3: Try by window title (partial match)
            if (!windowId && windowTitle != "") {
                OutputDebug("AppHelper: Trying to find by title: " windowTitle)
                windowId := this._FindWindowByTitle(windowTitle)
            }
            
            ; If window found, activate it
            if (windowId) {
                OutputDebug("AppHelper: Found window ID: " windowId ", activating...")
                return this._ActivateWindow(windowId)
            }
            
            ; Window not found - launch the app
            OutputDebug("AppHelper: App not running, launching...")
            return this._LaunchApp(exePath, exeName, launchArgs)
            
        } catch as e {
            elapsed := A_TickCount - startTime
            OutputDebug("AppHelper: Error (" elapsed "ms) - " e.Message)
            return Map("ok", false, "error", "App launch failed: " e.Message)
        }
    }
    
    /**
     * Activate an existing window
     * Restores if minimized, then activates and waits
     * 
     * @param windowId - Window ID to activate
     * @return Map with result
     */
    _ActivateWindow(windowId) {
        try {
            ; Check if minimized and restore
            try {
                minMaxState := WinGetMinMax("ahk_id " windowId)
                if (minMaxState = -1) {
                    OutputDebug("AppHelper: Window is minimized, restoring...")
                    WinRestore("ahk_id " windowId)
                    Sleep 100
                }
            } catch as e {
                OutputDebug("AppHelper: Warning - could not check/restore window state - " e.Message)
            }
            
            ; Activate the window
            WinActivate("ahk_id " windowId)
            
            ; Wait for activation (with timeout)
            try {
                if (!WinWaitActive("ahk_id " windowId, , this.maxActivateTimeout / 1000)) {
                    OutputDebug("AppHelper: Timeout waiting for activation, but window exists")
                    ; Not fatal - window might still have activated
                }
            } catch as e {
                OutputDebug("AppHelper: Warning during WinWaitActive - " e.Message)
            }
            
            OutputDebug("AppHelper: Window activated successfully")
            return Map("ok", true, "action", "activated")
            
        } catch as e {
            OutputDebug("AppHelper: Error activating window - " e.Message)
            return Map("ok", false, "error", "Failed to activate window: " e.Message)
        }
    }
    
    /**
     * Launch an application
     * Runs the executable and optionally waits for window
     * 
     * @param exePath - Path to executable
     * @param exeName - Extracted exe name
     * @param launchArgs - Optional launch arguments
     * @return Map with result
     */
    _LaunchApp(exePath, exeName, launchArgs := "") {
        try {
            ; Build command with args if present
            command := exePath
            if (launchArgs != "") {
                command := '"' exePath '" ' launchArgs
                OutputDebug("AppHelper: Launching with args: " command)
            } else {
                OutputDebug("AppHelper: Launching: " command)
            }
            
            ; Launch the app
            try {
                Run(command)
            } catch as e {
                OutputDebug("AppHelper: Run failed - " e.Message)
                
                ; If command with args failed, try without args
                if (launchArgs != "") {
                    OutputDebug("AppHelper: Retrying without args...")
                    try {
                        Run(exePath)
                    } catch as e2 {
                        return Map("ok", false, "error", "Launch failed: " e2.Message)
                    }
                } else {
                    return Map("ok", false, "error", "Launch failed: " e.Message)
                }
            }
            
            ; Optionally wait for window to appear (with timeout)
            try {
                OutputDebug("AppHelper: Waiting for window to appear...")
                if (WinWait("ahk_exe " exeName, , this.maxLaunchTimeout / 1000)) {
                    OutputDebug("AppHelper: Window appeared, activating...")
                    windowId := WinExist("ahk_exe " exeName)
                    if (windowId) {
                        WinActivate("ahk_id " windowId)
                    }
                } else {
                    OutputDebug("AppHelper: Timeout waiting for window (app might still be launching)")
                }
            } catch as e {
                OutputDebug("AppHelper: Note - could not wait for window - " e.Message)
            }
            
            OutputDebug("AppHelper: App launched successfully")
            return Map("ok", true, "action", "launched")
            
        } catch as e {
            OutputDebug("AppHelper: Error launching app - " e.Message)
            return Map("ok", false, "error", "Failed to launch: " e.Message)
        }
    }
    
    /**
     * Find window by partial title match
     * Searches all windows for title containing the search text
     * 
     * @param titleSearch - Text to search for in window titles
     * @return Window ID or 0 if not found
     */
    _FindWindowByTitle(titleSearch) {
        try {
            titleSearchLower := StrLower(titleSearch)
            
            ; Get all windows
            allWindows := WinGetList()
            
            ; Search for matching title
            for windowId in allWindows {
                try {
                    windowTitle := WinGetTitle("ahk_id " windowId)
                    if (InStr(StrLower(windowTitle), titleSearchLower)) {
                        OutputDebug("AppHelper: Found window by title: '" windowTitle "'")
                        return windowId
                    }
                } catch {
                    ; Skip windows that throw errors
                    continue
                }
            }
            
            OutputDebug("AppHelper: No window found with title containing: '" titleSearch "'")
            return 0
            
        } catch as e {
            OutputDebug("AppHelper: Error searching by title - " e.Message)
            return 0
        }
    }
    
    /**
     * Special handler for Windows Explorer
     * Searches for existing File Explorer windows before launching new one
     * 
     * @return Map with result
     */
    _HandleExplorer() {
        OutputDebug("AppHelper: Special handling for Explorer...")
        
        try {
            ; Search for File Explorer windows
            explorerWindows := []
            allWindows := WinGetList()
            
            for windowId in allWindows {
                try {
                    windowTitle := WinGetTitle("ahk_id " windowId)
                    windowTitleLower := StrLower(windowTitle)
                    
                    ; Look for typical File Explorer titles
                    if (InStr(windowTitleLower, "file explorer") 
                        || InStr(windowTitleLower, "explorer.exe")
                        || RegExMatch(windowTitle, "^[A-Z]:\\")) {  ; Drive letter paths
                        explorerWindows.Push(windowId)
                    }
                } catch {
                    continue
                }
            }
            
            ; If found, activate first one
            if (explorerWindows.Length > 0) {
                OutputDebug("AppHelper: Found " explorerWindows.Length " Explorer window(s), activating first...")
                return this._ActivateWindow(explorerWindows[1])
            }
            
            ; No Explorer windows found - launch new one
            OutputDebug("AppHelper: No Explorer windows found, launching...")
            return this._LaunchApp("explorer.exe", "explorer.exe", "")
            
        } catch as e {
            OutputDebug("AppHelper: Error in Explorer handler - " e.Message)
            return Map("ok", false, "error", "Explorer handling failed: " e.Message)
        }
    }
    
    /**
     * Parse metadata string into Map
     * Format: "key=value|key2=value2"
     * 
     * @param metaStr - Metadata string
     * @return Map of key-value pairs
     */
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
}

