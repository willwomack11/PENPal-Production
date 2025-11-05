# Feature Specification: Radial Mouse Menu Clipboard Manager

**Feature Branch**: `001-radial-mouse-menu`  
**Created**: 2025-10-07  
**Status**: Draft  
**Input**: User description: "Radial mouse menu with 8 clipboard slots for sequential paste"

## Execution Flow (main)
```
1. Parse user description from Input
   → If empty: ERROR "No feature description provided"
2. Extract key concepts from description
   → Identify: actors, actions, data, constraints
3. For each unclear aspect:
   → Mark with [NEEDS CLARIFICATION: specific question]
4. Fill User Scenarios & Testing section
   → If no clear user flow: ERROR "Cannot determine user scenarios"
5. Generate Functional Requirements
   → Each requirement must be testable
   → Mark ambiguous requirements
6. Identify Key Entities (if data involved)
7. Run Review Checklist
   → If any [NEEDS CLARIFICATION]: WARN "Spec has uncertainties"
   → If implementation details found: ERROR "Remove tech details"
8. Return: SUCCESS (spec ready for planning)
```

---

## ⚡ Quick Guidelines
- ✅ Focus on WHAT users need and WHY
- ❌ Avoid HOW to implement (no tech stack, APIs, code structure)
- 👥 Written for business stakeholders, not developers

### Section Requirements
- **Mandatory sections**: Must be completed for every feature
- **Optional sections**: Include only when relevant to the feature
- When a section doesn't apply, remove it entirely (don't leave as "N/A")

### For AI Generation
When creating this spec from a user prompt:
1. **Mark all ambiguities**: Use [NEEDS CLARIFICATION: specific question] for any assumption you'd need to make
2. **Don't guess**: If the prompt doesn't specify something (e.g., "login system" without auth method), mark it
3. **Think like a tester**: Every vague requirement should fail the "testable and unambiguous" checklist item
4. **Common underspecified areas**:
   - User types and permissions
   - Data retention/deletion policies  
   - Performance targets and scale
   - Error handling behaviors
   - Integration requirements
   - Security/compliance needs

---

## User Scenarios & Testing *(mandatory)*

### Primary User Story
As a knowledge worker who frequently copies and pastes multiple pieces of information (e.g., filling out forms, compiling reports, moving data between applications), I want to store up to 8 clipboard items in memory and access them via a radial mouse menu, so that I can paste any of the 8 items sequentially without needing to re-copy them or switch between applications.

**Example Workflow:**
1. User copies a customer name from email (Slot 1)
2. User copies an order number from spreadsheet (Slot 2)
3. User copies an address from CRM (Slot 3)
4. User opens form in another application
5. User triggers radial menu, selects Slot 1, pastes customer name
6. User triggers radial menu, selects Slot 2, pastes order number
7. User triggers radial menu, selects Slot 3, pastes address

### Acceptance Scenarios

1. **Given** no items in clipboard history, **When** user copies text "Hello World", **Then** the text is stored in Slot 1 and is available for pasting

2. **Given** 3 items already in slots 1-3, **When** user copies a 4th item, **Then** the new item is stored in Slot 4 without affecting other slots

3. **Given** 8 slots are full, **When** user copies a 9th item, **Then** the oldest item is removed (FIFO), and the new item is added to the next available slot

4. **Given** user has items in slots, **When** user holds down right mouse button, **Then** a circular radial menu appears instantly at mouse cursor position showing all 8 slots with appropriate previews

5. **Given** radial menu is open (right-click held), **When** user moves mouse over a slot, **Then** that slot highlights with clear visual feedback

6. **Given** radial menu is open and user hovers over Slot 3, **When** user releases right mouse button, **Then** the menu closes and Slot 3's content is pasted at the position where right-click originally occurred

7. **Given** radial menu is open, **When** user releases right-click over the center "dead zone" circle, **Then** the menu closes without pasting anything

8. **Given** radial menu is open, **When** user releases right-click outside the radial menu boundary, **Then** the menu closes without pasting anything

