; ClipboardGuards.ahk
; Reference-counted clipboard operation coordination
; Prevents clipboard monitoring interference during write operations

#Requires AutoHotkey v2.0

/**
 * ClipboardGuards - Coordinates clipboard operations with reference counting
 * 
 * Purpose: Prevent RadialMenu and QuickShare from capturing clipboard changes
 *          during KBA firing and other clipboard write operations
 * 
 * Architecture: Uses reference counting (not boolean) to support rapid-fire operations
 *               Multiple operations can be in progress simultaneously
 * 
 * Usage:
 *   ClipboardGuards.BeginOperation("caller-name")
 *   try {
 *       // clipboard operation here
 *   } finally {
 *       ClipboardGuards.EndOperation("caller-name")
 *   }
 */
class ClipboardGuards {
    static operationCount := 0
    static suspensionCount := 0
    static radialMenu := ""
    static logFunc := ""
    static debugMode := false       ; Enable verbose logging (false in production)
    
    /**
     * Initialize ClipboardGuards with references to monitors
     * @param {Object} radialMenuRef - RadialMenu instance
     * @param {Func} logFunc - Logging function
     */
    static Initialize(radialMenuRef, logFunc := "") {
        this.radialMenu := radialMenuRef
        this.logFunc := logFunc
        this._Log("ClipboardGuards initialized")
    }
    
    /**
     * Begin a clipboard operation (increment reference count)
     * Suspends monitoring on first operation
     * @param {String} caller - Name of caller for debugging
     */
    static BeginOperation(caller := "Unknown") {
        try {
            ; Increment operation count
            this.operationCount++
            
            this._Log("BeginOperation from '" . caller . "' (count: " . (this.operationCount - 1) . " → " . this.operationCount . ")")
            
            ; Suspend monitors on FIRST operation only
            if (this.operationCount = 1) {
                this.suspensionCount++
                
                ; Suspend RadialMenu
                if (this.radialMenu && IsObject(this.radialMenu)) {
                    try {
                        this.radialMenu.SuspendCapture(true)
                        this._Log("RadialMenu suspended (suspension #" . this.suspensionCount . ")")
                    } catch as e {
                        this._Log("ERROR suspending RadialMenu: " . e.Message)
                    }
                }
                
                ; Wait for suspension to take effect
                Sleep(5)  ; Reduced from 10ms
                
                this._Log("Clipboard monitors SUSPENDED (first operation)")
            } else {
                this._Log("Monitors already suspended (nested operation)")
            }
            
        } catch as e {
            this._Log("ERROR in BeginOperation: " . e.Message)
            ; Don't throw - allow operation to proceed
        }
    }
    
    /**
     * End a clipboard operation (decrement reference count)
     * Resumes monitoring when count reaches zero
     * @param {String} caller - Name of caller for debugging
     */
    static EndOperation(caller := "Unknown") {
        try {
            ; Schedule cleanup after delay
            ; This ensures clipboard operation has time to complete and stabilize
            SetTimer(() => this._CleanupOperation(caller), -50) ; Balanced delay for stability
            
        } catch as e {
            this._Log("ERROR in EndOperation: " . e.Message)
            ; Force cleanup to ensure count doesn't get stuck
            SetTimer(() => this._ForceCleanup(caller), -200)
        }
    }
    
    /**
     * Internal: Cleanup operation (called by timer)
     * @param {String} caller - Name of caller for debugging
     */
    static _CleanupOperation(caller) {
        try {
            ; Decrement operation count
            if (this.operationCount > 0) {
                this.operationCount--
            } else {
                this._Log("WARNING: EndOperation called but count already 0 (caller: " . caller . ")")
                return
            }
            
            this._Log("EndOperation from '" . caller . "' (count: " . (this.operationCount + 1) . " → " . this.operationCount . ")")
            
            ; Resume monitors when count reaches ZERO
            if (this.operationCount = 0) {
                ; Resume RadialMenu
                if (this.radialMenu && IsObject(this.radialMenu)) {
                    try {
                        this.radialMenu.SuspendCapture(false)
                        this._Log("RadialMenu resumed (after suspension #" . this.suspensionCount . ")")
                    } catch as e {
                        this._Log("ERROR resuming RadialMenu: " . e.Message)
                    }
                }
                
                this._Log("Clipboard monitors RESUMED (all operations complete)")
            } else {
                this._Log("Monitors still suspended (" . this.operationCount . " operations remaining)")
            }
            
        } catch as e {
            this._Log("ERROR in _CleanupOperation: " . e.Message)
            ; Force count to zero to prevent stuck state
            this.operationCount := 0
            if (this.radialMenu && IsObject(this.radialMenu)) {
                try {
                    this.radialMenu.SuspendCapture(false)
                } catch as e {
                    ; Silent error - radialMenu may not be available
                }
            }
        }
    }
    
    /**
     * Force cleanup in case of error
     * @param {String} caller - Name of caller for debugging
     */
    static _ForceCleanup(caller) {
        this._Log("FORCE CLEANUP from '" . caller . "' (count was: " . this.operationCount . ")")
        this.operationCount := 0
        
        if (this.radialMenu && IsObject(this.radialMenu)) {
            try {
                this.radialMenu.SuspendCapture(false)
            } catch as e {
                ; Silent error - radialMenu may not be available
            }
        }
    }
    
    /**
     * Get current status for debugging
     * @return {Map} Status information
     */
    static GetStatus() {
        statusMap := Map()
        statusMap["operationCount"] := this.operationCount
        statusMap["suspensionCount"] := this.suspensionCount
        statusMap["isActive"] := this.operationCount > 0
        return statusMap
    }
    
    /**
     * Reset state (for testing/recovery)
     */
    static Reset() {
        this._Log("RESET called (count was: " . this.operationCount . ")")
        this.operationCount := 0
        this.suspensionCount := 0
        
        if (this.radialMenu && IsObject(this.radialMenu)) {
            try {
                this.radialMenu.SuspendCapture(false)
            } catch as e {
                ; Silent error - radialMenu may not be available
            }
        }
    }
    
    /**
     * Log message with [ClipboardGuards] prefix
     * @param {String} msg - Message to log
     */
    static _Log(msg) {
        ; Skip all logging in production mode (except errors/warnings)
        if (!this.debugMode && !InStr(msg, "ERROR") && !InStr(msg, "WARNING"))
            return
        
        fullMsg := "[ClipboardGuards] " . msg
        if (this.logFunc)
            this.logFunc.Call(fullMsg)
        
        ; Only OutputDebug in debug mode (expensive system call)
        if (this.debugMode)
            OutputDebug(fullMsg)
    }
}

