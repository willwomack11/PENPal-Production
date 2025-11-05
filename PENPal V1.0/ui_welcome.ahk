; ui_welcome.ahk
; Welcome sequence controller for first-run experience
; Handles RPC calls from welcome UI and integrates with existing functions

#Requires AutoHotkey v2.0

/**
 * WelcomeController
 * 
 * Manages the welcome sequence state and RPC handlers
 * Integrates with existing import/standardize/duplicate functions
 */
class WelcomeController {
    host := ""  ; Reference to UIHost instance
    currentScene := 1
    tutorialSkipped := false
    
    __New(host) {
        this.host := host
        this.Log("WelcomeController initialized")
    }
    
    Log(msg) {
        if (this.host) {
            this.host.Log("WELCOME: " . msg)
        }
    }
    
    ;==========================================================================
    ; RPC Handlers
    ;==========================================================================
    
    /**
     * Get current scene data
     * Frontend calls this to get scene information
     */
    GetScene(args) {
        try {
            sceneNum := args.Has("scene") ? args["scene"] : this.currentScene
            
            this.Log("GetScene called for scene " . sceneNum)
            
            ; Scene data is defined in JavaScript (scene-definitions.js)
            ; This handler is for future use if we need server-side scene data
            return this._OkObj(Map("scene", sceneNum))
            
        } catch as e {
            this.Log("GetScene error: " . e.Message)
            return this._ErrObj("E_SCENE", e.Message)
        }
    }
    
    /**
     * Advance to next scene
     * Updates internal state for tracking
     */
    NextScene(args) {
        try {
            this.currentScene++
            this.Log("Advanced to scene " . this.currentScene)
            return this._OkObj(Map("scene", this.currentScene))
            
        } catch as e {
            this.Log("NextScene error: " . e.Message)
            return this._ErrObj("E_NAV", e.Message)
        }
    }
    
    /**
     * Go back to previous scene
     * Updates internal state for tracking
     */
    PreviousScene(args) {
        try {
            if (this.currentScene > 1) {
                this.currentScene--
            }
            this.Log("Returned to scene " . this.currentScene)
            return this._OkObj(Map("scene", this.currentScene))
            
        } catch as e {
            this.Log("PreviousScene error: " . e.Message)
            return this._ErrObj("E_NAV", e.Message)
        }
    }
    
    /**
     * Skip tutorial
     * Marks tutorial as skipped and navigates to main UI
     */
    SkipTutorial(args) {
        try {
            this.tutorialSkipped := true
            this.Log("WELCOME: SkipTutorial() called")
            
            ; Mark tutorial as completed (even if skipped) to avoid reshowing
            this.Log("WELCOME: Setting tutorial_completed flag...")
            result := this.host.SetSetting("tutorial_completed", "true")
            
            if (result.Has("ok") && result["ok"]) {
                this.Log("WELCOME: ✅ tutorial_completed flag set (skipped)")
            } else {
                this.Log("WELCOME: ⚠️ Failed to set tutorial_completed flag")
                errorMsg := result.Has("error") ? result["error"]["message"] : "Unknown error"
                this.Log("WELCOME: Error: " . errorMsg)
            }
            
            ; Verify it was set
            checkResult := this.host.GetSetting("tutorial_completed")
            if (checkResult.Has("ok") && checkResult["ok"]) {
                savedValue := checkResult.Has("data") ? checkResult["data"] : ""
                this.Log("WELCOME: Verification - tutorial_completed = '" . savedValue . "'")
            }
            
            ; Navigate to main UI (index.html)
            indexUrl := "https://app/index.html"
            this.Log("WELCOME: Navigating to main UI after skip: " . indexUrl)
            this.host.wv.Navigate(indexUrl)
            this.Log("WELCOME: Navigation initiated")
            
            return this._OkObj(Map("skipped", true))
            
        } catch as e {
            this.Log("WELCOME: SkipTutorial() ERROR - " . e.Message)
            return this._ErrObj("E_SKIP", e.Message)
        }
    }
    
    /**
     * Open file picker and import KBAs from .ahk file
     * Parses hotstrings and saves to database
     */
    ImportFile(args) {
        try {
            this.Log("ImportFile RPC handler called")
            
            ; Open file picker dialog - no mode flags for single file selection
            this.Log("Opening file picker...")
            selectedFile := FileSelect(, "", "Select KBA Export File", "AHK Files (*.ahk)")
            
            this.Log("FileSelect returned: '" . selectedFile . "'")
            
            if (!selectedFile || selectedFile = "") {
                this.Log("Import cancelled by user (no file selected)")
                return this._OkObj(Map("cancelled", true))
            }
            
            this.Log("File selected for import: " . selectedFile)
            
            ; Parse and import KBAs from file
            result := this._ImportKBAsFromFile(selectedFile)
            
            if (result.Has("ok") && result["ok"]) {
                imported := result["data"]["imported"]
                skipped := result["data"]["skipped"]
                this.Log("Import complete: " . imported . " imported, " . skipped . " skipped")
            }
            
            return result
            
        } catch as e {
            this.Log("ImportFile error: " . e.Message)
            return this._ErrObj("E_IMPORT", e.Message)
        }
    }
    
