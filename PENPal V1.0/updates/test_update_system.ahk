; test_update_system.ahk - Auto-Update System Testing Script
; Run this script to verify the update system installation
#Requires AutoHotkey v2.0
#SingleInstance Force

; Test Results
global testResults := []
global passCount := 0
global failCount := 0

; Start testing
Main()

Main() {
    SetWorkingDir(A_ScriptDir . "\..")
    
    ; Create test results GUI
    global testGui := Gui("+Resize", "PENPal Update System Test Results")
    testGui.SetFont("s10", "Consolas")
    
    global resultsEdit := testGui.Add("Edit", "w800 h600 ReadOnly", "")
    
    btnClose := testGui.Add("Button", "w100", "Close")
    btnClose.OnEvent("Click", (*) => testGui.Destroy())
    
    testGui.Show()
    
    ; Run all tests
    Log("=" . StrReplace(Format("{:-<80s}", ""), " ", "="))
    Log("PENPAL AUTO-UPDATE SYSTEM TEST SUITE")
    Log("=" . StrReplace(Format("{:-<80s}", ""), " ", "="))
    Log("")
    
    ; Phase 1: File Structure Tests
    Log("PHASE 1: File Structure Tests")
    Log("-" . StrReplace(Format("{:-<80s}", ""), " ", "-"))
    TestFileExists("config.ini", "Configuration file")
    TestFileExists("updates\UpdateManager.ahk", "UpdateManager module")
    TestFileExists("updates\install_update.bat", "Installation script")
    TestFileExists("updates\exclude.txt", "Exclusion list")
    TestFileExists("updates\README.md", "Documentation")
    Log("")
    
    ; Phase 2: Shared Folder Structure
    Log("PHASE 2: Shared Folder Structure")
    Log("-" . StrReplace(Format("{:-<80s}", ""), " ", "-"))
    TestFileExists("..\PENPal_Shared\app_updates\latest.json", "Version manifest")
    TestFileExists("..\PENPal_Shared\app_updates\changelog.md", "Changelog")
    TestFileExists("..\PENPal_Shared\admin\commands.json", "Commands file (future)")
    TestFileExists("..\PENPal_Shared\admin\messages.json", "Messages file (future)")
    Log("")
    
    ; Phase 3: Configuration Tests
    Log("PHASE 3: Configuration Tests")
    Log("-" . StrReplace(Format("{:-<80s}", ""), " ", "-"))
    TestConfigIni()
    TestLatestJson()
    Log("")
    
    ; Phase 4: Code Integration Tests
    Log("PHASE 4: Code Integration Tests")
    Log("-" . StrReplace(Format("{:-<80s}", ""), " ", "-"))
    TestMainAhkIntegration()
    TestUiAhkIntegration()
    Log("")
    
    ; Phase 5: UI Tests
    Log("PHASE 5: UI Integration Tests")
    Log("-" . StrReplace(Format("{:-<80s}", ""), " ", "-"))
    TestHtmlElements()
    TestCssStyles()
    TestJavaScriptIntegration()
    Log("")
    
    ; Phase 6: UpdateManager Tests
    Log("PHASE 6: UpdateManager Functionality Tests")
    Log("-" . StrReplace(Format("{:-<80s}", ""), " ", "-"))
    TestUpdateManagerClass()
    Log("")
    
    ; Summary
    Log("=" . StrReplace(Format("{:-<80s}", ""), " ", "="))
    Log("TEST SUMMARY")
    Log("=" . StrReplace(Format("{:-<80s}", ""), " ", "="))
    Log("Total Tests:  " . (passCount + failCount))
    Log("✅ PASSED:    " . passCount)
    Log("❌ FAILED:    " . failCount)
    Log("")
    
    if (failCount = 0) {
        Log("🎉 ALL TESTS PASSED! Update system is ready.")
    } else {
        Log("⚠️  SOME TESTS FAILED. Please review and fix issues.")
    }
    Log("=" . StrReplace(Format("{:-<80s}", ""), " ", "="))
    
    ; Update GUI with results
    resultsEdit.Value := BuildResultsText()
}

; Test Functions
TestFileExists(filePath, description) {
    fullPath := A_WorkingDir . "\" . filePath
    if FileExist(fullPath) {
        Pass("File exists: " . description)
    } else {
        Fail("File missing: " . description . " (" . filePath . ")")
    }
}

