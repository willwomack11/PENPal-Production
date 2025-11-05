; QuickShare.ahk
; Quick Share - Clipboard-based item sharing
; 
; This module enables users to share KBAs, Remaps, and PAL items via
; plain-text clipboard messages. Recipients paste the message into their
; PENPal to auto-import items into add modals.
;
; Features:
; - Generates formatted clipboard messages with JSON metadata
; - Monitors clipboard for share messages and auto-imports
; - 7-day expiration on shares
; - Support for KBAs, Remaps, and PAL items (jw, app, url, form, dept only)
;
; Message Format:
; PENPal Quickshare - [TYPE]
; Shared by: [Owner Name]
; Expires: [ISO Date]
; 
; Copy from "BEGIN PENPal Share" to "END PENPal Share" to import to your PENPal application.
; 
; BEGIN PENPal Share
; {
;   "schema_version": 1,
;   "type": "kba|remap|pal_item",
;   ...type-specific fields...
; }
; END PENPal Share

#Requires AutoHotkey v2.0
#Include ClipboardGuards.ahk

/**
 * QuickShare - Clipboard-based item sharing
 */
class QuickShare {
    static logger := ""
    static uiHost := ""
    static radialMenu := ""
    static isEnabled := false
    static isProcessingShare := false  ; Flag to prevent self-capture
    
    /**
     * Initialize QuickShare with required references
     * @param {Object} uiHost - UIHost instance for modal dispatch
     * @param {Object} radialMenu - RadialMenu instance for clipboard coordination
     * @param {Object} logger - Optional logger (defaults to uiHost)
     */
    static Initialize(uiHost, radialMenu, logger := "") {
        this.uiHost := uiHost
        this.radialMenu := radialMenu
        this.logger := logger ? logger : uiHost
        this._Log("QuickShare initialized")
    }
    
    /**
     * Enable clipboard monitoring
     */
    static Enable() {
        if (this.isEnabled) {
            this._Log("QuickShare already enabled")
            return
        }
        
        this.isEnabled := true
        this._Log("QuickShare enabled")
    }
    
    /**
     * Disable clipboard monitoring
     */
    static Disable() {
        if (!this.isEnabled) {
            this._Log("QuickShare already disabled")
            return
        }
        
        this.isEnabled := false
        this._Log("QuickShare disabled")
    }
    
    /**
     * Generate share message for an item
     * @param {String} itemType - "kba", "remap", or "pal"
     * @param {Map} itemData - Item data from database
     * @param {Map} shareContext - {owner_id, owner_display, expires_days}
     * @return {Map} {ok: true, message: "...", metadata: {...}} or {ok: false, error: "..."}
     */
    static GenerateShareMessage(itemType, itemData, shareContext) {
        try {
            ; Validate item is shareable
            if (!this._IsShareable(itemType, itemData)) {
                return Map("ok", false, "error", "This item type cannot be shared")
            }
            
            ; Build JSON payload
            jsonData := this._BuildJSON(itemType, itemData, shareContext)
            if (!jsonData) {
                return Map("ok", false, "error", "Failed to build JSON payload")
            }
            
            ; Stringify JSON
            jsonBlock := this._StringifyJSON(jsonData)
            
            ; Get expiration date
            expiresAt := this._GetExpirationISO(shareContext.Has("expires_days") ? shareContext["expires_days"] : 7)
            
            ; Build message text
            messageText := this._BuildMessageText(itemType, shareContext["owner_display"], expiresAt, jsonBlock)
            
            ; Return success
            metadata := Map(
                "expires_at", expiresAt,
                "owner", shareContext["owner_display"],
                "type", itemType
            )
            
            return Map("ok", true, "message", messageText, "metadata", metadata)
            
        } catch as e {
            this._Log("GenerateShareMessage error: " . e.Message)
            return Map("ok", false, "error", e.Message)
        }
    }
    
