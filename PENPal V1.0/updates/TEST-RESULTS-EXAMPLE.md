# How to Run Tests

## Quick Start

**Double-click:** `RUN_TESTS.bat`

or

**Run manually:**
```bash
AutoHotkey64.exe test_update_system.ahk
```

## What It Tests

### ✅ Phase 1: File Structure (5 tests)
- config.ini exists
- UpdateManager.ahk exists
- install_update.bat exists
- exclude.txt exists
- README.md exists

### ✅ Phase 2: Shared Folder (4 tests)
- PENPal_Shared/app_updates/latest.json exists
- changelog.md exists
- admin/commands.json exists
- admin/messages.json exists

### ✅ Phase 3: Configuration (4 tests)
- config.ini has [App]Version
- config.ini has [Updates] section
- latest.json has required fields
- JSON format is valid

### ✅ Phase 4: Code Integration (8 tests)
- main.ahk includes UpdateManager
- main.ahk creates UpdateManager instance
- main.ahk calls CheckForUpdates()
- ui.ahk has updateInfo property
- ui.ahk has all RPC handlers (3)
- ui.ahk has RPC methods

### ✅ Phase 5: UI Integration (7 tests)
- HTML has update banner
- HTML has install button
- HTML has changelog modal
- HTML has Settings version display
- CSS has update banner styles
- CSS has changelog styles
- JavaScript has update functions

### ✅ Phase 6: UpdateManager (11 tests)
- UpdateManager class exists
- All 10 key methods exist

## Expected Results

**Total Tests:** ~40+

**Example Output:**
```
================================================================================
PENPAL AUTO-UPDATE SYSTEM TEST SUITE
================================================================================

PHASE 1: File Structure Tests
--------------------------------------------------------------------------------
✅ PASS: File exists: Configuration file
✅ PASS: File exists: UpdateManager module
✅ PASS: File exists: Installation script
✅ PASS: File exists: Exclusion list
✅ PASS: File exists: Documentation

PHASE 2: Shared Folder Structure
--------------------------------------------------------------------------------
✅ PASS: File exists: Version manifest
✅ PASS: File exists: Changelog
✅ PASS: File exists: Commands file (future)
✅ PASS: File exists: Messages file (future)

... (more tests)

================================================================================
TEST SUMMARY
================================================================================
Total Tests:  42
✅ PASSED:    42
❌ FAILED:    0

🎉 ALL TESTS PASSED! Update system is ready.
================================================================================
```

## Troubleshooting

**Script doesn't run:**
- Make sure AutoHotkey v2 is installed
- Right-click → Run as Administrator if needed

**Tests fail:**
- Read the specific failure message
- Check that all files were created
- Verify file paths are correct
- Ensure no typos in code

**Some tests show WARN:**
- Warnings are okay (optional features)
- Only FAIL messages need fixing

## Manual Testing

After automated tests pass, test manually:

1. **Start PENPal** - No errors on launch
2. **Check Settings** - Version displays correctly
3. **Test Update** - Create test latest.json with higher version
4. **See Banner** - Update notification appears
5. **Click Buttons** - All buttons respond correctly

---

**If all tests pass:** ✅ System is ready for production!

**If tests fail:** ❌ Fix issues and run again


