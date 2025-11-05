# Quickstart Testing Guide: Radial Mouse Menu Clipboard

**Feature**: 001-radial-mouse-menu  
**Date**: 2025-10-07  
**Purpose**: Step-by-step testing procedures to validate all functional requirements

---

## Prerequisites

**Before Testing:**
1. PENPal is running (`main.ahk` executed)
2. Radial clipboard feature is enabled (check settings)
3. Right-click activation is enabled (default: ON)
4. Keyboard activation is enabled (default: ON with CapsLock+C)

**Testing Environment:**
- Windows 10/11 (x64)
- At least 2 different applications open (e.g., Notepad, Word, browser)
- Test files available: sample.txt, sample.png, sample.pdf
- ~15-20 minutes for complete test suite

---

## Test Suite 1: Basic Clipboard Capture (FR-001 to FR-005)

### Test 1.1: Capture Plain Text
**Objective**: Verify text is captured and stored

**Steps:**
1. Open Notepad
2. Type "Hello World"
3. Select and copy (Ctrl+C)
4. Open File Explorer, right-click and hold for 150ms
5. Radial menu should appear

**Expected:**
- ✅ Slot 1 contains "Hello World"
- ✅ Preview shows "Hello World (1)"
- ✅ Slot is highlighted blue (occupied)

**Pass Criteria**: Text visible in slot 1

---

### Test 1.2: Capture Multiple Items
**Objective**: Verify multiple items fill slots 1-8

**Steps:**
1. Copy "Item 1" from Notepad
2. Copy "Item 2" from Notepad
3. Copy "Item 3" from Notepad
4. Open radial menu (right-click hold)

**Expected:**
- ✅ Slot 1: "Item 1"
- ✅ Slot 2: "Item 2"
- ✅ Slot 3: "Item 3"
- ✅ Slots 4-8: Empty (gray)

**Pass Criteria**: All 3 items in correct order

---

### Test 1.3: FIFO When Full (FR-007)
**Objective**: Verify oldest item removed when 9th item copied

**Steps:**
1. Copy 8 different text snippets: "Item 1" through "Item 8"
2. Verify radial menu shows all 8 slots occupied
3. Copy "Item 9"
4. Open radial menu

**Expected:**
- ✅ Slot 1: "Item 2" (formerly slot 2)
- ✅ Slot 8: "Item 9" (new item)
- ✅ "Item 1" is gone

**Pass Criteria**: FIFO behavior works, oldest removed

---

### Test 1.4: Duplicate Detection (FR-004)
**Objective**: Verify duplicate content is not added

**Steps:**
1. Copy "Test Text"
2. Open radial menu → Verify "Test Text" in slot 1
3. Copy "Test Text" again (exact duplicate)
4. Open radial menu

**Expected:**
- ✅ Still only one "Test Text" in slot 1
- ✅ No new slot created
- ✅ Log shows "duplicate skipped" (if logging enabled)

**Pass Criteria**: Duplicate not added

---

### Test 1.5: Size Limit Check (FR-005)
**Objective**: Verify large content (>100KB) is rejected

**Steps:**
1. Create a text file with 150KB of text (e.g., repeat "A" 150,000 times)
2. Copy the entire content
3. Check PENPal log or notification

**Expected:**
- ✅ Warning notification: "Clipboard item too large (150KB). Maximum is 100KB."
- ✅ Content NOT added to any slot
- ✅ Radial menu shows previous slots unchanged

**Pass Criteria**: Large content rejected with clear message

---

## Test Suite 2: Radial Menu Display & Interaction (FR-013 to FR-021)

### Test 2.1: Menu Appearance
**Objective**: Verify menu appears correctly

**Steps:**
1. Copy 3 text items to slots 1-3
2. Right-click and hold for 150ms

**Expected:**
- ✅ Menu appears within 50ms (feels instant)
- ✅ 8 pie-shaped segments visible
- ✅ Segments 1-3 are blue (occupied)
- ✅ Segments 4-8 are gray (empty)
- ✅ Center white circle visible (dead zone)
- ✅ Slot numbers 1-8 visible on segments
- ✅ Preview text visible in occupied slots

**Pass Criteria**: Menu renders correctly with all elements

---

### Test 2.2: Mouse Hover Detection
**Objective**: Verify hover highlighting works

**Steps:**
1. Open radial menu (right-click hold)
2. Move mouse over each segment (1-8)
3. Move mouse to center circle
4. Move mouse outside menu boundary