9. **Given** user activates menu via keyboard (CapsLock+C), **When** user presses number key 1-8, **Then** the corresponding slot's content is pasted at current cursor position

10. **Given** user has clipboard items stored (including images and files), **When** user closes PENPal and reopens it, **Then** clipboard history is cleared by default (session-only mode) unless persistence is enabled in settings

11. **Given** user copies an image, **When** viewing the radial menu, **Then** the image appears as a thumbnail in the appropriate slot

12. **Given** user copies a file, **When** viewing the radial menu, **Then** the file icon and filename appear in the appropriate slot

13. **Given** user copies formatted text (bold, italic, colors), **When** pasting from radial menu, **Then** the formatting is preserved in applications that support it

### Edge Cases

- What happens when a clipboard slot contains an empty string or only whitespace?
- What happens if user tries to paste from an empty slot?
- What happens when clipboard content is very large (e.g., 10,000+ characters)? **Answer: Warn user, truncate or skip if >100KB**
- What happens if another application clears the Windows clipboard while PENPal has items stored? **Answer: PENPal slots are independent, not affected**
- How does the feature behave when user has multiple monitors? **Answer: Menu appears on monitor where mouse cursor is located**
- What happens if user triggers the radial menu while another modal or window is active? **Answer: Menu appears on top (always-on-top window)**
- How does the system handle copying of formatted text (RTF, HTML)? **Answer: Preserve formatting, store rich content**
- What happens when user copies the same text twice? **Answer: Duplicate detection skips, doesn't create new slot**
- How should the menu handle accessibility? **Answer: Keyboard alternative (CapsLock+C) with number keys for selection**
- What happens if right-click conflicts with application's context menu? **Answer: Configurable delay or modifier, can disable right-click activation in settings**
- How to handle right-click for normal context menus when feature is enabled? **Answer: Short delay (e.g., 100ms hold) before radial menu appears, or use modifier key**
- What happens when pasting image/file into application that doesn't support it? **Answer: Paste fails gracefully, show brief error message**

## Requirements *(mandatory)*

### Functional Requirements

**Clipboard Capture & Storage:**
- **FR-001**: System MUST monitor the Windows clipboard and automatically capture copied content when user performs copy operation (Ctrl+C or right-click > Copy)
- **FR-002**: System MUST store up to 8 clipboard items simultaneously in separate slots (numbered 1-8)
- **FR-003**: System MUST store multiple content types: plain text, formatted text (RTF/HTML), images, and file paths
- **FR-003a**: System MUST preserve formatting when storing formatted text (RTF, HTML, rich text)
- **FR-003b**: System MUST store images as bitmap data for display in menu and pasting
- **FR-003c**: System MUST store file paths and show file icons/names in menu
- **FR-003d**: System SHOULD support future enhancement for automatic text formatting with user-defined parameters
- **FR-004**: System MUST prevent duplicate items from creating multiple slots (compare content, if identical to existing slot, skip)
- **FR-005**: System MUST handle clipboard items up to 100 KB (warn user if exceeded, truncate or skip large items)

**Slot Management:**
- **FR-006**: System MUST assign new clipboard items to the next available empty slot (1→8 in order)
- **FR-007**: When all 8 slots are full, system MUST remove the oldest item (FIFO - First In, First Out) and add new item to Slot 1, shifting others
- **FR-008**: Users MUST be able to manually clear individual slots (right-click on slot in settings, or long-press on radial menu)
- **FR-009**: Users MUST be able to clear all slots at once via settings or keyboard shortcut
- **FR-010**: Users MUST be able to see which slots are occupied vs empty in the radial menu
- **FR-011**: Empty slots MUST be clearly indicated in the radial menu (grayed out, labeled "Empty", no preview)
- **FR-012**: Each slot MUST visually indicate its content type (text icon, image thumbnail, file icon)

