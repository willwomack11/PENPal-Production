# Implementation Plan: Radial Mouse Menu Clipboard Manager

**Branch**: `001-radial-mouse-menu` | **Date**: 2025-10-07 | **Spec**: [spec.md](./spec.md)  
**Input**: Feature specification from `specs/001-radial-mouse-menu/spec.md`

---

## Summary

**Primary Requirement**: Create a radial mouse menu activated by right-click hold that manages 8 clipboard slots, storing text, formatted text, images, and files for quick sequential pasting.

**Technical Approach**: 
- Use AutoHotkey v2's `OnClipboardChange` callback to monitor and capture clipboard content
- Implement custom GUI with GDI+ for circular radial menu with 8 segments
- Use right mouse button hook (`RButton`) with hold detection and release-to-select behavior
- Store clipboard data in memory (Map/Array) with optional SQLite persistence
- Preserve original clipboard after pasting (non-destructive)
- Generate image thumbnails using GDI+ for visual previews

---

## Technical Context

**Language/Version**: AutoHotkey v2.0+ (required for Map, class syntax, improved GUI)  
**Primary Dependencies**: 
- `Gdip_All.ahk` (already in `libs/` - for GDI+ graphics, circular menu rendering, image thumbnails)
- `SQLite.ahk` (already in `libs/` - for optional persistence)
- `JSON.ahk` (already in `libs/` - for serialization if needed)
- Windows GDI+ (built-in) - for image handling

**Storage**: 
- **Primary**: In-memory Map object (8 slots, fast access)
- **Optional**: SQLite database table `clipboard_history` for persistence across sessions

**Testing**: Manual testing initially, potential for unit tests using Assert.ahk framework (TEST-001 constitution requirement)

**Target Platform**: Windows 10/11 (x64), requires GDI+ support (built-in)

**Project Type**: Single project (AutoHotkey desktop application)

**Performance Goals**:
- Clipboard capture: <10ms from copy event to storage
- Menu display: <50ms from right-click down to visible
- Image thumbnail generation: <100ms per image
- CPU idle: <1% when monitoring clipboard
- Memory: <20MB for 8 slots with images

**Constraints**:
- Right-click activation must not break existing context menus (configurable delay)
- 100KB max per clipboard item (memory management)
- Must work system-wide across all applications
- Cannot interfere with PENPal's existing WebView2 UI

**Scale/Scope**:
- 8 slots maximum (fixed for radial layout)
- Support 4 content types (text, formatted text, image, file)
- ~5-8 new files to create
- ~1500-2000 lines of new code total

---

## Constitution Check
*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### AHK-001: File Size Limits (≤800 lines per file)
**Status**: ✅ PASS (with planning)
- `libs/RadialClipboard.ahk` (main class): ~400 lines
- `libs/RadialMenuGUI.ahk` (GUI rendering): ~350 lines
- `libs/ClipboardSlotManager.ahk` (slot management): ~250 lines
- `ui_radial_clipboard.ahk` (PENPal integration): ~200 lines
- **Action**: Split into 4+ files to stay under limit

### AHK-002: Function Naming Convention
**Status**: ✅ PASS
- Class methods: PascalCase (`CaptureClipboard`, `ShowRadialMenu`)
- Module functions: snake_case if any utilities needed

### AHK-003: Explicit Type Requirements
**Status**: ✅ PLANNED
- Add `@param` comments with types for all functions
- Example: `; @param {Integer} slot_number - Slot index 1-8`

### PERF-001: Startup Time Budget (≤2000ms)
**Status**: ⚠️ NEEDS ATTENTION
- Adding clipboard monitor adds ~50ms to startup
- Pre-loading GDI+ adds ~30ms
- **Mitigation**: Lazy-load radial menu GUI (create on first use, not at startup)
- **Target**: <80ms additional startup time

### PERF-003: PALSearch Response Time (≤100ms)
**Status**: ✅ N/A (feature is independent of PALSearch)

### PERF-005: Log File Rotation
**Status**: ✅ PASS
- Will use existing `_Log()` method with 1MB rotation

### SEC-001: SQL Injection Prevention
**Status**: ✅ PASS
- If using SQLite for persistence, use parameterized queries
- Example: `db.Exec("INSERT INTO clipboard_history VALUES (?, ?, ?)", slot, type, data)`

### UX-001: Keyboard Navigation Required
**Status**: ✅ PASS
- Alternative keyboard activation: CapsLock+C
- Number keys 1-8 for slot selection when using keyboard mode

