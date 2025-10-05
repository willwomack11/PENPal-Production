; ui_pal_chrome.ahk
; Chrome Helper - Handles Chrome browser navigation for PALSearch
; Opens Chrome, creates new tab, and navigates to URLs or jumpwords

#Requires AutoHotkey v2.0

/**
 * ChromeHelper - Manages Chrome browser automation for PALSearch
 * 
 * This class provides reliable Chrome navigation with defensive coding:
 * - Handles Chrome not running (launches it)
 * - Handles Chrome frozen/crashed (timeout protection)
 * - Handles minimized windows (restores before activating)
 * - Fallback to default browser if Chrome automation fails
 */
class ChromeHelper {
    
    maxLaunchTimeout := 5000    ; 5 seconds to wait for Chrome to launch
    maxActivateTimeout := 1000  ; 1 second to wait for activation
    
    /**
     * Navigate to a URL or jumpword in Chrome
     * Opens Chrome if not running, creates new tab, and navigates
     * 
     * @param text - URL or jumpword to navigate to
     * @return Map with "ok" (boolean) and optional "error" (message)
     */
    Navigate(text) {
        startTime := A_TickCount
        
        try {
            ; Validate input
            text := Trim(text)
            if (text = "") {
                OutputDebug("ChromeHelper: Empty text provided")
                return Map("ok", false, "error", "No URL or text provided")
            }
            
            OutputDebug("ChromeHelper: Navigate called with: '" text "'")
            
            ; Check if Chrome is running
            chromeId := 0
            try chromeId := WinExist("ahk_exe chrome.exe")
            
            if (!chromeId) {
                ; Chrome not running - launch it
                OutputDebug("ChromeHelper: Chrome not running, launching...")
                
                try {
                    Run "chrome.exe"
                } catch as e {
                    OutputDebug("ChromeHelper: Failed to launch Chrome - " e.Message)
                    return this._FallbackToDefaultBrowser(text, "Chrome not installed or cannot be launched")
                }
                
                ; Wait for Chrome to become active
                try {
                    if (!WinWaitActive("ahk_exe chrome.exe", , this.maxLaunchTimeout / 1000)) {
                        OutputDebug("ChromeHelper: Timeout waiting for Chrome to launch")
                        return this._FallbackToDefaultBrowser(text, "Chrome launch timeout")
                    }
                } catch as e {
                    OutputDebug("ChromeHelper: Error waiting for Chrome - " e.Message)
                    return this._FallbackToDefaultBrowser(text, "Chrome launch failed")
                }
                
                OutputDebug("ChromeHelper: Chrome launched successfully")
                
            } else {
                ; Chrome is running - activate it
                OutputDebug("ChromeHelper: Chrome already running (ID: " chromeId "), activating...")
                
                ; Check if minimized and restore
                try {
                    minMaxState := WinGetMinMax("ahk_id " chromeId)
                    if (minMaxState = -1) {
                        OutputDebug("ChromeHelper: Chrome is minimized, restoring...")
                        WinRestore("ahk_id " chromeId)
                        Sleep 100
                    }
                } catch as e {
                    OutputDebug("ChromeHelper: Error checking/restoring window state - " e.Message)
                }
                
                ; Activate Chrome window
                try {
                    WinActivate("ahk_id " chromeId)
                    if (!WinWaitActive("ahk_id " chromeId, , this.maxActivateTimeout / 1000)) {
                        OutputDebug("ChromeHelper: Timeout activating Chrome")
                        ; Continue anyway - Chrome might still be responsive
                    }
                } catch as e {
                    OutputDebug("ChromeHelper: Error activating Chrome - " e.Message)
                    ; Continue anyway
                }
                
                OutputDebug("ChromeHelper: Chrome activated")
            }
            
            ; Chrome is now ready - navigate to URL
            ; Add small delay to let Chrome stabilize
            Sleep 50
            
            ; Open new tab (Ctrl+T)
            OutputDebug("ChromeHelper: Opening new tab...")
            Send("^t")
            Sleep 100
            
            ; Focus address bar (Ctrl+L)
            OutputDebug("ChromeHelper: Focusing address bar...")
            Send("^l")
            Sleep 30
            
            ; Type the URL/text (use SendText for safety with special characters)
            OutputDebug("ChromeHelper: Typing: '" text "'")
            SendText(text)
            Sleep 10
            
            ; Press Enter to navigate
            OutputDebug("ChromeHelper: Pressing Enter to navigate...")
            Send("{Enter}")
            
            elapsed := A_TickCount - startTime
            OutputDebug("ChromeHelper: Navigation complete in " elapsed "ms")
            
            return Map("ok", true)
            
        } catch as e {
            elapsed := A_TickCount - startTime
            OutputDebug("ChromeHelper: Error during navigation (" elapsed "ms) - " e.Message)
            return this._FallbackToDefaultBrowser(text, "Chrome automation failed: " e.Message)
        }
    }
    
    /**
     * Fallback to default browser if Chrome automation fails
     * Uses Run to open URL in default browser
     * 
     * @param text - URL to open
     * @param reason - Why Chrome failed
     * @return Map with "ok" and "error"
     */
    _FallbackToDefaultBrowser(text, reason) {
        OutputDebug("ChromeHelper: Falling back to default browser - " reason)
        
        try {
            ; If text looks like a URL, try to open it in default browser
            if (RegExMatch(text, "i)^(https?://|www\.|jw/)")) {
                OutputDebug("ChromeHelper: Opening in default browser: " text)
                Run(text)
                return Map(
                    "ok", true,
                    "warning", "Opened in default browser (Chrome unavailable: " reason ")"
                )
            } else {
                ; Not a URL - can't open in browser
                OutputDebug("ChromeHelper: Cannot open non-URL in browser: " text)
                return Map(
                    "ok", false,
                    "error", "Chrome unavailable and text is not a URL: " reason
                )
            }
        } catch as e {
            OutputDebug("ChromeHelper: Fallback also failed - " e.Message)
            return Map(
                "ok", false,
                "error", "Chrome failed and fallback failed: " e.Message
            )
        }
    }
}