**Radial Menu Display:**
- **FR-013**: System MUST provide a visual radial (circular) menu showing all 8 slots arranged in a circle
- **FR-014**: Radial menu MUST appear at the current mouse cursor position when triggered by right-click hold
- **FR-015**: Each slot in the menu MUST display appropriate preview based on content type:
  - Text: First 50 characters
  - Image: Small thumbnail (e.g., 64x64 pixels)
  - File: File icon and filename
  - Formatted text: Snippet without formatting codes
- **FR-016**: Radial menu MUST highlight the slot currently under the mouse cursor with clear visual feedback
- **FR-017**: Radial menu MUST show slot numbers (1-8) clearly on each segment
- **FR-018**: Radial menu MUST be fully opaque with clear borders and professional appearance
- **FR-019**: Radial menu MUST have a center "dead zone" circle where releasing mouse does nothing (cancel operation)
- **FR-020**: Radial menu MUST dismiss when user releases right-click button
- **FR-021**: Radial menu MUST work across multiple monitors, appearing on the monitor where mouse cursor is located

**Menu Activation:**
- **FR-022**: Users MUST be able to trigger the radial menu by holding down the right mouse button
- **FR-023**: Menu MUST appear immediately upon right-click down (within 50ms)
- **FR-024**: Menu MUST remain visible while right mouse button is held down
- **FR-025**: Activation MUST work system-wide (in any application)
- **FR-026**: System MUST allow users to enable/disable the radial menu feature via PENPal settings
- **FR-027**: System MUST provide alternative keyboard-based activation (CapsLock+C) for accessibility
- **FR-028**: Users MUST be able to configure whether right-click activation is enabled (some users may want keyboard-only)

**Item Selection & Pasting:**
- **FR-029**: Users MUST be able to select a slot by releasing the right mouse button while hovering over that slot
- **FR-030**: If right-click is released over the center "dead zone" circle, no action occurs and menu closes
- **FR-031**: If right-click is released outside the radial menu, no action occurs and menu closes
- **FR-032**: When a slot is selected (right-click released on slot), system MUST paste that slot's content at the position where the right-click originally occurred
- **FR-033**: For keyboard activation (CapsLock+C), users MUST be able to select slots by clicking or pressing number keys (1-8)
- **FR-034**: System MUST paste content with appropriate formatting based on type:
  - Plain text: Insert as text
  - Formatted text: Preserve formatting (RTF/HTML)
  - Image: Paste image data
  - File: Paste file path or trigger file operation
- **FR-035**: System MUST close the radial menu immediately after pasting
- **FR-036**: Pasting MUST work in any application that accepts the content type (text, images, files)
- **FR-037**: System MUST restore the original Windows clipboard content after pasting from a slot (non-destructive paste)

**Persistence & Session:**
- **FR-038**: System MUST retain clipboard history during the current session (cleared on PENPal exit by default)
- **FR-039**: System MUST provide a user setting to enable persistence between sessions
- **FR-040**: If persistence is enabled, system MUST store clipboard history in the PENPal database
- **FR-041**: If persistence is enabled, clipboard history MUST be restored on PENPal startup
- **FR-042**: Users MUST be able to toggle persistence on/off in settings without losing current session data

**Integration with PENPal:**
- **FR-043**: Radial menu MUST respect the current PENPal theme (colors, styling, fonts)
- **FR-044**: Radial menu feature MUST appear in PENPal settings with enable/disable toggle
- **FR-045**: Right-click activation MUST be configurable in settings (enable/disable)
- **FR-046**: Keyboard activation hotkey (CapsLock+C) MUST be listed in PENPal's hotkey management
- **FR-047**: System MUST log radial menu usage to statistics (activations, paste counts, most-used slots, content types)
- **FR-048**: Radial menu MUST follow PENPal's error handling patterns (log errors, show actionable messages)
- **FR-049**: Radial menu MUST integrate with PAL assistant (optional: PAL can suggest using clipboard for repetitive tasks)