### UX-002: Error Messages Must Be Actionable
**Status**: ✅ PLANNED
- "Clipboard item too large (150KB). Maximum is 100KB. Item skipped."
- "Cannot paste image in this application. Try pasting in an image editor or document."

### UX-003: Loading States Required
**Status**: ✅ N/A (all operations <200ms)

### ERR-001: No Silent Failures
**Status**: ✅ PLANNED
- All try/catch blocks will log errors
- Critical errors shown to user via tooltip or notification

### DOC-001: Public API Documentation
**Status**: ✅ PLANNED
- Document all public methods in class headers
- Add to `rpc/schema.json` if RPC integration needed for settings

**Constitution Check Result**: ✅ **PASS** (with mitigations noted)

---

## Project Structure

### Documentation (this feature)
```
specs/001-radial-mouse-menu/
├── spec.md              # ✅ COMPLETE (feature specification)
├── plan.md              # ✅ THIS FILE (implementation plan)
├── research.md          # ⏳ NEXT (Phase 0 output)
├── data-model.md        # ⏹️ PENDING (Phase 1 output)
├── quickstart.md        # ⏹️ PENDING (Phase 1 output)
├── DECISIONS-NEEDED.md  # ✅ COMPLETE (decisions resolved)
├── WALKTHROUGH.md       # ✅ COMPLETE (process guide)
└── tasks.md             # ⏹️ PENDING (/tasks command creates this)
```

### Source Code (PENPal Webviewtoo Rewrite/)

**New Files to Create:**
```
PENPal Webviewtoo Rewrite/
├── libs/
│   ├── ClipboardMonitor.ahk          # NEW: Monitors clipboard changes
│   ├── ClipboardSlotManager.ahk      # NEW: Manages 8 slots in memory
│   ├── RadialMenuGUI.ahk             # NEW: Renders circular menu with GDI+
│   └── RadialClipboard.ahk           # NEW: Main orchestrator class
├── ui_radial_clipboard.ahk           # NEW: PENPal integration & RPC handlers
└── data/
    └── PENPal.db                     # MODIFY: Add clipboard_history table
```

**Files to Modify:**
```
PENPal Webviewtoo Rewrite/
├── main.ahk                          # MODIFY: Initialize RadialClipboard, add hotkeys
├── ui.ahk                            # MODIFY: Add RPC handlers for settings
├── ui/index.html                     # MODIFY: Add settings UI for radial menu
├── ui/js/ui-controls.js              # MODIFY: Settings controls
└── ui/styles.css                     # MODIFY: Theme support for settings
```

**Structure Decision**: Single project with modular library structure. New functionality in `libs/` for reusability, integration in `ui_radial_clipboard.ahk` following existing pattern (similar to `ui_pal.ahk`, `ui_pal_data.ahk`, etc.).

---

## Phase 0: Outline & Research

### Research Tasks

**1. AutoHotkey v2 Clipboard Handling**
- **Topic**: `OnClipboardChange` callback mechanics
- **Questions**:
  - How to capture multiple clipboard formats (CF_TEXT, CF_UNICODETEXT, CF_BITMAP, CF_HDROP)?
  - How to use `ClipboardAll` to store complete clipboard state?
  - How to restore clipboard without triggering OnClipboardChange recursively?
- **Resources**:
  - https://www.autohotkey.com/docs/v2/lib/OnClipboardChange.htm
  - https://www.autohotkey.com/docs/v2/lib/ClipboardAll.htm
  - https://www.autohotkey.com/docs/v2/lib/A_Clipboard.htm

**2. Right Mouse Button Hook & Hold Detection**
- **Topic**: Detecting right-click hold vs. quick click
- **Questions**:
  - How to intercept RButton without blocking context menus?
  - How to detect button down + hold vs. quick click-release?
  - How to track mouse position while button is held?
- **Resources**:
  - https://www.autohotkey.com/docs/v2/Hotkeys.htm (button modifiers)
  - https://www.autohotkey.com/docs/v2/lib/GetKeyState.htm
  - Look for `RButton Up` vs `RButton` patterns

**3. GDI+ Radial Menu Rendering**
- **Topic**: Drawing circular menu with 8 pie segments
- **Questions**:
  - How to draw pie-shaped buttons (8 segments in circle)?
  - How to detect mouse hover over specific segment?
  - How to draw image thumbnails in segments?
  - How to draw "dead zone" center circle?
- **Resources**:
  - `Gdip_All.ahk` library functions (already in PENPal)
  - Gdip_FillPie(), Gdip_DrawPie() for segments
  - Gdip_CreateBitmapFromFile() for images
  - Math: angle = (360° / 8) = 45° per segment

