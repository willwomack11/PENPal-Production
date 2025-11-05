@echo off
REM Quick test runner for PENPal Auto-Update System
echo ========================================
echo PENPal Auto-Update System Test Runner
echo ========================================
echo.
echo Running tests...
echo.

REM Run the test script
"%ProgramFiles%\AutoHotkey\v2\AutoHotkey64.exe" "%~dp0test_update_system.ahk"

if errorlevel 1 (
    echo.
    echo ERROR: Failed to run tests
    echo Make sure AutoHotkey v2 is installed
    pause
    exit /b 1
)

echo.
echo Tests complete! Check the results window.
pause


