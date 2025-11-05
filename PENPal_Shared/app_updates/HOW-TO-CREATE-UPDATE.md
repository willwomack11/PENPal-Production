# Quick Guide: Creating a PENPal Update

## Step-by-Step Update Creation

### 1. Prepare the New Version

**Update config.ini:**
```ini
[App]
Version=1.1.0  ← Change this
MinUpdateVersion=1.0.0
```

**Test thoroughly:**
- ✅ All features work
- ✅ No breaking changes
- ✅ Database migrations (if any) tested
- ✅ Works on clean install

### 2. Create Update Package

**Windows PowerShell:**
```powershell
# Navigate to parent directory
cd "C:\Path\To\PENPal Current Production"

# Create ZIP (EXCLUDE data folder)
$source = "PENPal Webviewtoo Rewrite\*"
$exclude = @("data", "*.db", "*.log", "PENPal_Backup*")
$files = Get-ChildItem -Path $source -Exclude $exclude -Recurse
Compress-Archive -Path $files -DestinationPath "PENPal_v1.1.0.zip" -Force
```

**Manual Method:**
1. Copy entire "PENPal Webviewtoo Rewrite" folder
2. DELETE the `data/` folder from the copy
3. ZIP the entire folder
4. Name it: `PENPal_v1.1.0.zip`

**⚠️ CRITICAL: Never include the `data/` folder!**

### 3. Write Changelog

Create release notes in Markdown:

```markdown
## Version 1.1.0 - 2025-10-08

### Features
- Added cool new feature X
- Improved performance of Y
- New keyboard shortcut for Z

### Bug Fixes
- Fixed issue with A
- Resolved crash when B
- Corrected typo in C

### Known Issues
- None at this time

### Upgrade Notes
- No special action required
- All data preserved automatically
```

### 4. Create/Update latest.json

**Template:**
```json
{
    "version": "1.1.0",
    "download_url": "PENPal_v1.1.0.zip",
    "required": false,
    "changelog": "## Version 1.1.0 - 2025-10-08\n\n### Features\n- Added cool new feature\n- Improved performance\n\n### Bug Fixes\n- Fixed critical issue\n- Resolved crash",
    "checksum": "",
    "release_date": "2025-10-08"
}
```

**Field Reference:**

| Field | Required | Description | Example |
|-------|----------|-------------|---------|
| `version` | ✅ Yes | Semantic version | `"1.1.0"` |
| `download_url` | ✅ Yes | ZIP filename or URL | `"PENPal_v1.1.0.zip"` |
| `required` | ❌ No | Force update (no skip) | `false` |
| `changelog` | ❌ No | Release notes (Markdown) | `"## Version 1.1.0..."` |
| `checksum` | ❌ No | SHA256 (future) | `""` |
| `release_date` | ❌ No | ISO date | `"2025-10-08"` |

**Formatting Tips:**
- Use `\n` for line breaks in JSON
- Escape quotes: `\"` 
- Keep changelog concise (shows in modal)
- Use Markdown: `##` headers, `-` bullets, `` `code` ``

### 5. Upload to OneDrive

**OneDrive Folder Structure:**
```
PENPal_Shared/
└── app_updates/
    ├── latest.json           ← UPDATE THIS
    ├── PENPal_v1.1.0.zip    ← ADD THIS
    ├── PENPal_v1.0.0.zip    ← Keep old versions
    ├── changelog.md          ← Update for records
    └── HOW-TO-CREATE-UPDATE.md
```

**Upload Steps:**
1. Copy `PENPal_v1.1.0.zip` to `PENPal_Shared/app_updates/`
2. Update `latest.json` with new version info
3. Update `changelog.md` for record-keeping
4. Wait for OneDrive sync to complete

### 6. Verify Deployment

**Test on Dev Machine:**
1. Launch PENPal
2. Should see update banner within seconds
3. Click "What's New?" to preview changelog
4. Click "Install Now" to test download
5. Verify installation completes successfully
6. Check version in Settings tab

**Common Issues:**
- ❌ Banner doesn't appear → Check OneDrive sync
- ❌ Download fails → Verify ZIP exists in shared folder
- ❌ Install fails → Check logs in `data/penpal.log`

### 7. Announce to Team

**Communication Template:**
```
📢 PENPal Update Available: v1.1.0

What's New:
- Cool new feature
- Performance improvements
- Bug fixes

How to Update:
Just open PENPal - you'll see an update notification.
Click "Install Now" and PENPal will restart with the new version.

Your data is safe and will be preserved automatically.

Questions? Check the changelog or contact support.
```

---

## Quick Checklist

Before uploading update:

- [ ] Version number updated in config.ini
- [ ] All tests pass
- [ ] Data folder EXCLUDED from ZIP
- [ ] ZIP file named correctly (PENPal_vX.Y.Z.zip)
- [ ] latest.json updated with correct version
- [ ] Changelog written and formatted
- [ ] Files uploaded to OneDrive
- [ ] OneDrive sync complete
- [ ] Tested on dev machine
- [ ] Team notified

---

## Version Numbering

Use Semantic Versioning (SemVer):

**Format:** `MAJOR.MINOR.PATCH`

- **MAJOR** (1.x.x): Breaking changes, major features
- **MINOR** (x.1.x): New features, backwards-compatible
- **PATCH** (x.x.1): Bug fixes, minor changes

**Examples:**
- `1.0.0` → `1.0.1` - Bug fix release
- `1.0.1` → `1.1.0` - New feature added
- `1.1.0` → `2.0.0` - Major overhaul

---

## Advanced: Required Updates

Force users to update (no "Later" option):

```json
{
    "version": "1.2.0",
    "required": true,  ← Set to true
    "changelog": "## Critical Security Update\n\nThis update fixes a critical security issue. All users must update immediately."
}
```

**Use sparingly!** Only for:
- Critical security fixes
- Breaking database changes
- Major compatibility issues

---

## Troubleshooting

### Users Not Seeing Update

1. Check OneDrive sync status
2. Verify `latest.json` is correct
3. Check user's `config.ini` → `CheckOnStartup=true`
4. Look for version in `IgnoreVersion` setting

### Update Fails to Install

1. Check `data/penpal.log` for errors
2. Verify ZIP structure is correct
3. Ensure no files are locked/in use
4. Try manual extraction to test ZIP

### Rollback an Update

1. Change `latest.json` back to previous version
2. Users will see old version as "update"
3. Or: Remove latest.json temporarily

---

## Support

Questions? Issues?
- See main documentation: `updates/README.md`
- Check implementation guide: `specs/004-shared-folder-admin/IMPLEMENTATION-COMPLETE.md`
- Contact dev team

---

**Happy Updating! 🚀**