**Performance & Reliability:**
- **FR-050**: Clipboard monitoring MUST have minimal performance impact (<1% CPU usage when idle)
- **FR-051**: Radial menu MUST appear within 50ms of right-click down (instant feel)
- **FR-052**: Radial menu MUST not interfere with normal clipboard operations in other applications
- **FR-053**: Right-click activation MUST not prevent normal right-click context menus in applications (configurable delay or modifier)
- **FR-054**: System MUST handle edge cases gracefully:
  - Empty clipboard
  - Very large content (>100KB)
  - Corrupted images or files
  - Clipboard cleared by another application
  - Content type not supported by target application
- **FR-055**: Image thumbnails MUST generate quickly (<100ms) and cache for performance

### Key Entities *(include if feature involves data)*

- **Clipboard Slot**: 
  - Represents one of 8 storage positions for clipboard content
  - Attributes: 
    - slot_number (1-8)
    - content_type (text, formatted_text, image, file)
    - content_data (raw clipboard data)
    - captured_timestamp (when item was copied)
    - size_bytes (for memory management)
    - preview_text (first 50 chars for text, thumbnail for images, filename for files)
    - hash (for duplicate detection)
  - Relationships: Slots are independent but ordered 1-8; newest items fill lowest available slot number via FIFO

- **Radial Menu Session**:
  - Represents one instance of the radial menu being opened
  - Attributes: 
    - activation_timestamp
    - activation_method (right_click or keyboard)
    - right_click_origin_x, right_click_origin_y (paste location)
    - slots_displayed (which slots had content and content types)
    - selected_slot (which slot user chose, or null if canceled)
    - dismissed_without_selection (boolean)
    - duration_ms (how long menu was open)
  - Relationships: Links to usage statistics for tracking feature adoption and UX analysis

- **Clipboard History** (if persistence enabled):
  - Represents saved clipboard items across sessions (stored in database)
  - Attributes: 
    - item_id (unique identifier)
    - content_type
    - content_data (may be truncated for large items)
    - created_timestamp
    - last_used_timestamp
    - use_count
    - size_bytes
  - Relationships: Restored to slots on PENPal startup if persistence setting is enabled

---

## Review & Acceptance Checklist
*GATE: Automated checks run during main() execution*

### Content Quality
- [ ] No implementation details (languages, frameworks, APIs)
- [ ] Focused on user value and business needs
- [ ] Written for non-technical stakeholders
- [ ] All mandatory sections completed

### Requirement Completeness
- [ ] No [NEEDS CLARIFICATION] markers remain
- [ ] Requirements are testable and unambiguous  
- [ ] Success criteria are measurable
- [ ] Scope is clearly bounded
- [ ] Dependencies and assumptions identified

---

## Execution Status
*Updated by main() during processing*

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked and resolved (all 10 clarifications addressed)
- [x] User scenarios defined (13 acceptance scenarios)
- [x] Requirements generated (55 functional requirements)
- [x] Entities identified (3 key entities with detailed attributes)
- [x] Review checklist passed (all clarifications resolved)

---

## Decisions Finalized ✅

**All clarifications have been resolved:**

1. **✅ Content Type**: Support text, formatted text (RTF/HTML), images, and file paths
2. **✅ Duplicates**: Prevent duplicates via content hash comparison
3. **✅ Max Size**: 100 KB limit with user warning
4. **✅ Full Slots**: FIFO (oldest item removed when new item copied)
5. **✅ Activation**: Right-click hold (primary) + CapsLock+C (accessibility)
6. **✅ Menu Style**: Fully opaque, professional appearance
7. **✅ Multi-Monitor**: Menu appears at mouse cursor location
8. **✅ Persistence**: Session-only by default, configurable in settings
9. **✅ Right-Click Behavior**: 
   - Hold right-click to show menu
   - Release on slot to paste at original right-click position
   - Release on center or outside to cancel
10. **✅ Formatted Content**: Preserve all formatting, show thumbnails for images, icons for files

**Ready to proceed to `/plan` phase!**

---
