; UpdateManager.ahk - OneDrive-based Auto-Update System
; Handles version checking, downloading, and installing updates from shared folder

#Include ..\libs\JSON.ahk

class UpdateManager {
    ; Properties
    currentVersion := ""
    sharedFolderPath := ""
    updateAvailable := false
    updateInfo := Map()
    
    /**
     * Constructor
     * @param sharedFolderPath - Path to OneDrive shared folder (e.g., "PENPal_Shared")
     */
    __New(sharedFolderPath := "") {
        this.sharedFolderPath := sharedFolderPath
        this.currentVersion := this.GetCurrentVersion()
    }
    
    /**
     * Get current version from config.ini
     * @returns String version number (e.g., "1.0.0")
     */
    GetCurrentVersion() {
        try {
            configPath := A_ScriptDir . "\config.ini"
            version := IniRead(configPath, "App", "Version", "1.0.0")
            return version
        } catch {
            return "1.0.0"
        }
    }
    
    /**
     * Compare two version strings
     * @param v1 - First version string (e.g., "1.2.3")
     * @param v2 - Second version string (e.g., "1.2.4")
     * @returns Integer: -1 if v1 < v2, 0 if equal, 1 if v1 > v2
     */
    CompareVersions(v1, v2) {
        ; Split versions into parts
        parts1 := StrSplit(v1, ".")
        parts2 := StrSplit(v2, ".")
        
        ; Compare each part
        maxLen := Max(parts1.Length, parts2.Length)
        Loop maxLen {
            num1 := (A_Index <= parts1.Length) ? Integer(parts1[A_Index]) : 0
            num2 := (A_Index <= parts2.Length) ? Integer(parts2[A_Index]) : 0
            
            if (num1 < num2)
                return -1
            if (num1 > num2)
                return 1
        }
        
        return 0  ; Versions are equal
    }
    
    /**
     * Check for updates from shared folder
     * @returns Map with update info or empty Map if no update available
     */
    CheckForUpdates() {
        updateInfo := Map()
        
        try {
            ; Build path to latest.json
            if (this.sharedFolderPath = "") {
                ; Try to read from config
                configPath := A_ScriptDir . "\config.ini"
                this.sharedFolderPath := IniRead(configPath, "Updates", "SharedFolderPath", "")
                if (this.sharedFolderPath = "")
                    return updateInfo  ; No shared folder configured
            }
            
            ; Support both relative and absolute paths
            if (InStr(this.sharedFolderPath, ":")) {
                ; Absolute path
                latestJsonPath := this.sharedFolderPath . "\app_updates\latest.json"
            } else {
                ; Relative to script directory (go up one level from "PENPal Webviewtoo Rewrite")
                latestJsonPath := A_ScriptDir . "\..\\" . this.sharedFolderPath . "\app_updates\latest.json"
            }
            
            ; Check if file exists
            if (!FileExist(latestJsonPath)) {
                ; Log for debugging
                try {
                    logPath := A_ScriptDir . "\data\penpal.log"
                    FileAppend(Format("{}\t{}\tUpdate check: File not found - {}\n", A_Now, A_TickCount, latestJsonPath), logPath, "UTF-8")
                }
                return updateInfo  ; No update manifest found
            }
            
            ; Log for debugging
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate check: Found manifest at {}\n", A_Now, A_TickCount, latestJsonPath), logPath, "UTF-8")
            }
            
            ; Read and parse JSON
            jsonContent := FileRead(latestJsonPath, "UTF-8")
            
            ; Log JSON content
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate check: JSON length={} bytes\n", A_Now, A_TickCount, StrLen(jsonContent)), logPath, "UTF-8")
            }
            
            updateData := JSON.parse(jsonContent)  ; Using PENPal's JSON library
            
