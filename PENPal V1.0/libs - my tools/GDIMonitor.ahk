; GDIMonitor.ahk
; Monitor and report GDI handle usage to detect leaks

#Requires AutoHotkey v2.0

/**
 * GDIMonitor - Track GDI handle usage for leak detection
 */
class GDIMonitor {
    static initialCount := 0
    static currentCount := 0
    static peakCount := 0
    static logFunc := ""
    
    /**
     * Initialize monitoring
     * @param {Func} logFunc - Logging function
     */
    static Initialize(logFunc := "") {
        this.logFunc := logFunc
        this.initialCount := this.GetGDIObjectCount()
        this.currentCount := this.initialCount
        this.peakCount := this.initialCount
        this._Log("GDI Monitor initialized (current handles: " . this.initialCount . ")")
    }
    
    /**
     * Get current GDI object count for this process
     * @return {Integer} Number of GDI handles
     */
    static GetGDIObjectCount() {
        try {
            hProcess := DllCall("GetCurrentProcess", "Ptr")
            count := DllCall("GetGuiResources", "Ptr", hProcess, "UInt", 0, "UInt")  ; GR_GDIOBJECTS = 0
            return count
        } catch {
            return 0
        }
    }
    
    /**
     * Update and check for leaks
     * @return {Map} Statistics
     */
    static Check() {
        this.currentCount := this.GetGDIObjectCount()
        
        if (this.currentCount > this.peakCount) {
            this.peakCount := this.currentCount
        }
        
        delta := this.currentCount - this.initialCount
        
        ; Warn if we've gained more than 50 handles
        if (delta > 50) {
            this._Log("WARNING: GDI handle increase detected! Initial=" . this.initialCount 
                     . " Current=" . this.currentCount . " Delta=+" . delta)
        }
        
        stats := Map()
        stats["initial"] := this.initialCount
        stats["current"] := this.currentCount
        stats["peak"] := this.peakCount
        stats["delta"] := delta
        
        return stats
    }
    
    /**
     * Log message with [GDIMonitor] prefix
     * @param {String} msg - Message to log
     */
    static _Log(msg) {
        fullMsg := "[GDIMonitor] " . msg
        if (this.logFunc)
            this.logFunc.Call(fullMsg)
        ; GDIMonitor only logs on startup/shutdown, OutputDebug OK here
    }
}


