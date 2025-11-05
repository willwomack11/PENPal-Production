# PENPal Auto-Update System

## Overview

The PENPal Auto-Update System provides seamless, OneDrive-based automatic updates with zero-configuration for end users. Updates are distributed through a shared OneDrive folder, making it perfect for team deployments.

## Architecture

```
PENPal_Shared/                    # OneDrive shared folder
├── app_updates/
│   ├── latest.json              # Version manifest
│   ├── PENPal_v1.1.0.zip       # Update package
│   └── changelog.md
└── admin/                        # Future: Phase 2/3
    ├── commands.json
    └── messages.json
```

## Features

✅ **Admin-Free Updates**: No administrator privileges required  
✅ **OneDrive-Based**: Uses existing Team Sharing infrastructure  
✅ **Safe Rollback**: Automatic backup before every update  
✅ **Update History**: Tracks all update attempts and outcomes  
✅ **Version Control**: Skip unwanted versions, resume failed updates  
✅ **Non-Blocking**: Fast startup checks (<100ms impact)  
✅ **User-Friendly**: Beautiful UI with progress indicators  

---

## For Administrators

### Creating an Update Package

1. **Prepare the New Version**
   - Update version in `config.ini`:
     ```ini
     [App]
     Version=1.1.0
     ```
   - Test thoroughly on a clean machine
   - Document all changes in changelog

2. **Create ZIP Package**
   ```
   PENPal_v1.1.0.zip
   └── PENPal Webviewtoo Rewrite/
       ├── main.ahk
       ├── ui.ahk
       ├── config.ini
       ├── updates/
       ├── libs/
       ├── ui/
       └── ... (all files EXCEPT data/ folder)
   ```
   
   **Important**: DO NOT include the `data/` folder or any `.db` files!

3. **Create Version Manifest**
   
   Create/update `PENPal_Shared/app_updates/latest.json`:
   ```json
   {
       "version": "1.1.0",
       "download_url": "PENPal_v1.1.0.zip",
       "required": false,
       "changelog": "## Version 1.1.0\n\n### Features\n- New awesome feature\n- Another great addition\n\n### Bug Fixes\n- Fixed critical issue\n- Performance improvements",
       "checksum": "",
       "release_date": "2025-10-08"
   }
   ```

4. **Upload Files**
   - Copy `PENPal_v1.1.0.zip` to `PENPal_Shared/app_updates/`
   - Upload `latest.json` to `PENPal_Shared/app_updates/`
   - Update `changelog.md` for record-keeping

### Version Manifest Fields

| Field | Required | Description |
|-------|----------|-------------|
| `version` | ✅ Yes | Semantic version number (e.g., "1.1.0") |
| `download_url` | ✅ Yes | Filename or full URL to update ZIP |
| `required` | ❌ No | If true, users cannot skip this version |
| `changelog` | ❌ No | Markdown-formatted release notes |
| `checksum` | ❌ No | SHA256 hash for verification (future) |
| `release_date` | ❌ No | ISO date string for display |

### Testing Updates

1. **Test Locally**
   - Create a test folder structure
   - Place update files in local `PENPal_Shared/`
   - Update `config.ini` to point to test folder
   - Launch PENPal and verify update appears

2. **Test Installation**
   - Download the update
   - Install and verify restart
   - Check that data is preserved
   - Verify version updated correctly

3. **Test Rollback**
   - Corrupt an update ZIP intentionally
   - Verify backup is created
   - Verify rollback occurs on failure
   - Check that logs show error details

### Distribution

1. **For Team Sharing Users**
   - Users with Team Sharing already have `PENPal_Shared/` configured
   - Updates are automatic - no action needed!

2. **For Non-Team Users**
   - Share the `PENPal_Shared` folder via OneDrive
   - Users add shared folder path to their PC
   - Updates work automatically

---

## For End Users

### Configuration

The update system is pre-configured if you're using Team Sharing. No setup needed!

To customize update behavior, edit `config.ini`:

```ini
[Updates]
SharedFolderPath=PENPal_Shared    # Path to shared folder
CheckOnStartup=true                # Check for updates on launch
AutoDownload=true                  # Download updates automatically
IgnoreVersion=                     # Skip specific version (e.g., "1.1.0")
```

### Update Workflow

1. **Notification**
   - When an update is available, a banner appears at the top of PENPal
   - Click "What's New?" to see the changelog
   - Click "Install Now" to download and install
   - Click "Later" to dismiss (you can skip versions permanently)

2. **Download**
   - Progress is shown in the banner
   - Download happens in background
   - You can continue using PENPal during download