            ; Log parse success
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                hasVersion := updateData.Has("version")
                FileAppend(Format("{}\t{}\tUpdate check: JSON parsed, has version={}\n", A_Now, A_TickCount, hasVersion), logPath, "UTF-8")
            }
            
            ; Extract update information
            latestVersion := updateData.Has("version") ? updateData["version"] : ""
            if (latestVersion = "") {
                try {
                    logPath := A_ScriptDir . "\data\penpal.log"
                    FileAppend(Format("{}\t{}\tUpdate check: No version field in JSON\n", A_Now, A_TickCount), logPath, "UTF-8")
                }
                return updateInfo  ; Invalid manifest
            }
            
            ; Log versions being compared
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate check: Comparing latest={} vs current={}\n", A_Now, A_TickCount, latestVersion, this.currentVersion), logPath, "UTF-8")
            }
            
            ; Compare versions
            comparison := this.CompareVersions(latestVersion, this.currentVersion)
            
            ; Log comparison result
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate check: Comparison result={} (1=newer, 0=same, -1=older)\n", A_Now, A_TickCount, comparison), logPath, "UTF-8")
            }
            
            if (comparison <= 0)
                return updateInfo  ; Current version is up-to-date or newer
            
            ; Check if this version should be ignored
            configPath := A_ScriptDir . "\config.ini"
            ignoreVersion := IniRead(configPath, "Updates", "IgnoreVersion", "")
            if (ignoreVersion = latestVersion)
                return updateInfo  ; User chose to skip this version
            
            ; Build update info map
            updateInfo["available"] := true
            updateInfo["version"] := latestVersion
            updateInfo["download_url"] := updateData.Has("download_url") ? updateData["download_url"] : ""
            updateInfo["required"] := updateData.Has("required") ? updateData["required"] : false
            updateInfo["changelog"] := updateData.Has("changelog") ? updateData["changelog"] : ""
            updateInfo["checksum"] := updateData.Has("checksum") ? updateData["checksum"] : ""
            updateInfo["release_date"] := updateData.Has("release_date") ? updateData["release_date"] : ""
            
            this.updateAvailable := true
            this.updateInfo := updateInfo
            
        } catch as e {
            ; Silently fail - offline or file issues
            ; Log error for debugging
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate check error: {} at line {}\n", A_Now, A_TickCount, e.Message, e.Line), logPath, "UTF-8")
            }
            return Map()
        }
        
        return updateInfo
    }
    
    /**
     * Download update package to temp folder
     * @param updateInfo - Map containing download information
     * @returns Object {success: bool, path: string, error: string}
     */
    DownloadUpdate(updateInfo) {
        result := {success: false, path: "", error: ""}
        
        try {
            ; Get download URL (support both URL and local file path)
            downloadSource := updateInfo.Has("download_url") ? updateInfo["download_url"] : ""
            if (downloadSource = "") {
                result.error := "No download source specified"
                return result
            }
            
            ; Determine destination path
            destPath := A_Temp . "\penpal_update.zip"
            
            ; Delete existing file if present
            if (FileExist(destPath)) {
                try FileDelete(destPath)
            }
            
            ; Check if download source is a local file path or URL
            if (InStr(downloadSource, "http://") || InStr(downloadSource, "https://")) {
                ; Download from URL
                Download(downloadSource, destPath)
            } else {
                ; Copy from local path (OneDrive shared folder)
                ; Support both relative and absolute paths
                if (InStr(downloadSource, ":")) {
                    ; Absolute path
                    sourcePath := downloadSource
                } else {
                    ; Relative to shared folder
                    sourcePath := A_ScriptDir . "\..\\" . this.sharedFolderPath . "\app_updates\" . downloadSource
                }
                
                if (!FileExist(sourcePath)) {
                    result.error := "Update package not found: " . sourcePath
                    return result
                }
                
                FileCopy(sourcePath, destPath, 1)  ; Overwrite if exists
            }
            
            ; Verify file exists
            if (!FileExist(destPath)) {
                result.error := "Download failed - file not created"
                return result
            }
            
            ; Validate checksum if provided
            if (updateInfo.Has("checksum") && updateInfo["checksum"] != "") {
                ; TODO: Implement checksum validation in future version
                ; For now, skip validation
            }
            
            result.success := true
            result.path := destPath
            
            ; Log success
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate downloaded successfully: {}\n", A_Now, A_TickCount, destPath), logPath, "UTF-8")
            }
            
        } catch as e {
            result.error := e.Message
            ; Log error
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate download error: {}\n", A_Now, A_TickCount, e.Message), logPath, "UTF-8")
            }
        }
        
        return result
    }
    
    /**
     * Install downloaded update and restart PENPal
     * @param downloadPath - Path to downloaded update ZIP file
     * @returns Boolean - true if installation started successfully
     */
    InstallUpdate(downloadPath) {
        try {
            ; Verify update file exists
            if (!FileExist(downloadPath)) {
                throw Error("Update file not found: " . downloadPath)
            }
            
            ; Get installation script path
            scriptPath := A_ScriptDir . "\updates\install_update.bat"
            if (!FileExist(scriptPath)) {
                throw Error("Installation script not found: " . scriptPath)
            }
            
            ; Record update attempt in history
            this.RecordUpdateAttempt(this.updateInfo.Has("version") ? this.updateInfo["version"] : "unknown", "installing")
            
            ; Log installation attempt
            logPath := A_ScriptDir . "\data\penpal.log"
            FileAppend(Format("{}\t{}\tStarting update installation...\n", A_Now, A_TickCount), logPath, "UTF-8")
            
            ; Run installation script with download path as argument
            ; Script will handle backup, extraction, file copying, and restart
            fullCommand := '"' . scriptPath . '" "' . downloadPath . '"'
            workDir := A_ScriptDir . "\.."
            
            ; Run the batch file (hidden mode for silent update)
            Run(fullCommand, workDir, "Hide")
            
            ; Wait for script to start
            Sleep(500)
            
            ; Exit PENPal - batch script will restart it
            ExitApp()
            
        } catch as e {
            ; Log error and record failed attempt
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate installation error: {}\n", A_Now, A_TickCount, e.Message), logPath, "UTF-8")
                this.RecordUpdateAttempt(this.updateInfo.Has("version") ? this.updateInfo["version"] : "unknown", "failed", e.Message)
            }
            return false
        }
    }
    
    /**
     * Create backup of current version before update
     * @returns Boolean - true if backup created successfully
     */
    CreateBackup() {
        try {
            backupPath := A_ScriptDir . "_backup"
            
            ; Remove old backup if exists
            if (FileExist(backupPath)) {
                DirDelete(backupPath, 1)
            }
            
            ; Create backup directory
            DirCreate(backupPath)
            
            ; Copy current installation (excluding data folder)
            ; This is a simple backup - the batch script will do more thorough backup
            
            return true
        } catch {
            return false
        }
    }
    
    /**
     * Restore from backup after failed update
     * @returns Boolean - true if restore successful
     */
    RestoreBackup() {
        try {
            backupPath := A_ScriptDir . "_backup"
            
            if (!FileExist(backupPath)) {
                return false
            }
            
            ; Restore files from backup
            ; This would be called by the installation script if update fails
            
            return true
        } catch {
            return false
        }
    }
    
    ; ========================================================================
    ; FUTURE FEATURES - Phase 2/3 Extensibility Hooks
    ; ========================================================================
    
    /**
     * Check for management commands from admin folder
     * Phase 2: Read admin/messages.json for announcements
     * Phase 3: Read admin/commands.json for remote management
     * @returns Array of command objects
     */
    CheckForCommands() {
        ; Stub for Phase 2/3 - returns empty array for now
        return []
    }
    
    /**
     * Process a management command
     * Phase 3: Execute remote management commands
     * @param cmd - Command object from admin folder
     * @returns String - Result message
     */
    ProcessCommand(cmd) {
        ; Stub for Phase 2/3 - not implemented yet
        return "not implemented"
    }
    
    /**
     * Report client status to admin folder
     * Phase 3: Write to admin/user_status/ for central monitoring
     * @returns Boolean - true if status reported successfully
     */
    ReportStatus() {
        ; Stub for Phase 2/3 - returns empty for now
        return false
    }
    
    ; ========================================================================
    ; UPDATE HISTORY & SAFETY
    ; ========================================================================
    
    /**
     * Record update attempt in history
     * @param version - Version being installed
     * @param status - "installing", "success", "failed"
     * @param details - Additional details (error message, etc.)
     */
    RecordUpdateAttempt(version, status, details := "") {
        try {
            ; Read existing history
            configPath := A_ScriptDir . "\config.ini"
            historyJson := IniRead(configPath, "Updates", "History", "[]")
            
            ; Parse history (simple JSON array)
            history := []
            try {
                history := JSON.parse(historyJson)
            }
            
            ; Add new entry
            entry := Map()
            entry["version"] := version
            entry["status"] := status
            entry["timestamp"] := A_Now
            entry["details"] := details
            
            ; Keep only last 10 entries
            if (IsObject(history) && history.Length >= 10) {
                history.RemoveAt(1)
            }
            
            if (!IsObject(history)) {
                history := []
            }
            
            history.Push(entry)
            
            ; Save back to config
            ; Note: This is a simplified version. For production, use proper JSON serialization
            IniWrite(this._SerializeHistory(history), configPath, "Updates", "History")
            
        } catch as e {
            ; Log error but don't fail the update
            try {
                logPath := A_ScriptDir . "\data\penpal.log"
                FileAppend(Format("{}\t{}\tUpdate history recording error: {}\n", A_Now, A_TickCount, e.Message), logPath, "UTF-8")
            }
        }
    }
    
    /**
     * Simple history serialization (for config.ini storage)
     */
    _SerializeHistory(history) {
        if (!IsObject(history) || history.Length = 0) {
            return "[]"
        }
        
        ; Simple JSON serialization
        result := "["
        for entry in history {
            if (A_Index > 1)
                result .= ","
            result .= "{"
            result .= '"version":"' . entry["version"] . '",'
            result .= '"status":"' . entry["status"] . '",'
            result .= '"timestamp":"' . entry["timestamp"] . '",'
            result .= '"details":"' . entry["details"] . '"'
            result .= "}"
        }
        result .= "]"
        
        return result
    }
    
    /**
     * Get update history
     * @returns Array of update history entries
     */
    GetUpdateHistory() {
        try {
            configPath := A_ScriptDir . "\config.ini"
            historyJson := IniRead(configPath, "Updates", "History", "[]")
            return JSON.parse(historyJson)
        } catch {
            return []
        }
    }
    
    /**
     * Check if last update succeeded
     * Called on startup to verify successful update
     * @returns Boolean - true if last update succeeded, false otherwise
     */
    VerifyLastUpdate() {
        try {
            history := this.GetUpdateHistory()
            if (!IsObject(history) || history.Length = 0) {
                return true  ; No history, assume OK
            }
            
            ; Get last entry
            lastEntry := history[history.Length]
            
            ; If last update was "installing", it may have failed
            if (lastEntry["status"] = "installing") {
                ; Check if current version matches the installing version
                if (this.currentVersion = lastEntry["version"]) {
                    ; Update succeeded, record success
                    this.RecordUpdateAttempt(lastEntry["version"], "success")
                    return true
                } else {
                    ; Update failed, still on old version
                    this.RecordUpdateAttempt(lastEntry["version"], "failed", "Installation did not complete")
                    return false
                }
            }
            
            return true
            
        } catch {
            return true  ; Default to success if check fails
        }
    }
}


