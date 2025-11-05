;==============================================================================
; PAL Action - Example Styled GUI
; Purpose: Example showing how to use PAL GUI Template Library
; This demonstrates the proper way to create styled PAL Action GUIs
;==============================================================================

#Requires AutoHotkey v2.0
#SingleInstance Force

; Include the PAL GUI Template Library
#Include ..\pal-personality\PAL GUI Template.ahk

;==============================================================================
; Main PAL Action Function
;==============================================================================
PalActionMain() {
    ; Create a styled GUI using the template (choose theme: "Standard", "Muted", or "Alternate")
    gui := PALSearchGUI("Example PAL Action", 600, 650, "Standard")
    
    ; Add header
    gui.AddSpace(10)
    gui.AddText("✨ Example Styled PAL Action", 30, 16, false, 540)
    gui.AddText("This shows how to use the PAL GUI Template Library", 30, 10, true, 540)
    
    gui.AddSpace(10)
    gui.AddDivider(30, 540)
    gui.AddSpace(10)
    
    ; Add some input controls
    gui.AddText("📝 Enter Your Name:", 30, 11, false)
    nameEdit := gui.AddEdit("John Doe", 30, 540)
    
    gui.AddSpace(5)
    
    gui.AddText("🎚️ Select Intensity:", 30, 11, false)
    intensitySlider := gui.AddSlider(30, 540, 0, 100, 75)
    
    gui.AddSpace(5)
    
    gui.AddText("⚙️ Options:", 30, 11, false)
    enableOption1 := gui.AddCheckbox("Enable cool features", true)
    enableOption2 := gui.AddCheckbox("Show advanced settings", false)
    
    gui.AddSpace(5)
    
    gui.AddText("🔘 Choose Mode:", 30, 11, false)
    modeRadio1 := gui.AddRadio("Fast Mode", true, 30, "")
    modeRadio2 := gui.AddRadio("Balanced Mode", false, 30, "mode")
    modeRadio3 := gui.AddRadio("Slow Mode", false, 30, "mode")
    
    gui.AddSpace(10)
    gui.AddDivider(30, 540)
    gui.AddSpace(10)
    
    ; Add action buttons
    gui.AddButton("Execute Action", (*) => ExecuteAction(gui, nameEdit, intensitySlider), "primary", 30, 250)
    gui.currentY -= 54  ; Move back up to place button side-by-side
    gui.AddButton("Cancel", (*) => gui.gui.Destroy(), "ghost", 295, 250)
    
    gui.AddSpace(10)
    
    ; Add progress indicator
    gui.AddText("📊 Progress:", 30, 11, false)
    progressBar := gui.AddProgress(30, 540, 25, 0)
    
    gui.AddSpace(10)
    gui.AddText("💡 Tip: This is a fully functional example of using the PAL GUI Template!", 30, 9, true, 540)
    
    ; Show the GUI
    gui.Show()
    
    ; Store reference for callbacks
    global guiInstance := gui
    global progressInstance := progressBar
}

;==============================================================================
; Execute Action Callback
;==============================================================================
ExecuteAction(gui, nameEdit, intensitySlider) {
    userName := nameEdit.Value
    intensity := intensitySlider.Value
    
    ; Show progress
    global progressInstance
    Loop 10 {
        progressInstance.Value := A_Index * 10
        Sleep(50)
    }
    
    ; Show result
    MsgBox(
        "Action executed successfully!`n`n" .
        "Name: " . userName . "`n" .
        "Intensity: " . intensity . "%",
        "PAL Action Complete",
        64
    )
    
    ; Reset progress
    progressInstance.Value := 0
}

;==============================================================================
; Execute when run directly
;==============================================================================
PalActionMain()