3. **Installation**
   - Click "Install & Restart" when download completes
   - PENPal closes automatically
   - Installation script runs (takes ~10-30 seconds)
   - PENPal restarts with new version

4. **Verification**
   - On restart, you'll see "What's New" for the version
   - Your data (KBAs, remaps, settings) is preserved
   - Check version in Settings tab

### Manual Update Check

To manually check for updates:
1. Open Settings tab
2. Click "Check for updates now"
3. Follow the update workflow

### Skipping Updates

To permanently skip an update:
1. Click "Later" when the update banner appears
2. Confirm "Skip this version"
3. You won't be notified about that version again
4. You'll still get notifications for newer versions

### Troubleshooting

**Update won't download**
- Check OneDrive sync status
- Verify `PENPal_Shared/app_updates/` exists
- Check network connection
- See `data/penpal.log` for errors

**Installation failed**
- Your data is safe (backup created before installation)
- Check `data/penpal.log` for error details
- Contact administrator

**Stuck on old version**
- Check `config.ini` → `IgnoreVersion` (remove if needed)
- Manually check for updates in Settings
- Verify OneDrive shared folder is accessible

---

## Technical Details

### File Structure

```
PENPal Webviewtoo Rewrite/
├── config.ini               # Configuration (includes version)
├── updates/
│   ├── README.md           # This file
│   ├── UpdateManager.ahk   # Update logic
│   ├── install_update.bat  # Installation script
│   └── exclude.txt         # Files to preserve during update
```

### Update Flow

```
1. Startup
   ├─> UpdateManager.CheckForUpdates()
   ├─> Compare versions
   └─> Show banner if newer available

2. Download
   ├─> UpdateManager.DownloadUpdate()
   ├─> Copy/download ZIP to temp folder
   └─> Verify integrity (future: checksum)

3. Install
   ├─> UpdateManager.InstallUpdate()
   ├─> Run install_update.bat
   ├─> Create backup
   ├─> Extract update
   ├─> Copy files (exclude data/)
   └─> Restart PENPal

4. Verify
   ├─> UpdateManager.VerifyLastUpdate()
   ├─> Check version changed
   └─> Record success/failure in history
```

### Safety Mechanisms

1. **Backup Before Update**
   - Full backup created: `PENPal_Backup_YYYYMMDD_HHMMSS/`
   - Includes all files except `data/`
   - Automatic restore on failure

2. **Data Preservation**
   - `data/` folder never modified during updates
   - Database, logs, and user files preserved
   - Exclusion list in `exclude.txt`

3. **Update History**
   - Tracks all update attempts
   - Records success/failure status
   - Stored in `config.ini` → `Updates` → `History`
   - Limited to last 10 entries

4. **Startup Verification**
   - Checks if last update succeeded
   - Records outcome in history
   - Logs warnings for failed updates

### Configuration Reference

**config.ini**
```ini
[App]
Version=1.0.0              # Current version (updated on install)
MinUpdateVersion=1.0.0     # Minimum version required

[Updates]
SharedFolderPath=PENPal_Shared
CheckOnStartup=true
AutoDownload=true
IgnoreVersion=            # Comma-separated versions to skip
History=[]                # JSON array of update attempts
```

### Logging

All update operations are logged to `data/penpal.log`:
- Update check results
- Download progress
- Installation attempts
- Errors and warnings

Example log entries:
```
20251008135559	1234	STARTUP: Update available - v1.1.0
20251008135612	5678	Update downloaded successfully: C:\Users\...\penpal_update.zip
20251008135620	9012	Starting update installation...
```

### Performance

- Update check: <50ms (typically <10ms)
- Download: Depends on file size and network (typically 2-5 seconds)
- Installation: 10-30 seconds
- Startup impact: <100ms

---

## Extensibility

### Phase 2: Announcements (Future)

```json
// admin/messages.json
{
    "messages": [
        {
            "id": "msg001",
            "type": "announcement",
            "title": "Scheduled Maintenance",
            "content": "PENPal will be offline...",
            "severity": "info",
            "expires": "2025-10-15"
        }
    ]
}
```

### Phase 3: Remote Management (Future)

```json
// admin/commands.json
{
    "commands": [
        {
            "id": "cmd001",
            "type": "force_update",
            "version": "1.2.0",
            "deadline": "2025-10-20"
        }
    ]
}
```

Status reporting:
```
admin/user_status/
├── user1_status.json
├── user2_status.json
└── ...
```

---

## Support

For issues or questions:
1. Check `data/penpal.log` for error details
2. Verify OneDrive sync status
3. Contact your PENPal administrator
4. See main documentation at [project root]

---

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2025-10-08 | Initial auto-update system |

---

**Built with ❤️ for seamless, admin-free updates**