**4. Multi-Format Clipboard Storage**
- **Topic**: Storing text, RTF, images, files
- **Questions**:
  - How to detect clipboard format (text vs image vs file)?
  - How to extract RTF/HTML formatting data?
  - How to store images as byte array or file reference?
  - How to handle file lists (CF_HDROP format)?
- **Resources**:
  - https://www.autohotkey.com/docs/v2/lib/DllCall.htm (for Win32 API)
  - GetClipboardData() Win32 API
  - CF_TEXT, CF_UNICODETEXT, CF_BITMAP, CF_HDROP format constants

**5. Image Thumbnail Generation**
- **Topic**: Fast thumbnail creation from clipboard images
- **Questions**:
  - How to resize image to 64x64 thumbnail?
  - How to cache thumbnails for performance?
  - How to handle transparency in PNGs?
- **Resources**:
  - Gdip_CreateBitmapFromClipboard()
  - Gdip_GetImageThumbnail()
  - Gdip_DrawImage() with scaling

**6. Non-Destructive Paste**
- **Topic**: Pasting from slot without modifying Windows clipboard
- **Questions**:
  - How to paste content without setting system clipboard?
  - How to simulate Ctrl+V with custom data?
  - How to restore original clipboard after paste operation?
- **Resources**:
  - Send() vs SendText() vs SendInput()
  - Temporary clipboard swap technique
  - ClipWait() for synchronization

**Output**: `research.md` documenting:
- Chosen approaches for each research topic
- Code examples/patterns to use
- Alternatives considered and why rejected
- Performance considerations
- Limitations discovered

---

## Phase 1: Design & Contracts

### 1. Data Model (`data-model.md`)

**In-Memory Structure (Primary):**
```ahk
class ClipboardSlotManager {
    slots := Map()  ; Key: 1-8, Value: ClipboardSlot object
    
    class ClipboardSlot {
        slot_number     ; Integer 1-8
        content_type    ; String: "text" | "formatted_text" | "image" | "file"
        content_data    ; Mixed: String (text), ClipboardAll (formatted), GDI+ bitmap (image), Array (files)
        captured_time   ; A_NowUTC timestamp
        size_bytes      ; Integer
        preview_data    ; String (text preview) or GDI+ bitmap handle (thumbnail)
        content_hash    ; String (for duplicate detection)
    }
}
```

**Database Schema (Optional Persistence):**
```sql
CREATE TABLE IF NOT EXISTS clipboard_history (
    slot_number INTEGER PRIMARY KEY,
    content_type TEXT NOT NULL,
    content_data BLOB,  -- Serialized content (JSON for text, binary for images)
    captured_timestamp INTEGER NOT NULL,
    size_bytes INTEGER NOT NULL,
    preview_text TEXT,
    content_hash TEXT NOT NULL,
    use_count INTEGER DEFAULT 0,
    last_used_timestamp INTEGER
);

CREATE INDEX idx_clipboard_timestamp ON clipboard_history(captured_timestamp DESC);
CREATE INDEX idx_clipboard_hash ON clipboard_history(content_hash);
```

**Configuration Settings (added to `settings` table):**
```
enableRadialClipboard: Boolean (default: true)
enableRightClickActivation: Boolean (default: true)
rightClickHoldDelay: Integer (default: 100ms)
enableKeyboardActivation: Boolean (default: true)
keyboardActivationHotkey: String (default: "CapsLock & c")
persistClipboardHistory: Boolean (default: false)
maxClipboardItemSize: Integer (default: 102400 = 100KB)
showClipboardNotifications: Boolean (default: true)
```

### 2. Component Contracts

**ClipboardMonitor.ahk:**
```ahk
class ClipboardMonitor {
    /**
     * Monitors Windows clipboard and fires callback on change
     * @param {Func} callback - Function(content_type, content_data, size)
     */
    __New(callback)
    
    /**
     * Start monitoring clipboard
     */
    Start()
    
    /**
     * Stop monitoring clipboard
     */
    Stop()
    
    /**
     * Get current clipboard content and type
     * @return {Object} {type: String, data: Mixed, size: Integer}
     */
    GetClipboardContent()
    
    /**
     * Detect clipboard content type
     * @return {String} "text" | "formatted_text" | "image" | "file"
     */
    DetectContentType()
}
```