    /**
     * Build formatted message text with header and JSON
     * @param {String} type - Item type
     * @param {String} owner - Owner display name
     * @param {String} expiresAt - ISO expiration date
     * @param {String} jsonBlock - Formatted JSON string
     * @return {String} Complete message text
     */
    static _BuildMessageText(type, owner, expiresAt, jsonBlock) {
        ; Capitalize type for display
        typeDisplay := ""
        switch type {
            case "kba": typeDisplay := "KBA"
            case "remap": typeDisplay := "Remap"
            case "pal": typeDisplay := "PAL Item"
            default: typeDisplay := type
        }
        
        message := "PENPal Quickshare - " . typeDisplay . "`n"
        message .= "Shared by: " . owner . "`n"
        message .= "Expires: " . expiresAt . "`n"
        message .= "`n"
        message .= 'Copy from "BEGIN PENPal Share" to "END PENPal Share" to import to your PENPal application.' . "`n"
        message .= "`n"
        message .= "BEGIN PENPal Share`n"
        message .= jsonBlock . "`n"
        message .= "END PENPal Share"
        
        return message
    }
    
    /**
     * Build JSON payload for item
     * @param {String} itemType - "kba", "remap", or "pal"
     * @param {Map} itemData - Item data
     * @param {Map} shareContext - Share context with owner info
     * @return {Map} JSON data object
     */
    static _BuildJSON(itemType, itemData, shareContext) {
        ; Common fields
        expiresAt := this._GetExpirationISO(shareContext.Has("expires_days") ? shareContext["expires_days"] : 7)
        
        jsonData := Map(
            "schema_version", 1,
            "type", itemType,
            "owner_id", shareContext["owner_id"],
            "owner_display", shareContext["owner_display"],
            "expires_at", expiresAt
        )
        
        ; Type-specific fields
        switch itemType {
            case "kba":
                jsonData["display_title"] := itemData["trigger"] . " → " . SubStr(itemData["replacement"], 1, 50)
                jsonData["trigger"] := itemData["trigger"]
                jsonData["expansion_text"] := itemData["replacement"]
                
            case "remap":
                jsonData["display_title"] := itemData.Has("name") ? itemData["name"] : "Custom Remap"
                ; Parse trigger_chord into array
                chordStr := itemData.Has("source_chord") ? itemData["source_chord"] : ""
                chordParts := StrSplit(chordStr, "+")
                jsonData["trigger_chord"] := chordParts
                jsonData["action_type"] := itemData.Has("action_type") ? itemData["action_type"] : "keys"
                
                ; Determine action_payload based on action_type
                if (itemData.Has("action_type") && itemData["action_type"] != "") {
                    jsonData["action_payload"] := itemData.Has("action_data") ? itemData["action_data"] : ""
                } else {
                    ; Default to keys
                    jsonData["action_payload"] := itemData.Has("target_keys") ? itemData["target_keys"] : ""
                }
                
                jsonData["description"] := itemData.Has("description") ? itemData["description"] : ""
                
            case "pal":
                jsonData["display_title"] := itemData.Has("name") ? itemData["name"] : "PAL Item"
                jsonData["subtype"] := itemData.Has("type") ? itemData["type"] : ""
                
                ; Build payload object based on subtype
                payload := Map()
                subtype := itemData.Has("type") ? itemData["type"] : ""
                
                switch subtype {
                    case "jw":
                        payload["title"] := itemData.Has("name") ? itemData["name"] : ""
                        payload["url"] := itemData.Has("primary_value") ? itemData["primary_value"] : ""
                    case "app":
                        payload["name"] := itemData.Has("name") ? itemData["name"] : ""
                        payload["path"] := itemData.Has("primary_value") ? itemData["primary_value"] : ""
                    case "url":
                        payload["title"] := itemData.Has("name") ? itemData["name"] : ""
                        payload["url"] := itemData.Has("primary_value") ? itemData["primary_value"] : ""
                    case "form":
                        payload["name"] := itemData.Has("name") ? itemData["name"] : ""
                        payload["url"] := itemData.Has("primary_value") ? itemData["primary_value"] : ""
                    case "dept":
                        payload["name"] := itemData.Has("name") ? itemData["name"] : ""
                        payload["value"] := itemData.Has("primary_value") ? itemData["primary_value"] : ""
                }
                
                jsonData["payload"] := payload
                jsonData["description"] := itemData.Has("description") ? itemData["description"] : ""
        }
        
        return jsonData
    }
    
