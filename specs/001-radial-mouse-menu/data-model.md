# Data Model: Radial Mouse Menu Clipboard Manager

**Feature**: 001-radial-mouse-menu  
**Date**: 2025-10-07  
**Status**: Design Complete ✅

---

## Overview

This document defines all data structures, database schemas, and state management for the radial clipboard feature.

---

## In-Memory Data Structures (Primary Storage)

### ClipboardSlot Object

```ahk
class ClipboardSlot {
    /**
     * Represents one clipboard storage slot (1-8)
     */
    slot_number     ; Integer: 1-8
    content_type    ; String: "text" | "formatted_text" | "image" | "file"
    content_data    ; Mixed type based on content_type:
                    ;   - text: String
                    ;   - formatted_text: ClipboardAll binary data
                    ;   - image: GDI+ bitmap handle (pBitmap)
                    ;   - file: Array of file path strings
    captured_timestamp ; Integer: A_NowUTC when copied
    size_bytes      ; Integer: Approximate size for memory management
    preview_data    ; Mixed: String preview or GDI+ thumbnail bitmap handle
    content_hash    ; String: SHA-256 hash for duplicate detection
    
    __New(slot_num, type, data, timestamp, size, preview, hash) {
        this.slot_number := slot_num
        this.content_type := type
        this.content_data := data
        this.captured_timestamp := timestamp
        this.size_bytes := size
        this.preview_data := preview
        this.content_hash := hash
    }
    
    /**
     * Get display preview text
     * @return {String} Human-readable preview
     */
    GetPreviewText() {
        Switch this.content_type {
            Case "text", "formatted_text":
                return this.preview_data  ; First 50 chars
            Case "image":
                return "Image"
            Case "file":
                return this.content_data.Length = 1 
                    ? SplitPath(this.content_data[1]).name 
                    : this.content_data.Length . " files"
        }
    }
    
    /**
     * Check if slot is empty
     * @return {Boolean}
     */
    IsEmpty() {
        return !this.content_data
    }
    
    /**
     * Clear slot data (free memory)
     */
    Clear() {
        ; Dispose GDI+ bitmaps if present
        if (this.content_type = "image") {
            if (this.content_data)
                Gdip_DisposeImage(this.content_data)
            if (IsObject(this.preview_data))
                Gdip_DisposeImage(this.preview_data)
        }
        
        this.content_data := ""
        this.preview_data := ""
    }
}
```

### SlotManager State

```ahk
class ClipboardSlotManager {
    slots := Map()              ; Key: Integer 1-8, Value: ClipboardSlot object
    nextSlotIndex := 1          ; Next slot to fill (1-8)
    occupiedCount := 0          ; Number of filled slots
    contentHashes := Map()      ; Key: hash, Value: slot_number (for duplicate detection)
    
    totalCaptured := 0          ; Statistics: total items captured
    totalSkipped := 0           ; Statistics: duplicates skipped
    slotUsageCounts := Map()    ; Key: slot_number, Value: paste count
}
```

### RadialMenu State

```ahk
class RadialMenuGUI {
    isVisible := false          ; Whether menu is currently shown
    currentHoveredSlot := 0     ; 0=dead zone, -1=outside, 1-8=slot
    activationX := 0            ; Original right-click X position
    activationY := 0            ; Original right-click Y position
    activationTime := 0         ; A_TickCount when opened
    activationMethod := ""      ; "right_click" or "keyboard"
    
    ; GUI components
    gui := ""                   ; Gui object
    pBitmap := ""               ; GDI+ bitmap for rendering
    G := ""                     ; GDI+ graphics context
    hdc := ""                   ; Device context
    hbitmap := ""               ; HBITMAP for window
}
```

---

## Database Schema (Optional Persistence)

### Table: clipboard_history

Stores clipboard slots when persistence is enabled in settings.

```sql
CREATE TABLE IF NOT EXISTS clipboard_history (
    slot_number INTEGER PRIMARY KEY,
    content_type TEXT NOT NULL CHECK(content_type IN ('text', 'formatted_text', 'image', 'file')),
    content_data BLOB,           -- Serialized content (see format below)
    captured_timestamp INTEGER NOT NULL,
    size_bytes INTEGER NOT NULL,
    preview_text TEXT,
    content_hash TEXT NOT NULL,
    use_count INTEGER DEFAULT 0,
    last_used_timestamp INTEGER,
    created_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
);

CREATE INDEX IF NOT EXISTS idx_clipboard_timestamp 
    ON clipboard_history(captured_timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_clipboard_hash 
    ON clipboard_history(content_hash);

CREATE INDEX IF NOT EXISTS idx_clipboard_usage 
    ON clipboard_history(use_count DESC);
```

**Serialization Formats by Type:**

