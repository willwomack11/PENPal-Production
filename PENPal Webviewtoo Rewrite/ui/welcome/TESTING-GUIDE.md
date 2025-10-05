# Welcome Sequence Testing Guide

**Version:** 1.0  
**Date:** 2025-10-05  
**Purpose:** Complete testing checklist and scenarios for quality assurance

---

## Pre-Testing Setup

### Required Assets (Add Before Testing)

**Sound Files** (8 files in `ui/welcome/sounds/`):
- [ ] typing-soft.mp3
- [ ] typing-fast.mp3
- [ ] beep-happy.mp3
- [ ] beep-thinking.mp3
- [ ] beep-excited.mp3
- [ ] beep-neutral.mp3
- [ ] whoosh-transition.mp3
- [ ] celebration.mp3

**Screenshots** (8 files in `ui/welcome/scenes/screenshots/`):
- [ ] dashboard-overview.png
- [ ] kbas-tab.png
- [ ] remaps-tab.png
- [ ] pal-tab.png
- [ ] sharing-tab.png
- [ ] stats-tab.png
- [ ] tools-tab.png
- [ ] help-tab.png

**Note:** Welcome sequence will work without these (shows placeholders), but testing should verify graceful fallback behavior.

---

## Testing Scenarios

### Scenario 1: First-Time User (No Database)

**Setup:**
1. Close PENPal
2. Delete `data/PENPal.db`
3. Delete all files in `data/backups/`
4. Start PENPal

**Expected Behavior:**
- [ ] Application loads successfully
- [ ] Welcome sequence loads instead of main UI
- [ ] Scene 1 appears with PAL greeting
- [ ] Can proceed through all 13 scenes
- [ ] Confetti shows on Scene 13
- [ ] Completion navigates to main UI
- [ ] `tutorial_completed=true` set in settings table

**Verification:**
```sql
-- Check settings table
SELECT * FROM settings WHERE key = 'tutorial_completed';
-- Should return: tutorial_completed | true
```

---

### Scenario 2: First-Time User with Skip

**Setup:** Same as Scenario 1

**Steps:**
1. Start welcome sequence
2. Click "Skip Tutorial" button
3. Confirm skip dialog

**Expected Behavior:**
- [ ] Confirmation dialog appears
- [ ] If confirmed: immediately navigates to main UI
- [ ] `tutorial_completed=true` set (to prevent reshowing)
- [ ] Log shows "Tutorial skipped by user"

---

### Scenario 3: Existing User (With Database)

**Setup:**
1. Normal PENPal with existing data
2. Start PENPal

**Expected Behavior:**
- [ ] Main UI loads normally
- [ ] NO welcome sequence shows
- [ ] Log shows "User data exists... skipping welcome sequence"

---

### Scenario 4: Restored Database (From Backup)

**Setup:**
1. Close PENPal
2. Delete `data/PENPal.db`
3. Keep backup files in `data/backups/`
4. Start PENPal

**Expected Behavior:**
- [ ] Database restores from backup
- [ ] Main UI loads normally
- [ ] NO welcome sequence shows
- [ ] Log shows "Database restored from backup"

---

### Scenario 5: Import Flow (Happy Path)

**Prep:** Create test KBA file `test-kbas.ahk`:
```ahk
:OT:;test1::
(
Test replacement 1
)

:OT:;test2::Test replacement 2

:OT:;test3::
(
Test replacement 3
Line 2
)
```

**Steps:**
1. Start welcome sequence (Scenario 1)
2. Progress to Scene 12
3. Click "I have KBAs to import"
4. Click "Select File", choose test file
5. Click "Yes, Standardize"
6. Click "Yes, Check Duplicates"
7. Complete sequence

**Expected Behavior:**
- [ ] File picker opens
- [ ] Import succeeds: "Import complete! Found 3 KBAs!"
- [ ] Standardize runs: "X KBAs are now pristine!"
- [ ] Duplicate check runs: "No duplicates detected!" or "Found X duplicates"
- [ ] Can proceed to Scene 13
- [ ] KBAs visible in main UI after completion

**Verification:**
```sql
-- Check imported KBAs
SELECT trigger, replacement FROM kbas WHERE trigger LIKE ';test%';
-- Should show all 3 test KBAs
```

---

### Scenario 6: Import Flow (Cancel)

**Steps:**
1. Start welcome sequence
2. Progress to Scene 12
3. Click "I have KBAs to import"
4. Click "Select File"
5. Cancel file picker dialog

**Expected Behavior:**
- [ ] PAL says: "Import cancelled. No problem!"
- [ ] Proceeds to Scene 13
- [ ] No KBAs imported

---

### Scenario 7: Import Flow (No Standardize/No Duplicate Check)

**Steps:**
1. Import KBAs (Scenario 5 steps 1-4)
2. Click "No Thanks" for standardize
3. Click "Skip" for duplicate check

