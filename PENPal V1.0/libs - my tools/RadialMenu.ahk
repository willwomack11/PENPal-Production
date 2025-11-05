; ==============================================================================
; RadialMenu.ahk - Complete Radial Clipboard Manager
; Purpose: Display 8 items in circular menu with full clipboard management
; Architecture: Self-contained clipboard manager using WinClip for universal format support
; ==============================================================================

#Requires AutoHotkey v2.0
#Include ..\libs\Gdip_All.ahk
#Include ..\libs\WinClip.ahk
#Include ClipboardGuards.ahk

/**
 * RadialMenu - Complete radial clipboard manager with 8 slots
 * 
 * Features:
 * - 8 pie-shaped segments arranged in circle
 * - Automatic clipboard monitoring via OnClipboardChange
 * - Universal clipboard format support via WinClip.ahk
 * - Support for text, formatted text, images, files, and custom formats
 * - Right-click hold activation (200ms threshold)
 * - Keyboard activation (CapsLock+C)
 * - Mouse hover detection and highlighting
 * - Preview generation for all content types
 * - Duplicate detection
 * - FIFO slot management
 * - Enable/disable functionality for settings integration
 */
class RadialMenu {
    ; ===== GUI Components =====
    gui := ""                       ; Gui object
    pBitmap := ""                   ; GDI+ bitmap for rendering
    G := ""                         ; GDI+ graphics context
    pToken := ""                    ; GDI+ token for shutdown
    pic := ""                       ; Picture control
    tempFile := ""                  ; Single temp file for rendering
    mouseTrackTimer := ""           ; Mouse tracking timer reference
    
    ; ===== Configuration =====
    debugMode := false              ; Enable verbose logging (false in production)
    
    ; ===== Menu State =====
    isVisible := false              ; Currently shown?
    currentHoveredSlot := 0         ; 0=dead zone, -1=outside, 1-8=slot
    activationX := 0                ; Original activation X position
    activationY := 0                ; Original activation Y position
    activationTime := 0             ; A_TickCount when opened
    activationMethod := ""          ; "right_click" or "keyboard"
    
    ; ===== Configuration =====
    radius := 210                   ; Menu outer radius (pixels) - 40% larger (was 150)
    centerRadius := 56              ; Dead zone radius (pixels) - 40% larger (was 40)
    innerRingRadius := 91           ; Inner ring radius for labels (pixels) - 40% larger (was 65)
    segmentCount := 8               ; Number of segments (fixed)
    
    ; ===== Clipboard Management =====
    slots := Map()                  ; 8 clipboard slots (1-8)
    winClipInstances := Map()       ; WinClip instances per slot
    contentHashes := Map()          ; Duplicate detection
    previewBitmaps := Map()         ; Preview thumbnails
    previewTexts := Map()           ; Preview text strings
    occupiedCount := 0              ; Number of filled slots
    
    ; ===== Statistics =====
    totalCaptured := 0              ; Total items captured
    totalSkipped := 0               ; Duplicates skipped
    totalPasted := 0                ; Total pastes executed
    captureErrors := 0              ; Capture error count
    pasteErrors := 0                ; Paste error count
    renderErrors := 0               ; Render error count
    
    ; ===== Settings =====
    enabled := false                ; Master enable/disable (starts disabled)
    clipboardEnabled := false       ; Clipboard monitoring enabled
    maxSize := 512000               ; 500KB max per item (increased from 100KB)
    preventDuplicates := true       ; Skip duplicate content?
    isCapturing := false            ; Flag to prevent recursive OnClipboardChange
    captureAttempts := 0            ; Counter to detect stuck states
    lastCaptureTime := 0            ; Timestamp of last capture attempt
    
    ; ===== Activation Settings =====
    holdThreshold := 200            ; Right-click hold time (ms)
    
    ; ===== Theme Colors =====
    colorOccupied := 0xFF4A90E2     ; Bright blue for occupied slots
    colorEmpty := 0xFFE8EEF5        ; Very light blue-gray for empty
    colorHover := 0xFF2E5FBF        ; Rich dark blue for hover
    colorBorder := 0xFF1E3A5F       ; Deep navy border
    colorText := 0xFF0D3B70         ; Dark blue text for readability
    colorDeadZone := 0xFFF5F7FA     ; Off-white dead zone
    colorInnerRing := 0xFFD4E4F7    ; Inner ring background color (lighter blue)
    colorInnerRingText := 0xFF0D3B70 ; Inner ring text color
    colorCenterText := 0xFF1E3A5F   ; Center "Client Hub" text color
    colorCenterSubtext := 0xFF6B8BA8 ; Center "Cancel" text color (lighter)
    colorShadow := 0x80000000       ; Semi-transparent black
    currentTheme := "schwab-pro"    ; Track current theme
    
    ; ===== Logging =====
    logFunc := ""
    
    /**
     * Initialize radial menu with clipboard management
     * @param {Integer} radius - Menu radius in pixels (default: 150)
     * @param {Func} logFunc - Logging callback (optional)
     */
    __New(radius := 150, logFunc := "") {
        this.radius := radius
        this.logFunc := logFunc
        
        ; Initialize GDI+
        this.pToken := Gdip_Startup()
        
        ; Create GUI (hidden initially)
        this._CreateGUI()
        
        ; Initialize 8 empty slots
        Loop 8 {
            this.slots[A_Index] := ""
            this.winClipInstances[A_Index] := ""
            this.previewBitmaps[A_Index] := ""
            this.previewTexts[A_Index] := ""
        }
        
        this._Log("RadialMenu initialized (radius: " . radius . "px) - DISABLED by default")
    }
    
    /**
     * Enable the radial menu (starts clipboard monitoring and activates hotkeys)
     */
    Enable() {
        if (this.enabled) {
            this._Log("Enable() called but already enabled")
            return
        }
        
        this._Log("STATE TRANSITION: disabled → enabled")
        
        this.enabled := true
        this.clipboardEnabled := true
        this.isCapturing := true
        
        ; Clear general slots 7-8 (start fresh)
        this._ClearSlotContent(7)
        this._ClearSlotContent(8)
        this.slots[7] := ""
        this.slots[8] := ""
        this.previewBitmaps[7] := ""
        this.previewBitmaps[8] := ""
        this.previewTexts[7] := ""
        this.previewTexts[8] := ""
        
        ; Start monitoring clipboard
        OnClipboardChange(ObjBindMethod(this, "OnClipboardChanged"))
        
        ; Validate state after enabling
        this._ValidateState()
        
        this._Log("RadialMenu ENABLED - clipboard monitoring started, general slots cleared")
    }
    
    /**
     * Disable the radial menu (stops clipboard monitoring, hides menu)
     */
    Disable() {
        if (!this.enabled) {
            this._Log("Disable() called but already disabled")
            return
        }
        
        this._Log("STATE TRANSITION: enabled → disabled")
        
        this.enabled := false
        this.clipboardEnabled := false
        this.isCapturing := false
        
        ; Stop monitoring clipboard
        OnClipboardChange(ObjBindMethod(this, "OnClipboardChanged"), 0)
        
        ; Hide menu if visible
        if (this.isVisible)
            this.Hide()
        
        this._Log("RadialMenu DISABLED - clipboard monitoring stopped")
    }
    
    /**
     * Clipboard change callback
     * @param {Integer} dataType - 0=empty, 1=text, 2=non-text
     */
    OnClipboardChanged(dataType) {
        if (!this.enabled || !this.clipboardEnabled || !this.isCapturing || dataType = 0)
            return
        
        ; Skip if ClipboardGuards are active (prevents capturing our own operations)
        if (ClipboardGuards.operationCount > 0) {
            this._Log("OnClipboardChanged SKIPPED - operation in progress (count=" . ClipboardGuards.operationCount . ")")
            return
        }
        
        ; Quick Share detection (priority check)
        ; Check if this is a PENPal share message before normal clipboard capture
        if (QuickShare.OnClipboardChanged(dataType)) {
            this._Log("QuickShare message detected and processed, skipping normal capture")
            return  ; Share detected and processed, skip normal capture
        }
        
        ; Guaranteed state restoration using timer (immune to exceptions)
        SetTimer(() => this._RestoreCaptureState(), -100)
        
        captureStartTime := A_TickCount
        
        try {
            ; Prevent recursive calls
            this.isCapturing := false
            this.captureAttempts++
            this.lastCaptureTime := A_TickCount
            
            this._Log("OnClipboardChanged START (dataType=" . dataType . ", attempt=" . this.captureAttempts . ")")
            
            ; Capture using WinClip
            clipData := this.CaptureClipboard()
            
            if (clipData) {
                slotNum := this.AddToSlot(clipData)
                if (slotNum > 0) {
                    this.totalCaptured++
                    captureTime := A_TickCount - captureStartTime
                    this._Log("Captured to slot " . slotNum . " (type: " . clipData.preview.type . ", time: " . captureTime . "ms)")
                } else {
                    this.totalSkipped++
                    this._Log("Capture skipped (duplicate)")
                }
            } else {
                this.captureErrors++
                this._Log("ERROR: CaptureClipboard returned empty")
            }
        } catch as e {
            this.captureErrors++
            this._Log("ERROR in OnClipboardChanged: " . e.Message . " (stack: " . e.Stack . ")")
        }
        
        ; Note: State restoration happens via timer, not here
        ; This ensures it runs even if exception occurs
    }
    