**Expected:**
- ✅ Each segment highlights as mouse enters
- ✅ Highlighting is clear (darker blue or border)
- ✅ Center circle does not highlight
- ✅ Outside boundary does not highlight

**Pass Criteria**: Hover detection accurate for all 8 segments

---

### Test 2.3: Multi-Monitor Support (FR-021)
**Objective**: Verify menu works on secondary monitor

**Steps (requires 2 monitors):**
1. Move mouse to secondary monitor
2. Copy text item
3. Right-click hold on secondary monitor

**Expected:**
- ✅ Menu appears on secondary monitor at cursor
- ✅ Menu is fully visible (not cut off at screen edge)
- ✅ All functionality works same as primary monitor

**Pass Criteria**: Works identically on all monitors

---

## Test Suite 3: Right-Click Activation (FR-022 to FR-028)

### Test 3.1: Hold Detection
**Objective**: Verify 100ms hold threshold works

**Steps:**
1. Quick right-click (release in <50ms)
2. Observe behavior
3. Right-click and hold for 150ms
4. Observe behavior

**Expected:**
- ✅ Quick click: Normal context menu appears (menu blocked)
- ✅ Hold 150ms: Radial menu appears

**Pass Criteria**: Threshold distinguishes quick click from hold

---

### Test 3.2: Release to Paste (FR-029 to FR-032)
**Objective**: Verify release-on-slot pastes content

**Steps:**
1. Copy "Test Paste" to slot 1
2. Open Notepad, place cursor
3. Right-click hold on empty area of Notepad
4. Menu appears at cursor
5. Move mouse over slot 1 (highlight appears)
6. Release right mouse button

**Expected:**
- ✅ Menu closes immediately
- ✅ "Test Paste" is pasted at the position where right-click occurred
- ✅ Paste happens within 200ms

**Pass Criteria**: Content pasted at right-click origin

---

### Test 3.3: Dead Zone Cancel (FR-030)
**Objective**: Verify release on center cancels without paste

**Steps:**
1. Copy "Test" to slot 1
2. Open radial menu (right-click hold)
3. Move mouse to center white circle
4. Release right mouse button

**Expected:**
- ✅ Menu closes
- ✅ Nothing is pasted
- ✅ No errors

**Pass Criteria**: Dead zone cancels successfully

---

### Test 3.4: Outside Cancel (FR-031)
**Objective**: Verify release outside menu cancels

**Steps:**
1. Open radial menu
2. Move mouse far outside menu boundary
3. Release right mouse button

**Expected:**
- ✅ Menu closes
- ✅ Nothing is pasted
- ✅ No errors

**Pass Criteria**: Outside release cancels successfully

---

## Test Suite 4: Keyboard Activation (FR-027, FR-033)

### Test 4.1: CapsLock+C Activation
**Objective**: Verify keyboard shortcut works

**Steps:**
1. Copy "Keyboard Test" to slot 1
2. Press and hold CapsLock
3. Press C
4. Release both keys

**Expected:**
- ✅ Radial menu appears at cursor
- ✅ Menu shows all slots
- ✅ Can use mouse or number keys to select

**Pass Criteria**: Keyboard activation works

---

### Test 4.2: Number Key Selection
**Objective**: Verify pressing 1-8 selects slots

**Steps:**
1. Copy "Slot 3 Test" to slot 3
2. Place cursor in Notepad
3. Press CapsLock+C to open menu
4. Press "3" key

**Expected:**
- ✅ Menu closes
- ✅ "Slot 3 Test" pasted at cursor
- ✅ Paste happens within 200ms

**Pass Criteria**: Number key selection works

---

## Test Suite 5: Multi-Format Content (FR-003, FR-034)

### Test 5.1: Plain Text
**Already tested in Suite 1**

---

### Test 5.2: Formatted Text (RTF/HTML)
**Objective**: Verify formatting preserved

**Steps:**
1. Open Microsoft Word or WordPad
2. Type text with bold, italic, colors
3. Select and copy (Ctrl+C)
4. Open radial menu → Verify in slot
5. Paste into Word/WordPad

**Expected:**
- ✅ Formatting captured in slot
- ✅ Preview shows text (without format codes)
- ✅ Paste preserves bold, italic, colors

**Pass Criteria**: Formatting preserved on paste

---

### Test 5.3: Image
**Objective**: Verify image capture and paste

