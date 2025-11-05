# Decision Points for Radial Mouse Menu Feature

**Feature**: Radial Mouse Menu Clipboard Manager  
**Branch**: `001-radial-mouse-menu`  
**Status**: Specification complete - awaiting clarifications before planning phase

---

## Overview

The feature specification has been completed with 40 functional requirements, 10 acceptance scenarios, and comprehensive edge case analysis. However, there are **10 critical decision points** that need to be resolved before we can proceed to the technical planning phase.

---

## Critical Decisions Required

### 1. Content Type Support (FR-003)
**Question**: Should the feature support text-only, or also images and files?

**Options**:
- **A) Text-only** (simpler, faster to implement)
  - Pros: Easier to implement, smaller memory footprint, faster performance
  - Cons: Limited functionality, can't store screenshots or file paths
  
- **B) Text + Images** 
  - Pros: More versatile, handles screenshots, can show image thumbnails
  - Cons: Larger memory usage, more complex UI, need image display logic
  
- **C) Text + Images + Files**
  - Pros: Maximum flexibility, can store file paths for drag-drop scenarios
  - Cons: Most complex, largest memory footprint, security considerations

**Recommendation**: Start with **Option A (text-only)** for v1, add images/files in v2

---

### 2. Duplicate Handling (FR-004)
**Question**: When user copies the same text twice, should it create a new slot or be ignored?

**Options**:
- **A) Prevent duplicates** - Check if content already exists in a slot, don't add
  - Pros: No wasted slots, cleaner history
  - Cons: User might intentionally want same text in multiple slots
  
- **B) Allow duplicates** - Always add to new slot even if identical
  - Pros: Simpler logic, respects user intent
  - Cons: Can waste slots if user accidentally copies same thing multiple times

**Recommendation**: **Option A (prevent duplicates)** - more user-friendly

---

### 3. Maximum Item Size (FR-005)
**Question**: What's the maximum size of clipboard content to store?

**Options**:
- **A) 10 KB** - Handles most text snippets, prevents abuse
- **B) 100 KB** - Handles larger text blocks, code snippets
- **C) 1 MB** - Handles very large documents
- **D) Unlimited** - Store whatever user copies

**Recommendation**: **Option B (100 KB)** - good balance, warn user if exceeded

---

### 4. Full Slots Behavior (FR-007)
**Question**: When all 8 slots are full and user copies a 9th item, what happens?

**Options**:
- **A) FIFO (First-In-First-Out)** - Remove oldest item, add new to slot 1, shift others
  - Pros: Always keeps most recent items, predictable
  - Cons: User loses oldest item without warning
  
- **B) Newest always to slot 1, push others down** - Slot 8 gets dropped
  - Pros: Slot 1 always has newest item
  - Cons: Same issue as A, loses oldest
  
- **C) Warn user, don't add** - Show notification "Clipboard full, clear slots"
  - Pros: User doesn't lose anything unexpectedly
  - Cons: Interrupts workflow, annoying
  
- **D) User-configurable** - Settings option for FIFO vs warn
  - Pros: Flexibility
  - Cons: More complex implementation

**Recommendation**: **Option A (FIFO)** with visual indicator showing slot ages

---

### 5. Default Activation Hotkey (FR-019)
**Question**: What hotkey should trigger the radial menu by default?

**Options**:
- **A) CapsLock+V** - Consistent with PENPal patterns (CapsLock+Space for PALSearch)
- **B) Ctrl+Shift+V** - Common clipboard manager pattern
- **C) Win+V** - Windows 11 uses this for clipboard history (conflict!)
- **D) Middle mouse button** - Quick mouse access
- **E) Configurable, no default** - User chooses on first run

**Recommendation**: **Option A (CapsLock+V)** - consistent with existing PENPal UX

---

### 6. Menu Transparency (FR-016)
**Question**: Should the radial menu be semi-transparent or opaque?

**Options**:
- **A) Semi-transparent (70% opacity)** - Can see content underneath
- **B) Fully opaque** - Better readability, no distraction
- **C) User-configurable** - Slider in settings

**Recommendation**: **Option B (fully opaque)** for v1 - simpler, better readability

---

### 7. Multi-Monitor Behavior (FR-018)
**Question**: On multi-monitor setups, where should the menu appear?

**Options**:
- **A) At mouse cursor position** - Appears wherever user triggered it
- **B) On primary monitor, centered** - Predictable location
- **C) On monitor where active window is** - Context-aware

**Recommendation**: **Option A (at cursor)** - most intuitive, matches user expectation

---

### 8. Persistence Between Sessions (FR-029)
**Question**: Should clipboard history persist when PENPal closes and reopens?

**Options**:
- **A) Session-only** - Cleared on exit, starts fresh each time
  - Pros: Privacy-friendly, no disk usage, simpler
  - Cons: Can't restore work if PENPal crashes
  
- **B) Always persist** - Saved to database, restored on startup
  - Pros: Never lose clipboard history, more powerful
  - Cons: Privacy concern, sensitive data in database
  
- **C) User-configurable** - Setting to choose persist or not
  - Pros: Flexibility, addresses both use cases
  - Cons: More complex, need encryption option for security

**Recommendation**: **Option C (configurable)** with default to session-only

---

### 9. Formatted Text Handling
**Question**: How should we handle rich text (RTF), HTML, or formatted clipboard content?

**Options**:
- **A) Plain text only** - Strip all formatting, store as text
- **B) Preserve formatting** - Store formatted content, paste with formatting
- **C) User chooses per paste** - "Paste as plain text" vs "Paste formatted"

**Recommendation**: **Option A (plain text)** for v1 - consistent, predictable

---

### 10. Empty Slot Handling
**Question**: What happens when user selects an empty slot?

**Options**:
- **A) Nothing** - Menu closes, no paste action
- **B) Show error** - "This slot is empty"
- **C) Disable empty slots** - Can't click them, grayed out

**Recommendation**: **Option C (disable empty)** - prevents confusion

---

## Recommended Decisions Summary

For **fastest implementation** and **MVP (v1.0)**, recommend:

1. ✅ **Text-only** (no images/files initially)
2. ✅ **Prevent duplicates** 
3. ✅ **100 KB max size** with warning
4. ✅ **FIFO** (oldest removed when full)
5. ✅ **CapsLock+V** hotkey
6. ✅ **Fully opaque** menu
7. ✅ **Menu at cursor position**
8. ✅ **Session-only** by default, configurable persistence
9. ✅ **Plain text only** (strip formatting)
10. ✅ **Disable empty slots** in UI

---

## Next Actions

**Once decisions are confirmed:**

1. Update `spec.md` to replace all `[NEEDS CLARIFICATION]` markers with final decisions
2. Run `/plan` command to generate technical implementation plan
3. Proceed to research phase for AHK v2 clipboard and radial menu patterns
4. Create tasks breakdown
5. Begin implementation

**Estimated Timeline** (after decisions):
- Planning: 1 day
- Research: 1 day
- Implementation: 5-7 days
- Testing: 2 days
- **Total**: ~10 working days

---