    /**
     * Restore clipboard capture state (called by timer for guaranteed execution)
     */
    _RestoreCaptureState() {
        try {
            if (!this.enabled || !this.clipboardEnabled)
                return
            
            ; Restore capturing state
            wasCapturing := this.isCapturing
            this.isCapturing := true
            
            if (!wasCapturing) {
                this._Log("Capture state RESTORED (was disabled)")
            }
            
            ; Check for stuck state (no capture in last 30 seconds but enabled)
            if (this.lastCaptureTime > 0 && (A_TickCount - this.lastCaptureTime) > 30000) {
                this._Log("WARNING: No clipboard activity in 30s - state appears healthy")
            }
        } catch as e {
            this._Log("ERROR in _RestoreCaptureState: " . e.Message)
        }
    }

    /**
     * Temporarily suspend/resume clipboard capture to avoid self-interference
     * @param {Boolean} flag - true to suspend, false to resume
     * @param {Integer} resumeDelayMs - optional delay before resuming
     */
    SuspendCapture(flag, resumeDelayMs := 0) {
        try {
            if (flag) {
                this.isCapturing := false
            } else {
                if (resumeDelayMs > 0) {
                    SetTimer(() => (this.isCapturing := true), -resumeDelayMs)
                } else {
                    this.isCapturing := true
                }
            }
        } catch as e {
            this._Log("SuspendCapture error: " . e.Message)
        }
    }
    
    /**
     * Capture current clipboard using WinClip
     * @return {Object} Clipboard data object or "" if failed
     */
    CaptureClipboard() {
        ; Small delay to ensure clipboard operation completes
        ; OnClipboardChange can fire before data is fully committed
        Sleep(20)
        
        ; Wait for clipboard to be ready with retry logic
        clipReady := false
        maxRetries := 2
        retryCount := 0
        
        Loop maxRetries + 1 {
            if (ClipWait(1.0)) {
                clipReady := true
                break
            }
            
            retryCount++
            if (retryCount <= maxRetries) {
                this._Log("ClipWait timeout (attempt " . retryCount . "/" . (maxRetries + 1) . ") - retrying...")
                Sleep(50)
            }
        }
        
        if (!clipReady) {
            this._Log("ERROR: ClipWait timeout after " . (maxRetries + 1) . " attempts - clipboard not ready")
            return ""
        }
        
        ; Validate clipboard has content
        if (!A_Clipboard || A_Clipboard = "") {
            ; Check for non-text formats
            hasNonTextFormat := DllCall("IsClipboardFormatAvailable", "uint", 2)  ; CF_BITMAP
                || DllCall("IsClipboardFormatAvailable", "uint", 15)  ; CF_HDROP
                || DllCall("IsClipboardFormatAvailable", "uint", 8)   ; CF_DIB
            
            if (!hasNonTextFormat) {
                this._Log("WARNING: ClipWait succeeded but clipboard appears empty")
                ; Continue anyway - WinClip might still capture custom formats
            }
        }
        
        ; Create WinClip instance and snap current clipboard
        wc := WinClip()
        
        ; Snap clipboard (captures ALL formats)
        ; Don't pre-allocate buffer - let WinClip.Snap() create it
        clipData := ""
        dataSize := 0
        
        try {
            dataSize := wc.Snap(&clipData)
        } catch as e {
            this._Log("ERROR in WinClip.Snap: " . e.Message)
            return ""
        }
        
        if (!dataSize || dataSize = 0) {
            this._Log("WinClip.Snap returned zero size (A_Clipboard='" . SubStr(A_Clipboard, 1, 50) . "')")
            return ""
        }
        
        this._Log("WinClip.Snap successful - captured " . dataSize . " bytes")
        
        ; Check size limit
        if (dataSize > this.maxSize) {
            this._ShowWarning("Clipboard too large (" . Round(dataSize/1024, 1) . " KB). Max: " . Round(this.maxSize/1024) . " KB")
            return ""
        }
        
        ; Detect primary format and generate preview
        preview := this._GeneratePreview()
        
        if (!preview) {
            this._Log("Preview generation failed")
            return ""
        }
        
        ; Calculate hash for duplicate detection
        hash := this._CalculateHash(&clipData, dataSize)
        
        return {
            winClip: wc,              ; WinClip instance (stores clipboard state)
            clipData: clipData,       ; Raw binary data
            dataSize: dataSize,       ; Size in bytes
            preview: preview,         ; Preview info {type, text, bitmap}
            hash: hash                ; For duplicate detection
        }
    }
    
    /**
     * Generate preview for current clipboard content
     * @return {Object} Preview object {type, text, bitmap, fullText}
     */
    _GeneratePreview() {
        ; Check formats in priority order
        
        ; Check for image formats
        if (DllCall("IsClipboardFormatAvailable", "uint", 2)       ; CF_BITMAP
            || DllCall("IsClipboardFormatAvailable", "uint", 8)) { ; CF_DIB
            return this._GenerateImagePreview()
        }
        
        ; Check for files (CF_HDROP)
        if (DllCall("IsClipboardFormatAvailable", "uint", 15)) {
            return this._GenerateFilePreview()
        }
        
        ; Check for formatted text (RTF/HTML)
        rtfFormat := DllCall("RegisterClipboardFormat", "Str", "Rich Text Format", "UInt")
        htmlFormat := DllCall("RegisterClipboardFormat", "Str", "HTML Format", "UInt")
        if (DllCall("IsClipboardFormatAvailable", "uint", rtfFormat)
            || DllCall("IsClipboardFormatAvailable", "uint", htmlFormat)) {
            return this._GenerateFormattedTextPreview()
        }
        
        ; Default: plain text
        return this._GenerateTextPreview()
    }
    
    /**
     * Get label for a slot
     * @param {Integer} slotNum - Slot number (1-8)
     * @return {String} Label text
     */
    _GetSlotLabel(slotNum) {
        static labels := Map(
            1, "Cust",
            2, "A/C",
            3, "SBIC",
            4, "Debit",
            5, "Email",
            6, "IntID",
            7, "1",
            8, "2"
        )
        return labels.Has(slotNum) ? labels[slotNum] : ""
    }
    
    /**
     * Get full title for a slot (for tooltips)
     * @param {Integer} slotNum - Slot number (1-8)
     * @return {String} Full title text
     */
    _GetSlotTitle(slotNum) {
        static titles := Map(
            1, "Customer ID",
            2, "Account Number",
            3, "Checking Account Number",
            4, "Debit Card Number",
            5, "E-mail Address",
            6, "Interaction ID",
            7, "Copy - Slot 1",
            8, "Copy - Slot 2"
        )
        return titles.Has(slotNum) ? titles[slotNum] : "Slot " . slotNum
    }
    
