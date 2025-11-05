@echo off
REM install_update.bat - PENPal Update Installation Script
REM This script safely updates PENPal while preserving user data
REM Usage: install_update.bat "path\to\update.zip"

echo ========================================
echo PENPal Auto-Update Installer
echo ========================================
echo.

REM Check if update file path was provided
if "%~1"=="" (
    echo ERROR: No update file specified
    echo Usage: install_update.bat "path\to\update.zip"
    pause
    exit /b 1
)

REM Verify update file exists
if not exist "%~1" (
    echo ERROR: Update file not found: %~1
    pause
    exit /b 1
)

echo [1/6] Preparing update...
echo Update file: %~1
echo.

REM Close any running PENPal instances
echo [2/6] Closing PENPal...
taskkill /F /IM AutoHotkey64.exe /FI "WINDOWTITLE eq PENPal*" >nul 2>&1
timeout /t 1 /nobreak >nul
echo.

REM Create backup of current version
echo [3/6] Creating backup...
set BACKUP_DIR=%cd%\PENPal_Backup_%date:~-4,4%%date:~-10,2%%date:~-7,2%_%time:~0,2%%time:~3,2%%time:~6,2%
set BACKUP_DIR=%BACKUP_DIR: =0%
if exist "%cd%\PENPal_Backup" (
    echo Removing old backup...
    rd /S /Q "%cd%\PENPal_Backup"
)
echo Creating backup at: %BACKUP_DIR%
xcopy /E /I /Y /Q "%cd%\PENPal Webviewtoo Rewrite" "%BACKUP_DIR%" >nul 2>&1
if errorlevel 1 (
    echo WARNING: Backup creation failed, continuing anyway...
) else (
    echo Backup created successfully
)
echo.

REM Extract update to temporary folder
echo [4/6] Extracting update...
set TEMP_DIR=%cd%\PENPal_Update_Temp
if exist "%TEMP_DIR%" (
    rd /S /Q "%TEMP_DIR%"
)
mkdir "%TEMP_DIR%"

REM Use PowerShell to extract ZIP (Windows 10/11 built-in)
powershell -command "Expand-Archive -Path '%~1' -DestinationPath '%TEMP_DIR%' -Force"
if errorlevel 1 (
    echo ERROR: Failed to extract update file
    echo Update aborted.
    pause
    exit /b 1
)
echo Update extracted successfully
echo.

REM Copy updated files (excluding data folder and logs)
echo [5/6] Installing update...
echo Copying updated files...

REM Create exclusion list for xcopy
echo data\ > "%TEMP%\penpal_update_exclude.txt"
echo data >> "%TEMP%\penpal_update_exclude.txt"
echo *.log >> "%TEMP%\penpal_update_exclude.txt"
echo penpal.log >> "%TEMP%\penpal_update_exclude.txt"
echo PENPal.db >> "%TEMP%\penpal_update_exclude.txt"
echo PENPal.db-shm >> "%TEMP%\penpal_update_exclude.txt"
echo PENPal.db-wal >> "%TEMP%\penpal_update_exclude.txt"

REM Copy files, preserving data directory
xcopy /E /I /Y /Q "%TEMP_DIR%\*" "%cd%\PENPal Webviewtoo Rewrite" /EXCLUDE:%TEMP%\penpal_update_exclude.txt >nul 2>&1
if errorlevel 1 (
    echo ERROR: Failed to copy update files
    echo.
    echo Attempting to restore from backup...
    if exist "%BACKUP_DIR%" (
        rd /S /Q "%cd%\PENPal Webviewtoo Rewrite"
        xcopy /E /I /Y /Q "%BACKUP_DIR%" "%cd%\PENPal Webviewtoo Rewrite" >nul
        echo Backup restored successfully
    )
    pause
    exit /b 1
)
echo Update files installed successfully
echo.

REM Cleanup temporary files
echo [6/6] Cleaning up...
rd /S /Q "%TEMP_DIR%"
del "%TEMP%\penpal_update_exclude.txt" >nul 2>&1
del "%~1" >nul 2>&1
echo Cleanup complete
echo.

echo ========================================
echo Update completed successfully!
echo ========================================
echo.
echo Restarting PENPal...
timeout /t 1 /nobreak >nul

REM Restart PENPal
start "" "%cd%\PENPal Webviewtoo Rewrite\main.ahk"

exit