| Type | Storage Format | Notes |
|------|---------------|-------|
| text | Plain UTF-8 string | Direct storage |
| formatted_text | Base64-encoded ClipboardAll binary | Preserves all formats |
| image | Base64-encoded PNG bytes | Convert bitmap to PNG for storage |
| file | JSON array of paths: `["C:\\path\\file.txt"]` | Paths only, not file content |

**Sample Data:**
```sql
-- Text slot
INSERT INTO clipboard_history VALUES (
    1, 'text', 'Hello World',
    1696704000, 11, 'Hello World',
    'a591a6d40bf420404a011733cfb7b190d62c65bf0bcda32b57b277d9ad9f146e',
    5, 1696704100, 1696704000
);

-- Image slot (simplified)
INSERT INTO clipboard_history VALUES (
    2, 'image', '[BASE64_PNG_DATA_HERE]',
    1696704010, 15360, 'Image',
    '8f434346648f6b96df89dda901c5176b10a6d83961dd3c1ac88b59b2dc327aa4',
    2, 1696704200, 1696704010
);
```

### Table: clipboard_stats

Track overall usage statistics.

```sql
CREATE TABLE IF NOT EXISTS clipboard_stats (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    event_type TEXT NOT NULL CHECK(event_type IN ('capture', 'paste', 'clear', 'menu_open')),
    slot_number INTEGER,  -- NULL for menu_open, clear_all
    content_type TEXT,    -- NULL for menu_open
    timestamp INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
);

CREATE INDEX IF NOT EXISTS idx_stats_timestamp 
    ON clipboard_stats(timestamp DESC);

CREATE INDEX IF NOT EXISTS idx_stats_event 
    ON clipboard_stats(event_type);
```

**Sample Usage Stats:**
```sql
-- Capture event
INSERT INTO clipboard_stats (event_type, slot_number, content_type) 
VALUES ('capture', 3, 'text');

-- Paste event
INSERT INTO clipboard_stats (event_type, slot_number, content_type) 
VALUES ('paste', 3, 'text');

-- Menu open event
INSERT INTO clipboard_stats (event_type) 
VALUES ('menu_open');
```

---

## Settings Storage

New settings added to existing `settings` table:

```sql
-- Settings table structure (existing)
CREATE TABLE IF NOT EXISTS settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL,
    updated_at INTEGER NOT NULL DEFAULT (strftime('%s', 'now'))
);

-- New clipboard-related settings
INSERT OR IGNORE INTO settings (key, value) VALUES 
    ('enableRadialClipboard', 'true'),
    ('enableRightClickActivation', 'true'),
    ('rightClickHoldDelay', '100'),
    ('enableKeyboardActivation', 'true'),
    ('keyboardActivationHotkey', 'CapsLock & c'),
    ('persistClipboardHistory', 'false'),
    ('maxClipboardItemSize', '102400'),
    ('showClipboardNotifications', 'true'),
    ('radialMenuRadius', '150'),
    ('radialMenuDeadZone', '40');
```

---

## State Transitions

### Clipboard Capture Flow

```
User copies content
    ↓
OnClipboardChange fires
    ↓
Detect content type (text/formatted/image/file)
    ↓
Check size (≤100KB?)
    ├─ NO → Log warning, skip
    └─ YES → Continue
    ↓
Calculate content hash
    ↓
Check for duplicate?
    ├─ YES → Log skipped, return
    └─ NO → Continue
    ↓
Find next available slot (or FIFO oldest if full)
    ↓
Store in ClipboardSlot object
    ↓
Add to SlotManager.slots Map
    ↓
Generate thumbnail if image
    ↓
Update contentHashes Map
    ↓
If persistence enabled → Save to database
    ↓
Log capture event to stats
```

### Radial Menu Activation Flow

```
User holds right-click OR presses CapsLock+C
    ↓
100ms timer check (right-click only)
    ↓
Record activation position & method
    ↓
Get occupied slots from SlotManager
    ↓
Render menu graphics (GDI+)
    ├─ Draw 8 pie segments
    ├─ Draw previews/thumbnails
    └─ Draw center dead zone
    ↓
Show menu at cursor position
    ↓
Track mouse position (hover detection)
    ↓
User releases or presses number key
    ↓
Determine selected slot (or cancel)
    ↓
Hide menu
    ↓
If valid slot selected → Execute paste
    ↓
Log menu session to stats
```

### Paste Flow