    /**
     * Detect content type and determine target slot
     * @param {String} text - Clipboard text content (trimmed)
     * @return {Integer} Target slot number (1-6 for dedicated, 0 for general slots 7-8)
     */
    _DetectDedicatedSlot(text) {
        ; Trim whitespace
        text := Trim(text)
        
        ; Must be single line
        if (InStr(text, "`n") || InStr(text, "`r"))
            return 0
        
        ; Remove hyphens and spaces for digit counting
        digitsOnly := StrReplace(StrReplace(text, "-", ""), " ", "")
        
        ; Check each dedicated slot type in priority order
        
        ; Slot 5: Email (check first since it contains letters+numbers but isn't slot 6)
        if (RegExMatch(text, "^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$"))
            return 5
        
        ; Slot 1: 10-digit number
        if (StrLen(digitsOnly) = 10 && this._IsDigitsOnly(digitsOnly))
            return 1
        
        ; Slot 2: 8-digit number
        if (StrLen(digitsOnly) = 8 && this._IsDigitsOnly(digitsOnly))
            return 2
        
        ; Slot 3: 12-digit number
        if (StrLen(digitsOnly) = 12 && this._IsDigitsOnly(digitsOnly))
            return 3
        
        ; Slot 4: 16-digit number (digits only)
        if (StrLen(digitsOnly) = 16 && this._IsDigitsOnly(digitsOnly))
            return 4
        
        ; Slot 6: 16-character alphanumeric (must have both letters and digits)
        if (StrLen(text) = 16 && this._IsAlphanumericMixed(text))
            return 6
        
        ; Doesn't match any dedicated slot
        return 0
    }
    
    /**
     * Check if string contains only digits
     */
    _IsDigitsOnly(str) {
        return RegExMatch(str, "^[0-9]+$")
    }
    
    /**
     * Check if string is alphanumeric with both letters and numbers
     */
    _IsAlphanumericMixed(str) {
        hasLetter := RegExMatch(str, "[a-zA-Z]")
        hasDigit := RegExMatch(str, "[0-9]")
        onlyAlphanumeric := RegExMatch(str, "^[a-zA-Z0-9]+$")
        return hasLetter && hasDigit && onlyAlphanumeric
    }
    
    /**
     * Normalize text for dedicated slots (remove hyphens/spaces from numbers)
     */
    _NormalizeForSlot(text, slotNum) {
        ; For number slots (1-4), remove hyphens and spaces
        if (slotNum >= 1 && slotNum <= 4) {
            return StrReplace(StrReplace(Trim(text), "-", ""), " ", "")
        }
        ; For other slots, just trim
        return Trim(text)
    }
    
    /**
     * Extract patterns from text and route to dedicated slots
     * @param {String} text - Full text to scan
     * @param {Object} originalClipData - Original clipboard data for cloning
     * @return {Integer} Number of patterns extracted
     */
    _ExtractAndRoutePatternsFromText(text, originalClipData) {
        extractedCount := 0
        
        ; Define extraction patterns (first match only for each type)
        patterns := Map()
        
        ; Email pattern (Slot 5)
        patterns[5] := {
            regex: "i)[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}",
            name: "Email"
        }
        
        ; 10-digit number (Slot 1)
        patterns[1] := {
            regex: "\b\d{10}\b",
            name: "10-digit"
        }
        
        ; 8-digit number with optional hyphen (Slot 2)
        patterns[2] := {
            regex: "\b\d{4}-?\d{4}\b",
            name: "8-digit"
        }
        
        ; 12-digit number (Slot 3)
        patterns[3] := {
            regex: "\b\d{12}\b",
            name: "12-digit"
        }
        
        ; 16-digit number with optional hyphens (Slot 4)
        patterns[4] := {
            regex: "\b\d{4}-?\d{4}-?\d{4}-?\d{4}\b",
            name: "16-digit"
        }
        
        ; 16-character alphanumeric (Slot 6) - must have both letters and digits
        ; More flexible pattern - matches 16 consecutive alphanumeric chars
        patterns[6] := {
            regex: "[a-zA-Z0-9]{16}",
            name: "16-char alphanumeric"
        }
        
        ; Extract in priority order: Email first, then 16-digit numbers, then others, then alphanumeric
        ; Check slot 4 before slot 6 to avoid matching pure 16-digit numbers as alphanumeric
        for slotNum in [5, 4, 3, 1, 2, 6] {
            patternInfo := patterns[slotNum]
            
            ; For slot 6, we need to find ALL matches and pick the first valid one
            ; because the first 16-char match might be all digits
            if (slotNum = 6) {
                found := false
                startPos := 1
                while (RegExMatch(text, patternInfo.regex, &match, startPos)) {
                    extracted := match[0]
                    
                    ; Skip if it's all digits (would be caught by slot 4)
                    if (RegExMatch(extracted, "^\d+$")) {
                        startPos := match.Pos + 1
                        continue
                    }
                    ; Must have both letters and digits
                    if (!this._IsAlphanumericMixed(extracted)) {
                        startPos := match.Pos + 1
                        continue
                    }
                    
                    found := true
                    break
                }
                
                if (!found)
                    continue
            } else if (RegExMatch(text, patternInfo.regex, &match)) {
                extracted := match[0]
            } else {
                continue
            }
            
            ; Additional validation to avoid matching substrings of longer numbers
            ; Skip if this match is part of a longer number sequence
            if (slotNum >= 1 && slotNum <= 4) {
                ; Check for 16-digit match when looking at shorter digits
                if (slotNum != 4 && RegExMatch(extracted, "^\d+$")) {
                    ; See if there's a longer number around this
                    matchPos := InStr(text, extracted)
                    if (matchPos > 1) {
                        charBefore := SubStr(text, matchPos - 1, 1)
                        if (RegExMatch(charBefore, "\d"))
                            continue  ; Part of longer number
                    }
                    if (matchPos + StrLen(extracted) <= StrLen(text)) {
                        charAfter := SubStr(text, matchPos + StrLen(extracted), 1)
                        if (RegExMatch(charAfter, "\d"))
                            continue  ; Part of longer number
                    }
                }
            }
            
            ; Normalize the extracted text
            normalized := this._NormalizeForSlot(extracted, slotNum)
            
            ; Create synthetic clipData for the extraction
            syntheticClipData := this._CreateSyntheticClipData(normalized, originalClipData)
            
            if (syntheticClipData) {
                ; Route to dedicated slot
                result := this._SetDedicatedSlot(slotNum, syntheticClipData)
                if (result > 0) {
                    extractedCount++
                    this._Log("Extracted " . patternInfo.name . ": " . normalized . " → Slot " . slotNum)
                }
            }
        }
        
        return extractedCount
    }
    
    /**
     * Create a synthetic clipboard data object from extracted text
     * @param {String} text - Extracted text
     * @param {Object} originalClipData - Original clipboard data to base from
     * @return {Object} Synthetic clipData object
     */
    _CreateSyntheticClipData(text, originalClipData) {
        try {
            ; Create a new WinClip instance
            wc := WinClip()
            
            ; Set the text content INTERNALLY (don't touch Windows clipboard)
            if (!wc.iSetText(text)) {
                this._Log("ERROR: iSetText failed")
                return ""
            }
            
            ; Get the internal binary data from the WinClip instance
            clipData := ""
            dataSize := 0
            
            try {
                ; Get size of internal data
                dataSize := wc.iGetSize()
                if (dataSize > 0) {
                    ; Get the actual data
                    clipData := Buffer(dataSize)
                    dataSize := wc._getClipData(&clipData)
                }
            } catch as e {
                this._Log("ERROR getting internal clipData: " . e.Message)
                return ""
            }
            
            if (!dataSize || dataSize = 0)
                return ""
            
            ; Generate preview
            preview := {
                type: "text",
                text: SubStr(text, 1, 50),
                bitmap: "",
                fullText: text
            }
            
            if (StrLen(text) > 50)
                preview.text .= "..."
            
            ; Calculate hash
            hash := this._CalculateHash(&clipData, dataSize)
            
            return {
                winClip: wc,
                clipData: clipData,
                dataSize: dataSize,
                preview: preview,
                hash: hash
            }
        } catch as e {
            this._Log("ERROR in _CreateSyntheticClipData: " . e.Message)
            return ""
        }
    }
    
    /**
     * Generate preview for image clipboard content
     */
    _GenerateImagePreview() {
        try {
            ; Get bitmap from clipboard
            pBitmap := Gdip_CreateBitmapFromClipboard()
            if (!pBitmap)
                return {type: "image", text: "Image", bitmap: "", fullText: ""}
            
            ; Get dimensions
            Gdip_GetImageDimensions(pBitmap, &w, &h)
            
            ; Create thumbnail (64x64)
            pThumbnail := this._CreateThumbnail(pBitmap, 90, 90)  ; 40% larger (was 64x64)
            
            ; Dispose original bitmap (we only keep thumbnail)
            Gdip_DisposeImage(pBitmap)
            
            return {
                type: "image",
                text: "Image " . w . "x" . h,
                bitmap: pThumbnail,
                fullText: "Image " . w . "x" . h . " pixels"
            }
        } catch as e {
            this._Log("ERROR in _GenerateImagePreview: " . e.Message)
            return {type: "image", text: "Image (error)", bitmap: "", fullText: ""}
        }
    }
    
    /**
     * Generate preview for plain text
     */
    _GenerateTextPreview() {
        try {
            text := A_Clipboard
            if (!text || text = "")
                return {type: "text", text: "Empty", bitmap: "", fullText: ""}
            
            ; First 50 chars
            preview := SubStr(text, 1, 50)
            if (StrLen(text) > 50)
                preview .= "..."
            
            return {
                type: "text",
                text: preview,
                bitmap: "",
                fullText: text
            }
        } catch as e {
            this._Log("ERROR in _GenerateTextPreview: " . e.Message)
            return {type: "text", text: "Text (error)", bitmap: "", fullText: ""}
        }
    }
    
    /**
     * Generate preview for formatted text (RTF/HTML)
     */
    _GenerateFormattedTextPreview() {
        try {
            text := A_Clipboard
            if (!text || text = "")
                return {type: "formatted_text", text: "Formatted", bitmap: "", fullText: ""}
            
            preview := SubStr(text, 1, 50)
            if (StrLen(text) > 50)
                preview .= "..."
            
            return {
                type: "formatted_text",
                text: preview,
                bitmap: "",
                fullText: text
            }
        } catch as e {
            this._Log("ERROR in _GenerateFormattedTextPreview: " . e.Message)
            return {type: "formatted_text", text: "Formatted (error)", bitmap: "", fullText: ""}
        }
    }
    
    /**
     * Generate preview for file list
     */
    _GenerateFilePreview() {
        try {
            ; Get file list
            files := []
            if (!DllCall("OpenClipboard", "Ptr", 0))
                return {type: "file", text: "File", bitmap: "", fullText: ""}
            
            hData := DllCall("GetClipboardData", "UInt", 15, "Ptr")
            if (hData) {
                pData := DllCall("GlobalLock", "Ptr", hData, "Ptr")
                fileCount := DllCall("Shell32\DragQueryFile", "Ptr", pData, "UInt", 0xFFFFFFFF, "Ptr", 0, "UInt", 0)
                
                Loop fileCount {
                    filepath := Buffer(260 * 2)
                    DllCall("Shell32\DragQueryFile", "Ptr", pData, "UInt", A_Index-1, "Ptr", filepath, "UInt", 260)
                    files.Push(StrGet(filepath))
                }
                DllCall("GlobalUnlock", "Ptr", hData)
            }
            DllCall("CloseClipboard")
            
            if (files.Length = 0)
                return {type: "file", text: "File", bitmap: "", fullText: ""}
            
            ; Generate preview text
            previewText := files.Length = 1 
                ? SplitPath(files[1]).name
                : files.Length . " files"
            
            ; Get file icon for first file
            pIcon := this._ExtractFileIcon(files[1])
            
            ; Build full text list
            fullText := ""
            for file in files
                fullText .= file . "`n"
            fullText := RTrim(fullText, "`n")
            
            return {
                type: "file",
                text: previewText,
                bitmap: pIcon,
                fullText: fullText,
                files: files
            }
        } catch as e {
            this._Log("ERROR in _GenerateFilePreview: " . e.Message)
            return {type: "file", text: "File (error)", bitmap: "", fullText: ""}
        }
    }
    
    /**
     * Extract Windows shell icon for file
     * @param {String} filePath - Path to file
     * @return {Ptr} GDI+ bitmap of icon, or 0 if failed
     */
    _ExtractFileIcon(filePath) {
        try {
            SHGFI_ICON := 0x100
            SHGFI_SMALLICON := 0x1
            
            sfi := Buffer(A_PtrSize = 8 ? 688 : 352)
            
            result := DllCall("Shell32\SHGetFileInfoW", 
                "Str", filePath,
                "UInt", 0,
                "Ptr", sfi.Ptr,
                "UInt", sfi.Size,
                "UInt", SHGFI_ICON | SHGFI_SMALLICON)
            
            if (!result)
                return 0
            
            hIcon := NumGet(sfi, 0, "Ptr")
            if (!hIcon)
                return 0
            
            ; Convert icon to GDI+ bitmap
            pBitmap := Gdip_CreateBitmapFromHICON(hIcon)
            DllCall("DestroyIcon", "Ptr", hIcon)
            
            ; Scale to 90x90 for consistency (40% larger, was 64x64)
            if (pBitmap) {
                pScaled := this._CreateThumbnail(pBitmap, 90, 90)
                Gdip_DisposeImage(pBitmap)
                return pScaled
            }
            
            return 0
        } catch as e {
            this._Log("ERROR extracting file icon: " . e.Message)
            return 0
        }
    }
    
    /**
     * Create thumbnail from bitmap
     * @param {Ptr} pBitmap - Source bitmap
     * @param {Integer} width - Thumbnail width
     * @param {Integer} height - Thumbnail height
     * @return {Ptr} Thumbnail bitmap
     */
    _CreateThumbnail(pBitmap, width, height) {
        try {
            ; Get original dimensions
            Gdip_GetImageDimensions(pBitmap, &w, &h)
            
            ; Calculate aspect-preserving dimensions
            if (w > h) {
                thumbW := width
                thumbH := Round(h * width / w)
            } else {
                thumbH := height
                thumbW := Round(w * height / h)
            }
            
            ; Create thumbnail bitmap
            pThumb := Gdip_CreateBitmap(width, height)
            G := Gdip_GraphicsFromImage(pThumb)
            Gdip_SetInterpolationMode(G, 7)  ; High quality
            
            ; Center the scaled image
            x := (width - thumbW) // 2
            y := (height - thumbH) // 2
            
            ; Draw scaled image
            Gdip_DrawImage(G, pBitmap, x, y, thumbW, thumbH)
            Gdip_DeleteGraphics(G)
            
            return pThumb
        } catch as e {
            this._Log("ERROR in _CreateThumbnail: " . e.Message)
            return 0
        }
    }
    
    /**
     * Calculate hash for duplicate detection
     * @param {Buffer} clipData - Clipboard data buffer
     * @param {Integer} dataSize - Size in bytes
     * @return {String} Hash string
     */
    _CalculateHash(&clipData, dataSize) {
        try {
            ; Simple hash: size + first/middle/last 8 bytes
            if (dataSize < 24)
                return dataSize . "_" . NumGet(clipData, 0, "UInt64")
            
            first := NumGet(clipData, 0, "UInt64")
            middle := NumGet(clipData, dataSize // 2, "UInt64")
            last := NumGet(clipData, dataSize - 8, "UInt64")
            
            return dataSize . "_" . first . "_" . middle . "_" . last
        } catch {
            return dataSize . "_" . Random(1, 999999)
        }
    }
    
    /**
     * Route clipboard data to appropriate slot
     * Dedicated slots (1-6): Replace existing content
     * General slots (7-8): FIFO rotation
     * @param {Object} clipData - Clipboard data object
     * @return {Integer} Slot number or 0 if skipped
     */
    AddToSlot(clipData) {
        if (!clipData)
            return 0
        
        ; Determine target slot for text content
        targetSlot := 0
        if (clipData.preview.type = "text" || clipData.preview.type = "formatted_text") {
            text := clipData.preview.HasProp("fullText") ? clipData.preview.fullText : ""
            targetSlot := this._DetectDedicatedSlot(text)
            
            if (targetSlot > 0) {
                ; Single-line exact match - normalize and route to dedicated slot
                normalizedText := this._NormalizeForSlot(text, targetSlot)
                
                ; Update the preview text to show normalized version
                clipData.preview.text := SubStr(normalizedText, 1, 50)
                if (StrLen(normalizedText) > 50)
                    clipData.preview.text .= "..."
                clipData.preview.fullText := normalizedText
                
                ; For dedicated slots, replace existing content
                return this._SetDedicatedSlot(targetSlot, clipData)
            } else {
                ; No exact match - try extracting patterns from multi-line or complex text
                extractedCount := this._ExtractAndRoutePatternsFromText(text, clipData)
                if (extractedCount > 0) {
                    this._Log("Extracted " . extractedCount . " patterns from text")
                }
                
                ; Always route the full original text to general slots
                return this._AddToGeneralSlots(clipData)
            }
        }
        
        ; Not text content - route to general slots 7-8
        return this._AddToGeneralSlots(clipData)
    }
    
    /**
     * Set content in a dedicated slot (1-6), replacing existing
     */
    _SetDedicatedSlot(slotNum, clipData) {
        ; For dedicated slots, ALWAYS replace content (even if duplicate)
        ; This allows re-copying the same data to refresh the slot
        existingSlot := this.slots[slotNum]
        
        ; Clear existing slot content if present
        if (existingSlot && IsObject(existingSlot)) {
            this._ClearSlotContent(slotNum)
        }
        
        ; Create new item in dedicated slot
        this.slots[slotNum] := {
            slotNumber: slotNum,
            winClip: clipData.winClip,
            clipData: clipData.clipData,
            dataSize: clipData.dataSize,
            preview: clipData.preview,
            hash: clipData.hash,
            timestamp: A_NowUTC,
            useCount: 0,
            isDedicated: true
        }
        
        ; Store WinClip instance for this slot
        this.winClipInstances[slotNum] := clipData.winClip
        
        ; Store preview for rendering
        this.previewBitmaps[slotNum] := clipData.preview.HasProp("bitmap") ? clipData.preview.bitmap : ""
        this.previewTexts[slotNum] := clipData.preview.text
        
        ; Track hash for this slot
        this.contentHashes[clipData.hash] := slotNum
        
        this._Log("Set dedicated slot " . slotNum . ": " . clipData.preview.type . " (WinClip instance stored)")
        return slotNum
    }
    
    /**
     * Add to general FIFO slots (7-8)
     */
    _AddToGeneralSlots(clipData) {
        ; Check for duplicate in general slots only
        if (this.preventDuplicates) {
            for slotNum in [7, 8] {
                slot := this.slots[slotNum]
                if (slot && IsObject(slot) && slot.hash = clipData.hash) {
                    this._Log("Duplicate in general slots, skipping")
                    return 0
                }
            }
        }
        
        ; Shift slot 7 to slot 8 (drop existing slot 8)
        if (this.slots[8] && IsObject(this.slots[8])) {
            this._ClearSlotContent(8)
        }
        
        if (this.slots[7] && IsObject(this.slots[7])) {
            this.slots[8] := this.slots[7]
            this.slots[8].slotNumber := 8
            this.winClipInstances[8] := this.winClipInstances[7]
            this.previewBitmaps[8] := this.previewBitmaps[7]
            this.previewTexts[8] := this.previewTexts[7]
            this.contentHashes[this.slots[8].hash] := 8
        }
        
        ; Add new item to slot 7
        this.slots[7] := {
            slotNumber: 7,
            winClip: clipData.winClip,
            clipData: clipData.clipData,
            dataSize: clipData.dataSize,
            preview: clipData.preview,
            hash: clipData.hash,
            timestamp: A_NowUTC,
            useCount: 0,
            isDedicated: false
        }
        
        ; Store WinClip instance for this slot
        this.winClipInstances[7] := clipData.winClip
        
        this.previewBitmaps[7] := clipData.preview.HasProp("bitmap") ? clipData.preview.bitmap : ""
        this.previewTexts[7] := clipData.preview.text
        this.contentHashes[clipData.hash] := 7
        
        this._Log("Added to general slot 7: " . clipData.preview.type . " (WinClip instance stored)")
        return 7
    }
    
    /**
     * Clear slot content (helper to avoid duplication)
     */
    _ClearSlotContent(slotNum) {
        slot := this.slots[slotNum]
        if (!slot || !IsObject(slot))
            return
        
        try {
            ; Dispose GDI+ bitmaps with null checks
            if (slot.preview.HasProp("bitmap") && slot.preview.bitmap) {
                try {
                    Gdip_DisposeImage(slot.preview.bitmap)
                    this._Log("Disposed preview bitmap for slot " . slotNum)
                } catch as e {
                    this._Log("ERROR disposing slot preview bitmap: " . e.Message)
                }
            }
            
            if (this.previewBitmaps[slotNum]) {
                try {
                    Gdip_DisposeImage(this.previewBitmaps[slotNum])
                    this._Log("Disposed preview bitmap cache for slot " . slotNum)
                } catch as e {
                    this._Log("ERROR disposing preview bitmap cache: " . e.Message)
                }
            }
            
            ; Clear WinClip instance
            if (this.winClipInstances[slotNum]) {
                this.winClipInstances[slotNum] := ""
                this._Log("Cleared WinClip instance for slot " . slotNum)
            }
            
            ; Remove hash tracking
            if (this.contentHashes.Has(slot.hash)) {
                this.contentHashes.Delete(slot.hash)
            }
            
            ; Explicitly clear all slot data
            this.slots[slotNum] := ""
            this.previewBitmaps[slotNum] := ""
            this.previewTexts[slotNum] := ""
            
        } catch as e {
            this._Log("ERROR in _ClearSlotContent(" . slotNum . "): " . e.Message)
        }
    }
    
    /**
     * Check if hash is duplicate
     * @param {String} hash - Content hash
     * @return {Boolean} True if duplicate
     * @deprecated No longer used - duplicate checking is now per-slot-type
     */
    IsDuplicate(hash) {
        return this.contentHashes.Has(hash)
    }
    
    /**
     * Clear specific slot
     * @param {Integer} slotNum - Slot number (1-8)
     * @param {Boolean} updateCounters - Update occupied count?
     */
    ClearSlot(slotNum, updateCounters := true) {
        if (slotNum < 1 || slotNum > 8)
            return
        
        slot := this.slots[slotNum]
        if (!slot)
            return
        
        ; Dispose GDI+ bitmaps
        if (slot.preview.HasProp("bitmap") && slot.preview.bitmap)
            Gdip_DisposeImage(slot.preview.bitmap)
        
        if (this.previewBitmaps[slotNum])
            Gdip_DisposeImage(this.previewBitmaps[slotNum])
        
        ; Remove hash tracking
        if (this.contentHashes.Has(slot.hash))
            this.contentHashes.Delete(slot.hash)
        
        ; Clear slot
        this.slots[slotNum] := ""
        this.winClipInstances[slotNum] := ""
        this.previewBitmaps[slotNum] := ""
        this.previewTexts[slotNum] := ""
        
        if (updateCounters)
            this.occupiedCount--
    }
    
    /**
     * Clear all slots
     */
    ClearAllSlots() {
        Loop 8
            this.ClearSlot(A_Index)
        
        this.contentHashes := Map()
        this.occupiedCount := 0
        
        this._Log("All slots cleared")
    }
    
    /**
     * Paste content from slot using WinClip
     * @param {Integer} slotNum - Slot number (1-8)
     * @return {Boolean} True if successful
     */
    PasteSlot(slotNum) {
        if (slotNum < 1 || slotNum > 8) {
            this._Log("ERROR: Invalid slot number: " . slotNum)
            return false
        }
        
        slot := this.slots[slotNum]
        if (!slot || !IsObject(slot)) {
            this._Log("ERROR: Slot " . slotNum . " is empty")
            return false
        }
        
        ; Validate slot has necessary data
        if (!slot.HasProp("clipData") || !slot.HasProp("winClip")) {
            this._Log("ERROR: Slot " . slotNum . " missing clipboard data")
            this.pasteErrors++
            return false
        }
        
        pasteStartTime := A_TickCount
        this._Log("Pasting from slot " . slotNum . " (" . slot.preview.type . ")")
        
        try {
            ; Prevent clipboard monitoring during paste (restored after 200ms delay)
            this.isCapturing := false
            SetTimer(() => this._RestoreCaptureState(), -200)
            
            ; Click at the original activation position to set cursor there
            ; This ensures the paste happens where the user originally right-clicked
            CoordMode("Mouse", "Screen")
            Click(this.activationX, this.activationY)
            Sleep(50)  ; Brief pause to ensure click registers
            
            ; Save current clipboard
            originalClip := WinClip()
            originalData := Buffer(0)
            originalSize := 0
            
            try {
                originalSize := originalClip.Snap(&originalData)
            } catch {
                originalSize := 0
            }
            
            ; Restore slot's clipboard data using WinClip
            clipData := slot.clipData
            success := slot.winClip.Restore(&clipData)
            
            if (!success) {
                this._Log("ERROR: WinClip.Restore failed for slot " . slotNum)
                this.pasteErrors++
                ; Restore original clipboard
                if (originalSize > 0) {
                    try {
                        originalClip.Restore(&originalData)
                    } catch as e2 {
                        this._Log("ERROR: Failed to restore original clipboard: " . e2.Message)
                    }
                }
                return false
            }
            
            ; Wait for clipboard with timeout
            if (!ClipWait(1.0)) {
                this._Log("ERROR: Clipboard timeout after restore for slot " . slotNum)
                this.pasteErrors++
                ; Restore original clipboard
                if (originalSize > 0) {
                    try {
                        originalClip.Restore(&originalData)
                    } catch as e2 {
                        this._Log("ERROR: Failed to restore original clipboard: " . e2.Message)
                    }
                }
                return false
            }
            
            ; Send paste command
            Send("^v")
            Sleep(100)
            
            ; Restore original clipboard
            if (originalSize > 0) {
                try {
                    originalClip.Restore(&originalData)
                    this._Log("Original clipboard restored after paste")
                } catch as e {
                    this._Log("WARNING: Failed to restore original clipboard: " . e.Message)
                }
            }
            
            ; Update statistics
            slot.useCount++
            this.totalPasted++
            
            pasteTime := A_TickCount - pasteStartTime
            this._Log("Paste successful from slot " . slotNum . " (time: " . pasteTime . "ms, total pastes: " . this.totalPasted . ")")
            return true
            
        } catch as e {
            this.pasteErrors++
            this._Log("ERROR in PasteSlot(" . slotNum . "): " . e.Message . " (stack: " . e.Stack . ")")
            return false
        }
        
        ; Note: isCapturing restoration happens via timer, not here
    }
    
    /**
     * Get slots for display in radial menu
     * @return {Array} Array of 8 items for rendering
     */
    GetSlotsForDisplay() {
        items := []
        
        Loop 8 {
            slot := this.slots[A_Index]
            
            if (slot && IsObject(slot)) {
                ; Occupied slot
                items.Push({
                    slot_number: A_Index,
                    type: slot.preview.type,
                    preview_text: this.previewTexts[A_Index],
                    full_text: slot.preview.HasProp("fullText") ? slot.preview.fullText : "",
                    preview_bitmap: this.previewBitmaps[A_Index],
                    is_occupied: true
                })
            } else {
                ; Empty slot
                items.Push({
                    slot_number: A_Index,
                    type: "empty",
                    preview_text: "Empty",
                    full_text: "",
                    preview_bitmap: "",
                    is_occupied: false
                })
            }
        }
        
        return items
    }
    
    /**
     * Create layered GUI window
     */
    _CreateGUI() {
        size := (this.radius * 2) + 50
        
        ; Create transparent window using color key
        this.gui := Gui("+AlwaysOnTop -Caption +ToolWindow")
        this.gui.BackColor := "0D47A1"
        this.gui.MarginX := 0
        this.gui.MarginY := 0
        
        ; Make this blue color transparent
        WinSetTransColor("0D47A1", this.gui.Hwnd)
        
        ; Create picture control
        this.pic := this.gui.Add("Picture", "x0 y0 w" . size . " h" . size . " Background0D47A1")
        
        ; Create GDI+ bitmap and graphics
        this.pBitmap := Gdip_CreateBitmap(size, size)
        this.G := Gdip_GraphicsFromImage(this.pBitmap)
        Gdip_SetSmoothingMode(this.G, 4)  ; High quality antialiasing
        Gdip_SetTextRenderingHint(this.G, 5)  ; ClearType grid fit for better text
        
        ; Close handler
        this.gui.OnEvent("Close", ObjBindMethod(this, "Hide"))
        
        this._Log("GUI created (size: " . size . "x" . size . ")")
    }
    
    /**
     * Show menu at specified position
     * @param {Integer} x - Screen X coordinate
     * @param {Integer} y - Screen Y coordinate
     * @param {String} method - "right_click" or "keyboard"
     */
    Show(x, y, method := "right_click") {
        if (!this.enabled || this.isVisible)
            return
        
        showStartTime := A_TickCount
        
        ; Store state
        this.activationX := x
        this.activationY := y
        this.activationTime := A_TickCount
        this.activationMethod := method
        this.isVisible := true
        
        ; Generate items from slots
        this.currentItems := this.GetSlotsForDisplay()
        
        ; Calculate position
        size := (this.radius * 2) + 50
        guiX := x - (size // 2)
        guiY := y - (size // 2)
        
        ; Position window
        this.gui.Show("x" . guiX . " y" . guiY . " w" . size . " h" . size . " Hide NoActivate")
        
        ; Render graphics
        this._RenderMenu()
        
        ; Show window
        this.gui.Show("NoActivate")
        
        ; Guaranteed Z-order: Explicitly set window to always on top
        try {
            WinSetAlwaysOnTop(1, this.gui.Hwnd)
            
            ; Additional explicit topmost positioning using Win32 API
            HWND_TOPMOST := -1
            SWP_NOACTIVATE := 0x0010
            SWP_NOMOVE := 0x0002
            SWP_NOSIZE := 0x0001
            
            DllCall("SetWindowPos", "Ptr", this.gui.Hwnd, "Ptr", HWND_TOPMOST,
                    "Int", 0, "Int", 0, "Int", 0, "Int", 0,
                    "UInt", SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE)
            
            this._Log("Z-order set to TOPMOST for menu window")
        } catch as e {
            this._Log("WARNING: Failed to set Z-order: " . e.Message)
        }
        
        ; Validate window is visible and on top
        if (!WinExist("ahk_id " . this.gui.Hwnd)) {
            this._Log("ERROR: Menu window not visible after Show")
            this.isVisible := false
            return
        }
        
        ; Start mouse tracking timer (16ms for 60fps responsiveness)
        this.mouseTrackTimer := ObjBindMethod(this, "_TrackMouse")
        SetTimer(this.mouseTrackTimer, 16)
        
        showTime := A_TickCount - showStartTime
        this._Log("Menu shown at (" . x . ", " . y . ") via " . method . " (time: " . showTime . "ms)")
    }
    
    /**
     * Hide menu
     */
    Hide() {
        if (!this.isVisible)
            return
        
        ; Stop mouse tracking timer FIRST (before changing state)
        if (this.mouseTrackTimer) {
            try {
                SetTimer(this.mouseTrackTimer, 0)
                this.mouseTrackTimer := ""
                this._Log("Mouse tracking timer stopped")
            } catch as e {
                this._Log("ERROR stopping mouse tracking timer: " . e.Message)
            }
        }
        
        ; Clear state before hiding
        this.currentHoveredSlot := 0
        this.isVisible := false
        
        ; Hide tooltip
        ToolTip()
        
        ; Hide GUI window
        try {
            this.gui.Hide()
        } catch as e {
            this._Log("ERROR hiding GUI: " . e.Message)
        }
        
        this._Log("Menu hidden")
    }
    
    /**
     * Render menu graphics with GDI+
     */
    _RenderMenu() {
        size := (this.radius * 2) + 50
        centerX := size // 2
        centerY := size // 2
        
        ; Clear graphics with transparent color
        Gdip_GraphicsClear(this.G, 0xFF0D47A1)
        
        ; Draw 8 pie segments
        anglePerSegment := 360 / 8
        
        Loop 8 {
            slotNum := A_Index
            startAngle := (slotNum - 1) * anglePerSegment - 90
            
            item := this.currentItems[slotNum]
            
            ; Determine colors
            if (item && item.is_occupied) {
                fillColor := this.colorOccupied
                borderColor := this.colorBorder
            } else {
                fillColor := this.colorEmpty
                borderColor := this.colorBorder
            }
            
            ; Highlight if hovered
            if (slotNum = this.currentHoveredSlot) {
                fillColor := this.colorHover
                
                ; Draw outer glow
                pBrushGlow := Gdip_BrushCreateSolid(0x404A90E2)
                Gdip_FillPie(this.G, pBrushGlow,
                    centerX - this.radius - 3, centerY - this.radius - 3,
                    (this.radius + 3) * 2, (this.radius + 3) * 2,
                    startAngle, anglePerSegment)
                Gdip_DeleteBrush(pBrushGlow)
            }
            
            ; Draw filled pie segment
            pBrush := Gdip_BrushCreateSolid(fillColor)
            Gdip_FillPie(this.G, pBrush,
                centerX - this.radius, centerY - this.radius,
                this.radius * 2, this.radius * 2,
                startAngle, anglePerSegment)
            Gdip_DeleteBrush(pBrush)
            
            ; Draw border
            pPen := Gdip_CreatePen(borderColor, 3)
            Gdip_DrawPie(this.G, pPen,
                centerX - this.radius, centerY - this.radius,
                this.radius * 2, this.radius * 2,
                startAngle, anglePerSegment)
            Gdip_DeletePen(pPen)
            
            ; Draw content preview
            if (item) {
                this._DrawSlotContent(centerX, centerY, slotNum, startAngle, item)
            }
        }
        
        ; Draw inner ring with slot labels
        Loop 8 {
            slotNum := A_Index
            startAngle := (slotNum - 1) * anglePerSegment - 90
            
            ; Draw inner ring segment
            pBrushInner := Gdip_BrushCreateSolid(this.colorInnerRing)
            Gdip_FillPie(this.G, pBrushInner,
                centerX - this.innerRingRadius, centerY - this.innerRingRadius,
                this.innerRingRadius * 2, this.innerRingRadius * 2,
                startAngle, anglePerSegment)
            Gdip_DeleteBrush(pBrushInner)
            
            ; Draw inner ring border
            pPenInner := Gdip_CreatePen(this.colorBorder, 2)
            Gdip_DrawPie(this.G, pPenInner,
                centerX - this.innerRingRadius, centerY - this.innerRingRadius,
                this.innerRingRadius * 2, this.innerRingRadius * 2,
                startAngle, anglePerSegment)
            Gdip_DeletePen(pPenInner)
            
            ; Draw label text on inner ring
            angleRadians := (startAngle + 22.5) * 0.0174533
            labelDistance := (this.centerRadius + this.innerRingRadius) / 2
            labelX := centerX + labelDistance * Cos(angleRadians)
            labelY := centerY + labelDistance * Sin(angleRadians)
            
            label := this._GetSlotLabel(slotNum)
            pFont := Gdip_FontFamilyCreate("Segoe UI")
            pFontLabel := Gdip_FontCreate(pFont, 14, 1)  ; Size 14, Bold - 40% larger (was 10)
            pFormat := Gdip_StringFormatCreate()
            Gdip_SetStringFormatAlign(pFormat, 1)  ; Center horizontally
            
            ; Special handling for slot 6 (IntID on two lines)
            if (slotNum = 6) {
                ; Draw "Int" on first line (40% larger dimensions)
                rectFLabel1 := Buffer(16)
                NumPut("Float", labelX - 42, "Float", labelY - 15, "Float", 84, "Float", 17, rectFLabel1)
                pBrushLabel := Gdip_BrushCreateSolid(this.colorInnerRingText)
                Gdip_DrawString(this.G, "Int", pFontLabel, pFormat, pBrushLabel, &rectFLabel1)
                Gdip_DeleteBrush(pBrushLabel)
                
                ; Draw "ID" on second line (40% larger dimensions)
                rectFLabel2 := Buffer(16)
                NumPut("Float", labelX - 42, "Float", labelY + 2, "Float", 84, "Float", 17, rectFLabel2)
                pBrushLabel := Gdip_BrushCreateSolid(this.colorInnerRingText)
                Gdip_DrawString(this.G, "ID", pFontLabel, pFormat, pBrushLabel, &rectFLabel2)
                Gdip_DeleteBrush(pBrushLabel)
            } else {
                ; Single line label (40% larger dimensions)
                rectFLabel := Buffer(16)
                NumPut("Float", labelX - 42, "Float", labelY - 11, "Float", 84, "Float", 22, rectFLabel)
                pBrushLabel := Gdip_BrushCreateSolid(this.colorInnerRingText)
                Gdip_DrawString(this.G, label, pFontLabel, pFormat, pBrushLabel, &rectFLabel)
                Gdip_DeleteBrush(pBrushLabel)
            }
            
            Gdip_DeleteStringFormat(pFormat)
            Gdip_DeleteFont(pFontLabel)
            Gdip_DeleteFontFamily(pFont)
        }
        
        ; Draw center dead zone with gradient effect
        pBrushShadow := Gdip_BrushCreateSolid(0x40000000)
        Gdip_FillEllipse(this.G, pBrushShadow,
            centerX - this.centerRadius + 2, centerY - this.centerRadius + 2,
            this.centerRadius * 2, this.centerRadius * 2)
        Gdip_DeleteBrush(pBrushShadow)
        
        pBrush := Gdip_BrushCreateSolid(this.colorDeadZone)
        Gdip_FillEllipse(this.G, pBrush,
            centerX - this.centerRadius, centerY - this.centerRadius,
            this.centerRadius * 2, this.centerRadius * 2)
        Gdip_DeleteBrush(pBrush)
        
        pPen := Gdip_CreatePen(this.colorBorder, 3)
        Gdip_DrawEllipse(this.G, pPen,
            centerX - this.centerRadius, centerY - this.centerRadius,
            this.centerRadius * 2, this.centerRadius * 2)
        Gdip_DeletePen(pPen)
        
        ; Add "Client Hub" text at top
        pFont := Gdip_FontFamilyCreate("Segoe UI")
        pFontTitle := Gdip_FontCreate(pFont, 17, 1)  ; Size 17, Bold - 40% larger (was 12)
        pFormat := Gdip_StringFormatCreate()
        Gdip_SetStringFormatAlign(pFormat, 1)  ; Center horizontally
        
        rectFTitle := Buffer(16)
        NumPut("Float", centerX - this.centerRadius, "Float", centerY - 22, 
                "Float", this.centerRadius * 2, "Float", 20, rectFTitle)
        
        pBrushTitle := Gdip_BrushCreateSolid(this.colorCenterText)
        Gdip_DrawString(this.G, "Client Hub", pFontTitle, pFormat, pBrushTitle, &rectFTitle)
        Gdip_DeleteBrush(pBrushTitle)
        Gdip_DeleteFont(pFontTitle)
        
        ; Add "Cancel" text at bottom
        pFontCancel := Gdip_FontCreate(pFont, 13, 0)  ; Size 13, Regular - 40% larger (was 9)
        rectFCancel := Buffer(16)
        NumPut("Float", centerX - this.centerRadius, "Float", centerY + 11, 
                "Float", this.centerRadius * 2, "Float", 18, rectFCancel)
        
        pBrushCancel := Gdip_BrushCreateSolid(this.colorCenterSubtext)
        Gdip_DrawString(this.G, "Cancel", pFontCancel, pFormat, pBrushCancel, &rectFCancel)
        
        Gdip_DeleteBrush(pBrushCancel)
        Gdip_DeleteStringFormat(pFormat)
        Gdip_DeleteFont(pFontCancel)
        Gdip_DeleteFontFamily(pFont)
        
        ; Update display
        this._UpdateLayeredWindow()
    }
    
    /**
     * Draw slot content (text, image, or icon)
     */
    _DrawSlotContent(centerX, centerY, slotNum, startAngle, item) {
        ; Calculate angle for this segment (middle of 45° segment)
        angleRadians := (startAngle + 22.5) * 0.0174533
        
        ; Position content in outer ring area
        contentDistance := this.radius * 0.75
        contentX := centerX + contentDistance * Cos(angleRadians)
        contentY := centerY + contentDistance * Sin(angleRadians)
        
        ; Draw based on type
        if (item.type = "image" && item.preview_bitmap) {
            ; Draw image thumbnail (40% larger - 90x90, was 64x64)
            Gdip_DrawImage(this.G, item.preview_bitmap,
                contentX - 45, contentY - 45, 90, 90)
        } else {
            ; Draw text preview
            previewText := item.preview_text
            if (StrLen(previewText) > 35)
                previewText := SubStr(previewText, 1, 35) . "..."
            
            pFont := Gdip_FontFamilyCreate("Segoe UI")
            pFontObject := Gdip_FontCreate(pFont, 13, 0)  ; Size 13, Regular - 40% larger (was 9)
            pFormat := Gdip_StringFormatCreate()
            Gdip_SetStringFormatAlign(pFormat, 1)  ; Center align
            
            ; Position text preview centered on content position (40% larger dimensions)
            rectF := Buffer(16)
            NumPut("Float", contentX - 63, "Float", contentY - 17, "Float", 126, "Float", 34, rectF)
            
            ; Draw text shadow (40% larger dimensions)
            rectFShadow := Buffer(16)
            NumPut("Float", contentX - 62, "Float", contentY - 16, "Float", 126, "Float", 34, rectFShadow)
            pBrushShadow := Gdip_BrushCreateSolid(0xB0000000)
            Gdip_DrawString(this.G, previewText, pFontObject, pFormat, pBrushShadow, &rectFShadow)
            Gdip_DeleteBrush(pBrushShadow)
            
            ; Draw text
            pBrush := Gdip_BrushCreateSolid(this.colorText)
            Gdip_DrawString(this.G, previewText, pFontObject, pFormat, pBrush, &rectF)
            Gdip_DeleteBrush(pBrush)
            
            Gdip_DeleteStringFormat(pFormat)
            Gdip_DeleteFont(pFontObject)
            Gdip_DeleteFontFamily(pFont)
        }
    }
    
    /**
     * Update picture control with rendered bitmap
     */
    _UpdateLayeredWindow() {
        ; Use single temp file, overwrite each time to prevent accumulation
        if (!this.tempFile || this.tempFile = "") {
            this.tempFile := A_Temp . "\radialmenu_display.png"
        }
        
        ; Delete old temp file if it exists
        if (FileExist(this.tempFile)) {
            try {
                FileDelete(this.tempFile)
            } catch as e {
                ; File might be in use, generate new name
                this.tempFile := A_Temp . "\radialmenu_display_" . A_TickCount . ".png"
            }
        }
        
        result := Gdip_SaveBitmapToFile(this.pBitmap, this.tempFile)
        
        if (result = 0) {
            try {
                this.pic.Value := "*w" . ((this.radius * 2) + 50) . " *h" . ((this.radius * 2) + 50) . " " . this.tempFile
                this._Log("Rendered menu to: " . this.tempFile)
            } catch as e {
                this.renderErrors++
                this._Log("ERROR: Failed to load bitmap: " . e.Message)
            }
        } else {
            this.renderErrors++
            this._Log("ERROR: Failed to save bitmap, result=" . result)
        }
    }
    
    /**
     * Track mouse position for hover detection (timer-based, works everywhere)
     */
    _TrackMouse() {
        ; Double-check visibility (safety mechanism)
        if (!this.isVisible) {
            ; Stop this timer if somehow still running
            if (this.mouseTrackTimer) {
                SetTimer(this.mouseTrackTimer, 0)
                this.mouseTrackTimer := ""
            }
            return
        }
        
        ; Always use screen coordinates for consistency
        CoordMode("Mouse", "Screen")
        MouseGetPos(&screenX, &screenY)
        
        ; Calculate GUI window position
        size := (this.radius * 2) + 50
        guiX := this.activationX - (size // 2)
        guiY := this.activationY - (size // 2)
        
        ; Calculate mouse position relative to GUI window
        relativeX := screenX - guiX
        relativeY := screenY - guiY
        
        ; Get hovered slot
        hoveredSlot := this._GetHoveredSlot(relativeX, relativeY)
        
        ; Update if hover changed
        if (hoveredSlot != this.currentHoveredSlot) {
            this.currentHoveredSlot := hoveredSlot
            this._RenderMenu()
            this._UpdateTooltip(hoveredSlot)
        }
    }
    
    /**
     * Get tooltip position (left or right side of menu, vertically centered)
     * @return {Object} {x, y} screen coordinates for tooltip
     */
    _GetTooltipPosition() {
        ; Get screen dimensions
        screenWidth := A_ScreenWidth
        screenHeight := A_ScreenHeight
        
        ; Menu edge is at radius (150px) from activation point
        menuRightEdge := this.activationX + this.radius
        menuLeftEdge := this.activationX - this.radius
        
        ; Estimate tooltip width (conservative guess: 300px)
        tooltipWidth := 300
        gap := 15  ; Gap between menu edge and tooltip
        
        ; Check if there's room on the right side
        spaceOnRight := screenWidth - menuRightEdge
        spaceOnLeft := menuLeftEdge
        
        tooltipX := 0
        
        if (spaceOnRight >= tooltipWidth + gap) {
            ; Position on right side
            tooltipX := menuRightEdge + gap + 35
            tooltipY := this.activationY - 125  ; 25px higher than before (was -60)
        } else if (spaceOnLeft >= tooltipWidth + gap) {
            ; Position on left side (tooltip grows to the right from this point)
            tooltipX := menuLeftEdge - gap - tooltipWidth + 55  ; 45px to the right
            tooltipY := this.activationY - 125  ; 25px higher than before (was -60)
        } else {
            ; Fallback: position on the side with more space
            if (spaceOnRight > spaceOnLeft) {
                tooltipX := menuRightEdge + gap
                tooltipY := this.activationY - 85
            } else {
                tooltipX := menuLeftEdge - gap - tooltipWidth + 25
                tooltipY := this.activationY - 85
            }
        }
        
        return {
            x: tooltipX,
            y: tooltipY
        }
    }
    
    /**
     * Update tooltip based on hovered slot (stable position, left or right of menu)
     */
    _UpdateTooltip(slotNum) {
        ; Clear tooltip if invalid slot or empty
        if (slotNum < 1 || slotNum > 8) {
            ToolTip()
            return
        }
        
        item := this.currentItems[slotNum]
        
        if (!item || !item.is_occupied) {
            ToolTip()
            return
        }
        
        ; Get the slot title
        slotTitle := this._GetSlotTitle(slotNum)
        
        ; Build tooltip text
        tooltipText := slotTitle . "`n"
        tooltipText .= "━━━━━━━━━━━━━━━━━━━━`n"
        
        Switch item.type {
            Case "text", "formatted_text":
                preview := item.HasProp("full_text") ? item.full_text : item.preview_text
                if (StrLen(preview) > 200)
                    preview := SubStr(preview, 1, 200) . "..."
                tooltipText .= preview
            
            Case "image":
                tooltipText .= item.preview_text . "`n(Click to paste image)"
            
            Case "file":
                tooltipText .= item.preview_text . "`n(Click to paste file)"
            
            Default:
                tooltipText .= item.preview_text
        }
        
        ; Get single stable position (same for all slots, left or right of menu)
        pos := this._GetTooltipPosition()
        
        ; Show tooltip at fixed position (stays in same place regardless of slot)
        CoordMode("ToolTip", "Screen")
        ToolTip(tooltipText, pos.x, pos.y)
    }
    
    /**
     * Get which slot mouse is hovering over
     * @return {Integer} 0=dead zone, 1-8=slot, -1=outside
     */
    _GetHoveredSlot(mouseX, mouseY) {
        size := (this.radius * 2) + 50
        centerX := size // 2
        centerY := size // 2
        
        ; Calculate distance from center
        dx := mouseX - centerX
        dy := mouseY - centerY
        distance := Sqrt(dx * dx + dy * dy)
        
        ; Check if in dead zone
        if (distance < this.centerRadius)
            return 0
        
        ; Check if outside menu
        if (distance > this.radius)
            return -1
        
        ; Calculate angle
        if (dx = 0)
            angle := (dy > 0) ? 90 : 270
        else
            angle := ATan(dy / dx) * 57.2958
        
        ; Adjust for quadrant
        if (dx < 0)
            angle += 180
        else if (dy < 0)
            angle += 360
        
        ; Rotate so 0° is at top
        angle := Mod(angle + 90, 360)
        
        ; Determine segment
        segment := Floor(angle / 45) + 1
        if (segment > 8)
            segment := 1
        
        return segment
    }
    
    /**
     * Set theme and update colors
     * @param {String} themeName - Theme name
     */
    SetTheme(themeName) {
        this.currentTheme := themeName
        
        switch themeName {
            case "schwab-pro":
                this.colorOccupied := 0xFF4A90E2
                this.colorEmpty := 0xFFE8EEF5
                this.colorHover := 0xFF2E5FBF
                this.colorBorder := 0xFF1E3A5F
                this.colorText := 0xFF0D3B70
                this.colorDeadZone := 0xFFF5F7FA
                this.colorInnerRing := 0xFFD4E4F7
                this.colorInnerRingText := 0xFF0D3B70
                this.colorCenterText := 0xFF1E3A5F
                this.colorCenterSubtext := 0xFF6B8BA8
                this.colorShadow := 0x80000000
                
            case "aurora":
                this.colorOccupied := 0xFF7AA2F7
                this.colorEmpty := 0xFFE0E7FF
                this.colorHover := 0xFF5D7FCC
                this.colorBorder := 0xFF3D5A99
                this.colorText := 0xFF3D5A99
                this.colorDeadZone := 0xFFF0F3FF
                this.colorInnerRing := 0xFFC7D7FF
                this.colorInnerRingText := 0xFF3D5A99
                this.colorCenterText := 0xFF3D5A99
                this.colorCenterSubtext := 0xFF8099CC
                this.colorShadow := 0x80000000
                
            case "minimalist-dark":
                this.colorOccupied := 0xFF5C7CFA
                this.colorEmpty := 0xFF2C3E50
                this.colorHover := 0xFF4A6FE8
                this.colorBorder := 0xFF1A252F
                this.colorText := 0xFFE6E9EF
                this.colorDeadZone := 0xFF34495E
                this.colorInnerRing := 0xFF3E5266
                this.colorInnerRingText := 0xFFE6E9EF
                this.colorCenterText := 0xFFE6E9EF
                this.colorCenterSubtext := 0xFFA0A8B0
                this.colorShadow := 0x80000000
                
            case "minimalist-light":
                this.colorOccupied := 0xFF3B82F6
                this.colorEmpty := 0xFFF3F4F6
                this.colorHover := 0xFF2563EB
                this.colorBorder := 0xFF1F2937
                this.colorText := 0xFF1F2937
                this.colorDeadZone := 0xFFFFFFFF
                this.colorInnerRing := 0xFFE5E7EB
                this.colorInnerRingText := 0xFF1F2937
                this.colorCenterText := 0xFF1F2937
                this.colorCenterSubtext := 0xFF6B7280
                this.colorShadow := 0x40000000
                
            default:
                this.colorOccupied := 0xFF4A90E2
                this.colorEmpty := 0xFFE8EEF5
                this.colorHover := 0xFF2E5FBF
                this.colorBorder := 0xFF1E3A5F
                this.colorText := 0xFF0D3B70
                this.colorDeadZone := 0xFFF5F7FA
                this.colorInnerRing := 0xFFD4E4F7
                this.colorInnerRingText := 0xFF0D3B70
                this.colorCenterText := 0xFF1E3A5F
                this.colorCenterSubtext := 0xFF6B8BA8
                this.colorShadow := 0x80000000
        }
        
        this._Log("Theme set to: " . themeName)
        
        if (this.isVisible) {
            this._RenderMenu()
        }
    }
    
    /**
     * Show warning tooltip
     */
    _ShowWarning(message) {
        ToolTip(message)
        SetTimer(() => ToolTip(), -3000)
    }
    
    /**
     * Validate internal state consistency
     * @return {Boolean} True if state is valid
     */
    _ValidateState() {
        issues := []
        
        ; Check enabled/clipboardEnabled/isCapturing consistency
        if (this.enabled && !this.clipboardEnabled) {
            issues.Push("enabled=true but clipboardEnabled=false")
        }
        
        if (this.clipboardEnabled && !this.enabled) {
            issues.Push("clipboardEnabled=true but enabled=false")
        }
        
        ; Check for stuck capture state
        if (!this.isCapturing && this.enabled && this.clipboardEnabled) {
            if (this.lastCaptureTime > 0 && (A_TickCount - this.lastCaptureTime) < 5000) {
                issues.Push("isCapturing=false but was recently active (possible stuck state)")
            }
        }
        
        ; Check timer state
        if (this.isVisible && !this.mouseTrackTimer) {
            issues.Push("isVisible=true but mouseTrackTimer not set")
        }
        
        if (!this.isVisible && this.mouseTrackTimer) {
            issues.Push("isVisible=false but mouseTrackTimer still active")
        }
        
        if (issues.Length > 0) {
            this._Log("STATE VALIDATION FAILED: " . issues.Length . " issues found")
            for issue in issues {
                this._Log("  - " . issue)
            }
            return false
        }
        
        return true
    }
    
    /**
     * Attempt to recover from stuck state
     */
    _RecoverFromStuckState() {
        this._Log("Attempting state recovery...")
        
        ; Force restore capture state
        if (this.enabled && this.clipboardEnabled && !this.isCapturing) {
            this.isCapturing := true
            this._Log("Forced isCapturing := true")
        }
        
        ; Clean up orphaned timer
        if (!this.isVisible && this.mouseTrackTimer) {
            SetTimer(this.mouseTrackTimer, 0)
            this.mouseTrackTimer := ""
            this._Log("Cleaned up orphaned mouse tracking timer")
        }
        
        this._Log("State recovery complete")
    }
    
    /**
     * Dump diagnostic information for debugging
     */
    _DiagnosticDump() {
        this._Log("=== DIAGNOSTIC DUMP ===")
        this._Log("enabled: " . this.enabled)
        this._Log("clipboardEnabled: " . this.clipboardEnabled)
        this._Log("isCapturing: " . this.isCapturing)
        this._Log("isVisible: " . this.isVisible)
        this._Log("captureAttempts: " . this.captureAttempts)
        this._Log("lastCaptureTime: " . this.lastCaptureTime . " (" . (A_TickCount - this.lastCaptureTime) . "ms ago)")
        this._Log("mouseTrackTimer: " . (this.mouseTrackTimer ? "ACTIVE" : "NULL"))
        this._Log("Stats - Captured: " . this.totalCaptured . ", Skipped: " . this.totalSkipped . ", Pasted: " . this.totalPasted)
        this._Log("Errors - Capture: " . this.captureErrors . ", Paste: " . this.pasteErrors . ", Render: " . this.renderErrors)
        
        ; Count occupied slots
        occupiedSlots := 0
        for slotNum in [1,2,3,4,5,6,7,8] {
            if (this.slots[slotNum] && IsObject(this.slots[slotNum]))
                occupiedSlots++
        }
        this._Log("Occupied slots: " . occupiedSlots . "/8")
        this._Log("======================")
    }
    
    /**
     * Log message
     */
    _Log(msg) {
        ; Skip all logging in production mode (except errors/warnings)
        if (!this.debugMode && !InStr(msg, "ERROR") && !InStr(msg, "WARNING"))
            return
        
        if (this.logFunc)
            this.logFunc.Call("[RadialMenu] " . msg)
    }
    
    /**
     * Cleanup resources
     */
    __Delete() {
        this._Log("RadialMenu cleanup started")
        
        try {
            ; Stop all timers explicitly
            if (this.mouseTrackTimer) {
                try {
                    SetTimer(this.mouseTrackTimer, 0)
                    this.mouseTrackTimer := ""
                    this._Log("Stopped mouse tracking timer")
                } catch as e {
                    this._Log("ERROR stopping timer: " . e.Message)
                }
            }
            
            ; Hide and destroy GUI window
            if (this.gui) {
                try {
                    if (this.isVisible) {
                        this.Hide()
                    }
                    this.gui.Destroy()
                    this._Log("GUI destroyed")
                } catch as e {
                    this._Log("ERROR destroying GUI: " . e.Message)
                }
            }
            
            ; Clear all slots (disposes bitmaps and WinClip instances)
            try {
                this.ClearAllSlots()
                this._Log("All slots cleared")
            } catch as e {
                this._Log("ERROR clearing slots: " . e.Message)
            }
            
            ; Dispose GDI+ graphics context
            if (this.G) {
                try {
                    Gdip_DeleteGraphics(this.G)
                    this.G := ""
                    this._Log("GDI+ graphics deleted")
                } catch as e {
                    this._Log("ERROR deleting graphics: " . e.Message)
                }
            }
            
            ; Dispose GDI+ bitmap
            if (this.pBitmap) {
                try {
                    Gdip_DisposeImage(this.pBitmap)
                    this.pBitmap := ""
                    this._Log("GDI+ bitmap disposed")
                } catch as e {
                    this._Log("ERROR disposing bitmap: " . e.Message)
                }
            }
            
            ; Shutdown GDI+
            if (this.pToken) {
                try {
                    Gdip_Shutdown(this.pToken)
                    this.pToken := ""
                    this._Log("GDI+ shutdown")
                } catch as e {
                    this._Log("ERROR shutting down GDI+: " . e.Message)
                }
            }
            
            ; Delete temp file if it exists
            if (this.tempFile && FileExist(this.tempFile)) {
                try {
                    FileDelete(this.tempFile)
                    this._Log("Temp file deleted: " . this.tempFile)
                } catch as e {
                    this._Log("WARNING: Failed to delete temp file: " . e.Message)
                }
            }
            
            ; Clear all Maps
            try {
                this.slots := Map()
                this.winClipInstances := Map()
                this.contentHashes := Map()
                this.previewBitmaps := Map()
                this.previewTexts := Map()
                this._Log("All Maps cleared")
            } catch as e {
                this._Log("ERROR clearing Maps: " . e.Message)
            }
            
        } catch as e {
            this._Log("ERROR in __Delete: " . e.Message)
        }
        
        this._Log("RadialMenu destroyed - Stats: Captured=" . this.totalCaptured 
                  . " Pasted=" . this.totalPasted 
                  . " Errors(C=" . this.captureErrors . ",P=" . this.pasteErrors . ",R=" . this.renderErrors . ")")
    }
}