**Steps:**
1. Open Paint, draw something
2. Select all and copy (Ctrl+C)
3. Open radial menu
4. Verify thumbnail appears in slot
5. Open new Paint window
6. Use radial menu to paste image

**Expected:**
- ✅ Thumbnail (64x64) visible in slot
- ✅ Slot shows "Image" label
- ✅ Paste works in Paint
- ✅ Image is correct (same as original)

**Pass Criteria**: Image captured and pasted correctly

---

### Test 5.4: File Paths
**Objective**: Verify file copy and paste

**Steps:**
1. Open File Explorer
2. Right-click on "sample.txt" → Copy
3. Open radial menu
4. Verify file icon and name in slot
5. Navigate to different folder
6. Use radial menu to paste file

**Expected:**
- ✅ File icon visible in slot
- ✅ Filename "sample.txt" shown
- ✅ Paste creates file in new location

**Pass Criteria**: File copied to new location

---

## Test Suite 6: Persistence (FR-038 to FR-042)

### Test 6.1: Session-Only Mode (Default)
**Objective**: Verify slots cleared on exit when persistence disabled

**Steps:**
1. Verify settings: `persistClipboardHistory = false`
2. Copy 3 items to slots
3. Close PENPal (exit main.ahk)
4. Restart PENPal
5. Open radial menu

**Expected:**
- ✅ All slots are empty
- ✅ Clipboard history cleared on restart

**Pass Criteria**: Slots not persisted

---

### Test 6.2: Persistence Enabled
**Objective**: Verify slots restored when persistence enabled

**Steps:**
1. Enable persistence: Settings → `persistClipboardHistory = true`
2. Copy "Persisted Item" to slot 1
3. Copy image to slot 2
4. Close PENPal
5. Restart PENPal
6. Open radial menu

**Expected:**
- ✅ Slot 1: "Persisted Item" restored
- ✅ Slot 2: Image restored (thumbnail regenerated)
- ✅ All slot data matches pre-restart state

**Pass Criteria**: Slots restored correctly

---

## Test Suite 7: Settings Integration (FR-043 to FR-049)

### Test 7.1: Enable/Disable Feature
**Objective**: Verify toggle works

**Steps:**
1. Open PENPal settings
2. Disable "Enable radial clipboard menu"
3. Try to open radial menu (right-click hold)
4. Re-enable feature
5. Try again

**Expected:**
- ✅ When disabled: Menu does not appear
- ✅ When enabled: Menu works normally

**Pass Criteria**: Toggle controls feature availability

---

### Test 7.2: Right-Click Activation Toggle
**Objective**: Verify right-click can be disabled independently

**Steps:**
1. Settings → Disable "Activate with right-click hold"
2. Try right-click hold → Menu should NOT appear
3. Try CapsLock+C → Menu SHOULD appear
4. Re-enable right-click

**Expected:**
- ✅ Right-click disabled: Only keyboard works
- ✅ Right-click enabled: Both methods work

**Pass Criteria**: Independent control of activation methods

---

### Test 7.3: Clear All Slots
**Objective**: Verify clear all button works

**Steps:**
1. Copy 5 items to slots
2. Open settings
3. Click "Clear All Clipboard Slots" button
4. Open radial menu

**Expected:**
- ✅ Confirmation prompt appears (optional)
- ✅ All slots cleared
- ✅ Radial menu shows all slots empty

**Pass Criteria**: Clears all slots successfully

---

## Test Suite 8: Performance (FR-050 to FR-055)

### Test 8.1: Clipboard Monitoring CPU
**Objective**: Verify <1% CPU when idle

**Steps:**
1. Open Task Manager → Performance tab
2. Let PENPal run idle for 2 minutes
3. Observe CPU usage

**Expected:**
- ✅ PENPal process: <1% CPU average
- ✅ No spikes or continuous processing

**Pass Criteria**: CPU usage within budget

---

### Test 8.2: Menu Display Speed
**Objective**: Verify <50ms display time

**Steps:**
1. Use high-speed camera or screen recorder (60fps)
2. Right-click hold
3. Count frames from release to menu visible
4. Calculate time

**Expected:**
- ✅ Menu visible within 3-4 frames (50ms at 60fps)
- ✅ Feels instant to user

**Pass Criteria**: <50ms response time

---

### Test 8.3: Thumbnail Generation Speed
**Objective**: Verify <100ms thumbnail creation