**ClipboardSlotManager.ahk:**
```ahk
class ClipboardSlotManager {
    /**
     * Add content to next available slot (FIFO if full)
     * @param {String} content_type
     * @param {Mixed} content_data
     * @return {Integer} slot_number where stored, or 0 if skipped (duplicate/error)
     */
    AddToSlot(content_type, content_data)
    
    /**
     * Get content from specific slot
     * @param {Integer} slot_number (1-8)
     * @return {ClipboardSlot} or null if empty
     */
    GetSlot(slot_number)
    
    /**
     * Clear specific slot
     * @param {Integer} slot_number (1-8)
     */
    ClearSlot(slot_number)
    
    /**
     * Clear all slots
     */
    ClearAll()
    
    /**
     * Check if content is duplicate
     * @param {String} content_hash
     * @return {Boolean}
     */
    IsDuplicate(content_hash)
    
    /**
     * Get all occupied slots for menu display
     * @return {Map} slot_number => ClipboardSlot
     */
    GetOccupiedSlots()
    
    /**
     * Save slots to database (if persistence enabled)
     */
    SaveToDatabase()
    
    /**
     * Load slots from database (on startup)
     */
    LoadFromDatabase()
}
```

**RadialMenuGUI.ahk:**
```ahk
class RadialMenuGUI {
    /**
     * Create radial menu window (hidden initially)
     * @param {Integer} radius - Menu circle radius (default: 150px)
     */
    __New(radius := 150)
    
    /**
     * Show menu at coordinates with slot data
     * @param {Integer} x - Screen X coordinate
     * @param {Integer} y - Screen Y coordinate
     * @param {Map} slots - ClipboardSlot objects by number
     */
    Show(x, y, slots)
    
    /**
     * Hide menu
     */
    Hide()
    
    /**
     * Get currently hovered slot (while mouse moves)
     * @param {Integer} mouse_x - Current mouse X
     * @param {Integer} mouse_y - Current mouse Y
     * @return {Integer} slot_number (1-8), 0 for dead zone, -1 for outside
     */
    GetHoveredSlot(mouse_x, mouse_y)
    
    /**
     * Render menu graphics with GDI+
     * @param {Map} slots - ClipboardSlot objects
     */
    RenderMenu(slots)
    
    /**
     * Highlight specific slot
     * @param {Integer} slot_number
     */
    HighlightSlot(slot_number)
}
```

**RadialClipboard.ahk (Main Orchestrator):**
```ahk
class RadialClipboard {
    __New(slotManager, menuGUI, settings)
    
    /**
     * Initialize: Start clipboard monitoring, register hotkeys
     */
    Initialize()
    
    /**
     * Handle clipboard change event
     */
    OnClipboardChanged()
    
    /**
     * Handle right-click down (start tracking)
     */
    OnRightButtonDown()
    
    /**
     * Handle right-click up (paste if on slot)
     */
    OnRightButtonUp()
    
    /**
     * Handle keyboard activation
     */
    OnKeyboardActivation()
    
    /**
     * Paste content from slot
     * @param {Integer} slot_number
     * @param {Integer} paste_x - X coordinate for paste
     * @param {Integer} paste_y - Y coordinate for paste
     */
    PasteFromSlot(slot_number, paste_x, paste_y)
    
    /**
     * Update statistics (log usage)
     */
    LogUsage(slot_number)
}
```

### 3. Integration with PENPal (`ui_radial_clipboard.ahk`)

**RPC Methods to Add:**
```javascript
// JavaScript API calls
api.radialClipboard.getStatus()            // Get enabled state, slot count
api.radialClipboard.getSlots()             // Get all slots for settings UI display
api.radialClipboard.clearSlot(slot_number) // Clear specific slot
api.radialClipboard.clearAll()             // Clear all slots
api.radialClipboard.getSettings()          // Get all clipboard settings
api.radialClipboard.updateSettings(obj)    // Update settings
api.radialClipboard.getStats()             // Get usage statistics
```

**Settings UI (add to `ui/index.html`):**
```html
<section id="radial-clipboard-settings" class="settings-section">
    <h2>Radial Clipboard Manager</h2>
    
    <div class="setting-row">
        <label>
            <input type="checkbox" id="enableRadialClipboard" />
            Enable radial clipboard menu
        </label>
    </div>
    
    <div class="setting-row">
        <label>
            <input type="checkbox" id="enableRightClickActivation" />
            Activate with right-click hold
        </label>
        <small>Hold delay: <input type="number" id="rightClickDelay" value="100" /> ms</small>
    </div>
    
    <div class="setting-row">
        <label>
            <input type="checkbox" id="enableKeyboardActivation" />
            Activate with CapsLock+C (accessibility)
        </label>
    </div>
    
    <div class="setting-row">
        <label>
            <input type="checkbox" id="persistClipboardHistory" />
            Save clipboard history between sessions
        </label>
    </div>
    
    <div class="setting-row">
        <button onclick="api.radialClipboard.clearAll()">Clear All Clipboard Slots</button>
    </div>
    
    <div class="clipboard-slots-preview">
        <!-- Show current slots with previews and clear buttons -->
    </div>
</section>
```

