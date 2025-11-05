#Requires AutoHotkey v2.0
#Include libs\SQLite.ahk

; Simple script to add PAL - Reminder to the database
; Run this once, then restart PENPal

dbPath := A_ScriptDir . "\data\PENPal.db"

if (!FileExist(dbPath)) {
    MsgBox("Database not found at:`n" . dbPath, "Error", "Icon!")
    ExitApp()
}

; Initialize SQLite database connection
db := CSQLite()
if (!db.OpenDB(dbPath, "W", true)) {
    MsgBox("Failed to open database!`nError: " . db.ErrorMsg, "Error", "Icon!")
    ExitApp()
}

try {
    ; Check if reminder already exists
    existingTable := {}
    if (db.GetTable("SELECT id, enabled FROM pal_items WHERE id = 'pal-2'", &existingTable)) {
        if (existingTable.RowCount > 0) {
            existingRow := existingTable.Rows[1]
            msg := "PAL - Reminder already exists in database.`n`n"
            msg .= "ID: pal-2`n"
            msg .= "Enabled: " . (existingRow[2] ? "Yes" : "No") . "`n`n"
            msg .= "Update it anyway?"
            
            result := MsgBox(msg, "Already Exists", "YesNo Icon?")
            if (result = "No") {
                db.CloseDB()
                ExitApp()
            }
        }
    }
    
    ; Insert or replace the Reminder action
    if (!db.Exec("INSERT OR REPLACE INTO pal_items (id, type, name, primary_value, metadata, enabled, use_count, updated_at) VALUES ('pal-2', 'pal', 'PAL - Reminder', 'PalAction - Reminder.ahk', 'Task timer and reminder system', 1, COALESCE((SELECT use_count FROM pal_items WHERE id = 'pal-2'), 0), CURRENT_TIMESTAMP)")) {
        MsgBox("Failed to insert/update!`n" . db.ErrorMsg, "Error", "Icon!")
        db.CloseDB()
        ExitApp()
    }
    
    ; Verify it was added
    checkTable := {}
    if (db.GetTable("SELECT id, type, name, enabled FROM pal_items WHERE id = 'pal-2'", &checkTable)) {
        if (checkTable.RowCount > 0) {
            checkRow := checkTable.Rows[1]
            msg := "✅ Successfully added PAL - Reminder!`n`n"
            msg .= "ID: " . checkRow[1] . "`n"
            msg .= "Type: " . checkRow[2] . "`n"
            msg .= "Name: " . checkRow[3] . "`n"
            msg .= "Enabled: " . (checkRow[4] ? "Yes" : "No") . "`n`n"
            msg .= "Now restart PENPal and search for 'reminder' in PALSearch!"
            
            MsgBox(msg, "Success", "Icon!")
        } else {
            MsgBox("Added to database but no rows returned on verification.", "Warning", "Icon!")
        }
    } else {
        MsgBox("Added to database but verification query failed.`n" . db.ErrorMsg, "Warning", "Icon!")
    }
    
} catch as e {
    MsgBox("Error: " . e.Message, "Error", "Icon!")
} finally {
    db.CloseDB()
}

ExitApp()