    /**
     * Convert Map/Array to JSON string with deterministic ordering
     * @param {Map|Array} obj - Object to stringify
     * @param {Integer} indent - Current indentation level
     * @return {String} JSON string
     */
    static _StringifyJSON(obj, indent := 0) {
        indentStr := ""
        Loop indent
            indentStr .= "  "
        
        if (obj is Array) {
            if (obj.Length = 0)
                return "[]"
            
            result := "[`n"
            for index, value in obj {
                result .= indentStr . "  "
                if (value is Map || value is Array)
                    result .= this._StringifyJSON(value, indent + 1)
                else if (value is String)
                    result .= '"' . this._EscapeJSONString(value) . '"'
                else if (value is Integer || value is Float)
                    result .= String(value)
                else
                    result .= '"' . String(value) . '"'
                
                if (index < obj.Length)
                    result .= ","
                result .= "`n"
            }
            result .= indentStr . "]"
            return result
        }
        
        if (obj is Map) {
            if (obj.Count = 0)
                return "{}"
            
            ; Sort keys alphabetically
            keys := []
            for key, value in obj
                keys.Push(key)
            
            ; Simple bubble sort
            Loop keys.Length - 1 {
                i := A_Index
                Loop keys.Length - i {
                    j := A_Index
                    if (keys[j] > keys[j + 1]) {
                        temp := keys[j]
                        keys[j] := keys[j + 1]
                        keys[j + 1] := temp
                    }
                }
            }
            
            result := "{`n"
            for index, key in keys {
                value := obj[key]
                result .= indentStr . '  "' . key . '": '
                
                if (value is Map || value is Array)
                    result .= this._StringifyJSON(value, indent + 1)
                else if (value is String)
                    result .= '"' . this._EscapeJSONString(value) . '"'
                else if (value is Integer || value is Float)
                    result .= String(value)
                else
                    result .= '"' . String(value) . '"'
                
                if (index < keys.Length)
                    result .= ","
                result .= "`n"
            }
            result .= indentStr . "}"
            return result
        }
        
        ; Fallback for primitive types
        if (obj is String)
            return '"' . this._EscapeJSONString(obj) . '"'
        else
            return String(obj)
    }
    