### 4. Quickstart Test Scenarios (`quickstart.md`)

**Manual Test Checklist:**
1. Copy 3 text snippets → Verify all stored in slots 1-3
2. Right-click and hold → Menu appears at cursor
3. Hover over each slot → Verify highlight and preview
4. Release on slot 2 → Verify pastes at right-click location
5. Copy an image → Verify thumbnail appears in slot 4
6. Copy a file → Verify file icon and name in slot 5
7. Copy 8 items, then 9th → Verify oldest removed (FIFO)
8. Copy duplicate text → Verify not added to new slot
9. Use CapsLock+C, press 3 → Verify pastes slot 3 content
10. Disable in settings → Verify feature stops working
11. Enable persistence → Restart PENPal → Verify slots restored
12. Test on multiple monitors → Verify menu appears at cursor

---

## Phase 2: Task Planning Approach
*This section describes what the /tasks command will do - DO NOT execute during /plan*

**Task Generation Strategy:**

**Phase 2A: Core Components (Parallel)**
- Create ClipboardMonitor class with OnClipboardChange [P]
- Create ClipboardSlotManager class with in-memory storage [P]
- Create database schema and persistence methods [P]
- Research GDI+ radial menu patterns [P]

**Phase 2B: GUI Development (Sequential, depends on research)**
- Implement RadialMenuGUI base window creation
- Implement GDI+ rendering for 8 pie segments
- Implement mouse hover detection and highlighting
- Implement image thumbnail rendering in segments
- Implement dead zone center circle

**Phase 2C: Input Handling (Sequential, depends on GUI)**
- Implement right-click hold detection
- Implement right-click release handling
- Implement keyboard activation (CapsLock+C)
- Implement slot selection (mouse release position)
- Implement keyboard slot selection (number keys)

**Phase 2D: Clipboard Operations (Parallel with 2C)**
- Implement clipboard content detection [P]
- Implement multi-format clipboard capture [P]
- Implement non-destructive paste mechanism [P]
- Implement duplicate detection (hash comparison) [P]
- Implement FIFO slot management [P]

**Phase 2E: Integration (Sequential, depends on all above)**
- Integrate RadialClipboard orchestrator
- Add to main.ahk initialization
- Create RPC handlers in ui_radial_clipboard.ahk
- Add settings UI to index.html
- Add theme support to settings controls
- Implement statistics logging

**Phase 2F: Testing & Validation**
- Test clipboard capture for all formats
- Test radial menu display and interaction
- Test right-click activation and context menu coexistence
- Test keyboard activation
- Test persistence across sessions
- Test performance (CPU, memory, response time)
- Test constitution compliance (file sizes, error handling)

**Estimated Output**: 35-40 numbered, ordered tasks in tasks.md

**IMPORTANT**: This phase is executed by the /tasks command, NOT by /plan

---

## Complexity Tracking

**No Constitution Violations** - All checks passed with mitigations in place.

Potential Complexity Considerations:
- Right-click interception is advanced but necessary for UX
- GDI+ rendering adds complexity but Gdip_All.ahk library simplifies
- Multi-format clipboard handling requires Win32 API calls but well-documented

All complexity is justified by core requirements and cannot be simplified further.

---

## Progress Tracking

**Phase Status**:
- [x] Phase 0: Specification complete
- [ ] Phase 1: Research complete (/plan command - NEXT STEP)
- [ ] Phase 2: Design complete (/plan command)
- [ ] Phase 3: Task planning approach described (/plan command)
- [ ] Phase 4: Tasks generated (/tasks command)
- [ ] Phase 5: Implementation complete
- [ ] Phase 6: Validation passed

**Gate Status**:
- [x] Initial Constitution Check: PASS
- [ ] Post-Design Constitution Check: PENDING (after Phase 2)
- [x] All NEEDS CLARIFICATION resolved: PASS
- [x] Complexity deviations documented: NONE

---

## Next Steps

**Immediate**: Create `research.md` with detailed findings from research tasks outlined in Phase 0.

**Then**: Create `data-model.md` and `quickstart.md` as outlined in Phase 1.

**Finally**: Run `/tasks` command to generate numbered task list.

---

*Based on Constitution v1.0 - See `.specify/constitution.md`*
