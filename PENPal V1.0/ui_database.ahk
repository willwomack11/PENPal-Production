; ui_database.ahk
; Database helpers extracted from ui.ahk, included inside UIHost for cohesion.
; NOTE: 'this' refers to the UIHost instance when included

    InitDatabase(retryAttempt := 0) {
        this.Log("STARTUP: InitDatabase() started (attempt " (retryAttempt + 1) ")")
        local txStarted := false
        local dbOpened := false
        local backupAlreadyDone := false
        local restoredFromBackup := false
        try backupAlreadyDone := this.__dbBackupDone
        
        ; Prevent infinite recursion - max 1 retry after restore
        if (retryAttempt > 1) {
            this.Log("STARTUP: Maximum retry attempts reached, aborting")
            return
        }
        
        ; Check if database file exists, if not attempt restore from backup
        this.dbPath := this.userDataDir . "\PENPal.db"
        if (!FileExist(this.dbPath)) {
            this.Log("STARTUP: Database file not found, attempting to restore from backup")
            if (this._RestoreFromBackup()) {
                this.Log("STARTUP: Database restored from backup successfully")
                restoredFromBackup := true
                ; Notify user
                MsgBox("Your database was restored from a recent backup.`n`nAll your KBAs, Remaps, and PAL items have been recovered!", "Database Restored", "Icon! T3")
            } else {
                this.Log("STARTUP: No backup available or restore failed, will create new database")
            }
        }
        
        try {
            ; Open database
            t := A_TickCount
            this.db := CSQLite()
            this.db.OpenDB(this.dbPath, "W", true)
            dbOpened := true
            this.Log("STARTUP: Database opened in " (A_TickCount - t) "ms")

            ; Enable WAL mode for better concurrency
            t := A_TickCount
            try this.db.Exec("PRAGMA journal_mode=WAL;")
            catch as pragmaErr {
                this.Log("PRAGMA journal_mode=WAL failed: " pragmaErr.Message)
            }
            this.Log("STARTUP: WAL mode set in " (A_TickCount - t) "ms")

            t := A_TickCount
            try this.db.Exec("PRAGMA synchronous=NORMAL;")
            catch as syncErr {
                this.Log("PRAGMA synchronous=NORMAL failed: " syncErr.Message)
            }
            this.Log("STARTUP: Synchronous mode set in " (A_TickCount - t) "ms")

            ; Check database integrity
            t := A_TickCount
            local integrity := ""
            local tb := 0
            try {
                if !this.db.GetTable("PRAGMA integrity_check;", &tb) {
                    integrity := "integrity_check query failed"
                } else {
                    try {
                        local row := tb.Rows[1]
                        integrity := row[1]
                    } catch {
                        integrity := "integrity_check returned unexpected result"
                    }
                }
            } catch as integrityErr {
                integrity := "integrity_check threw: " integrityErr.Message
            }

            if (integrity = "")
                integrity := "integrity_check returned empty result"

            this.Log("STARTUP: Integrity check completed in " (A_TickCount - t) "ms - result: " integrity)

            if (StrLower(integrity) != "ok") {
                this.Log("STARTUP: WARNING - DB integrity check failed: " integrity)
                if (dbOpened && this.db) {
                    try this.db.CloseDB()
                    catch as closeErr {
                        this.Log("DB close after integrity failure failed: " closeErr.Message)
                    }
                }
                this.db := ""
                
                ; Attempt to restore from backup on integrity failure
                if (!restoredFromBackup && retryAttempt = 0) {
                    this.Log("STARTUP: Attempting to restore from backup after integrity check failure")
                    if (this._RestoreFromBackup()) {
                        this.Log("STARTUP: Backup restored, retrying database initialization")
                        ; Notify user
                        MsgBox("Database integrity check failed!`n`nYour database has been restored from a recent backup.`n`nAll your data has been recovered.", "Database Recovered", "Icon! T3")
                        ; Retry initialization after restore (pass retry count to prevent infinite loop)
                        this.InitDatabase(retryAttempt + 1)
                        return
                    } else {
                        this.Log("STARTUP: No backup available to restore from")
                        MsgBox("Database integrity check failed and no backup is available!`n`nA new empty database will be created.", "Database Error", "Icon! T3")
                    }
                }
                return
            }

            ; Create backup on first successful init
            if (!backupAlreadyDone) {
                t := A_TickCount
                local backupSuccess := false
                try backupSuccess := this._CreateDatabaseBackup()
                catch as backupErr {
                    this.Log("STARTUP: Backup routine threw: " backupErr.Message)
                }
                if (backupSuccess)
                    this.__dbBackupDone := true
                this.Log("STARTUP: Backup completed in " (A_TickCount - t) "ms (success=" backupSuccess ")")
            } else {
                this.Log("STARTUP: Backup skipped (already done)")
            }

            ; Create tables and indexes
            t := A_TickCount
            this.db.Exec("BEGIN TRANSACTION")
            txStarted := true
            this.db.Exec("CREATE TABLE IF NOT EXISTS kbas (id TEXT PRIMARY KEY, name TEXT, trigger TEXT NOT NULL, replacement TEXT, action_type TEXT DEFAULT 'text', action_data TEXT, enabled INTEGER DEFAULT 1, use_count INTEGER DEFAULT 0, tags TEXT, notes TEXT, created_at TEXT DEFAULT CURRENT_TIMESTAMP, updated_at TEXT DEFAULT CURRENT_TIMESTAMP, last_used TEXT)")
            this.db.Exec("CREATE TABLE IF NOT EXISTS remaps (id TEXT PRIMARY KEY, name TEXT, source_chord TEXT NOT NULL, target_keys TEXT, action_type TEXT, action_data TEXT, enabled INTEGER DEFAULT 1, use_count INTEGER DEFAULT 0, scope TEXT, tags TEXT, created_at TEXT DEFAULT CURRENT_TIMESTAMP, updated_at TEXT DEFAULT CURRENT_TIMESTAMP)")
            this.db.Exec("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT, updated_at TEXT DEFAULT CURRENT_TIMESTAMP)")
            this.db.Exec("CREATE TABLE IF NOT EXISTS pal_items (id TEXT PRIMARY KEY, type TEXT NOT NULL, name TEXT NOT NULL, primary_value TEXT, metadata TEXT, enabled INTEGER DEFAULT 1, use_count INTEGER DEFAULT 0, last_used TIMESTAMP, created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)")
            
            ; Usage history table for productivity stats
            this.db.Exec("CREATE TABLE IF NOT EXISTS usage_history (id INTEGER PRIMARY KEY AUTOINCREMENT, item_id TEXT NOT NULL, item_type TEXT NOT NULL CHECK(item_type IN ('kba', 'remap', 'pal', 'quickshare')), timestamp INTEGER NOT NULL DEFAULT (strftime('%s', 'now')), trigger_length INTEGER, replacement_length INTEGER, characters_saved INTEGER, estimated_time_saved_ms INTEGER)")
            
            ; Radial Clipboard tables
            this.db.Exec("CREATE TABLE IF NOT EXISTS clipboard_history (slot_number INTEGER PRIMARY KEY, content_type TEXT NOT NULL CHECK(content_type IN ('text', 'formatted_text', 'image', 'file')), content_data BLOB, captured_timestamp INTEGER NOT NULL, size_bytes INTEGER NOT NULL, preview_text TEXT, content_hash TEXT NOT NULL, use_count INTEGER DEFAULT 0, last_used_timestamp INTEGER, created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now')))")
            this.db.Exec("CREATE TABLE IF NOT EXISTS clipboard_stats (id INTEGER PRIMARY KEY AUTOINCREMENT, event_type TEXT NOT NULL CHECK(event_type IN ('capture', 'paste', 'clear', 'menu_open')), slot_number INTEGER, content_type TEXT, timestamp INTEGER NOT NULL DEFAULT (strftime('%s', 'now')))")
            
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_kbas_trigger ON kbas(trigger)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_kbas_enabled ON kbas(enabled)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_remaps_chord ON remaps(source_chord)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_remaps_enabled ON remaps(enabled)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_settings_key ON settings(key)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_pal_items_type ON pal_items(type)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_pal_items_enabled ON pal_items(enabled)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_pal_items_name ON pal_items(name)")
            
            ; Usage history indexes
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_usage_history_timestamp ON usage_history(timestamp DESC)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_usage_history_item ON usage_history(item_id, timestamp DESC)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_usage_history_type ON usage_history(item_type)")
            
            ; Clipboard indexes
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_clipboard_timestamp ON clipboard_history(captured_timestamp DESC)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_clipboard_hash ON clipboard_history(content_hash)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_clipboard_usage ON clipboard_history(use_count DESC)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_stats_timestamp ON clipboard_stats(timestamp DESC)")
            this.db.Exec("CREATE INDEX IF NOT EXISTS idx_stats_event ON clipboard_stats(event_type)")
            this.db.Exec("COMMIT")
            txStarted := false
            this.Log("STARTUP: Tables/indexes created in " (A_TickCount - t) "ms")
            this.Log("STARTUP: DB initialized at: " this.dbPath)
            
            ; Insert PALSearch seed data (only once)
            t := A_TickCount
            this.DB_InsertPALSeedData()
            this.Log("STARTUP: Seed data inserted in " (A_TickCount - t) "ms")
            
            ; Check if welcome sequence should be shown
            ; Trigger only if: no existing user data AND (database was just created OR restored from backup)
            t := A_TickCount
            if (!this._HasUserData() && !restoredFromBackup) {
                this.Log("STARTUP: No user data detected - welcome sequence will be triggered")
                this.shouldShowWelcome := true
            } else {
                this.Log("STARTUP: User data exists or database restored - skipping welcome sequence")
                this.shouldShowWelcome := false
            }
            this.Log("STARTUP: Welcome check completed in " (A_TickCount - t) "ms")
            
            this.Log("STARTUP: InitDatabase() completed successfully")
        } catch as e {
            this.Log("STARTUP: InitDatabase() ERROR - " e.Message)
            if (txStarted) {
                try this.db.Exec("ROLLBACK")
                catch as rollbackErr {
                    this.Log("DB rollback failed: " rollbackErr.Message)
                }
            }
            if (dbOpened && this.db) {
                try this.db.CloseDB()
                catch as closeErr2 {
                    this.Log("DB close after init error failed: " closeErr2.Message)
                }
            }
            this.db := ""
            
            ; Attempt to restore from backup on general initialization error
            if (!restoredFromBackup && retryAttempt = 0) {
                this.Log("STARTUP: Attempting to restore from backup after initialization error")
                if (this._RestoreFromBackup()) {
                    this.Log("STARTUP: Backup restored, retrying database initialization")
                    ; Notify user
                    MsgBox("Database initialization failed!`n`nYour database has been restored from a recent backup.`n`nAll your data has been recovered.", "Database Recovered", "Icon! T3")
                    ; Retry initialization after restore (pass retry count to prevent infinite loop)
                    this.InitDatabase(retryAttempt + 1)
                    return
                } else {
                    this.Log("STARTUP: No backup available to restore from")
                    MsgBox("Database initialization failed and no backup is available!`n`nA new empty database will be created.", "Database Error", "Icon! T3")
                }
            }
            
            ; Non-fatal: UI can still run with empty data stubs
            this.Log("DB init error: " e.Message)
        }
    }

    _CreateDatabaseBackup() {
        this.Log("STARTUP: _CreateDatabaseBackup() started")
        try {
            if (!this.dbPath)
                return false
            if (!DirExist(this.userDataDir))
                return false

            t := A_TickCount
            backupsDir := this.userDataDir . "\backups"
            if !DirExist(backupsDir) {
                try DirCreate(backupsDir)
                catch as dirErr {
                    this.Log("Failed to create backups directory: " dirErr.Message)
                    return false
                }
            }
            this.Log("STARTUP: Backups directory ready in " (A_TickCount - t) "ms")

            ; Use Eastern Time timestamp (YYYYMMDDHHMISS)
            ; Convert UTC to Eastern Time (UTC-5 for EST, UTC-4 for EDT)
            t := A_TickCount
            local nowUtc := A_NowUTC
            while (StrLen(nowUtc) < 14)
                nowUtc := "0" . nowUtc
            
            ; Calculate Eastern Time offset (handle DST)
            local estTime := this._ConvertUTCtoEastern(nowUtc)
            local estStamp := SubStr(estTime, 1, 8) . "_" . SubStr(estTime, 9, 6)
            this.Log("STARTUP: Timestamp generated in " (A_TickCount - t) "ms")

            backupPath := backupsDir . "\PENPal.db." . estStamp

            t := A_TickCount
            try FileCopy(this.dbPath, backupPath, true)
            catch as copyErr {
                this.Log("Database backup failed: " copyErr.Message)
                return false
            }
            this.Log("STARTUP: Database file copied in " (A_TickCount - t) "ms")

            ; Trim to keep only 5 most recent backups
            t := A_TickCount
            try {
                local files := []
                Loop Files, backupsDir . "\*", "F" {
                    local path := A_LoopFileFullPath
                    if (path = this.dbPath)
                        continue
                    if (SubStr(A_LoopFileName, 1, 9) != "PENPal.db")
                        continue
                    local mtime := ""
                    try mtime := FileGetTime(path)
                    catch as timeErr {
                        this.Log("Failed to read backup timestamp: " timeErr.Message)
                        continue
                    }
                    files.Push(Map("path", path, "mtime", mtime))
                }
                
                this.Log("STARTUP: Found " files.Length " backup files")
                
                if (files.Length > 5) {
                    ; Sort files by modification time (oldest first) using bubble sort
                    n := files.Length
                    for i, _ in files {
                        for j, _ in files {
                            if (j < n) {
                                ; Compare current and next element
                                if (files[j]["mtime"] > files[j + 1]["mtime"]) {
                                    ; Swap - oldest should be first
                                    temp := files[j]
                                    files[j] := files[j + 1]
                                    files[j + 1] := temp
                                }
                            }
                        }
                    }
                    
                    ; Delete oldest files until we have only 5
                    deleteCount := files.Length - 5
                    this.Log("STARTUP: Deleting " deleteCount " old backup(s)")
                    
                    deleted := 0
                    for i, fileInfo in files {
                        if (deleted >= deleteCount)
                            break
                        try {
                            FileDelete(fileInfo["path"])
                            deleted++
                        } catch as delErr {
                            this.Log("Failed to delete old backup " fileInfo["path"] ": " delErr.Message)
                        }
                    }
                    
                    this.Log("STARTUP: Backup cleanup: deleted " deleted " file(s)")
                }
            } catch as trimErr {
                this.Log("STARTUP: Backup trimming failed: " trimErr.Message)
            }
            this.Log("STARTUP: Backup trimming completed in " (A_TickCount - t) "ms")

            this.Log("STARTUP: _CreateDatabaseBackup() completed successfully")
            return true
        } catch as e {
            this.Log("STARTUP: _CreateDatabaseBackup() ERROR - " e.Message)
            return false
        }
    }
    
    _ConvertUTCtoEastern(utcTimeStr) {
        ; Convert UTC timestamp (YYYYMMDDHHMISS) to Eastern Time
        ; Eastern Time is UTC-5 (EST) or UTC-4 (EDT) depending on DST
        try {
            ; Parse the UTC timestamp
            year := SubStr(utcTimeStr, 1, 4)
            month := SubStr(utcTimeStr, 5, 2)
            day := SubStr(utcTimeStr, 7, 2)
            hour := SubStr(utcTimeStr, 9, 2)
            minute := SubStr(utcTimeStr, 11, 2)
            second := SubStr(utcTimeStr, 13, 2)
            
            ; Format as YYYYMMDDHHMISS for DateAdd
            utcFormatted := year month day hour minute second
            
            ; Determine if DST is in effect for Eastern Time
            ; DST typically: 2nd Sunday in March to 1st Sunday in November
            ; For simplicity, approximate: March-October = EDT (-4), November-February = EST (-5)
            monthNum := Integer(month)
            offsetHours := -5  ; Default to EST
            
            ; Rough DST check (March through October use EDT)
            if (monthNum >= 3 && monthNum <= 10) {
                offsetHours := -4  ; EDT
            }
            
            ; Use DateAdd to subtract hours (convert to Eastern Time)
            easternTime := DateAdd(utcFormatted, offsetHours, "Hours")
            
            return easternTime
        } catch as e {
            ; If conversion fails, return original UTC time
            this.Log("UTC to Eastern conversion error: " e.Message)
            return utcTimeStr
        }
    }

    _GetMostRecentBackup() {
        ; Find and return the path to the most recent backup file
        this.Log("STARTUP: _GetMostRecentBackup() started")
        try {
            if (!this.userDataDir)
                return ""
            
            backupsDir := this.userDataDir . "\backups"
            if (!DirExist(backupsDir)) {
                this.Log("STARTUP: Backups directory does not exist")
                return ""
            }
            
            local files := []
            Loop Files, backupsDir . "\*", "F" {
                local path := A_LoopFileFullPath
                ; Only consider PENPal.db backup files
                if (SubStr(A_LoopFileName, 1, 9) != "PENPal.db")
                    continue
                ; Skip the base filename without timestamp
                if (A_LoopFileName = "PENPal.db")
                    continue
                    
                local mtime := ""
                try mtime := FileGetTime(path)
                catch as timeErr {
                    this.Log("Failed to read backup timestamp: " timeErr.Message)
                    continue
                }
                files.Push(Map("path", path, "mtime", mtime))
            }
            
            if (files.Length = 0) {
                this.Log("STARTUP: No backup files found")
                return ""
            }
            
            this.Log("STARTUP: Found " files.Length " backup file(s)")
            
            ; Sort files by modification time (newest first) using bubble sort
            n := files.Length
            if (n > 1) {
                Loop n - 1 {
                    outerIndex := A_Index
                    Loop n - outerIndex {
                        innerIndex := A_Index
                        ; Compare current and next element
                        if (files[innerIndex]["mtime"] < files[innerIndex + 1]["mtime"]) {
                            ; Swap - newest should be first
                            temp := files[innerIndex]
                            files[innerIndex] := files[innerIndex + 1]
                            files[innerIndex + 1] := temp
                        }
                    }
                }
            }
            
            ; Return the most recent (first after sorting)
            mostRecent := files[1]["path"]
            this.Log("STARTUP: Most recent backup: " mostRecent)
            return mostRecent
            
        } catch as e {
            this.Log("STARTUP: _GetMostRecentBackup() ERROR - " e.Message)
            return ""
        }
    }

    _RestoreFromBackup() {
        ; Restore database from the most recent backup file
        this.Log("STARTUP: _RestoreFromBackup() started")
        try {
            ; Find most recent backup
            backupPath := this._GetMostRecentBackup()
            if (backupPath = "" || !FileExist(backupPath)) {
                this.Log("STARTUP: No valid backup found to restore from")
                return false
            }
            
            this.Log("STARTUP: Attempting to restore from backup: " backupPath)
            
            ; Close current database connection if open
            if (this.db) {
                try this.db.CloseDB()
                catch as closeErr {
                    this.Log("Warning: Error closing database before restore: " closeErr.Message)
                }
                this.db := ""
            }
            
            ; Delete corrupted database file if it exists
            if (FileExist(this.dbPath)) {
                try {
                    FileDelete(this.dbPath)
                    this.Log("STARTUP: Deleted corrupted database file")
                } catch as delErr {
                    this.Log("STARTUP: Failed to delete corrupted database: " delErr.Message)
                    return false
                }
            }
            
            ; Copy backup to main database location
            try {
                FileCopy(backupPath, this.dbPath, true)
                this.Log("STARTUP: Successfully restored database from backup")
                return true
            } catch as copyErr {
                this.Log("STARTUP: Failed to copy backup file: " copyErr.Message)
                return false
            }
            
        } catch as e {
            this.Log("STARTUP: _RestoreFromBackup() ERROR - " e.Message)
            return false
        }
    }

    _Select(sql, cols := "") {
        try {
            if !this.db
                return []
            local TB := 0
            if !this.db.GetTable(sql, &TB) {
                this.Log("Select failed (GetTable returned false): " sql)
                return []
            }
            rows := []
            if (!IsSet(cols) || cols = "") {
                for r in TB.Rows {
                    rows.Push(r)
                }
                return rows
            }
            for r in TB.Rows {
                obj := Map()
                i := 0
                for _, name in cols {
                    i += 1
                    ; GetTable already returns AHK strings, no StrGet needed
                    ; Handle NULL/empty values gracefully
                    val := ""
                    if (r.Length >= i) {
                        val := r[i]
                        ; Ensure we have a string (handle NULL as empty string)
                        if (val = "")
                            val := ""
                        else if (!IsObject(val))
                            val := String(val)
                    }
                    obj[name] := val
                }
                rows.Push(obj)
            }
            return rows
        } catch as e {
            this.Log("Select threw exception: " e.Message " | SQL: " sql)
            return []
        }
    }

    _Scalar(sql, def := 0) {
        try {
            vals := this._Select(sql, ["v"])
            if (vals.Length && vals[1].Has("v"))
                return vals[1]["v"]
            return def
        } catch {
            return def
        }
    }

    DB_ListKBAs() {
        try {
            if !this.db
                return this._OkObj([])
            rows := this._Select(
                "SELECT id, trigger, replacement, tags, use_count FROM kbas WHERE enabled = 1 ORDER BY trigger COLLATE NOCASE ASC",
                ["id","trigger","replacement","tags","use_count"]
            )
            return this._OkObj(rows)
        } catch as e {
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_SaveKBA(kba, skipDuplicateCheck := false) {
        try {
            if !this.db
                return this._ErrObj("E_DB", "Database not available")
            if (!IsObject(kba))
                return this._ErrObj("E_ARGS", "Invalid saveKBA payload")
            id := this._SafeGet(kba, "id")
            isNew := !id
            if (!id)
                id := "kba_" . A_NowUTC . SubStr(A_TickCount, -3)
            trg := this._SafeGet(kba, "trigger")
            rep := this._SafeGet(kba, "replacement")
            atype := this._SafeGet(kba, "action_type", "text")
            tags := this._SafeGet(kba, "tags", "")
            enabled := this._SafeGet(kba, "enabled", 1)
            
            ; Trim whitespace from trigger
            trg := Trim(trg)
            
            ; Normalize enabled to integer (1 or 0)
            if (enabled = "" || enabled = "0" || enabled = 0 || enabled = false)
                enabled := 0
            else
                enabled := 1
            
            ; Build action_data after normalizing trigger
            adata := this._BuildMultilineHotstring(trg, rep)
            
            if (trg = "")
                return this._ErrObj("E_ARGS", "Trigger is required")
            
            ; Check for duplicate triggers (unless skipped for imports)
            if (!skipDuplicateCheck) {
                duplicateRows := this._Select(
                    Format("SELECT id, trigger, replacement FROM kbas WHERE trigger = {1} AND id != {2}", 
                    this._Q(trg), this._Q(id)),
                    ["id", "trigger", "replacement"]
                )
                if (duplicateRows.Length > 0) {
                    existing := duplicateRows[1]
                    existingRep := existing.Has("replacement") ? existing["replacement"] : ""
                    ; Truncate replacement preview to 50 chars
                    if (StrLen(existingRep) > 50)
                        existingRep := SubStr(existingRep, 1, 50) . "..."
                    
                    this.Log("Duplicate KBA trigger detected: " trg " (existing id=" existing["id"] ")")
                    return Map(
                        "ok", false,
                        "error", Map(
                            "code", "E_DUPLICATE_TRIGGER",
                            "message", "A KBA with this trigger already exists",
                            "existing", Map(
                                "id", existing.Has("id") ? existing["id"] : "",
                                "trigger", existing.Has("trigger") ? existing["trigger"] : "",
                                "replacement", existingRep
                            )
                        )
                    )
                }
            }
            
            ; Check if we're updating an existing KBA and get old trigger
            oldTrigger := ""
            if (!isNew) {
                rows := this._Select(Format("SELECT trigger FROM kbas WHERE id = {1}", this._Q(id)), ["trigger"])
                if (rows.Length && rows[1].Has("trigger"))
                    oldTrigger := rows[1]["trigger"]
            }
            
            ; Save to database
            sql := Format(
                "INSERT OR REPLACE INTO kbas (id, trigger, replacement, action_type, action_data, enabled, tags, updated_at) VALUES ({1},{2},{3},{4},{5},{6},{7},CURRENT_TIMESTAMP)",
                this._Q(id), this._Q(trg), this._Q(rep), this._Q(atype), this._Q(adata), enabled, this._Q(tags)
            )
            this.db.Exec(sql)
            this.Log("Saved KBA to DB: id=" id " trigger=" trg " enabled=" enabled " isNew=" isNew)
            
            ; Use incremental registration - only update this specific KBA
            if (oldTrigger != "" && oldTrigger != trg) {
                ; Trigger changed - unregister the old one
                this.Log("Trigger changed from '" oldTrigger "' to '" trg "' - unregistering old")
                this._UnregisterSingleKBA(oldTrigger)
            }
            
            ; Register or update the current KBA
            if (enabled = 1 && trg != "") {
                this.Log("Calling _RegisterSingleKBA for enabled KBA: trigger=" trg)
                result := this._RegisterSingleKBA(id, trg, rep, 1)
                this.Log("_RegisterSingleKBA result: " (result ? "SUCCESS" : "FAILED"))
                
                ; Update KBAManager
                if (this.kbaManager) {
                    kbaResult := this.kbaManager.Update(id, trg, rep)
                    this.Log("KBAManager.Update result: " (kbaResult ? "SUCCESS" : "FAILED"))
                }
            } else if (trg != "") {
                ; Disabled - make sure it's unregistered
                this.Log("KBA is disabled, unregistering: trigger=" trg)
                this._UnregisterSingleKBA(trg)
                
                ; Remove from KBAManager
                if (this.kbaManager) {
                    this.kbaManager.Delete(id)
                    this.Log("Removed from KBAManager (disabled)")
                }
            } else {
                this.Log("WARNING: KBA saved but trigger is empty or enabled=" enabled)
            }
            
            RpcDispatcher._Emit("kbas.changed", Map())
            RpcDispatcher._Emit("stats.updated", Map())
            return this._OkObj(Map("id", id))
        } catch as e {
            this.Log("SaveKBA error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_ToggleKBA(id) {
        try {
            if !this.db
                return this._ErrObj("E_DB", "Database not available")
            
            ; Get current state and trigger
            rows := this._Select(Format("SELECT trigger, replacement, enabled FROM kbas WHERE id = {1}", this._Q(id)), ["trigger", "replacement", "enabled"])
            if (!rows.Length)
                return this._ErrObj("E_DB", "KBA not found")
            
            trigger := rows[1].Has("trigger") ? rows[1]["trigger"] : ""
            replacement := rows[1].Has("replacement") ? rows[1]["replacement"] : ""
            currentEnabled := rows[1].Has("enabled") ? rows[1]["enabled"] : "1"
            
            ; Toggle in database
            this.db.Exec(Format("UPDATE kbas SET enabled = CASE enabled WHEN 1 THEN 0 ELSE 1 END, updated_at = CURRENT_TIMESTAMP WHERE id = {1}", this._Q(id)))
            
            ; Use incremental registration - only toggle this specific KBA
            if (trigger != "") {
                if (currentEnabled = "1") {
                    ; Disabling - unregister it
                    this._UnregisterSingleKBA(trigger)
                    
                    ; Remove from KBAManager
                    if (this.kbaManager) {
                        this.kbaManager.Delete(id)
                        this.Log("Removed from KBAManager (toggled off)")
                    }
                } else {
                    ; Enabling - register it
                    this._RegisterSingleKBA(id, trigger, replacement, 1)
                    
                    ; Add to KBAManager
                    if (this.kbaManager) {
                        kbaResult := this.kbaManager.Update(id, trigger, replacement)
                        this.Log("KBAManager.Update result: " (kbaResult ? "SUCCESS" : "FAILED"))
                    }
                }
            }
            
            RpcDispatcher._Emit("kbas.changed", Map())
            RpcDispatcher._Emit("stats.updated", Map())
            return this._OkObj()
        } catch as e {
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_DeleteKBA(id) {
        try {
            if !this.db
                return this._ErrObj("E_DB", "Database not available")
            
            ; Get the trigger before deleting so we can unregister it
            trigger := ""
            rows := this._Select(Format("SELECT trigger FROM kbas WHERE id = {1}", this._Q(id)), ["trigger"])
            if (rows.Length && rows[1].Has("trigger"))
                trigger := rows[1]["trigger"]
            
            ; Delete from database
            this.db.Exec(Format("DELETE FROM kbas WHERE id = {1}", this._Q(id)))
            
            ; Remove from KBAManager
            if (this.kbaManager) {
                this.kbaManager.Delete(id)
                this.Log("Removed from KBAManager (deleted)")
            }
            
            ; Critical fix for duplicates: Check if there's another KBA with the same trigger
            if (trigger != "") {
                this.Log("DB_DeleteKBA: Checking for remaining duplicates with trigger=" trigger)
                
                ; First unregister the current hotstring
                unregResult := this._UnregisterSingleKBA(trigger)
                this.Log("DB_DeleteKBA: Unregister result=" (unregResult ? "SUCCESS" : "NOT_FOUND"))
                
                ; Small delay to ensure unregister is processed
                Sleep(15)
                
                ; Check if there's another enabled KBA with this trigger
                remainingRows := this._Select(
                    Format("SELECT id, trigger, replacement FROM kbas WHERE trigger = {1} AND enabled = 1 LIMIT 1", this._Q(trigger)),
                    ["id", "trigger", "replacement"]
                )
                
                this.Log("DB_DeleteKBA: Found " remainingRows.Length " remaining KBA(s) with trigger=" trigger)
                
                ; If there's a remaining KBA with this trigger, register it
                if (remainingRows.Length > 0) {
                    remainingId := remainingRows[1].Has("id") ? remainingRows[1]["id"] : ""
                    remainingTrigger := remainingRows[1].Has("trigger") ? remainingRows[1]["trigger"] : ""
                    remainingReplacement := remainingRows[1].Has("replacement") ? remainingRows[1]["replacement"] : ""
                    
                    if (remainingId != "" && remainingTrigger != "") {
                        this.Log("DB_DeleteKBA: Re-registering remaining duplicate KBA: id=" remainingId " trigger=" remainingTrigger " replacement_len=" StrLen(remainingReplacement))
                        regResult := this._RegisterSingleKBA(remainingId, remainingTrigger, remainingReplacement, 1)
                        this.Log("DB_DeleteKBA: Re-registration result=" (regResult ? "SUCCESS" : "FAILED"))
                    } else {
                        this.Log("DB_DeleteKBA: Remaining KBA has empty id or trigger, skipping re-registration")
                    }
                } else {
                    this.Log("DB_DeleteKBA: No remaining duplicates found, hotstring fully unregistered")
                }
            }
            
            RpcDispatcher._Emit("kbas.changed", Map())
            RpcDispatcher._Emit("stats.updated", Map())
            return this._OkObj()
        } catch as e {
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_ListRemaps() {
        try {
            if !this.db
                return this._OkObj([])
            ; Return ALL remaps, not just enabled ones - user can see and toggle them in UI
            rows := this._Select(
                "SELECT id, name, source_chord, target_keys, action_type, action_data, enabled, tags, use_count FROM remaps ORDER BY source_chord COLLATE NOCASE ASC",
                ["id","name","source_chord","target_keys","action_type","action_data","enabled","tags","use_count"]
            )
            this.Log("DB_ListRemaps returned " rows.Length " remaps")
            return this._OkObj(rows)
        } catch as e {
            this.Log("DB_ListRemaps error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_SaveRemap(remap) {
        try {
            if !this.db
                return this._ErrObj("E_DB", "Database not available")
            id := this._SafeGet(remap, "id")
            this.Log("DB_SaveRemap received id=" (id ? "'" id "'" : "(EMPTY/FALSE)") " type=" Type(id) " length=" StrLen(id))
            ; Check if ID is actually valid (not empty, not just whitespace)
            local trimmedId := ""
            if (id)
                trimmedId := RegExReplace(String(id), "^\s+|\s+$", "")
            isNew := (!id || id = "" || trimmedId = "")
            if (isNew) {
                id := "remap_" . A_NowUTC . SubStr(A_TickCount, -3)
                this.Log("Generated new ID: " id)
            } else {
                this.Log("Using existing ID for UPDATE: " id)
            }
            name := this._SafeGet(remap, "name", "Custom Remap")
            src := this._SafeGet(remap, "source_chord")
            tgt := this._SafeGet(remap, "target_keys")
            atype := this._SafeGet(remap, "action_type")
            adata := this._SafeGet(remap, "action_data")
            tags := this._SafeGet(remap, "tags", "")
            enabled := this._SafeGet(remap, "enabled", 1)
            ; Use count: 0 for new/modified remaps (explicitly passed from UI), otherwise preserve existing
            useCount := this._SafeGet(remap, "use_count", 0)
            
            ; Normalize enabled to integer (1 or 0)
            if (enabled = "" || enabled = "0" || enabled = 0 || enabled = false)
                enabled := 0
            else
                enabled := 1
            
            ; Ensure use_count is an integer
            if (useCount = "" || !IsNumber(useCount))
                useCount := 0
            else
                useCount := Integer(useCount)
            
            ; Check for duplicate source chords
            if (src != "") {
                duplicateRows := this._Select(
                    Format("SELECT id, name, source_chord, target_keys, action_type, action_data FROM remaps WHERE source_chord = {1} AND id != {2}",
                    this._Q(src), this._Q(id)),
                    ["id", "name", "source_chord", "target_keys", "action_type", "action_data"]
                )
                if (duplicateRows.Length > 0) {
                    existing := duplicateRows[1]
                    existingName := existing.Has("name") ? existing["name"] : "Custom Remap"
                    existingAction := ""
                    
                    ; Build action description
                    if (existing.Has("action_type") && existing["action_type"] != "") {
                        if (existing["action_type"] = "app")
                            existingAction := "opens " . (existing.Has("action_data") ? existing["action_data"] : "application")
                        else if (existing["action_type"] = "url")
                            existingAction := "opens " . (existing.Has("action_data") ? existing["action_data"] : "URL")
                        else
                            existingAction := existing["action_type"]
                    } else if (existing.Has("target_keys") && existing["target_keys"] != "") {
                        existingAction := "sends " . existing["target_keys"]
                    }
                    
                    this.Log("Duplicate remap chord detected: " src " (existing id=" existing["id"] ")")
                    return Map(
                        "ok", false,
                        "error", Map(
                            "code", "E_DUPLICATE_CHORD",
                            "message", "A remap with this chord already exists",
                            "existing", Map(
                                "id", existing.Has("id") ? existing["id"] : "",
                                "name", existingName,
                                "source_chord", existing.Has("source_chord") ? existing["source_chord"] : "",
                                "action", existingAction
                            )
                        )
                    )
                }
            }
            
            this.db.Exec(Format(
                "INSERT OR REPLACE INTO remaps (id, name, source_chord, target_keys, action_type, action_data, enabled, tags, use_count, updated_at) VALUES ({1},{2},{3},{4},{5},{6},{7},{8},{9},CURRENT_TIMESTAMP)",
                this._Q(id), this._Q(name), this._Q(src), this._Q(tgt), this._Q(atype), this._Q(adata), enabled, this._Q(tags), useCount
            ))
            
            this.Log("Saved remap" (isNew ? " (NEW)" : " (UPDATE)") " id=" id " name=" name " src=" src " action=" atype " data=" adata " enabled=" enabled " use_count=" useCount)
            
            ; Use incremental registration - only update this specific remap
            if (enabled = 1 && src != "") {
                ; Build row data for registration
                remapRow := Map(
                    "id", id,
                    "source_chord", src,
                    "target_keys", tgt,
                    "action_type", atype,
                    "action_data", adata
                )
                this._RegisterSingleRemap(id, src, remapRow, 1)
            } else if (src != "") {
                ; Disabled - make sure it's unregistered
                this._UnregisterSingleRemap(src)
            }
            
            ; Emit events AFTER database save and registration are complete
            RpcDispatcher._Emit("remaps.changed", Map())
            RpcDispatcher._Emit("stats.updated", Map())
            return this._OkObj(Map("id", id))
        } catch as e {
            this.Log("SaveRemap error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }


    DB_ToggleRemap(id) {
        try {
            if !this.db
                return this._ErrObj("E_DB", "Database not available")
            
            ; Get current state before toggling
            rows := this._Select(Format("SELECT source_chord, target_keys, action_type, action_data, enabled FROM remaps WHERE id = {1}", this._Q(id)), ["source_chord", "target_keys", "action_type", "action_data", "enabled"])
            if (!rows.Length)
                return this._ErrObj("E_DB", "Remap not found")
            
            sourceChord := rows[1].Has("source_chord") ? rows[1]["source_chord"] : ""
            targetKeys := rows[1].Has("target_keys") ? rows[1]["target_keys"] : ""
            actionType := rows[1].Has("action_type") ? rows[1]["action_type"] : ""
            actionData := rows[1].Has("action_data") ? rows[1]["action_data"] : ""
            currentEnabled := rows[1].Has("enabled") ? rows[1]["enabled"] : "1"
            
            ; Toggle in database
            this.db.Exec(Format("UPDATE remaps SET enabled = CASE enabled WHEN 1 THEN 0 ELSE 1 END, updated_at = CURRENT_TIMESTAMP WHERE id = {1}", this._Q(id)))
            
            ; Use incremental registration - only toggle this specific remap
            if (sourceChord != "") {
                if (currentEnabled = "1") {
                    ; Disabling - unregister it
                    this._UnregisterSingleRemap(sourceChord)
                } else {
                    ; Enabling - register it
                    remapRow := Map(
                        "id", id,
                        "source_chord", sourceChord,
                        "target_keys", targetKeys,
                        "action_type", actionType,
                        "action_data", actionData
                    )
                    this._RegisterSingleRemap(id, sourceChord, remapRow, 1)
                }
            }
            
            RpcDispatcher._Emit("remaps.changed", Map())
            RpcDispatcher._Emit("stats.updated", Map())
            return this._OkObj()
        } catch as e {
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_DeleteRemap(id) {
        try {
            if !this.db
                return this._ErrObj("E_DB", "Database not available")
            
            ; Get the source_chord before deleting so we can unregister it
            sourceChord := ""
            rows := this._Select(Format("SELECT source_chord FROM remaps WHERE id = {1}", this._Q(id)), ["source_chord"])
            if (rows.Length && rows[1].Has("source_chord"))
                sourceChord := rows[1]["source_chord"]
            
            ; Delete from database
            this.db.Exec(Format("DELETE FROM remaps WHERE id = {1}", this._Q(id)))
            
            ; Use incremental unregistration - only remove this specific remap
            if (sourceChord != "") {
                this._UnregisterSingleRemap(sourceChord)
            }
            
            RpcDispatcher._Emit("remaps.changed", Map())
            RpcDispatcher._Emit("stats.updated", Map())
            return this._OkObj()
        } catch as e {
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_GetStats(range := "") {
        try {
            if (!this.db)
                return this._OkObj(Map())
            
            ; Calculate time filter based on range
            timeFilter := ""
            if (range = "today") {
                timeFilter := " AND timestamp >= strftime('%s', 'now', 'start of day')"
            } else if (range = "week") {
                timeFilter := " AND timestamp >= strftime('%s', 'now', '-7 days')"
            } else if (range = "month") {
                timeFilter := " AND timestamp >= strftime('%s', 'now', '-30 days')"
            }
            ; "all" or empty = no filter
            
            ; Basic counts
            kbaTotal := this._Scalar("SELECT COUNT(*) FROM kbas WHERE enabled = 1", 0)
            remapTotal := this._Scalar("SELECT COUNT(*) FROM remaps WHERE enabled = 1", 0)
            palTotal := this._Scalar("SELECT COUNT(*) FROM pal_items WHERE enabled = 1", 0)
            
            ; Usage counts from history
            kbaUsageCount := this._Scalar("SELECT COUNT(*) FROM usage_history WHERE item_type = 'kba'" . timeFilter, 0)
            remapUsageCount := this._Scalar("SELECT COUNT(*) FROM usage_history WHERE item_type = 'remap'" . timeFilter, 0)
            palUsageCount := this._Scalar("SELECT COUNT(*) FROM usage_history WHERE item_type = 'pal'" . timeFilter, 0)
            quickshareCount := this._Scalar("SELECT COUNT(*) FROM usage_history WHERE item_type = 'quickshare'" . timeFilter, 0)
            
            ; Productivity metrics
            totalCharsSaved := this._Scalar("SELECT COALESCE(SUM(characters_saved), 0) FROM usage_history WHERE item_type = 'kba'" . timeFilter, 0)
            totalTimeSavedMs := this._Scalar("SELECT COALESCE(SUM(estimated_time_saved_ms), 0) FROM usage_history" . timeFilter, 0)
            
            ; Convert to minutes and hours for easier display
            totalTimeSavedMinutes := Round(totalTimeSavedMs / 60000, 1)
            totalTimeSavedHours := Round(totalTimeSavedMs / 3600000, 2)
            
            ; Top 5 most productive items by time saved
            topItemsQuery := "SELECT item_id, item_type, SUM(estimated_time_saved_ms) as total_time_saved, COUNT(*) as usage_count FROM usage_history" . timeFilter . " GROUP BY item_id ORDER BY total_time_saved DESC LIMIT 5"
            topItemsRows := this._Select(topItemsQuery, ["item_id", "item_type", "total_time_saved", "usage_count"])
            
            ; Enrich top items with names
            topItems := []
            for item in topItemsRows {
                itemId := item.Has("item_id") ? item["item_id"] : ""
                itemType := item.Has("item_type") ? item["item_type"] : ""
                timeSaved := item.Has("total_time_saved") ? item["total_time_saved"] : 0
                usageCount := item.Has("usage_count") ? item["usage_count"] : 0
                
                ; Get name from appropriate table
                itemName := "Unknown"
                if (itemType = "kba") {
                    itemName := this._Scalar("SELECT trigger FROM kbas WHERE id = " . this._Q(itemId), "Unknown")
                } else if (itemType = "remap") {
                    itemName := this._Scalar("SELECT COALESCE(name, source_chord) FROM remaps WHERE id = " . this._Q(itemId), "Unknown")
                } else if (itemType = "pal") {
                    itemName := this._Scalar("SELECT name FROM pal_items WHERE id = " . this._Q(itemId), "Unknown")
                } else if (itemType = "quickshare") {
                    itemName := "Quick Share"
                }
                
                topItems.Push(Map(
                    "id", itemId,
                    "type", itemType,
                    "name", itemName,
                    "time_saved_ms", timeSaved,
                    "usage_count", usageCount
                ))
            }
            
            ; Build result map
            result := Map(
                "kba_total", kbaTotal,
                "remap_total", remapTotal,
                "pal_total", palTotal,
                "kba_usage_count", kbaUsageCount,
                "remap_usage_count", remapUsageCount,
                "pal_usage_count", palUsageCount,
                "quickshare_count", quickshareCount,
                "total_chars_saved", totalCharsSaved,
                "total_time_saved_ms", totalTimeSavedMs,
                "total_time_saved_minutes", totalTimeSavedMinutes,
                "total_time_saved_hours", totalTimeSavedHours,
                "top_items", topItems,
                "range", range
            )
            
            return this._OkObj(result)
        } catch as e {
            this.Log("DB_GetStats error: " . e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    ;==========================================================================
    ; PALSearch Database Methods
    ;==========================================================================

    DB_ListPALItems(includeDisabled := false) {
        try {
            if (!this.db)
                return this._OkObj([])
            
            ; Build WHERE clause - PALSearch needs only enabled, PAL tab UI needs all
            whereClause := includeDisabled ? "" : "WHERE enabled = 1 "
            
            ; Use _Select helper which properly handles NULL values
            rows := this._Select(
                "SELECT id, type, name, "
                . "IFNULL(primary_value, '') AS primary_value, "
                . "IFNULL(metadata, '') AS metadata, "
                . "IFNULL(enabled, 1) AS enabled, "
                . "IFNULL(use_count, 0) AS use_count, "
                . "IFNULL(last_used, '') AS last_used, "
                . "IFNULL(created_at, '') AS created_at, "
                . "IFNULL(updated_at, '') AS updated_at "
                . "FROM pal_items " . whereClause . "ORDER BY use_count DESC, name ASC",
                ["id", "type", "name", "primary_value", "metadata", "enabled", "use_count", "last_used", "created_at", "updated_at"]
            )
            
            this.Log("DB_ListPALItems returned " rows.Length " items (includeDisabled=" . includeDisabled . ")")
            return this._OkObj(rows)
        } catch as e {
            this.Log("DB_ListPALItems error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_SavePALItem(id, type, name, primary_value, metadata := "", enabled := 1) {
        try {
            if (!this.db)
                return this._ErrObj("E_DB", "No database connection")
            
            ; Generate ID if empty
            if (!id || id = "")
                id := type "-" A_TickCount
            
            ; Trim and normalize for comparison
            primary_value := Trim(primary_value)
            type := Trim(type)
            name := Trim(name)
            
            ; Ensure enabled is 0 or 1
            enabled := enabled ? 1 : 0
            
            ; Check for duplicate name (case-insensitive)
            if (name != "") {
                duplicateNameRows := this._Select(
                    Format("SELECT id, type, name, primary_value FROM pal_items WHERE LOWER(name) = LOWER({1}) AND id != {2}",
                    this._Q(name), this._Q(id)),
                    ["id", "type", "name", "primary_value"]
                )
                if (duplicateNameRows.Length > 0) {
                    existing := duplicateNameRows[1]
                    this.Log("Duplicate PAL name detected: " name " (existing id=" existing["id"] ")")
                    return Map(
                        "ok", false,
                        "error", Map(
                            "code", "E_DUPLICATE_PAL_NAME",
                            "message", "A PAL item with this name already exists",
                            "existing", Map(
                                "id", existing.Has("id") ? existing["id"] : "",
                                "type", existing.Has("type") ? existing["type"] : "",
                                "name", existing.Has("name") ? existing["name"] : "",
                                "primary_value", existing.Has("primary_value") ? existing["primary_value"] : ""
                            )
                        )
                    )
                }
            }
            
            ; Check for duplicate type + primary_value combination (case-insensitive for apps/urls)
            if (type != "" && primary_value != "") {
                duplicateRows := this._Select(
                    Format("SELECT id, type, name, primary_value FROM pal_items WHERE type = {1} AND LOWER(primary_value) = LOWER({2}) AND id != {3}",
                    this._Q(type), this._Q(primary_value), this._Q(id)),
                    ["id", "type", "name", "primary_value"]
                )
                if (duplicateRows.Length > 0) {
                    existing := duplicateRows[1]
                    existingName := existing.Has("name") ? existing["name"] : ""
                    existingType := existing.Has("type") ? existing["type"] : type
                    existingValue := existing.Has("primary_value") ? existing["primary_value"] : primary_value
                    
                    ; Format type label
                    typeLabel := existingType
                    if (existingType = "jw")
                        typeLabel := "Jumpword"
                    else if (existingType = "app")
                        typeLabel := "Application"
                    else if (existingType = "url")
                        typeLabel := "URL"
                    else if (existingType = "form")
                        typeLabel := "Form"
                    else if (existingType = "dept")
                        typeLabel := "Department"
                    else if (existingType = "pal")
                        typeLabel := "PAL Action"
                    
                    this.Log("Duplicate PAL item detected: type=" type " value=" primary_value " (existing id=" existing["id"] ")")
                    return Map(
                        "ok", false,
                        "error", Map(
                            "code", "E_DUPLICATE_PAL",
                            "message", "A PAL item with this value already exists",
                            "existing", Map(
                                "id", existing.Has("id") ? existing["id"] : "",
                                "type", existingType,
                                "type_label", typeLabel,
                                "name", existingName,
                                "primary_value", existingValue
                            )
                        )
                    )
                }
            }
            
            ; INSERT OR REPLACE pattern - preserve use_count but update enabled
            ; Use Format() with _Q() to properly escape values (same pattern as KBAs)
            sql := Format(
                "INSERT OR REPLACE INTO pal_items (id, type, name, primary_value, metadata, enabled, use_count, updated_at) VALUES ({1},{2},{3},{4},{5},{6},COALESCE((SELECT use_count FROM pal_items WHERE id = {1}), 0),CURRENT_TIMESTAMP)",
                this._Q(id), this._Q(type), this._Q(name), this._Q(primary_value), this._Q(metadata), enabled
            )
            this.db.Exec(sql)
            
            this.Log("DB_SavePALItem saved: id=" id " type=" type " name=" name " enabled=" enabled)
            return this._OkObj(Map("id", id))
        } catch as e {
            this.Log("DB_SavePALItem error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_DeletePALItem(id) {
        try {
            if (!this.db)
                return this._ErrObj("E_DB", "No database connection")
            
            ; Hard delete - actually remove the row from the database
            this.db.Exec(Format("DELETE FROM pal_items WHERE id = {1}", this._Q(id)))
            
            this.Log("DB_DeletePALItem: deleted id=" id)
            return this._OkObj()
        } catch as e {
            this.Log("DB_DeletePALItem error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_TogglePALItem(id) {
        try {
            if (!this.db)
                return this._ErrObj("E_DB", "No database connection")
            
            ; Get current state
            rows := this._Select("SELECT enabled FROM pal_items WHERE id = " this._Q(id), ["enabled"])
            if (!rows.Length)
                return this._ErrObj("E_DB", "PAL item not found")
            
            ; Toggle in database
            this.db.Exec(Format("UPDATE pal_items SET enabled = CASE enabled WHEN 1 THEN 0 ELSE 1 END, updated_at = CURRENT_TIMESTAMP WHERE id = {1}", this._Q(id)))
            
            this.Log("DB_TogglePALItem: toggled id=" id)
            return this._OkObj()
        } catch as e {
            this.Log("DB_TogglePALItem error: " e.Message)
            return this._ErrObj("E_DB", e.Message)
        }
    }

    DB_UpdatePALUsage(id) {
        try {
            if (!this.db)
                return
            
            this.db.Exec(Format("UPDATE pal_items SET use_count = use_count + 1, last_used = CURRENT_TIMESTAMP WHERE id = {1}", this._Q(id)))
            
            ; Log to usage_history for productivity stats
            ; PALSearch time savings - conservative estimate: 4 seconds average
            timeSavedMs := 4000
            this.db.Exec(Format("INSERT INTO usage_history (item_id, item_type, trigger_length, replacement_length, characters_saved, estimated_time_saved_ms) VALUES ({1}, 'pal', 0, 0, 0, {2})", 
                this._Q(id), timeSavedMs))
            
            this.Log("DB_UpdatePALUsage: incremented use_count for id=" id)
            RpcDispatcher._Emit("stats.updated", Map())
        } catch as e {
            this.Log("DB_UpdatePALUsage error: " e.Message)
        }
    }

    _HasUserData() {
        ; Check if database has any user-created data (not just seed data)
        ; Returns true if user has created KBAs, Remaps, or custom PAL items
        try {
            if (!this.db)
                return false
            
            ; Check for any KBAs
            kbaCount := this._Scalar("SELECT COUNT(*) AS v FROM kbas", 0)
            
            ; Check for any Remaps
            remapCount := this._Scalar("SELECT COUNT(*) AS v FROM remaps", 0)
            
            ; Check for custom PAL items (excluding default seed data)
            ; Seed data has IDs like 'jw-1', 'app-1', 'url-1', 'pal-1'
            sqlCustomPal := "SELECT COUNT(*) AS v FROM pal_items WHERE id NOT LIKE 'jw-%' AND id NOT LIKE 'url-%' AND id NOT LIKE 'app-%' AND id NOT LIKE 'pal-%'"
            customPalCount := this._Scalar(sqlCustomPal, 0)
            
            hasUserData := (kbaCount > 0 || remapCount > 0 || customPalCount > 0)
            
            this.Log("STARTUP: User data check - KBAs:" kbaCount " Remaps:" remapCount " CustomPAL:" customPalCount " HasUserData:" hasUserData)
            
            return hasUserData
            
        } catch as e {
            this.Log("STARTUP: _HasUserData() error: " e.Message)
            return false
        }
    }

    DB_InsertPALSeedData() {
        this.Log("DB_InsertPALSeedData: Starting seed data check...")
        
        try {
            if (!this.db) {
                this.Log("DB_InsertPALSeedData: Database not initialized, skipping")
                return
            }
            
            ; Check if we already have enabled seed data
            local count := this._Scalar("SELECT COUNT(*) AS v FROM pal_items WHERE enabled = 1", 0)
            this.Log("DB_InsertPALSeedData: Current enabled item count: " . count)
            
            if (count > 0) {
                this.Log("DB_InsertPALSeedData: Seed data already exists (" count " enabled items), skipping")
                return
            }
            
            this.Log("DB_InsertPALSeedData: Inserting seed data...")
            
            ; Build single SQL statement to avoid parameter limit
            sql := "
            (
            BEGIN TRANSACTION;
            
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-1', 'jw', 'Webstation', 'jw/webstation/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-2', 'jw', 'MyQ', 'jw/MyQ/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-3', 'jw', 'OnDemand', 'jw/OnDemand/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-4', 'jw', 'Internal Chat', 'jw/Internal Chat/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-5', 'jw', 'WebCSR', 'jw/WebCSR/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-6', 'jw', 'VISA', 'jw/VISA/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-7', 'jw', 'OZ', 'jw/OZ/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-8', 'jw', 'Service Tracking', 'jw/Service Tracking/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-9', 'jw', 'MyIT', 'jw/MyIT/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-10', 'jw', 'MyHR', 'jw/MyHR/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-11', 'jw', 'CardPro', 'jw/CardPro/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-12', 'jw', 'MOD', 'jw/MOD/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-13', 'jw', 'OSL', 'jw/OSL/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-14', 'jw', 'Emulator', 'jw/Emulator/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-15', 'jw', 'HD', 'jw/HD/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-16', 'jw', 'Continuous Improvement', 'jw/Continuous Improvement/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-17', 'jw', 'MFC', 'jw/MFC/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-18', 'jw', 'TRR', 'jw/TRR/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-19', 'jw', 'SBS', 'jw/SBS/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-20', 'jw', 'BOAST', 'jw/BOAST/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-21', 'jw', 'MMS Research', 'jw/MMS Research/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-22', 'jw', 'Etracker', 'jw/Etracker/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-23', 'jw', 'CRNO', 'jw/CRNO/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-24', 'jw', 'RST', 'jw/RST/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-25', 'jw', 'Sendword', 'jw/Sendword/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-26', 'jw', 'eMyService', 'jw/eMyService/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-27', 'jw', 'Loyalty', 'jw/Loyalty/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-28', 'jw', 'OTC Thor', 'jw/OTC Thor/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-29', 'jw', 'SRT', 'jw/SRT/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-30', 'jw', 'PNP', 'jw/PNP/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-31', 'jw', 'Compass', 'jw/Compass/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-32', 'jw', 'Genesys Chat', 'jw/Genesys Chat/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-33', 'jw', 'Workday', 'jw/Workday/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-34', 'jw', 'Webstation Schedules', 'jw/Webstation Schedules/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-35', 'jw', 'Knowledge Center', 'jw/Knowledge Center/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-36', 'jw', 'Service Desktop', 'jw/Service Desktop/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-37', 'jw', 'Forms', 'jw/Forms/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-38', 'jw', 'Department Express', 'jw/Department Express/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-39', 'jw', 'KC Retail', 'jw/KC Retail/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-40', 'jw', 'NGOMS', 'jw/NGOMS/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-41', 'jw', 'Tokenize', 'jw/Tokenize/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-42', 'jw', 'NSD Chat', 'jw/NSD Chat/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-43', 'jw', 'Reauthenticate', 'jw/Reauthenticate/');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('jw-44', 'jw', 'Password Reset', 'jw/Password Reset/');
            
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('url-1', 'url', 'YouTube', 'https://www.youtube.com');
            
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-1', 'app', 'BlueZone', 'bzsm.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-2', 'app', 'Calculator', 'calc.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-3', 'app', 'Chrome', 'chrome.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-4', 'app', 'Client Central', 'ClientCentral.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value, metadata) VALUES ('app-5', 'app', 'Clock', 'Clock', 'window_title=Clock');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-6', 'app', 'File Explorer', 'explorer.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-7', 'app', 'Microsoft Edge', 'msedge.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-8', 'app', 'Microsoft Teams', 'ms-teams.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-9', 'app', 'MS Excel', 'EXCEL.EXE');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-10', 'app', 'MS Paint', 'mspaint.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-11', 'app', 'MS Word', 'WINWORD.EXE');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-12', 'app', 'NotePad', 'Notepad.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-13', 'app', 'OnDemand', 'arsgui.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-14', 'app', 'OneNote', 'ONENOTE.EXE');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-15', 'app', 'Power Point', 'POWERPNT.EXE');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-16', 'app', 'Snipping Tool', 'SnippingTool.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-17', 'app', 'Think or Swim', 'thinkorswim.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-18', 'app', 'Think or Swim (Admin)', 'thinkorswim_admin.exe');
            INSERT OR IGNORE INTO pal_items (id, type, name, primary_value) VALUES ('app-19', 'app', 'Zscaler', 'ZSATray.exe');
            
            INSERT OR REPLACE INTO pal_items (id, type, name, primary_value, metadata) VALUES ('pal-1', 'pal', 'PAL - Smile', 'PalAction - Smile.ahk', 'Lighten the mood with PAL');
            INSERT OR REPLACE INTO pal_items (id, type, name, primary_value, metadata) VALUES ('pal-2', 'pal', 'PAL - Reminder', 'PalAction - Reminder.ahk', 'Task timer and reminder system');
            
            UPDATE pal_items SET use_count = 0 WHERE use_count IS NULL;
            
            COMMIT;
            )"
            
            this.db.Exec(sql)
            this.Log("DB_InsertPALSeedData: Inserted 66 seed items (44 jw, 1 url, 19 app, 2 pal)")
            
        } catch as e {
            try this.db.Exec("ROLLBACK")
            this.Log("DB_InsertPALSeedData error: " e.Message)
        }
        
        ; Always ensure PAL actions are up to date (even if seed data exists)
        this.DB_EnsurePALActions()
    }
    
    DB_EnsurePALActions() {
        this.Log("DB_EnsurePALActions: Ensuring PAL actions are registered...")
        
        try {
            if (!this.db) {
                this.Log("DB_EnsurePALActions: Database not initialized, skipping")
                return
            }
            
            ; Always insert/update PAL actions (INSERT OR REPLACE runs regardless of existing data)
            this.db.Exec("
            (
                INSERT OR REPLACE INTO pal_items (id, type, name, primary_value, metadata, enabled, use_count, updated_at)
                VALUES ('pal-1', 'pal', 'PAL - Smile', 'PalAction - Smile.ahk', 'Lighten the mood with PAL',
                        COALESCE((SELECT enabled FROM pal_items WHERE id = 'pal-1'), 1),
                        COALESCE((SELECT use_count FROM pal_items WHERE id = 'pal-1'), 0),
                        CURRENT_TIMESTAMP);
                
                INSERT OR REPLACE INTO pal_items (id, type, name, primary_value, metadata, enabled, use_count, updated_at)
                VALUES ('pal-2', 'pal', 'PAL - Reminder', 'PalAction - Reminder.ahk', 'Task timer and reminder system',
                        COALESCE((SELECT enabled FROM pal_items WHERE id = 'pal-2'), 1),
                        COALESCE((SELECT use_count FROM pal_items WHERE id = 'pal-2'), 0),
                        CURRENT_TIMESTAMP);
            )")
            
            this.Log("DB_EnsurePALActions: PAL actions registered successfully")
            
        } catch as e {
            this.Log("DB_EnsurePALActions error: " e.Message)
        }
    }