    /**
     * Escape string for JSON
     * @param {String} str - String to escape
     * @return {String} Escaped string
     */
    static _EscapeJSONString(str) {
        if (!str)
            return ""
        
        result := str
        result := StrReplace(result, "\", "\\")   ; Backslash
        result := StrReplace(result, '"', '\"')   ; Quote
        result := StrReplace(result, "`n", "\n")  ; Newline
        result := StrReplace(result, "`r", "\r")  ; Carriage return
        result := StrReplace(result, "`t", "\t")  ; Tab
        
        return result
    }
    
    /**
     * Check if item is shareable
     * @param {String} itemType - Item type
     * @param {Map} itemData - Item data
     * @return {Boolean} True if shareable
     */
    static _IsShareable(itemType, itemData) {
        ; KBAs are always shareable
        if (itemType = "kba")
            return true
        
        ; Remaps are always shareable
        if (itemType = "remap")
            return true
        
        ; PAL items - check type
        if (itemType = "pal") {
            palType := itemData.Has("type") ? itemData["type"] : ""
            ; Only allow specific subtypes (not "pal" standard actions)
            allowedTypes := ["jw", "app", "url", "form", "dept"]
            for allowedType in allowedTypes {
                if (palType = allowedType)
                    return true
            }
            return false
        }
        
        return false
    }
    
    /**
     * Copy share message to clipboard with capture prevention
     * @param {String} messageText - Message to copy
     */
    static CopyShareToClipboard(messageText) {
        try {
            ; Set flag to prevent self-capture
            this.isProcessingShare := true
            
            ; Use ClipboardGuards for proper coordination
            ClipboardGuards.BeginOperation("QuickShare")
            
            try {
                ; Write to clipboard
                A_Clipboard := messageText
                
                this._Log("Share message copied to clipboard")
                
            } finally {
                ; Always call EndOperation (even if error)
                ClipboardGuards.EndOperation("QuickShare")
                
                ; Clear processing flag after delay
                SetTimer(() => this.isProcessingShare := false, -200)
            }
            
        } catch as e {
            this._Log("CopyShareToClipboard error: " . e.Message)
            ; Ensure flag is cleared
            SetTimer(() => this.isProcessingShare := false, -200)
        }
    }
    
    /**
     * Clipboard change callback - detect and process share messages
     * @param {Integer} dataType - 0=empty, 1=text, 2=non-text
     * @return {Boolean} True if share processed, false otherwise
     */
    static OnClipboardChanged(dataType) {
        ; Skip if disabled or processing own share
        if (!this.isEnabled || this.isProcessingShare || dataType = 0)
            return false
        
        try {
            ; Get clipboard text
            clipText := A_Clipboard
            if (!clipText || clipText = "")
                return false
            
            ; Detect share message
            jsonText := this._DetectShareMessage(clipText)
            if (!jsonText || jsonText = "")
                return false
            
            this._Log("Share message detected in clipboard")
            
            ; Parse JSON
            shareData := this._ParseJSON(jsonText)
            if (!shareData) {
                this._ShowInvalidToast()
                return true  ; Consumed clipboard change
            }
            
            ; Validate share
            validation := this._ValidateShare(shareData)
            if (!validation["valid"]) {
                this._ShowInvalidToast()
                return true
            }
            
            ; Check expiration
            if (!this._CheckExpiration(shareData["expires_at"])) {
                this._ShowExpiredToast(shareData["expires_at"])
                return true
            }
            
            ; Open appropriate modal
            this._OpenAddModal(shareData["type"], shareData)
            
            return true  ; Share processed
            
        } catch as e {
            this._Log("OnClipboardChanged error: " . e.Message)
            return false
        }
    }
    
    /**
     * Detect share message in clipboard text
     * @param {String} text - Clipboard text
     * @return {String} JSON text or "" if not found
     */
    static _DetectShareMessage(text) {
        if (!text || text = "")
            return ""
        
        ; Find BEGIN and END markers
        beginPos := InStr(text, "BEGIN PENPal Share")
        endPos := InStr(text, "END PENPal Share")
        
        if (beginPos = 0 || endPos = 0 || endPos <= beginPos)
            return ""
        
        ; Extract JSON block (between BEGIN and END)
        beginPos += StrLen("BEGIN PENPal Share")
        jsonText := SubStr(text, beginPos, endPos - beginPos)
        jsonText := Trim(jsonText)
        
        return jsonText
    }
    
    /**
     * Parse JSON text
     * @param {String} jsonText - JSON string
     * @return {Map} Parsed object or "" if invalid
     */
    static _ParseJSON(jsonText) {
        try {
            ; Use AHK's JSON library
            parsed := JSON.parse(jsonText)
            return parsed
        } catch {
            return ""
        }
    }
    
    /**
     * Validate share data
     * @param {Map} shareData - Parsed share data
     * @return {Map} {valid: true/false, error: "..."}
     */
    static _ValidateShare(shareData) {
        ; Check schema_version
        if (!shareData.Has("schema_version") || shareData["schema_version"] != 1)
            return Map("valid", false, "error", "Invalid schema version")
        
        ; Check type
        if (!shareData.Has("type"))
            return Map("valid", false, "error", "Missing type field")
        
        type := shareData["type"]
        if (type != "kba" && type != "remap" && type != "pal_item")
            return Map("valid", false, "error", "Invalid type: " . type)
        
        ; Check required common fields
        if (!shareData.Has("owner_id") || !shareData.Has("owner_display") || !shareData.Has("expires_at"))
            return Map("valid", false, "error", "Missing required fields")
        
        ; Type-specific validation
        switch type {
            case "kba":
                if (!shareData.Has("trigger") || !shareData.Has("expansion_text"))
                    return Map("valid", false, "error", "KBA missing trigger or expansion_text")
            
            case "remap":
                if (!shareData.Has("trigger_chord") || !shareData.Has("action_type"))
                    return Map("valid", false, "error", "Remap missing trigger_chord or action_type")
            
            case "pal_item":
                if (!shareData.Has("subtype") || !shareData.Has("payload"))
                    return Map("valid", false, "error", "PAL item missing subtype or payload")
        }
        
        return Map("valid", true)
    }
    
    /**
     * Check if share has expired
     * @param {String} expiresAt - ISO expiration date
     * @return {Boolean} True if still valid, false if expired
     */
    static _CheckExpiration(expiresAt) {
        try {
            ; Parse ISO date (format: 2025-11-03T12:00:00Z)
            ; Extract components
            if (!RegExMatch(expiresAt, "(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})Z", &match))
                return false
            
            ; Build AHK timestamp format (YYYYMMDDHHmmss)
            expiresTimestamp := match[1] . match[2] . match[3] . match[4] . match[5] . match[6]
            
            ; Get current UTC time
            currentUTC := FormatTime(A_NowUTC, "yyyyMMddHHmmss")
            
            ; Compare
            if (currentUTC > expiresTimestamp)
                return false  ; Expired
            
            return true  ; Still valid
            
        } catch {
            return false  ; Error parsing = treat as expired
        }
    }
    
    /**
     * Open appropriate add modal based on share type
     * @param {String} type - Share type
     * @param {Map} shareData - Share data
     */
    static _OpenAddModal(type, shareData) {
        try {
            switch type {
                case "kba":
                    this._OpenKBAModal(shareData)
                case "remap":
                    this._OpenRemapModal(shareData)
                case "pal_item":
                    this._OpenPALModal(shareData)
            }
        } catch as e {
            this._Log("_OpenAddModal error: " . e.Message)
        }
    }
    
    /**
     * Open KBA add modal with prefilled data
     * @param {Map} data - KBA share data
     */
    static _OpenKBAModal(data) {
        try {
            trigger := data.Has("trigger") ? data["trigger"] : ""
            replacement := data.Has("expansion_text") ? data["expansion_text"] : ""
            
            script := 'bridge.showAddKBA({trigger: "' . this._EscapeJS(trigger) . '", replacement: "' . this._EscapeJS(replacement) . '"});'
            
            if (this.uiHost && this.uiHost.wv)
                this.uiHost.wv.ExecuteScriptAsync(script)
            
            this._Log("Opened KBA modal from share")
            
        } catch as e {
            this._Log("_OpenKBAModal error: " . e.Message)
        }
    }
    
    /**
     * Open Remap add modal with prefilled data
     * @param {Map} data - Remap share data
     */
    static _OpenRemapModal(data) {
        try {
            name := data.Has("display_title") ? data["display_title"] : "Custom Remap"
            
            ; Reconstruct source_chord from array
            sourceChord := ""
            if (data.Has("trigger_chord") && data["trigger_chord"] is Array) {
                for part in data["trigger_chord"] {
                    if (sourceChord != "")
                        sourceChord .= "+"
                    sourceChord .= part
                }
            }
            
            actionType := data.Has("action_type") ? data["action_type"] : "keys"
            actionData := data.Has("action_payload") ? data["action_payload"] : ""
            
            ; Build JS object
            script := 'bridge.showAddRemap({'
            script .= 'name: "' . this._EscapeJS(name) . '", '
            script .= 'source_chord: "' . this._EscapeJS(sourceChord) . '", '
            script .= 'action_type: "' . this._EscapeJS(actionType) . '", '
            script .= 'action_data: "' . this._EscapeJS(actionData) . '"'
            script .= '});'
            
            if (this.uiHost && this.uiHost.wv)
                this.uiHost.wv.ExecuteScriptAsync(script)
            
            this._Log("Opened Remap modal from share")
            
        } catch as e {
            this._Log("_OpenRemapModal error: " . e.Message)
        }
    }
    
    /**
     * Open PAL add modal with prefilled data
     * @param {Map} data - PAL share data
     */
    static _OpenPALModal(data) {
        try {
            subtype := data.Has("subtype") ? data["subtype"] : ""
            payload := data.Has("payload") ? data["payload"] : Map()
            
            ; Extract name and primary_value from payload based on subtype
            name := ""
            primaryValue := ""
            
            switch subtype {
                case "jw", "url", "form":
                    name := payload.Has("title") ? payload["title"] : ""
                    primaryValue := payload.Has("url") ? payload["url"] : ""
                case "app":
                    name := payload.Has("name") ? payload["name"] : ""
                    primaryValue := payload.Has("path") ? payload["path"] : ""
                case "dept":
                    name := payload.Has("name") ? payload["name"] : ""
                    primaryValue := payload.Has("value") ? payload["value"] : ""
            }
            
            script := 'bridge.showAddPAL({'
            script .= 'type: "' . this._EscapeJS(subtype) . '", '
            script .= 'name: "' . this._EscapeJS(name) . '", '
            script .= 'primary_value: "' . this._EscapeJS(primaryValue) . '"'
            script .= '});'
            
            if (this.uiHost && this.uiHost.wv)
                this.uiHost.wv.ExecuteScriptAsync(script)
            
            this._Log("Opened PAL modal from share")
            
        } catch as e {
            this._Log("_OpenPALModal error: " . e.Message)
        }
    }
    
    /**
     * Show expired share toast
     * @param {String} expiresAt - ISO expiration date
     */
    static _ShowExpiredToast(expiresAt) {
        try {
            ; Parse date for display
            dateStr := expiresAt
            if (RegExMatch(expiresAt, "(\d{4})-(\d{2})-(\d{2})", &match)) {
                dateStr := match[2] . "/" . match[3] . "/" . match[1]
            }
            
            msg := "Share expired on " . dateStr . ". Quickshares are only available to auto-import for 7 days after they are created."
            
            ; Use TrayTip for notification
            TrayTip(msg, "PENPal Quick Share Expired", 0x1)
            
            this._Log("Share expired: " . expiresAt)
            
        } catch as e {
            this._Log("_ShowExpiredToast error: " . e.Message)
        }
    }
    
    /**
     * Show invalid share toast
     */
    static _ShowInvalidToast() {
        try {
            msg := "The Quick Share you attempted to import appears to be invalid. Please try again or manually add the information to your PENPal application."
            
            TrayTip(msg, "PENPal Quick Share Invalid", 0x1)
            
            this._Log("Invalid share detected")
            
        } catch as e {
            this._Log("_ShowInvalidToast error: " . e.Message)
        }
    }
    
    /**
     * Get current UTC timestamp in ISO format
     * @return {String} ISO timestamp (2025-10-27T12:00:00Z)
     */
    static _GetTimestampISO() {
        utcNow := A_NowUTC
        return FormatTime(utcNow, "yyyy-MM-dd") . "T" . FormatTime(utcNow, "HH:mm:ss") . "Z"
    }
    
    /**
     * Get expiration timestamp in ISO format
     * @param {Integer} daysFromNow - Days from now (default 7)
     * @return {String} ISO timestamp
     */
    static _GetExpirationISO(daysFromNow := 7) {
        ; Add days to current UTC time
        expirationDate := DateAdd(A_NowUTC, daysFromNow, "Days")
        return FormatTime(expirationDate, "yyyy-MM-dd") . "T" . FormatTime(expirationDate, "HH:mm:ss") . "Z"
    }
    
    /**
     * Escape string for JavaScript injection
     * @param {String} str - String to escape
     * @return {String} JavaScript-safe string
     */
    static _EscapeJS(str) {
        if (!str)
            return ""
        
        result := str
        result := StrReplace(result, "\", "\\")   ; Backslash first
        result := StrReplace(result, '"', '\"')   ; Double quotes
        result := StrReplace(result, "'", "\'")   ; Single quotes
        result := StrReplace(result, "`n", "\n")  ; Newlines
        result := StrReplace(result, "`r", "\r")  ; Carriage returns
        result := StrReplace(result, "`t", "\t")  ; Tabs
        
        return result
    }
    
    /**
     * Log message
     * @param {String} msg - Message to log
     */
    static _Log(msg) {
        fullMsg := "QuickShare: " . msg
        if (this.logger && HasMethod(this.logger, "Log"))
            this.logger.Log(fullMsg)
        OutputDebug(fullMsg)
    }
}