**Expected Behavior:**
- [ ] Flow continues without standardization
- [ ] Flow continues without duplicate checking
- [ ] Proceeds to Scene 13
- [ ] KBAs imported but not standardized

---

## Functional Testing Checklist

### Scene Navigation
- [ ] Scene 1 loads automatically on welcome start
- [ ] "Next" buttons advance to next scene
- [ ] "Back" button appears on scenes 2-13
- [ ] "Back" button goes to previous scene
- [ ] Progress indicator shows correct numbers (e.g., "5 / 13")
- [ ] Transitions are smooth (300ms fade-out, 300ms fade-in)

### PAL Behavior
- [ ] PAL image changes correctly for each content block
- [ ] PAL moves to correct positions
- [ ] PAL speech bubble appears with typing animation
- [ ] Click anywhere skips current typing
- [ ] Speech bubble hides between scenes
- [ ] All 11 PAL images display correctly

### Typing Effect
- [ ] Text types at medium speed (~15ms/char)
- [ ] Punctuation pauses work (200ms for periods, 100ms for commas)
- [ ] Clicking completes typing instantly
- [ ] Typing sound plays (if sounds added)
- [ ] Typing sound stops when complete

### Scene-Specific Elements
- [ ] Scene 2: Benefits cards display in grid (5 cards)
- [ ] Scene 2: Cards animate with stagger effect
- [ ] Scenes 3-8: Screenshots display (or placeholders)
- [ ] Scene 9: Dual screenshots display
- [ ] Scene 10: PALSearch demo window appears
- [ ] Scene 11: Shortcut cards display (5 cards)
- [ ] Scene 13: Checklist appears
- [ ] Scene 13: Help resources display
- [ ] Scene 13: Confetti animation plays

### Confetti
- [ ] Starts 500ms after Scene 13 content completes
- [ ] Shows ~200 particles
- [ ] Particles fall with physics (gravity, rotation)
- [ ] Runs for 4 seconds
- [ ] Auto-stops and cleans up
- [ ] No memory leaks (verify in DevTools)
- [ ] Maintains 60fps (check DevTools FPS meter)

### Sounds (If Added)
- [ ] typing-soft plays during regular dialogue
- [ ] beep-excited plays on Scene 1 greeting
- [ ] beep-happy plays at success moments
- [ ] beep-thinking plays during explanations
- [ ] whoosh-transition plays on scene changes
- [ ] celebration plays on Scene 13
- [ ] Sounds don't overlap inappropriately
- [ ] Volumes are appropriate (not too loud)

### RPC Integration
- [ ] welcome.skipTutorial navigates to main UI
- [ ] welcome.importFile opens file picker
- [ ] welcome.standardizeKBAs calls existing function
- [ ] welcome.findDuplicates calls existing function
- [ ] welcome.complete sets tutorial_completed flag
- [ ] welcome.complete navigates to main UI

### Database/Settings
- [ ] tutorial_completed flag NOT set on startup
- [ ] tutorial_completed set to "true" on completion
- [ ] tutorial_completed set to "true" on skip
- [ ] Flag prevents welcome from reshowing on restart

### Error Handling
- [ ] Missing sound files: graceful degradation (warnings in console)
- [ ] Missing screenshots: placeholder displays
- [ ] Import file not found: error message shown
- [ ] Import parsing error: handled gracefully
- [ ] RPC timeout: fallback behavior works
- [ ] Scene navigation bounds checked

---

## Performance Testing Checklist

### Load Times
- [ ] First scene load: <1000ms (acceptable with loading screen)
- [ ] Subsequent scenes: <300ms average
- [ ] Asset preloading: <100ms
- [ ] Transitions: exactly 600ms (300 out + 300 in)

### Memory Usage
- [ ] Baseline: 15-20MB
- [ ] Peak (Scene 13 with confetti): <35MB
- [ ] No memory leaks (DevTools Memory profiler)
- [ ] Memory stable across all scenes

### Rendering Performance
- [ ] All transitions: 60fps (DevTools FPS meter)
- [ ] Typing animation: smooth, no stuttering
- [ ] PAL image changes: no flickering
- [ ] Confetti: 60fps for full 4 seconds
- [ ] Card animations: smooth stagger effect

### Asset Caching
- [ ] Images load once, cached for reuse
- [ ] Sounds load once, cached for reuse
- [ ] Cache persists across scenes
- [ ] Console shows cache hit logs

---

## Edge Case Testing

### Browser Testing (Development)
- [ ] Works in Chrome (standalone browser test)
- [ ] Works in Edge
- [ ] WebView2 RPC mocking works correctly
- [ ] Console shows "WebView2 not available, mocking"

### Navigation Edge Cases
- [ ] Back button disabled/hidden on Scene 1
- [ ] Can navigate forward and back repeatedly
- [ ] Skip works from any scene
- [ ] Import flow properly returns to Scene 13