```
Selected slot number determined
    ↓
Get ClipboardSlot from SlotManager
    ↓
Check if slot is occupied?
    ├─ NO → Log error, cancel
    └─ YES → Continue
    ↓
Save current Windows clipboard (ClipboardAll)
    ↓
Clear clipboard (A_Clipboard := "")
    ↓
Set clipboard based on content type:
    ├─ text → A_Clipboard := slot.data
    ├─ formatted_text → A_Clipboard := slot.data (ClipboardAll)
    ├─ image → Gdip_SetClipboardImage(slot.data)
    └─ file → SetFilesToClipboard(slot.data)
    ↓
ClipWait (max 500ms)
    ↓
Send Ctrl+V
    ↓
Sleep 100ms (let app read clipboard)
    ↓
Restore original clipboard
    ↓
Increment slot use_count
    ↓
Update last_used_timestamp
    ↓
If persistence enabled → Update database
    ↓
Log paste event to stats
```

---

## Memory Management

### Size Limits & Cleanup

**Per-Slot Limits:**
- Text/Formatted: 100KB (configurable)
- Images: 100KB after PNG compression
- Files: No limit (stores paths only, not content)

**Total Memory Budget:**
- 8 slots × 100KB = 800KB maximum
- Plus GDI+ bitmaps: ~500KB (thumbnails cached)
- **Total: ~1.3MB** for clipboard feature

**Cleanup Events:**
- Slot cleared: Dispose GDI+ bitmaps
- New content overwrites (FIFO): Dispose old GDI+ bitmaps
- PENPal exit: Dispose all GDI+ resources
- Thumbnail cache: Clear when slot changes

### Duplicate Detection

**Hash Calculation:**
```ahk
CalculateContentHash(content, type) {
    Switch type {
        Case "text", "formatted_text":
            return this.SHA256(content_text)  ; Use text portion
        Case "image":
            ; Hash first 1KB of bitmap data (faster than full image)
            return this.SHA256(Gdip_GetBitmapSample(pBitmap, 1024))
        Case "file":
            ; Hash file paths concatenated
            return this.SHA256(StrJoin(file_paths, "|"))
    }
}
```

**Duplicate Check:**
- Before adding to slot, check `contentHashes` Map
- If hash exists, increment `totalSkipped` counter
- Do NOT create new slot

---

## Integration with Existing PENPal Data

### RPC Handler Data Flow

```
JavaScript (UI)
    ↓ api.radialClipboard.getSlots()
RPC Message (rpc.js)
    ↓ { type: "request", namespace: "radialClipboard", method: "getSlots" }
RPC Dispatcher (rpc_dispatcher.ahk)
    ↓ Route to handler
Handler (ui_radial_clipboard.ahk::GetSlots)
    ↓ Query SlotManager
Return: { ok: true, data: { slots: [{slot_number, type, preview, timestamp}...] }}
    ↓
JavaScript receives data → Update UI
```

### Settings Integration

Uses existing PENPal settings flow:
- Load settings via `UIHost.LoadSettings()`
- Modify via `UIHost.SaveSetting(key, value)`
- Apply effect via `_ApplySettingEffect()` for hotkeys

---

## Data Validation Rules

### Slot Number Validation
- Must be Integer
- Range: 1-8 inclusive
- Required for all operations

### Content Type Validation
- Must be String
- Allowed values: "text", "formatted_text", "image", "file"
- Case-sensitive

### Size Validation
- Text/Formatted: ≤ `maxClipboardItemSize` setting (default 100KB)
- Images: Check bitmap dimensions, warn if >10MB uncompressed
- Files: No size check (only paths stored)

### Hash Validation
- Must be non-empty String
- Format: 64-character hex string (SHA-256)
- Used for duplicate detection

---

## Performance Characteristics

| Operation | Time Complexity | Space Complexity | Typical Duration |
|-----------|----------------|------------------|------------------|
| Add to slot | O(1) | O(1) + content size | <10ms |
| Get slot | O(1) | O(1) | <1ms |
| Check duplicate | O(1) map lookup | O(n) hashes stored | <1ms |
| Clear slot | O(1) | Frees slot memory | <5ms |
| Render menu | O(n) n=8 slots | O(1) graphics buffer | 15-20ms |
| Load from DB | O(n) n=8 slots | O(n) | 50-100ms |
| Save to DB | O(n) n=8 slots | O(1) transaction | 20-50ms |

---

## Data Persistence Strategy

### When to Save (if persistence enabled):
1. **On slot add/update** - Immediate write to DB
2. **On slot clear** - DELETE from DB
3. **On paste (use_count)** - UPDATE use_count and last_used
4. **On PENPal exit** - Final save (backup)

### When to Load:
1. **On PENPal startup** - If `persistClipboardHistory=true`
2. **After settings change** - If user enables persistence mid-session

### Sync Strategy:
- **Write-through**: Every change immediately saved to DB
- **Read-once**: Load on startup, keep in memory
- **No conflicts**: Single user, single instance only

---

## Data Model Complete ✅

All data structures, schemas, and flows defined. Ready for implementation.

**Next**: Create `quickstart.md` for testing procedures.
