; ui_inputs.ahk
; Input engine helpers (hotstrings/hotkeys) for UIHost, split for clarity.
; NOTE: 'this' refers to the UIHost instance when included

    RegisterInputsFromDB() {
        try {
            ; Clear previous registrations
            this._ClearInputs()

            if (this.db) {
                ; Register KBAs as auto-replacements using :OT: options
                for row in this._Select("SELECT id, trigger, replacement FROM kbas WHERE enabled = 1 AND trigger IS NOT NULL AND trigger != ''",
                                        ["id","trigger","replacement"]) {
                    try {
                        trig := row.Has("trigger") ? row["trigger"] : ""
                        repl := row.Has("replacement") ? row["replacement"] : ""
                        kbaId := row.Has("id") ? row["id"] : ""
                        if (trig != "") {
                            ; :OT: = omit ending char, send text reliably
                            ; Create a callback that tracks usage
                            cb := this._MakeKbaCallback(kbaId, repl, trig)
                            Hotstring(":OT:" trig, cb)
                        this.registeredHotstrings.Push(":OT:" trig)
                            this.Log("Registered hotstring trig=" trig " id=" kbaId " repl=" repl)
                        }
                    } catch as e {
                        this.Log("Register hotstring error: " e.Message)
                    }
                }

                ; Register Remaps as Hotkeys
                for row in this._Select("SELECT id, source_chord, target_keys, action_type, action_data FROM remaps WHERE enabled = 1 AND source_chord IS NOT NULL AND source_chord != ''",
                                        ["id","source_chord","target_keys","action_type","action_data"]) {
                    try {
                        id := row.Has("id") ? row["id"] : ""
                        chordRaw := row.Has("source_chord") ? row["source_chord"] : ""
                        
                        ; Convert React-style chord (Alt+C) to AHK format (!c)
                        chord := this._ConvertChordToAHK(chordRaw)
                        
                        if (chord != "") {
                        cb := this._MakeRemapCallback(id, row)
                        Hotkey(chord, cb, "On")
                        this.registeredHotkeys.Push(chord)
                            this.Log("Registered hotkey rawChord=" chordRaw " ahkChord=" chord " id=" id " action_type=" (row.Has("action_type") ? row["action_type"] : ""))
                        }
                    } catch as e {
                        this.Log("Failed to register hotkey: " e.Message)
                    }
                }
            }
        } catch {
        }
    }

    _ClearInputs() {
        try {
            ; Disable previously registered dynamic hotstrings
            hotstrings := []
            try hotstrings := this.registeredHotstrings
            if (IsObject(hotstrings)) {
                for _, sig in hotstrings {
                    try Hotstring(sig, "", "Off")
                }
            }
            ; Don't use Reset - it clears ALL hotstrings including ones we want to keep
            this.registeredHotstrings := []
        } catch {
        }
        try {
            for _, key in this.registeredHotkeys {
                try Hotkey(key, , "Off")
            }
            this.registeredHotkeys := []
        } catch {
        }
    }

    ; Incremental registration methods for targeted updates
    _RegisterSingleKBA(id, trigger, replacement, enabled := 1) {
        ; Register or update a single KBA without clearing everything
        try {
            this.Log("_RegisterSingleKBA called: id=" id " trigger=" trigger " enabled=" enabled " enabled_type=" Type(enabled) " replacement_len=" StrLen(replacement))
            
            if (trigger = "") {
                this.Log("_RegisterSingleKBA: trigger is empty, aborting")
                return false
            }
            
            ; Explicit enabled check - must be exactly 1 or true
            if (enabled != 1 && enabled != true) {
                this.Log("_RegisterSingleKBA: enabled is not 1/true (enabled=" enabled "), aborting")
                return false
            }
            
            ; Build hotstring signature
            sig := ":OT:" trigger
            this.Log("Building hotstring signature: '" sig "' (trigger_len=" StrLen(trigger) ")")
            
            ; First, unregister if it exists (clean slate)
            unregResult := this._UnregisterSingleKBA(trigger)
            this.Log("Unregister result for trigger '" trigger "': " (unregResult ? "SUCCESS" : "FAILED/NOT_FOUND"))
            
            ; Small delay to ensure AutoHotkey processes the unregister
            if (unregResult) {
                Sleep(10)
            }
            
            ; Register the new hotstring
            cb := this._MakeKbaCallback(id, replacement, trigger)
            
            ; Try to register with explicit error handling
            try {
                ; Use "On" option to explicitly enable the hotstring
                Hotstring(sig, cb, "On")
                this.Log("Hotstring() call succeeded for sig=" sig " with On option")
            } catch as hotstringErr {
                this.Log("ERROR: Hotstring() call failed: " hotstringErr.Message " for sig=" sig)
                throw hotstringErr
            }
            
            ; Verify it's actually registered by checking if we can get its callback
            try {
                testCb := Hotstring(sig)
                if (testCb) {
                    this.Log("VERIFIED: Hotstring is registered and active for sig=" sig)
                } else {
                    this.Log("WARNING: Hotstring registered but callback is empty for sig=" sig)
                }
            } catch as verifyErr {
                this.Log("WARNING: Could not verify hotstring registration: " verifyErr.Message)
            }
            
            ; Add to tracking array
            this.registeredHotstrings.Push(sig)
            this.Log("Successfully registered single KBA: sig=" sig " id=" id " (tracking array size=" this.registeredHotstrings.Length ")")
            return true
        } catch as e {
            this.Log("FAILED to register single KBA: " e.Message " (trigger=" trigger ")")
            return false
        }
    }

    _UnregisterSingleKBA(trigger) {
        ; Unregister a specific KBA by trigger
        try {
            if (trigger = "") {
                this.Log("_UnregisterSingleKBA: trigger is empty")
                return false
            }
            
            sig := ":OT:" trigger
            this.Log("_UnregisterSingleKBA: attempting to unregister sig=" sig)
            
            ; Check if it's in our tracking list
            found := false
            for _, s in this.registeredHotstrings {
                if (s = sig) {
                    found := true
                    break
                }
            }
            
            if (!found) {
                this.Log("_UnregisterSingleKBA: sig=" sig " not in tracking list (may not be registered)")
            }
            
            ; Disable the hotstring - try both with empty function and "Off" option
            try {
                Hotstring(sig, "", "Off")
                this.Log("_UnregisterSingleKBA: Hotstring(sig, '', 'Off') succeeded for sig=" sig)
            } catch as offErr {
                this.Log("_UnregisterSingleKBA: Hotstring Off failed: " offErr.Message " for sig=" sig)
            }
            
            ; Remove from tracking list
            newList := []
            for _, s in this.registeredHotstrings {
                if (s != sig)
                    newList.Push(s)
            }
            oldSize := this.registeredHotstrings.Length
            this.registeredHotstrings := newList
            newSize := this.registeredHotstrings.Length
            
            this.Log("_UnregisterSingleKBA: trig=" trigger " tracking_array: " oldSize " -> " newSize)
            return found  ; Return whether it was actually in our list
        } catch as e {
            this.Log("_UnregisterSingleKBA FAILED: " e.Message " (trigger=" trigger ")")
            return false
        }
    }

    _RegisterSingleRemap(id, sourceChord, row, enabled := 1) {
        ; Register or update a single remap without clearing everything
        try {
            if (sourceChord = "" || !enabled)
                return false
            
            ; Convert React-style chord to AHK format
            chord := this._ConvertChordToAHK(sourceChord)
            if (chord = "")
                return false
            
            ; First, unregister if it exists
            this._UnregisterSingleRemap(sourceChord)
            
            ; Register the new hotkey
            cb := this._MakeRemapCallback(id, row)
            Hotkey(chord, cb, "On")
            this.registeredHotkeys.Push(chord)
            this.Log("Registered single remap: chord=" sourceChord " -> " chord " id=" id)
            return true
        } catch as e {
            this.Log("Failed to register single remap: " e.Message)
            return false
        }
    }

    _UnregisterSingleRemap(sourceChord) {
        ; Unregister a specific remap by source chord
        try {
            if (sourceChord = "")
                return false
            
            chord := this._ConvertChordToAHK(sourceChord)
            if (chord = "")
                return false
            
            ; Disable the hotkey
            try Hotkey(chord, , "Off")
            
            ; Remove from tracking list
            newList := []
            for _, k in this.registeredHotkeys {
                if (k != chord)
                    newList.Push(k)
            }
            this.registeredHotkeys := newList
            this.Log("Unregistered single remap: chord=" sourceChord " -> " chord)
            return true
        } catch as e {
            this.Log("Failed to unregister single remap: " e.Message)
            return false
        }
    }

    _MakeKbaCallback(id, text, trig) {
        ; Callback for hotstring that sends text and tracks usage
        return (*) => (
            SendText(text),
            this._SendAndTrack("", id, "kba")
        )
    }

    _DoHotstring(text, trig, id) {
        ; Legacy path not used; :OT: sends text automatically
        this._SendAndTrack(text, id, "kba")
    }

    _SendAndTrack(text, id, domain) {
        try {
            if (text != "")
                SendText(text)
            if (this.db && id != "") {
                if (domain = "kba") {
                    this.db.Exec(Format("UPDATE kbas SET use_count = use_count + 1, last_used = CURRENT_TIMESTAMP WHERE id = {1}", this._Q(id)))
                    ; Emit specific event for KBA usage
                    RpcDispatcher._Emit("kba.used", Map("id", id))
                }
                else if (domain = "remap") {
                    this.db.Exec(Format("UPDATE remaps SET use_count = use_count + 1 WHERE id = {1}", this._Q(id)))
                    ; Emit specific event for remap usage
                    RpcDispatcher._Emit("remap.used", Map("id", id))
                }
            }
            RpcDispatcher._Emit("stats.updated", Map())
        } catch {
        }
    }

    _MakeRemapCallback(id, row) {
        return (params*) => (
            this._DoRemap(id, row)
        )
    }

    _DoRemap(id, row) {
        try {
            atype := row.Has("action_type") ? row["action_type"] : ""
            adata := row.Has("action_data") ? row["action_data"] : ""
            tgt := row.Has("target_keys") ? row["target_keys"] : ""
            
            ; Handle different action types (matching React version structure)
            if (atype = "app" || atype = "app.launch") {
                ; App launch action - open or focus application
                if (adata != "") {
                    this._LaunchOrFocusApp(adata)
                    this._SendAndTrack("", id, "remap")
                }
            } else if (atype = "url" || atype = "browser.open" || atype = "url.open") {
                ; URL action - open in browser
                if (adata != "") {
                Run(adata)
                    this._SendAndTrack("", id, "remap")
                }
            } else if (atype = "command") {
                ; Shell command action
                if (adata != "") {
                Run(A_ComSpec " /C " adata)
                    this._SendAndTrack("", id, "remap")
                }
            } else if (atype = "keys" && tgt != "") {
                ; Keyboard shortcut action - convert and send
                sendStr := this._ConvertChordToSend(tgt)
                if (sendStr != "") {
                    Send(sendStr)
                    this._SendAndTrack("", id, "remap")
                }
            } else if (tgt != "") {
                ; Fallback to target_keys if no action type - convert and send
                sendStr := this._ConvertChordToSend(tgt)
                if (sendStr != "") {
                    Send(sendStr)
                    this._SendAndTrack("", id, "remap")
                }
            }
        } catch as e {
            this.Log("DoRemap error for id=" id ": " e.Message)
        }
    }

    _ConvertChordToSend(chord) {
        ; Convert React-style chord to AHK v2 Send format
        ; Example: "Control+C" -> "^c", "Control+Shift+V" -> "^+v"
        try {
            if (chord = "")
                return ""
            
            ; If it already looks like AHK format (starts with modifier symbols), return as-is
            if (RegExMatch(chord, "^[\^!+#]"))
                return chord
            
            parts := StrSplit(chord, "+")
            mods := ""
            key := ""
            
            for _, part in parts {
                p := Trim(part)
                pLower := StrLower(p)
                
                ; Check modifiers
                if (pLower = "control" || pLower = "ctrl") {
                    if (!InStr(mods, "^"))
                        mods .= "^"
                } else if (pLower = "alt") {
                    if (!InStr(mods, "!"))
                        mods .= "!"
                } else if (pLower = "shift") {
                    if (!InStr(mods, "+"))
                        mods .= "+"
                } else if (pLower = "meta" || pLower = "win") {
                    if (!InStr(mods, "#"))
                        mods .= "#"
                } else {
                    ; Convert key to Send format (wrapped in braces for special keys)
                    if (pLower = "space")
                        key := "{Space}"
                    else if (pLower = "enter")
                        key := "{Enter}"
                    else if (pLower = "tab")
                        key := "{Tab}"
                    else if (pLower = "esc" || pLower = "escape")
                        key := "{Esc}"
                    else if (pLower = "backspace")
                        key := "{Backspace}"
                    else if (pLower = "del" || pLower = "delete")
                        key := "{Delete}"
                    else if (pLower = "ins" || pLower = "insert")
                        key := "{Insert}"
                    else if (pLower = "home")
                        key := "{Home}"
                    else if (pLower = "end")
                        key := "{End}"
                    else if (pLower = "pgup" || pLower = "pageup")
                        key := "{PgUp}"
                    else if (pLower = "pgdn" || pLower = "pagedown")
                        key := "{PgDn}"
                    else if (pLower = "up" || pLower = "arrowup")
                        key := "{Up}"
                    else if (pLower = "down" || pLower = "arrowdown")
                        key := "{Down}"
                    else if (pLower = "left" || pLower = "arrowleft")
                        key := "{Left}"
                    else if (pLower = "right" || pLower = "arrowright")
                        key := "{Right}"
                    else if (RegExMatch(pLower, "^f(\d+)$", &match))
                        key := "{F" match[1] "}"
                    else
                        key := pLower
                }
            }
            
            return mods . key
        } catch as e {
            this.Log("ConvertChordToSend error: " e.Message)
            return chord
        }
    }

    _LaunchOrFocusApp(appPath) {
        ; Smart app launcher - focuses existing window if found, otherwise launches
        try {
            ; Extract just the executable name
            SplitPath(appPath, &exeName)
            
            ; Special handling for title-based apps (like Clock)
            if (appPath = "Clock") {
                existingId := WinExist("Clock ahk_class ApplicationFrameWindow")
                if (existingId) {
                    if (WinGetMinMax("ahk_id " existingId) = -1) {
                        WinRestore("ahk_id " existingId)
                        Sleep(100)
                    }
                    WinActivate("ahk_id " existingId)
                    return
                }
                ; Launch via shell protocol
                Run("shell:AppsFolder\Microsoft.WindowsAlarms_8wekyb3d8bbwe!App")
                return
            }
            
            ; Check if app is already running
            existingId := WinExist("ahk_exe " exeName)
            if (existingId) {
                ; Restore if minimized
                if (WinGetMinMax("ahk_id " existingId) = -1) {
                    WinRestore("ahk_id " existingId)
                    Sleep(100)
                }
                ; Activate the window
                WinActivate("ahk_id " existingId)
                WinWaitActive("ahk_id " existingId, , 0.5)
                this.Log("Focused existing window: " exeName)
            } else {
                ; Launch new instance
                Run(appPath)
                this.Log("Launched new instance: " appPath)
            }
        } catch as e {
            ; Fallback - just try to run it
            this.Log("LaunchOrFocusApp error: " e.Message " - falling back to Run")
            try Run(appPath)
        }
    }