### Content Edge Cases
- [ ] Empty KBA file: handles gracefully
- [ ] Malformed .ahk file: error message shown
- [ ] Very large KBA file (100+ hotstrings): performance acceptable
- [ ] Special characters in KBA triggers: imported correctly
- [ ] Multiline KBA replacements: imported correctly

### UI Edge Cases
- [ ] Window resize: layout remains responsive
- [ ] Rapid clicking: doesn't break state
- [ ] Clicking during transitions: handled gracefully
- [ ] Multiple RPC calls: queued correctly

---

## Integration Testing

### Full Flow Without Import
**Time:** ~3-4 minutes

1. [ ] Start PENPal (no DB, no backups)
2. [ ] Welcome sequence loads
3. [ ] Progress through Scenes 1-11
4. [ ] Scene 12: Click "Start fresh"
5. [ ] Scene 13: Confetti plays
6. [ ] Click "Let's Get Started!"
7. [ ] Main UI loads
8. [ ] Seed data present (65 PAL items)
9. [ ] Restart PENPal → main UI loads (no welcome)

### Full Flow With Import
**Time:** ~5-6 minutes

1. [ ] Start PENPal (no DB, no backups)
2. [ ] Progress through Scenes 1-11
3. [ ] Scene 12: Click "I have KBAs to import"
4. [ ] Select test .ahk file
5. [ ] Import succeeds with count
6. [ ] Click "Yes, Standardize"
7. [ ] Standardization completes
8. [ ] Click "Yes, Check Duplicates"
9. [ ] Duplicate check completes
10. [ ] Scene 13: Confetti plays
11. [ ] Complete tutorial
12. [ ] Main UI loads with imported KBAs
13. [ ] Restart PENPal → main UI loads (no welcome)

---

## Known Issues & Limitations

### 🟡 Required Actions Before Production

1. **Sound Files Missing**
   - Status: Placeholder manifest exists
   - Impact: Sounds won't play (graceful fallback)
   - Action: Add 8 .mp3 files to `ui/welcome/sounds/`
   - Priority: Medium (sequence works without them)

2. **Screenshots Missing**
   - Status: Placeholder system works
   - Impact: Shows placeholder icons instead of real screenshots
   - Action: Capture 8 screenshots of tabs
   - Priority: Medium (placeholders are functional)

3. **Replay Tutorial Feature**
   - Status: RPC handlers ready, UI menu not added
   - Impact: Users can't replay after completion
   - Action: Add "Help → Replay Tutorial" menu item
   - Priority: Low (not critical for first-run)

### ✅ Working (No Issues)

- Scene definitions: Complete (13 scenes)
- PAL images: All 11 images present and working
- Typing effect: Fully implemented and tested
- Scene navigation: Forward/back/skip working
- Import flow: Complete with standardize/duplicate integration
- Confetti: Working with performance monitoring
- RPC integration: All 8 handlers wired
- Database trigger: Correctly detects first-run
- Completion flag: Sets and checks tutorial_completed

### 🟢 Future Enhancements (Optional)

1. **Progress Bar**: Visual bar in addition to "X / 13" counter
2. **Scene Thumbnails**: Mini preview of upcoming scenes
3. **Skip to Scene**: Jump to specific scene for testing
4. **Animation Speed Control**: Let users adjust typing speed
5. **PAL Animations**: Simple bounce/nod CSS animations
6. **Screenshot Annotations**: Add arrows/highlights to screenshots
7. **Import Progress Bar**: Show progress during large file imports
8. **Sound Toggle**: Let users mute sounds

---

## Developer Testing Commands

### Test in Browser (Without WebView2)
```
1. Open: file:///[path]/ui/welcome/welcome.html
2. Check console for "WebView2 not available, mocking"
3. RPC calls will be mocked with { ok: true }
4. All client-side features testable
```

### Test in PENPal (Full Integration)
```
1. Delete data/PENPal.db
2. Delete data/backups/*
3. Run main.ahk
4. Welcome sequence should load
5. Check data/penpal.log for "WELCOME:" entries
```

### Force Welcome Sequence
```ahk
; Temporary code for testing - add to ui.ahk NavigateToUI()
this.shouldShowWelcome := true  ; Force welcome
```

### Check Tutorial Completed Flag
```sql
-- Query settings table
SELECT key, value FROM settings WHERE key = 'tutorial_completed';
```

### Reset Tutorial (For Retesting)
```sql
-- Delete completion flag
DELETE FROM settings WHERE key = 'tutorial_completed';
```

### View Performance Logs
```javascript
// In browser console after completion
console.log(PERF);
```

---

## Verification Checklist

### ✅ Core Functionality