TestConfigIni() {
    try {
        configPath := A_WorkingDir . "\config.ini"
        
        ; Check file exists
        if (!FileExist(configPath)) {
            Fail("config.ini not found")
            return
        }
        
        ; Check [App] section
        version := IniRead(configPath, "App", "Version", "")
        if (version != "") {
            Pass("config.ini has [App]Version: " . version)
        } else {
            Fail("config.ini missing [App]Version")
        }
        
        ; Check [Updates] section
        sharedPath := IniRead(configPath, "Updates", "SharedFolderPath", "")
        if (sharedPath != "") {
            Pass("config.ini has [Updates]SharedFolderPath: " . sharedPath)
        } else {
            Fail("config.ini missing [Updates]SharedFolderPath")
        }
        
        checkOnStartup := IniRead(configPath, "Updates", "CheckOnStartup", "")
        if (checkOnStartup = "true") {
            Pass("config.ini has CheckOnStartup enabled")
        } else {
            Warn("config.ini CheckOnStartup is not 'true'")
        }
        
    } catch as e {
        Fail("Error reading config.ini: " . e.Message)
    }
}

TestLatestJson() {
    try {
        jsonPath := A_WorkingDir . "\..\PENPal_Shared\app_updates\latest.json"
        
        if (!FileExist(jsonPath)) {
            Fail("latest.json not found")
            return
        }
        
        content := FileRead(jsonPath, "UTF-8")
        
        ; Basic validation
        if (InStr(content, '"version"')) {
            Pass("latest.json has 'version' field")
        } else {
            Fail("latest.json missing 'version' field")
        }
        
        if (InStr(content, '"download_url"')) {
            Pass("latest.json has 'download_url' field")
        } else {
            Fail("latest.json missing 'download_url' field")
        }
        
    } catch as e {
        Fail("Error reading latest.json: " . e.Message)
    }
}

TestMainAhkIntegration() {
    try {
        mainPath := A_WorkingDir . "\main.ahk"
        content := FileRead(mainPath, "UTF-8")
        
        if (InStr(content, "#Include updates\UpdateManager.ahk")) {
            Pass("main.ahk includes UpdateManager.ahk")
        } else {
            Fail("main.ahk missing #Include updates\UpdateManager.ahk")
        }
        
        if (InStr(content, "updateManager := ")) {
            Pass("main.ahk creates UpdateManager instance")
        } else {
            Fail("main.ahk doesn't create UpdateManager instance")
        }
        
        if (InStr(content, "CheckForUpdates()")) {
            Pass("main.ahk calls CheckForUpdates()")
        } else {
            Fail("main.ahk doesn't call CheckForUpdates()")
        }
        
        if (InStr(content, "VerifyLastUpdate()")) {
            Pass("main.ahk calls VerifyLastUpdate()")
        } else {
            Warn("main.ahk doesn't call VerifyLastUpdate() (optional)")
        }
        
    } catch as e {
        Fail("Error reading main.ahk: " . e.Message)
    }
}

TestUiAhkIntegration() {
    try {
        uiPath := A_WorkingDir . "\ui.ahk"
        content := FileRead(uiPath, "UTF-8")
        
        if (InStr(content, "updateInfo := Map()")) {
            Pass("ui.ahk has updateInfo property")
        } else {
            Fail("ui.ahk missing updateInfo property")
        }
        
        if (InStr(content, 'handlers["updates.download"]')) {
            Pass("ui.ahk has updates.download RPC handler")
        } else {
            Fail("ui.ahk missing updates.download RPC handler")
        }
        
        if (InStr(content, 'handlers["updates.install"]')) {
            Pass("ui.ahk has updates.install RPC handler")
        } else {
            Fail("ui.ahk missing updates.install RPC handler")
        }
        
        if (InStr(content, 'handlers["updates.ignore"]')) {
            Pass("ui.ahk has updates.ignore RPC handler")
        } else {
            Fail("ui.ahk missing updates.ignore RPC handler")
        }
        
        if (InStr(content, "RPC_DownloadUpdate()")) {
            Pass("ui.ahk has RPC_DownloadUpdate() method")
        } else {
            Fail("ui.ahk missing RPC_DownloadUpdate() method")
        }
        
    } catch as e {
        Fail("Error reading ui.ahk: " . e.Message)
    }
}

