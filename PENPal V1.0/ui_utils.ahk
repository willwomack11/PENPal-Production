; ui_utils.ahk
; Shared UIHost utility methods (logging, JSON helpers, escaping).
; NOTE: 'this' refers to the UIHost instance when included

    Log(msg) {
        try {
            ; Check file size and rotate if needed (1MB threshold)
            if (FileExist(this.logPath)) {
                try {
                    logSize := FileGetSize(this.logPath)
                    if (logSize > 1048576) {  ; 1MB = 1048576 bytes
                        ; Rotate: rename current log to .old
                        oldLogPath := this.logPath . ".old"
                        try FileDelete(oldLogPath)  ; Delete previous .old if exists
                        try FileMove(this.logPath, oldLogPath, 1)  ; Move current to .old
                        ; New log will be created on FileAppend below
                    }
                } catch {
                    ; If rotation fails, just continue writing (better than losing logs)
                }
            }
            FileAppend(Format("{}\t{}\t{}`n", A_Now, A_TickCount, msg), this.logPath, "UTF-8")
        } catch {
        }
    }

    _SafeGet(obj, key, def := "") {
        if (!IsSet(obj))
            return def
        ; Handle COM/IDispatch objects from WebView2
        try {
            if (ComObjType(obj)) {
                val := obj.%key%
                if (IsSet(val))
                    return val
            }
        } catch {
        }
        try {
            if (IsObject(obj) && ObjHasOwnProp(obj, key))
                return obj.%key%
        } catch {
        }
        try {
            if (IsObject(obj) && obj.HasProp && obj.HasProp(key))
                return obj.%key%
        } catch {
        }
        try {
            if (IsObject(obj) && obj.Has && obj.Has(key))
                return obj[key]
        } catch {
        }
        try {
            return obj.%key%
        } catch {
        }
        try {
            return obj[key]
        } catch {
        }
        return def
    }

    _Q(val) {
        ; Quote a value for SQL (simple single-quote doubling)
        s := val ""
        s := StrReplace(s, "'", "''")
        return "'" s "'"
    }

    JsEscape(text) {
        str := text ""
        backslash := Chr(92)
        quote := Chr(34)
        str := StrReplace(str, backslash, backslash backslash)
        str := StrReplace(str, quote, backslash quote)
        str := StrReplace(str, "`r", backslash "r")
        str := StrReplace(str, "`n", backslash "n")
        return str
    }

    ToJSON(value) {
        return JSON.stringify(value)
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
    
    ; Convert AHK Map to Object for JSON serialization
    MapToObject(m) {
        if (!IsObject(m))
            return m
        if (m is Map) {
            obj := {}
            for key, value in m {
                obj.%key% := this.MapToObject(value)
            }
            return obj
        }
        if (m is Array) {
            arr := []
            for value in m {
                arr.Push(this.MapToObject(value))
            }
            return arr
        }
        return m
    }

	_BuildMultilineHotstring(trigger, text, hotstringOptions := ":OT:") {
		try {
			t := text ""
			tr := trigger ""
			; Normalize newlines to CRLF for AHK source-style block
			t := StrReplace(t, "`r`n", "`n")
			t := StrReplace(t, "`r", "`n")
			t := StrReplace(t, "`n", "`r`n")
			block := hotstringOptions tr "::`r`n(`r`n" t "`r`n)"
			return block
		} catch {
			return hotstringOptions (trigger "") "::`r`n(`r`n" (text "") "`r`n)"
		}
	}

	_ConvertChordToAHK(chord) {
		; Convert React-style chord (Alt+Control+C) to AHK v2 format (^!c)
		; Full AHK v2 modifier and key support
		try {
			if (chord = "")
				return ""
			
			parts := StrSplit(chord, "+")
			mods := ""
			key := ""
			
			for _, part in parts {
				p := Trim(part)
				pLower := StrLower(p)
				
				; Check modifiers (order matters: ^!+# is standard)
				if (pLower = "control" || pLower = "ctrl") {
					if (!InStr(mods, "^"))
						mods .= "^"
				} else if (pLower = "alt") {
					if (!InStr(mods, "!"))
						mods .= "!"
				} else if (pLower = "shift") {
					if (!InStr(mods, "+"))
						mods .= "+"
				} else if (pLower = "meta" || pLower = "win" || pLower = "lwin" || pLower = "rwin") {
					if (!InStr(mods, "#"))
						mods .= "#"
				} else {
					; It's the actual key - convert to AHK v2 format
					
					; Navigation keys
					if (pLower = "space")
						key := "Space"
					else if (pLower = "enter" || pLower = "return")
						key := "Enter"
					else if (pLower = "tab")
						key := "Tab"
					else if (pLower = "esc" || pLower = "escape")
						key := "Escape"
					else if (pLower = "backspace")
						key := "Backspace"
					else if (pLower = "del" || pLower = "delete")
						key := "Delete"
					else if (pLower = "ins" || pLower = "insert")
						key := "Insert"
					else if (pLower = "home")
						key := "Home"
					else if (pLower = "end")
						key := "End"
					else if (pLower = "pgup" || pLower = "pageup")
						key := "PgUp"
					else if (pLower = "pgdn" || pLower = "pagedown")
						key := "PgDn"
					
					; Arrow keys
					else if (pLower = "up" || pLower = "arrowup")
						key := "Up"
					else if (pLower = "down" || pLower = "arrowdown")
						key := "Down"
					else if (pLower = "left" || pLower = "arrowleft")
						key := "Left"
					else if (pLower = "right" || pLower = "arrowright")
						key := "Right"
					
					; Function keys
					else if (RegExMatch(pLower, "^f(\d+)$", &match)) {
						fnum := match[1]
						if (fnum >= 1 && fnum <= 24)
							key := "F" fnum
						else
							key := pLower
					}
					
					; Numpad keys
					else if (RegExMatch(pLower, "^numpad(\d)$", &match))
						key := "Numpad" match[1]
					else if (pLower = "numpaddot" || pLower = "numpad.")
						key := "NumpadDot"
					else if (pLower = "numpaddiv" || pLower = "numpad/")
						key := "NumpadDiv"
					else if (pLower = "numpadmult" || pLower = "numpad*")
						key := "NumpadMult"
					else if (pLower = "numpadadd" || pLower = "numpad+")
						key := "NumpadAdd"
					else if (pLower = "numpadsub" || pLower = "numpad-")
						key := "NumpadSub"
					else if (pLower = "numpadenter")
						key := "NumpadEnter"
					
					; Lock keys
					else if (pLower = "capslock")
						key := "CapsLock"
					else if (pLower = "scrolllock")
						key := "ScrollLock"
					else if (pLower = "numlock")
						key := "NumLock"
					
					; Media keys
					else if (pLower = "volumeup" || pLower = "volume_up")
						key := "Volume_Up"
					else if (pLower = "volumedown" || pLower = "volume_down")
						key := "Volume_Down"
					else if (pLower = "volumemute" || pLower = "volume_mute")
						key := "Volume_Mute"
					else if (pLower = "media_next")
						key := "Media_Next"
					else if (pLower = "media_prev")
						key := "Media_Prev"
					else if (pLower = "media_play_pause")
						key := "Media_Play_Pause"
					else if (pLower = "media_stop")
						key := "Media_Stop"
					
					; Browser keys
					else if (pLower = "browser_back")
						key := "Browser_Back"
					else if (pLower = "browser_forward")
						key := "Browser_Forward"
					else if (pLower = "browser_refresh")
						key := "Browser_Refresh"
					else if (pLower = "browser_home")
						key := "Browser_Home"
					else if (pLower = "browser_search")
						key := "Browser_Search"
					
					; Application keys
					else if (pLower = "appskey")
						key := "AppsKey"
					else if (pLower = "printscreen" || pLower = "prtsc")
						key := "PrintScreen"
					else if (pLower = "pause")
						key := "Pause"
					
					; Single character keys (a-z, 0-9, symbols)
					else if (StrLen(p) = 1) {
						; For letters, keep lowercase for AHK v2
						key := pLower
					}
					
					; Default: pass through as-is
					else
						key := p
				}
			}
			
			result := mods . key
			this.Log("Chord conversion: '" chord "' -> '" result "'")
			return result
		} catch as e {
			this.Log("Chord conversion error: " e.Message)
			return chord
		}
	}