- [x] **Folder structure created** - All files in place
- [x] **Typing effect working** - 15ms/char, punctuation pauses, skip
- [x] **PAL controller working** - Image change, position, speak, sounds
- [x] **Scene system working** - 13 scenes defined, sequential loading
- [x] **Navigation working** - Next/back/skip buttons functional
- [x] **Confetti working** - 200 particles, 4 seconds, cleanup
- [x] **RPC handlers created** - All 8 handlers in ui_welcome.ahk
- [x] **Database trigger working** - Detects no DB + no backups
- [x] **Import parser working** - Parses .ahk files, saves to DB
- [x] **Existing functions used** - Standardize and FindDuplicates called
- [x] **Completion flow working** - Sets flag, navigates to main UI

### ⚠️ Pending Manual Testing

- [ ] **Sound playback** - Requires .mp3 files
- [ ] **Screenshot display** - Requires .png files
- [ ] **Full sequence timing** - Measure actual duration
- [ ] **Import with real data** - Test with production KBA file
- [ ] **Memory profile** - DevTools heap snapshots
- [ ] **FPS during confetti** - DevTools performance recording
- [ ] **Mobile/small screen** - Responsive layout verification

---

## Test Data

### Sample KBA File for Import Testing

**File:** `test-import.ahk`
```ahk
; Test KBA Import File

:OT:;email::john.doe@company.com

:OT:;phone::
(
Phone: (555) 123-4567
)

:OT:;addr::
(
123 Main Street
City, State 12345
)

:OT:;sig::
(
Best regards,
John Doe
Productivity Specialist
)

:OT:;test::This is a test KBA
```

**Expected Import:**
- 5 KBAs imported
- Mix of single-line and multiline
- All triggers start with `;`

---

## Browser DevTools Testing

### Performance Tab
1. Start recording
2. Run through welcome sequence
3. Stop recording
4. Verify:
   - [ ] No long tasks (>50ms)
   - [ ] Smooth 60fps during animations
   - [ ] No layout thrashing
   - [ ] requestAnimationFrame properly used

### Memory Tab
1. Take heap snapshot at start
2. Progress through scenes
3. Take heap snapshot at Scene 7
4. Take heap snapshot at Scene 13
5. Verify:
   - [ ] Memory growth <15MB across sequence
   - [ ] No detached DOM nodes
   - [ ] Audio/canvas elements cleaned up

### Network Tab
1. Monitor during sequence
2. Verify:
   - [ ] Images load only once (cache hits)
   - [ ] Sounds load only once
   - [ ] No redundant requests
   - [ ] Total transfer <5MB

### Console Tab
Check for:
- [ ] No errors (except expected sound/screenshot warnings)
- [ ] Performance logs present
- [ ] RPC calls logged
- [ ] Final performance summary displays

---

## Regression Testing

After any code changes, verify:

1. [ ] Welcome still triggers on first run
2. [ ] Welcome doesn't trigger on subsequent runs
3. [ ] Skip functionality works
4. [ ] Import flow completes successfully
5. [ ] All scenes display correctly
6. [ ] No console errors introduced
7. [ ] Performance remains acceptable

---

## Sign-Off Checklist

### Before Marking Complete

- [ ] All 13 scenes reviewed and functional
- [ ] PAL images display correctly
- [ ] Typing animation smooth and skippable
- [ ] Navigation (next/back/skip) works
- [ ] Import flow tested end-to-end
- [ ] Standardize function integrated and working
- [ ] Duplicate check integrated and working
- [ ] Confetti animation tested
- [ ] Completion flag verified
- [ ] Database trigger logic verified
- [ ] No linter errors
- [ ] Performance targets met
- [ ] Documentation complete
- [ ] Known issues documented

### Production Readiness

**Status:** 🟡 READY (with minor asset additions)

**Required for Full Production:**
1. Add 8 sound files (.mp3)
2. Add 8 screenshots (.png)
3. Manual QA testing (all scenarios above)

**Can Deploy Without:**
- Sounds: Yes (graceful fallback)
- Screenshots: Yes (placeholders shown)

---

## Testing Notes

### Manual Testing Log

**Date:** _____________  
**Tester:** _____________  
**Environment:** _____________  

| Scenario | Pass/Fail | Notes |
|----------|-----------|-------|
| Scenario 1: First-Time User | [ ] | |
| Scenario 2: Skip Tutorial | [ ] | |
| Scenario 3: Existing User | [ ] | |
| Scenario 4: Restored DB | [ ] | |
| Scenario 5: Import Happy Path | [ ] | |
| Scenario 6: Import Cancel | [ ] | |
| Scenario 7: Import No Standardize | [ ] | |

**Overall Assessment:** _____________  
**Issues Found:** _____________  
**Approved for Production:** [ ] YES [ ] NO

---

**TESTING STATUS:** ✅ DOCUMENTATION COMPLETE - READY FOR MANUAL QA