    /**
     * Import KBAs from file content (called by JS after file is read)
     * @param {string} content - The file content
     * @param {string} filename - Original filename (for logging)
     */
    ImportFileContent(args) {
        try {
            this.Log("ImportFileContent RPC handler called")
            
            if (!args.Has("content")) {
                return this._ErrObj("E_ARGS", "Content parameter required")
            }
            
            content := args["content"]
            filename := args.Has("filename") ? args["filename"] : "unknown.ahk"
            
            this.Log("Importing from content (filename: " . filename . ")")
            
            ; Parse content directly
            result := this._ImportKBAsFromContent(content)
            
            if (result.Has("ok") && result["ok"]) {
                imported := result["data"]["imported"]
                skipped := result["data"]["skipped"]
                this.Log("ImportFileContent complete: " . imported . " imported, " . skipped . " skipped")
            }
            
            return result
            
        } catch as e {
            this.Log("ImportFileContent error: " . e.Message)
            return this._ErrObj("E_IMPORT", e.Message)
        }
    }
    
    /**
     * Parse and import KBAs from content string
     * @param {string} content - The file content
     * @returns {object} Result with import statistics
     */
    _ImportKBAsFromContent(content) {
        try {
            this.Log("_ImportKBAsFromContent: Starting parse (content length: " . StrLen(content) . " chars)")
            
            imported := 0
            skipped := 0
            errors := []
            
            ; Parse hotstrings line by line
            lines := StrSplit(content, "`n", "`r")
            this.Log("_ImportKBAsFromContent: Parsing " . lines.Length . " lines")
            i := 1
            
            while (i <= lines.Length) {
                line := Trim(lines[i])
                
                ; Match hotstring pattern: :options:trigger::
                if (RegExMatch(line, "^:([^:]*):([^:]+)::", &match)) {
                    options := match[1]
                    trigger := match[2]
                    
                    ; Get replacement text (next lines until blank or next hotstring)
                    replacement := ""
                    i++
                    
                    ; Check if next line starts with "(" for multiline
                    if (i <= lines.Length && Trim(lines[i]) = "(") {
                        i++
                        ; Collect lines until closing ")"
                        while (i <= lines.Length) {
                            currentLine := lines[i]
                            if (Trim(currentLine) = ")") {
                                i++
                                break
                            }
                            replacement .= currentLine . "`n"
                            i++
                        }
                    } else {
                        ; Single line replacement (if any)
                        if (i <= lines.Length) {
                            replacement := lines[i]
                            i++
                        }
                    }
                    
                    ; Clean up replacement
                    replacement := Trim(replacement)
                    
                    ; Save to database using existing function (skip duplicate check during import)
                    if (trigger != "" && replacement != "") {
                        kbaData := Map(
                            "trigger", trigger,
                            "replacement", replacement,
                            "action_type", "text",
                            "enabled", 1
                        )
                        
                        saveResult := this.host.DB_SaveKBA(kbaData, true)  ; true = skip duplicate check
                        
                        if (saveResult.Has("ok") && saveResult["ok"]) {
                            imported++
                        } else {
                            skipped++
                            errorMsg := saveResult.Has("error") ? saveResult["error"]["message"] : "Unknown error"
                            errors.Push("Trigger '" . trigger . "': " . errorMsg)
                        }
                    } else {
                        skipped++
                    }
                } else {
                    i++
                }
            }
            
            this.Log("Import complete: " . imported . " imported, " . skipped . " skipped")
            
            ; Refresh hotstrings from database
            if (imported > 0) {
                this.Log("_ImportKBAsFromContent: Refreshing hotstrings...")
                this.host.RegisterInputsFromDB()
                this.Log("_ImportKBAsFromContent: Hotstrings refreshed")
            }
            
            return this._OkObj(Map(
                "imported", imported,
                "skipped", skipped,
                "errors", errors
            ))
            
        } catch as e {
            this.Log("_ImportKBAsFromContent error: " . e.Message)
            return this._ErrObj("E_IMPORT", e.Message)
        }
    }
    
    /**
     * Import KBAs from file path (wrapper around _ImportKBAsFromContent)
     * @param {string} filePath - Path to .ahk file
     * @returns {object} Result with import statistics
     */
    _ImportKBAsFromFile(filePath) {
        try {
            if (!FileExist(filePath)) {
                return this._ErrObj("E_FILE", "File not found")
            }
            
            content := FileRead(filePath, "UTF-8")
            return this._ImportKBAsFromContent(content)
            
        } catch as e {
            this.Log("_ImportKBAsFromFile error: " . e.Message)
            return this._ErrObj("E_IMPORT", e.Message)
        }
    }
    