TestHtmlElements() {
    try {
        htmlPath := A_WorkingDir . "\ui\index.html"
        content := FileRead(htmlPath, "UTF-8")
        
        if (InStr(content, 'id="update-banner"')) {
            Pass("index.html has update-banner element")
        } else {
            Fail("index.html missing update-banner element")
        }
        
        if (InStr(content, 'id="btn-install-update"')) {
            Pass("index.html has btn-install-update button")
        } else {
            Fail("index.html missing btn-install-update button")
        }
        
        if (InStr(content, 'id="modal-changelog"')) {
            Pass("index.html has modal-changelog element")
        } else {
            Fail("index.html missing modal-changelog element")
        }
        
        if (InStr(content, 'id="current-version"')) {
            Pass("index.html has current-version display in Settings")
        } else {
            Fail("index.html missing current-version in Settings")
        }
        
    } catch as e {
        Fail("Error reading index.html: " . e.Message)
    }
}

TestCssStyles() {
    try {
        cssPath := A_WorkingDir . "\ui\styles.css"
        content := FileRead(cssPath, "UTF-8")
        
        if (InStr(content, ".update-banner")) {
            Pass("styles.css has .update-banner styles")
        } else {
            Fail("styles.css missing .update-banner styles")
        }
        
        if (InStr(content, ".changelog-content")) {
            Pass("styles.css has .changelog-content styles")
        } else {
            Fail("styles.css missing .changelog-content styles")
        }
        
        if (InStr(content, ".btn-update-primary")) {
            Pass("styles.css has .btn-update-primary styles")
        } else {
            Fail("styles.css missing .btn-update-primary styles")
        }
        
    } catch as e {
        Fail("Error reading styles.css: " . e.Message)
    }
}

TestJavaScriptIntegration() {
    try {
        jsPath := A_WorkingDir . "\ui\app.js"
        content := FileRead(jsPath, "UTF-8")
        
        if (InStr(content, "updates: {")) {
            Pass("app.js has updates API section")
        } else {
            Fail("app.js missing updates API section")
        }
        
        if (InStr(content, "initUpdateBanner")) {
            Pass("app.js has initUpdateBanner() function")
        } else {
            Fail("app.js missing initUpdateBanner() function")
        }
        
        if (InStr(content, "handleUpdateInstall")) {
            Pass("app.js has handleUpdateInstall() function")
        } else {
            Fail("app.js missing handleUpdateInstall() function")
        }
        
        if (InStr(content, "handleUpdateChangelog")) {
            Pass("app.js has handleUpdateChangelog() function")
        } else {
            Fail("app.js missing handleUpdateChangelog() function")
        }
        
    } catch as e {
        Fail("Error reading app.js: " . e.Message)
    }
}

TestUpdateManagerClass() {
    try {
        umPath := A_WorkingDir . "\updates\UpdateManager.ahk"
        content := FileRead(umPath, "UTF-8")
        
        if (InStr(content, "class UpdateManager")) {
            Pass("UpdateManager.ahk has UpdateManager class")
        } else {
            Fail("UpdateManager.ahk missing UpdateManager class")
        }
        
        ; Check key methods
        methods := [
            "GetCurrentVersion",
            "CompareVersions",
            "CheckForUpdates",
            "DownloadUpdate",
            "InstallUpdate",
            "RecordUpdateAttempt",
            "VerifyLastUpdate",
            "CheckForCommands",
            "ProcessCommand",
            "ReportStatus"
        ]
        
        for methodName in methods {
            if (InStr(content, methodName . "(")) {
                Pass("UpdateManager has " . methodName . "() method")
            } else {
                Fail("UpdateManager missing " . methodName . "() method")
            }
        }
        
    } catch as e {
        Fail("Error reading UpdateManager.ahk: " . e.Message)
    }
}

; Helper Functions
Pass(msg) {
    global passCount
    passCount++
    testResults.Push({status: "PASS", msg: msg})
    Log("✅ PASS: " . msg)
}

Fail(msg) {
    global failCount
    failCount++
    testResults.Push({status: "FAIL", msg: msg})
    Log("❌ FAIL: " . msg)
}

Warn(msg) {
    testResults.Push({status: "WARN", msg: msg})
    Log("⚠️  WARN: " . msg)
}

Log(msg) {
    global resultsEdit
    OutputDebug(msg)
    ; Update GUI in real-time
    if (IsSet(resultsEdit)) {
        resultsEdit.Value .= msg . "`r`n"
    }
}

BuildResultsText() {
    text := ""
    for result in testResults {
        text .= result.msg . "`n"
    }
    return text
}