**Steps:**
1. Copy a medium-sized image (500KB)
2. Measure time from copy to menu display with thumbnail
3. Repeat 5 times, average

**Expected:**
- ✅ First generation: <100ms
- ✅ Cached access: <5ms

**Pass Criteria**: Meets performance targets

---

## Test Suite 9: Edge Cases

### Test 9.1: Empty Clipboard
**Objective**: Handle empty clipboard gracefully

**Steps:**
1. Clear all slots
2. Clear Windows clipboard (copy nothing)
3. Open radial menu

**Expected:**
- ✅ Menu shows all slots empty
- ✅ No errors or crashes

**Pass Criteria**: Handles empty state

---

### Test 9.2: Very Large Content
**Objective**: Handle content >100KB

**Steps:**
1. Create 200KB text file
2. Copy entire content
3. Observe behavior

**Expected:**
- ✅ Warning shown: "Too large"
- ✅ Content not added to slot
- ✅ No crash

**Pass Criteria**: Graceful rejection

---

### Test 9.3: Corrupted Image
**Objective**: Handle corrupted clipboard data

**Steps:**
1. Use tool to copy corrupted image to clipboard
2. Observe behavior

**Expected:**
- ✅ Error logged
- ✅ Content skipped or shown as "Unknown"
- ✅ No crash

**Pass Criteria**: Doesn't crash on bad data

---

### Test 9.4: Rapid Copying
**Objective**: Handle rapid successive copies

**Steps:**
1. Copy 20 items rapidly (< 1 second between each)
2. Open radial menu

**Expected:**
- ✅ Last 8 items captured (FIFO)
- ✅ No missing or corrupted data
- ✅ Performance remains smooth

**Pass Criteria**: Handles rapid input

---

## Test Suite 10: Integration with PENPal

### Test 10.1: Theme Consistency
**Objective**: Verify menu respects current theme

**Steps:**
1. PENPal Settings → Switch to "Aurora" theme
2. Open radial menu
3. Verify colors match theme
4. Switch to "Minimalist Dark" theme
5. Open radial menu

**Expected:**
- ✅ Menu colors adapt to theme
- ✅ Occupied slots use theme accent color
- ✅ Text readable in all themes

**Pass Criteria**: Theme support works

---

### Test 10.2: Conflict with PALSearch
**Objective**: Verify no interference with PALSearch (CapsLock+Space)

**Steps:**
1. Press CapsLock+Space → PALSearch opens
2. Press CapsLock+C → Radial menu opens
3. Verify both work independently

**Expected:**
- ✅ CapsLock+Space: PALSearch only
- ✅ CapsLock+C: Radial menu only
- ✅ No interference

**Pass Criteria**: Features coexist

---

### Test 10.3: Statistics Logging
**Objective**: Verify usage logged to stats

**Steps:**
1. Copy 3 items
2. Paste from slot 2 twice
3. Open radial menu 5 times
4. Check PENPal stats tab

**Expected:**
- ✅ Capture count: 3
- ✅ Paste count: 2
- ✅ Slot 2 usage: 2
- ✅ Menu opens: 5

**Pass Criteria**: Stats accurately tracked

---

## Test Summary Checklist

**Before Release:**
- [ ] All Test Suite 1 tests pass (Basic Capture)
- [ ] All Test Suite 2 tests pass (Menu Display)
- [ ] All Test Suite 3 tests pass (Right-Click)
- [ ] All Test Suite 4 tests pass (Keyboard)
- [ ] All Test Suite 5 tests pass (Multi-Format)
- [ ] All Test Suite 6 tests pass (Persistence)
- [ ] All Test Suite 7 tests pass (Settings)
- [ ] All Test Suite 8 tests pass (Performance)
- [ ] All Test Suite 9 tests pass (Edge Cases)
- [ ] All Test Suite 10 tests pass (Integration)

**Final Validation:**
- [ ] All 55 functional requirements (FR-001 to FR-055) validated
- [ ] No critical bugs found
- [ ] Performance targets met (<1% CPU, <50ms display)
- [ ] Constitution compliance verified
- [ ] User documentation complete

---

## Known Issues / Limitations

**Document any discovered issues here during testing:**

- *Issue 1: ...*
- *Issue 2: ...*

---

## Quickstart Complete ✅

All test scenarios defined. Ready for implementation and validation.

**Next**: Run `/tasks` command to generate implementation task list.