    /**
     * Standardize KBAs using existing function
     * Calls UIHost.StandardizeKBAs()
     */
    StandardizeKBAs(args) {
        try {
            addSpace := args.Has("addSpace") ? args["addSpace"] : false
            
            this.Log("StandardizeKBAs called (addSpace=" . addSpace . ")")
            
            ; Call existing standardize function in UIHost
            result := this.host.StandardizeKBAs(addSpace)
            
            if (result.Has("ok") && result["ok"]) {
                count := 0
                if (result.Has("data") && result["data"].Has("count")) {
                    count := result["data"]["count"]
                }
                this.Log("Standardized " . count . " KBAs successfully")
            } else {
                errorMsg := result.Has("error") ? result["error"]["message"] : "Unknown error"
                this.Log("Standardize failed: " . errorMsg)
            }
            
            return result
            
        } catch as e {
            this.Log("StandardizeKBAs error: " . e.Message)
            return this._ErrObj("E_STANDARDIZE", e.Message)
        }
    }
    
    /**
     * Find duplicate KBAs using existing function
     * Calls UIHost.FindDuplicateKBAs()
     */
    FindDuplicates(args) {
        try {
            this.Log("FindDuplicates called")
            
            ; Call existing duplicate finder in UIHost
            result := this.host.FindDuplicateKBAs()
            
            if (result.Has("ok") && result["ok"]) {
                dupCount := 0
                if (result.Has("data") && result["data"].Has("duplicates")) {
                    dupCount := result["data"]["duplicates"].Length
                }
                this.Log("Found " . dupCount . " duplicate trigger(s)")
            } else {
                errorMsg := result.Has("error") ? result["error"]["message"] : "Unknown error"
                this.Log("Duplicate check failed: " . errorMsg)
            }
            
            return result
            
        } catch as e {
            this.Log("FindDuplicates error: " . e.Message)
            return this._ErrObj("E_DUPLICATES", e.Message)
        }
    }
    
    /**
     * Complete welcome sequence
     * Marks tutorial as complete and navigates to main UI
     */
    Complete(args) {
        try {
            this.Log("WELCOME: Complete() called")
            
            ; Mark tutorial as completed - MUST succeed
            this.Log("WELCOME: Setting tutorial_completed flag...")
            result := this.host.SetSetting("tutorial_completed", "true")
            
            if (result.Has("ok") && result["ok"]) {
                this.Log("WELCOME: ✅ tutorial_completed flag set successfully")
            } else {
                this.Log("WELCOME: ⚠️ Failed to set tutorial_completed flag")
                errorMsg := result.Has("error") ? result["error"]["message"] : "Unknown error"
                this.Log("WELCOME: Error: " . errorMsg)
            }
            
            ; Verify it was set
            checkResult := this.host.GetSetting("tutorial_completed")
            if (checkResult.Has("ok") && checkResult["ok"]) {
                savedValue := checkResult.Has("data") ? checkResult["data"] : ""
                this.Log("WELCOME: Verification - tutorial_completed = '" . savedValue . "'")
            }
            
            ; Log completion statistics
            if (args.Has("stats")) {
                stats := args["stats"]
                this.Log("WELCOME: Completion stats: " . this._MapToString(stats))
            }
            
            ; Navigate to main UI (index.html)
            indexUrl := "https://app/index.html"
            this.Log("WELCOME: Navigating to main UI: " . indexUrl)
            this.host.wv.Navigate(indexUrl)
            this.Log("WELCOME: Navigation initiated")
            
            return this._OkObj(Map("completed", true))
            
        } catch as e {
            this.Log("WELCOME: Complete() ERROR - " . e.Message)
            return this._ErrObj("E_COMPLETE", e.Message)
        }
    }
    
    ;==========================================================================
    ; Helper Methods
    ;==========================================================================
    
    /**
     * Count KBAs in an .ahk file (simple parsing)
     * @param {string} filePath - Path to .ahk file
     * @returns {number} Count of hotstrings found
     */
    _CountKBAsInFile(filePath) {
        try {
            if (!FileExist(filePath)) {
                return 0
            }
            
            content := FileRead(filePath, "UTF-8")
            count := 0
            
            ; Count hotstring definitions (lines starting with :)
            Loop Parse, content, "`n", "`r" {
                line := Trim(A_LoopField)
                ; Match hotstring pattern like ":OT:trigger::"
                if (RegExMatch(line, "^:[^:]*:[^:]+::")) {
                    count++
                }
            }
            
            return count
            
        } catch as e {
            this.Log("Error counting KBAs in file: " . e.Message)
            return 0
        }
    }
    
    /**
     * Convert Map to string for logging
     */
    _MapToString(map) {
        if (!IsObject(map)) {
            return String(map)
        }
        
        str := "{"
        first := true
        for key, value in map {
            if (!first) {
                str .= ", "
            }
            str .= key . "=" . String(value)
            first := false
        }
        str .= "}"
        return str
    }
    
    _OkObj(data := unset) {
        env := Map("ok", true)
        if (IsSet(data))
            env["data"] := data
        return env
    }
    
    _ErrObj(code, message) {
        return Map("ok", false, "error", Map("code", code, "message", message))
    }
}
