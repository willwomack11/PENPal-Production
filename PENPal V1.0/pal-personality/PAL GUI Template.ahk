;==============================================================================
; PAL GUI Template Library - Based on PALSearch Theme
; Purpose: Complete reusable GUI library with PALSearch styling
; Features: Background blobs, gradient accents, dark theme, all GUI elements
;
; USAGE IN PAL ACTIONS:
;   #Include ..\pal-personality\PAL GUI Template.ahk
;   
;   ; Create a new styled GUI
;   myGui := PALSearchGUI("My PAL Action", 640, 480, "Standard")
;   
;   ; Add themed controls
;   myGui.AddText("Welcome to my PAL Action!", 30, 14)
;   myGui.AddEdit("Enter text here...")
;   myGui.AddButton("Click Me", (*) => MsgBox("Hello!"), "primary")
;   
;   ; Show the GUI
;   myGui.Show()
;
; AVAILABLE THEMES:
;   - "Standard" : Vibrant Cyan/Purple/Pink gradient
;   - "Muted"    : Subtle, low-opacity version
;   - "Alternate": Warm Orange/Gold/Red gradient
;
; AVAILABLE METHODS:
;   TEXT & LAYOUT:
;     - AddText(text, x, fontSize, muted, width)        : Add text label
;     - AddDivider(x, width)                            : Add horizontal divider line
;     - AddSpace(height)                                : Add vertical spacing
;     - AddGroupBox(text, x, y, width, height)          : Add group box container
;   
;   INPUT CONTROLS:
;     - AddEdit(placeholder, x, width, height)          : Add text input field
;     - AddCheckbox(text, checked, x)                   : Add checkbox
;     - AddRadio(text, checked, x, group)               : Add radio button
;     - AddDropDown(items, selected, x, width)          : Add dropdown list
;     - AddSlider(x, width, min, max, value)            : Add slider control
;     - AddHotkey(x, width)                             : Add hotkey input
;     - AddDateTime(x, width, format)                   : Add date/time picker
;     - AddMonthCal(x)                                  : Add month calendar
;   
;   BUTTONS & ACTIONS:
;     - AddButton(text, callback, style, x, width, h)   : Add button
;       Styles: "primary", "success", "danger", "ghost"
;   
;   LISTS & DISPLAYS:
;     - AddListView(columns, x, width, height)          : Add themed listview
;     - AddProgress(x, width, height, value)            : Add progress bar
;     - AddTab(tabs, x, width, height)                  : Add tab control
;   
;   WINDOW:
;     - Show(options)                                   : Show the GUI window
;==============================================================================

#Requires AutoHotkey v2.0
#Include ..\libs\GuiEnhancerKit.ahk
#Include ..\libs\Gdip_All.ahk

;==============================================================================
; PALSearch Theme Variants
;==============================================================================
class PALSearchThemes {
    ;==========================================================================
    ; STANDARD - Vibrant cyan, purple, pink/red (current version)
    ;==========================================================================
    static Standard := {
        name: "Standard",
        
        ; Core colors
        bg: 0x3c3f48,
        titleBar: 0x3d4049,
        searchBox: 0x4a5055,
        listBg: 0x2e3139,
        
        ; Text colors
        text: 0xFFFFFF,
        textMuted: 0xd8dde0,
        iconColor: 0xe0e8f0,
        
        ; Gradient colors (Cyan → Purple → Pink/Red)
        gradientCyan: 0x00bcd4,
        gradientPurple: 0xbb82dc,
        gradientPink: 0xff5050,
        
        ; Button colors
        buttonPrimary: 0x00bcd4,
        buttonSuccess: 0x10b981,
        buttonDanger: 0xff5050,
        buttonGhost: 0x4a4f5a,
        
        ; Blob settings (vibrant) - Very subtle ambient glow with gradual falloff
        blobs: [
            ; CLUSTER 1: Cyan top-left (5 extra large overlapping blobs, very subtle)
            {x: -80, y: -120, w: 480, h: 450, center: 0x0c00bcd4, edge: 0x00000000},
            {x: -40, y: -90, w: 500, h: 470, center: 0x0b00bcd4, edge: 0x00000000},
            {x: 0, y: -60, w: 480, h: 450, center: 0x0d00bcd4, edge: 0x00000000},
            {x: -50, y: -30, w: 460, h: 430, center: 0x0a00bcd4, edge: 0x00000000},
            {x: 30, y: -10, w: 450, h: 420, center: 0x0b00bcd4, edge: 0x00000000},
            
            ; CLUSTER 2: Purple top-right (5 extra large overlapping blobs, very subtle)
            {x: 0.4, y: -80, w: 550, h: 520, center: 0x18bb82dc, edge: 0x00000000},
            {x: 0.48, y: -50, w: 580, h: 550, center: 0x16bb82dc, edge: 0x00000000},
            {x: 0.44, y: -10, w: 560, h: 530, center: 0x1abb82dc, edge: 0x00000000},
            {x: 0.52, y: 30, w: 540, h: 510, center: 0x15bb82dc, edge: 0x00000000},
            {x: 0.48, y: 70, w: 520, h: 490, center: 0x17bb82dc, edge: 0x00000000},
            
            ; CLUSTER 3: Deep purple top-center (4 large overlapping blobs, very subtle)
            {x: 0.2, y: 0.0, w: 420, h: 400, center: 0x15663399, edge: 0x00000000},
            {x: 0.25, y: 0.04, w: 440, h: 420, center: 0x13663399, edge: 0x00000000},
            {x: 0.28, y: 0.08, w: 420, h: 400, center: 0x17663399, edge: 0x00000000},
            {x: 0.23, y: 0.12, w: 400, h: 380, center: 0x14663399, edge: 0x00000000},
            
            ; CLUSTER 4: Pink/Red center-left (5 extra large overlapping blobs, very subtle)
            {x: -100, y: 0.3, w: 540, h: 510, center: 0x12ff5050, edge: 0x00000000},
            {x: -70, y: 0.36, w: 560, h: 530, center: 0x11ff5050, edge: 0x00000000},
            {x: -40, y: 0.42, w: 550, h: 520, center: 0x14ff5050, edge: 0x00000000},
            {x: -55, y: 0.48, w: 530, h: 500, center: 0x10ff5050, edge: 0x00000000},
            {x: -10, y: 0.4, w: 520, h: 490, center: 0x12ff5050, edge: 0x00000000},
            
            ; CLUSTER 5: Purple center (5 extra large overlapping blobs, very subtle)
            {x: 0.3, y: 0.4, w: 520, h: 490, center: 0x1abb82dc, edge: 0x00000000},
            {x: 0.38, y: 0.46, w: 540, h: 510, center: 0x18bb82dc, edge: 0x00000000},
            {x: 0.34, y: 0.52, w: 530, h: 500, center: 0x1cbb82dc, edge: 0x00000000},
            {x: 0.42, y: 0.48, w: 510, h: 480, center: 0x17bb82dc, edge: 0x00000000},
            {x: 0.36, y: 0.56, w: 500, h: 470, center: 0x19bb82dc, edge: 0x00000000},
            
            ; CLUSTER 6: Cyan bottom-right (5 extra large overlapping blobs, very subtle)
            {x: 0.5, y: 0.58, w: 520, h: 490, center: 0x1200bcd4, edge: 0x00000000},
            {x: 0.56, y: 0.63, w: 540, h: 510, center: 0x1100bcd4, edge: 0x00000000},
            {x: 0.53, y: 0.68, w: 530, h: 500, center: 0x1400bcd4, edge: 0x00000000},
            {x: 0.6, y: 0.65, w: 510, h: 480, center: 0x1000bcd4, edge: 0x00000000},
            {x: 0.58, y: 0.72, w: 500, h: 470, center: 0x1200bcd4, edge: 0x00000000}
        ],
        
        ; Effects
        rounded: 12,
        useAcrylic: true,
        useBlobs: true,
        blurAmount: 95
    }
    
    ;==========================================================================
    ; MUTED - Very subtle, low-opacity blobs
    ;==========================================================================
    static Muted := {
        name: "Muted",
        
        ; Core colors
        bg: 0x3c3f48,
        titleBar: 0x3d4049,
        searchBox: 0x4a5055,
        listBg: 0x2e3139,
        
        ; Text colors
        text: 0xFFFFFF,
        textMuted: 0xd8dde0,
        iconColor: 0xe0e8f0,
        
        ; Gradient colors (same as standard but will be subtle)
        gradientCyan: 0x00bcd4,
        gradientPurple: 0xbb82dc,
        gradientPink: 0xff5050,
        
        ; Button colors
        buttonPrimary: 0x00bcd4,
        buttonSuccess: 0x10b981,
        buttonDanger: 0xff5050,
        buttonGhost: 0x4a4f5a,
        
        ; Blob settings (extremely subtle) - Barely visible ambient glow with very gradual falloff
        blobs: [
            ; CLUSTER 1: Cyan top-left (5 extra large overlapping blobs, extremely subtle)
            {x: -80, y: -120, w: 480, h: 450, center: 0x0600bcd4, edge: 0x00000000},
            {x: -40, y: -90, w: 500, h: 470, center: 0x0500bcd4, edge: 0x00000000},
            {x: 0, y: -60, w: 480, h: 450, center: 0x0700bcd4, edge: 0x00000000},
            {x: -50, y: -30, w: 460, h: 430, center: 0x0500bcd4, edge: 0x00000000},
            {x: 30, y: -10, w: 450, h: 420, center: 0x0600bcd4, edge: 0x00000000},
            
            ; CLUSTER 2: Purple top-right (5 extra large overlapping blobs, extremely subtle)
            {x: 0.4, y: -80, w: 550, h: 520, center: 0x0abb82dc, edge: 0x00000000},
            {x: 0.48, y: -50, w: 580, h: 550, center: 0x09bb82dc, edge: 0x00000000},
            {x: 0.44, y: -10, w: 560, h: 530, center: 0x0bbb82dc, edge: 0x00000000},
            {x: 0.52, y: 30, w: 540, h: 510, center: 0x08bb82dc, edge: 0x00000000},
            {x: 0.48, y: 70, w: 520, h: 490, center: 0x0abb82dc, edge: 0x00000000},
            
            ; CLUSTER 3: Deep purple top-center (4 large overlapping blobs, extremely subtle)
            {x: 0.2, y: 0.0, w: 420, h: 400, center: 0x08663399, edge: 0x00000000},
            {x: 0.25, y: 0.04, w: 440, h: 420, center: 0x07663399, edge: 0x00000000},
            {x: 0.28, y: 0.08, w: 420, h: 400, center: 0x09663399, edge: 0x00000000},
            {x: 0.23, y: 0.12, w: 400, h: 380, center: 0x08663399, edge: 0x00000000},
            
            ; CLUSTER 4: Pink/Red center-left (5 extra large overlapping blobs, extremely subtle)
            {x: -100, y: 0.3, w: 540, h: 510, center: 0x07ff5050, edge: 0x00000000},
            {x: -70, y: 0.36, w: 560, h: 530, center: 0x06ff5050, edge: 0x00000000},
            {x: -40, y: 0.42, w: 550, h: 520, center: 0x08ff5050, edge: 0x00000000},
            {x: -55, y: 0.48, w: 530, h: 500, center: 0x06ff5050, edge: 0x00000000},
            {x: -10, y: 0.4, w: 520, h: 490, center: 0x07ff5050, edge: 0x00000000},
            
            ; CLUSTER 5: Purple center (5 extra large overlapping blobs, extremely subtle)
            {x: 0.3, y: 0.4, w: 520, h: 490, center: 0x0cbb82dc, edge: 0x00000000},
            {x: 0.38, y: 0.46, w: 540, h: 510, center: 0x0bbb82dc, edge: 0x00000000},
            {x: 0.34, y: 0.52, w: 530, h: 500, center: 0x0dbb82dc, edge: 0x00000000},
            {x: 0.42, y: 0.48, w: 510, h: 480, center: 0x0abb82dc, edge: 0x00000000},
            {x: 0.36, y: 0.56, w: 500, h: 470, center: 0x0cbb82dc, edge: 0x00000000},
            
            ; CLUSTER 6: Cyan bottom-right (5 extra large overlapping blobs, extremely subtle)
            {x: 0.5, y: 0.58, w: 520, h: 490, center: 0x0700bcd4, edge: 0x00000000},
            {x: 0.56, y: 0.63, w: 540, h: 510, center: 0x0600bcd4, edge: 0x00000000},
            {x: 0.53, y: 0.68, w: 530, h: 500, center: 0x0800bcd4, edge: 0x00000000},
            {x: 0.6, y: 0.65, w: 510, h: 480, center: 0x0500bcd4, edge: 0x00000000},
            {x: 0.58, y: 0.72, w: 500, h: 470, center: 0x0700bcd4, edge: 0x00000000}
        ],
        
        ; Effects
        rounded: 12,
        useAcrylic: true,
        useBlobs: true,
        blurAmount: 95
    }
    
    ;==========================================================================
    ; ALTERNATE - Warm colors: Orange, Gold, Red gradient
    ;==========================================================================
    static Alternate := {
        name: "Alternate",
        
        ; Core colors
        bg: 0x3c3f48,
        titleBar: 0x3d4049,
        searchBox: 0x4a5055,
        listBg: 0x2e3139,
        
        ; Text colors
        text: 0xFFFFFF,
        textMuted: 0xd8dde0,
        iconColor: 0xe0e8f0,
        
        ; Gradient colors (Orange → Gold → Red)
        gradientCyan: 0xff8c00,      ; Dark orange
        gradientPurple: 0xffd700,    ; Gold
        gradientPink: 0xff4500,      ; Orange-red
        
        ; Button colors
        buttonPrimary: 0xff8c00,
        buttonSuccess: 0x10b981,
        buttonDanger: 0xff4500,
        buttonGhost: 0x4a4f5a,
        
        ; Blob settings (warm colors) - Very subtle warm ambient glow with gradual falloff
        blobs: [
            ; CLUSTER 1: Orange top-left (5 extra large overlapping blobs, very subtle)
            {x: -80, y: -120, w: 480, h: 450, center: 0x0cff8c00, edge: 0x00000000},
            {x: -40, y: -90, w: 500, h: 470, center: 0x0bff8c00, edge: 0x00000000},
            {x: 0, y: -60, w: 480, h: 450, center: 0x0dff8c00, edge: 0x00000000},
            {x: -50, y: -30, w: 460, h: 430, center: 0x0aff8c00, edge: 0x00000000},
            {x: 30, y: -10, w: 450, h: 420, center: 0x0bff8c00, edge: 0x00000000},
            
            ; CLUSTER 2: Gold top-right (5 extra large overlapping blobs, very subtle)
            {x: 0.4, y: -80, w: 550, h: 520, center: 0x18ffd700, edge: 0x00000000},
            {x: 0.48, y: -50, w: 580, h: 550, center: 0x16ffd700, edge: 0x00000000},
            {x: 0.44, y: -10, w: 560, h: 530, center: 0x1affd700, edge: 0x00000000},
            {x: 0.52, y: 30, w: 540, h: 510, center: 0x15ffd700, edge: 0x00000000},
            {x: 0.48, y: 70, w: 520, h: 490, center: 0x17ffd700, edge: 0x00000000},
            
            ; CLUSTER 3: Deep orange top-center (4 large overlapping blobs, very subtle)
            {x: 0.2, y: 0.0, w: 420, h: 400, center: 0x15cc6600, edge: 0x00000000},
            {x: 0.25, y: 0.04, w: 440, h: 420, center: 0x13cc6600, edge: 0x00000000},
            {x: 0.28, y: 0.08, w: 420, h: 400, center: 0x17cc6600, edge: 0x00000000},
            {x: 0.23, y: 0.12, w: 400, h: 380, center: 0x14cc6600, edge: 0x00000000},
            
            ; CLUSTER 4: Orange-red center-left (5 extra large overlapping blobs, very subtle)
            {x: -100, y: 0.3, w: 540, h: 510, center: 0x12ff4500, edge: 0x00000000},
            {x: -70, y: 0.36, w: 560, h: 530, center: 0x11ff4500, edge: 0x00000000},
            {x: -40, y: 0.42, w: 550, h: 520, center: 0x14ff4500, edge: 0x00000000},
            {x: -55, y: 0.48, w: 530, h: 500, center: 0x10ff4500, edge: 0x00000000},
            {x: -10, y: 0.4, w: 520, h: 490, center: 0x12ff4500, edge: 0x00000000},
            
            ; CLUSTER 5: Orange center (5 extra large overlapping blobs, very subtle)
            {x: 0.3, y: 0.4, w: 520, h: 490, center: 0x1affa500, edge: 0x00000000},
            {x: 0.38, y: 0.46, w: 540, h: 510, center: 0x18ffa500, edge: 0x00000000},
            {x: 0.34, y: 0.52, w: 530, h: 500, center: 0x1cffa500, edge: 0x00000000},
            {x: 0.42, y: 0.48, w: 510, h: 480, center: 0x17ffa500, edge: 0x00000000},
            {x: 0.36, y: 0.56, w: 500, h: 470, center: 0x19ffa500, edge: 0x00000000},
            
            ; CLUSTER 6: Tomato bottom-right (5 extra large overlapping blobs, very subtle)
            {x: 0.5, y: 0.58, w: 520, h: 490, center: 0x12ff6347, edge: 0x00000000},
            {x: 0.56, y: 0.63, w: 540, h: 510, center: 0x11ff6347, edge: 0x00000000},
            {x: 0.53, y: 0.68, w: 530, h: 500, center: 0x14ff6347, edge: 0x00000000},
            {x: 0.6, y: 0.65, w: 510, h: 480, center: 0x10ff6347, edge: 0x00000000},
            {x: 0.58, y: 0.72, w: 500, h: 470, center: 0x12ff6347, edge: 0x00000000}
        ],
        
        ; Effects
        rounded: 12,
        useAcrylic: true,
        useBlobs: true,
        blurAmount: 100
    }
}

;==============================================================================
; PAL GUI Template Class
;==============================================================================
class PALSearchGUI {
    gui := ""
    theme := ""
    pToken := 0
    currentY := 0
    
    __New(title := "PAL GUI Template", width := 640, height := 480, themeName := "Standard") {
        this.pToken := Gdip_Startup()
        
        ; Load theme
        switch themeName {
            case "Standard":
                this.theme := PALSearchThemes.Standard
            case "Muted":
                this.theme := PALSearchThemes.Muted
            case "Alternate":
                this.theme := PALSearchThemes.Alternate
            default:
                this.theme := PALSearchThemes.Standard
        }
        
        ; Create GUI
        this.gui := GuiExt("-Caption +Resize", title)
        this.gui.BackColor := this.theme.bg
        this.gui.MarginX := 0
        this.gui.MarginY := 0
        this.gui.SetFont("s10 cWhite", "Segoe UI")
        
        ; Build UI
        this._LoadBackgroundPNG(width, height)
        this._CreateTitleBar(title, width)
        this._ApplyStyling()
        
        ; Set starting Y position for content
        this.currentY := 75
        
        return this
    }
    
    __Delete() {
        if (this.pToken) {
            Gdip_Shutdown(this.pToken)
        }
    }
    
    ;==========================================================================
    ; Load Background PNG - Pre-rendered for performance (~50-60 MB RAM savings)
    ;==========================================================================
    _LoadBackgroundPNG(width, height) {
        if (!this.theme.useBlobs) {
            return
        }
        
        try {
            ; Load pre-rendered background based on theme
            pngPath := A_ScriptDir . "\ui\images\pal-bg-" . StrLower(this.theme.name) . ".png"
            
            if (!FileExist(pngPath)) {
                OutputDebug("PALSearchGUI: Background PNG not found: " . pngPath)
                ; Fallback to solid color
                return
            }
            
            ; Place background picture
            bgPic := this.gui.Add("Picture", "x-2 y-2 w" . (width + 4) . " h" . (height + 4))
            bgPic.Value := pngPath
            
            OutputDebug("PALSearchGUI: Loaded background PNG: " . pngPath)
            
        } catch as e {
            OutputDebug("PALSearchGUI: Background PNG error - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; Create Title Bar with gradient accent line
    ;==========================================================================
    _CreateTitleBar(title, width) {
        titleBarHeight := 60
        
        ; Title bar
        dragArea := this.gui.Add("Text", "x0 y0 w" . width . " h" . titleBarHeight . " Background" . Format("{:06x}", this.theme.titleBar))
        dragArea.SetRounded(0)
        dragArea.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, this.gui))
        
        ; Title text
        titleColor := Format("{:06x}", this.theme.textMuted)
        titleText := this.gui.Add("Text", "x0 y15 w" . width . " h28 BackgroundTrans c" . titleColor . " Center", title)
        titleText.SetFont("s14 w400", "Segoe UI")
        titleText.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, this.gui))
        
        ; Close button - prominent and always on top
        closeBtn := this.gui.Add("Text", "x" . (width - 45) . " y12 w36 h36 BackgroundTrans cWhite Center +0x200", "✕")
        closeBtn.SetFont("s16 w700", "Segoe UI")
        closeBtn.OnEvent("Click", (*) => this.gui.Destroy())
        ; Ensure close button is on top
        DllCall("SetWindowPos", "Ptr", closeBtn.Hwnd, "Ptr", -1, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)
        
        ; Gradient accent line (Cyan → Purple → Pink/Red)
        gradientPic := this.gui.Add("Picture", "x12 y50 w" . (width - 24) . " h3")
        hGradient := this._CreateGradientLineBitmap(width - 24, 3)
        gradientPic.Value := "HBITMAP:*" . hGradient
    }
    
    ;==========================================================================
    ; Create Gradient Line - Smooth 3-color gradient with edge fade
    ;==========================================================================
    _CreateGradientLineBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        Gdip_SetInterpolationMode(G, 7)
        
        ; Use theme gradient colors
        colorCyan := Format("0xFF{:06x}", this.theme.gradientCyan)
        colorPurple := Format("0xFF{:06x}", this.theme.gradientPurple)
        colorPink := Format("0xFF{:06x}", this.theme.gradientPink)
        
        ; First half: Cyan to Purple
        pBrush1 := Gdip_CreateLineBrushFromRect(0, 0, width/2, height, colorCyan, colorPurple, 0, 1)
        Gdip_FillRectangle(G, pBrush1, 0, 0, width/2, height)
        Gdip_DeleteBrush(pBrush1)
        
        ; Second half: Purple to Pink
        pBrush2 := Gdip_CreateLineBrushFromRect(width/2, 0, width/2, height, colorPurple, colorPink, 0, 1)
        Gdip_FillRectangle(G, pBrush2, width/2, 0, width/2, height)
        Gdip_DeleteBrush(pBrush2)
        
        ; Edge fade
        fadeWidth := width * 0.12
        titleBarColor := Format("0xFF{:06x}", this.theme.titleBar)
        titleBarColorTransparent := Format("0x00{:06x}", this.theme.titleBar)
        
        ; Left fade
        pFade1 := Gdip_CreateLineBrushFromRect(0, 0, fadeWidth, height, titleBarColor, titleBarColorTransparent, 0, 1)
        Gdip_FillRectangle(G, pFade1, 0, 0, fadeWidth, height)
        Gdip_DeleteBrush(pFade1)
        
        ; Right fade
        pFade2 := Gdip_CreateLineBrushFromRect(width - fadeWidth, 0, fadeWidth, height, titleBarColorTransparent, titleBarColor, 0, 1)
        Gdip_FillRectangle(G, pFade2, width - fadeWidth, 0, fadeWidth, height)
        Gdip_DeleteBrush(pFade2)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; Apply Styling (Windows 11 effects)
    ;==========================================================================
    _ApplyStyling() {
        try {
            ; Dark title bar
            this.gui.SetDarkTitle()
            
            ; Dark menu
            this.gui.SetDarkMenu()
            
            ; Rounded corners (Windows 11)
            this.gui.SetWindowAttribute(33, 3)  ; DWMWA_WINDOW_CORNER_PREFERENCE = 33
                
                ; Window colors
                this.gui.SetWindowColor(, this.theme.bg, this.theme.bg)
                
            ; Acrylic blur effect (Windows 11 Build 22000+)
            if (this.theme.useAcrylic && VerCompare(A_OSVersion, "10.0.22000") >= 0) {
                this.gui.SetWindowAttribute(38, 1)  ; DWMWA_SYSTEMBACKDROP_TYPE = 38
            }
            
            ; Borderless window with dragging
            this.gui.SetBorderless(6, (g, x, y) => (y <= 60), 8, 8, 8, 8)
            
        } catch as e {
            OutputDebug("PALSearchGUI: Styling error (non-fatal) - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; ADD TEXT
    ;==========================================================================
    AddText(text, x := 0, fontSize := 10, muted := false, width := 0) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := muted ? this.theme.textMuted : this.theme.text
        textColorHex := Format("{:06x}", textColor)
        
        widthStr := width > 0 ? " w" . width : ""
        
        label := this.gui.Add("Text", 
            "x" . xPos . " y" . yPos . widthStr . " BackgroundTrans c" . textColorHex,
            text)
        label.SetFont("s" . fontSize, "Segoe UI")
        
        this.currentY += fontSize + 22
        
        return label
    }
    
    ;==========================================================================
    ; ADD EDIT - Input field with rounded background
    ;==========================================================================
    AddEdit(placeholder := "", x := 0, width := 580, height := 46) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Create rounded background using GDI+
        bgPic := this.gui.Add("Picture", "x" . xPos . " y" . yPos . " w" . width . " h" . height)
        hBg := this._CreateRoundedBoxBitmap(width, height, this.theme.searchBox, 4)
        bgPic.Value := "HBITMAP:*" . hBg
        
        ; Edit control on top
        editBgHex := Format("{:06x}", this.theme.searchBox)
        textColor := Format("{:06x}", this.theme.text)
        
        inputHeight := height - 22
        inputY := yPos + ((height - inputHeight) // 2)
        
        edit := this.gui.Add("Edit", 
            "x" . (xPos + 15) . " y" . inputY . " w" . (width - 30) . " h" . inputHeight . 
            " Background" . editBgHex . " c" . textColor . " -Border -E0x200")
        edit.SetFont("s12 w400", "Segoe UI")
        edit.Value := placeholder
        
        this.currentY += height + 12
        
        return edit
    }
    
    ;==========================================================================
    ; ADD BUTTON - Simple button with theme colors
    ;==========================================================================
    AddButton(text, callback, style := "primary", x := 0, width := 150, height := 42) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Get button color based on style
        switch style {
            case "primary":
                bgColor := this.theme.buttonPrimary
            case "success":
                bgColor := this.theme.buttonSuccess
            case "danger":
                bgColor := this.theme.buttonDanger
            case "ghost":
                bgColor := this.theme.buttonGhost
            default:
                bgColor := this.theme.buttonPrimary
        }
        
        ; Create button background
        btnPic := this.gui.Add("Picture", "x" . xPos . " y" . yPos . " w" . width . " h" . height)
        hBtn := this._CreateRoundedBoxBitmap(width, height, bgColor, 8)
        btnPic.Value := "HBITMAP:*" . hBtn
        btnPic.OnEvent("Click", callback)
        
        ; Button text
        textLabel := this.gui.Add("Text", 
            "x" . xPos . " y" . (yPos + 11) . " w" . width . " h20 " .
            "BackgroundTrans cWhite Center +0x200",
            text)
        textLabel.SetFont("s10 w600", "Segoe UI")
        textLabel.OnEvent("Click", callback)
        
        this.currentY += height + 12
        
        return btnPic
    }
    
    ;==========================================================================
    ; ADD LISTVIEW - Themed ListView
    ;==========================================================================
    AddListView(columns, x := 0, width := 580, height := 200) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        listBgHex := Format("{:06x}", this.theme.listBg)
        textColor := Format("{:06x}", this.theme.text)
        
        ; Create ListView
        listView := this.gui.Add("ListView", 
            "x" . xPos . " y" . yPos . " w" . width . " h" . height . 
            " Background" . listBgHex . " c" . textColor . " -Multi",
            columns)
        listView.SetFont("s10", "Segoe UI")
        
        ; Style the ListView
        this._StyleListView(listView)
        
        this.currentY += height + 15
        
        return listView
    }
    
    ;==========================================================================
    ; Style ListView - Apply dark theme
    ;==========================================================================
    _StyleListView(listView) {
        try {
            ; Enable full row select and double buffering
            static LVM_SETEXTENDEDLISTVIEWSTYLE := 0x1036
            static LVS_EX_FULLROWSELECT := 0x20
            static LVS_EX_DOUBLEBUFFER := 0x10000
            
            SendMessage(LVM_SETEXTENDEDLISTVIEWSTYLE, 0, LVS_EX_FULLROWSELECT | LVS_EX_DOUBLEBUFFER, listView.Hwnd)
            
            ; Get header control
            static LVM_GETHEADER := 0x101F
            hHeader := SendMessage(LVM_GETHEADER, 0, 0, listView.Hwnd)
            
            if (hHeader) {
                ; Apply dark theme to header
                DllCall("uxtheme\SetWindowTheme", "Ptr", hHeader, "Str", "Explorer", "Ptr", 0)
                
                ; Set immersive dark mode
                static DWMWA_USE_IMMERSIVE_DARK_MODE := 20
                DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hHeader, "Int", DWMWA_USE_IMMERSIVE_DARK_MODE, "Int*", 1, "Int", 4)
            }
            
            ; Apply dark scrollbar (Windows 11)
            if (VerCompare(A_OSVersion, "10.0.22000") >= 0) {
                DllCall("uxtheme\SetWindowTheme", "Ptr", listView.Hwnd, "Str", "DarkMode_Explorer", "Ptr", 0)
            }
            
        } catch as e {
            OutputDebug("PALSearchGUI: ListView styling error (non-fatal) - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; ADD CHECKBOX
    ;==========================================================================
    AddCheckbox(text, checked := false, x := 0) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := Format("{:06x}", this.theme.text)
        checkedOption := checked ? "Checked " : ""
        
        checkbox := this.gui.Add("Checkbox", 
            "x" . xPos . " y" . yPos . " c" . textColor . " " . checkedOption,
            text)
        checkbox.SetFont("s10", "Segoe UI")
        
        this.currentY += 35
        
        return checkbox
    }
    
    ;==========================================================================
    ; ADD DROPDOWN
    ;==========================================================================
    AddDropDown(items, selected := 1, x := 0, width := 580) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        bgHex := Format("{:06x}", this.theme.searchBox)
        textColor := Format("{:06x}", this.theme.text)
        
        dropdown := this.gui.Add("DropDownList", 
            "x" . xPos . " y" . yPos . " w" . width . 
            " Background" . bgHex . " c" . textColor . " Choose" . selected,
            items)
        dropdown.SetFont("s10", "Segoe UI")
        
        this.currentY += 42
        
        return dropdown
    }
    
    ;==========================================================================
    ; ADD RADIO BUTTON
    ;==========================================================================
    AddRadio(text, checked := false, x := 0, group := "") {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := Format("{:06x}", this.theme.text)
        checkedOption := checked ? "Checked " : ""
        groupOption := group ? "" : "Group "  ; First radio in group gets "Group" option
        
        radio := this.gui.Add("Radio", 
            "x" . xPos . " y" . yPos . " c" . textColor . " " . groupOption . checkedOption,
            text)
        radio.SetFont("s10", "Segoe UI")
        
        this.currentY += 35
        
        return radio
    }
    
    ;==========================================================================
    ; ADD SLIDER
    ;==========================================================================
    AddSlider(x := 0, width := 580, min := 0, max := 100, value := 50) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Create slider with theme colors
        slider := this.gui.Add("Slider", 
            "x" . xPos . " y" . yPos . " w" . width . 
            " Range" . min . "-" . max . " TickInterval10 ToolTip",
            value)
        
        ; Note: Slider colors are harder to theme in AHK v2, but control will inherit GUI colors
        
        this.currentY += 50
        
        return slider
    }
    
    ;==========================================================================
    ; ADD PROGRESS BAR
    ;==========================================================================
    AddProgress(x := 0, width := 580, height := 30, value := 0) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Create progress bar background using GDI+
        bgPic := this.gui.Add("Picture", "x" . xPos . " y" . yPos . " w" . width . " h" . height)
        hBg := this._CreateRoundedBoxBitmap(width, height, this.theme.listBg, 6)
        bgPic.Value := "HBITMAP:*" . hBg
        
        ; Create progress bar
        progressBgHex := Format("{:06x}", this.theme.listBg)
        
        progress := this.gui.Add("Progress", 
            "x" . xPos . " y" . yPos . " w" . width . " h" . height . 
            " Background" . progressBgHex . " c" . Format("{:06x}", this.theme.buttonPrimary),
            value)
        
        this.currentY += height + 12
        
        return progress
    }
    
    ;==========================================================================
    ; ADD GROUP BOX
    ;==========================================================================
    AddGroupBox(text, x := 0, y := 0, width := 580, height := 100) {
        xPos := x > 0 ? x : 30
        yPos := y > 0 ? y : this.currentY
        
        textColor := Format("{:06x}", this.theme.text)
        
        ; Create group box with theme colors
        groupBox := this.gui.Add("GroupBox", 
            "x" . xPos . " y" . yPos . " w" . width . " h" . height . 
            " c" . textColor,
            text)
        groupBox.SetFont("s10 w600", "Segoe UI")
        
        ; Only advance currentY if y wasn't specified (automatic positioning)
        if (y = 0) {
            this.currentY += height + 12
        }
        
        return groupBox
    }
    
    ;==========================================================================
    ; ADD DIVIDER - Horizontal line separator
    ;==========================================================================
    AddDivider(x := 0, width := 580) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Create subtle divider line
        divider := this.gui.Add("Picture", "x" . xPos . " y" . yPos . " w" . width . " h1")
        hDivider := this._CreateDividerBitmap(width, 1)
        divider.Value := "HBITMAP:*" . hDivider
        
        this.currentY += 15
        
        return divider
    }
    
    ;==========================================================================
    ; Create Divider Bitmap - Subtle gradient divider
    ;==========================================================================
    _CreateDividerBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        
        ; Fade from edges to center
        midAlpha := 0x40
        textColorHex := Format("{:06x}", this.theme.textMuted)
        
        pBrush := Gdip_CreateLineBrushFromRect(0, 0, width, height,
            Format("0x00{:s}", textColorHex),  ; Transparent edges
            Format("0x{:02x}{:s}", midAlpha, textColorHex),  ; Visible center
            0, 1)
        Gdip_FillRectangle(G, pBrush, 0, 0, width, height)
        Gdip_DeleteBrush(pBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; ADD TAB CONTROL
    ;==========================================================================
    AddTab(tabs, x := 0, width := 580, height := 300) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := Format("{:06x}", this.theme.text)
        bgHex := Format("{:06x}", this.theme.listBg)
        
        ; Create tab control with theme colors
        tab := this.gui.Add("Tab3", 
            "x" . xPos . " y" . yPos . " w" . width . " h" . height . 
            " c" . textColor . " Background" . bgHex,
            tabs)
        tab.SetFont("s10", "Segoe UI")
        
        this.currentY += height + 12
        
        return tab
    }
    
    ;==========================================================================
    ; ADD HOTKEY INPUT
    ;==========================================================================
    AddHotkey(x := 0, width := 580) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := Format("{:06x}", this.theme.text)
        bgHex := Format("{:06x}", this.theme.searchBox)
        
        hotkey := this.gui.Add("Hotkey", 
            "x" . xPos . " y" . yPos . " w" . width . 
            " c" . textColor . " Background" . bgHex)
        hotkey.SetFont("s10", "Segoe UI")
        
        this.currentY += 42
        
        return hotkey
    }
    
    ;==========================================================================
    ; ADD DATETIME PICKER
    ;==========================================================================
    AddDateTime(x := 0, width := 580, format := "LongDate") {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := Format("{:06x}", this.theme.text)
        bgHex := Format("{:06x}", this.theme.searchBox)
        
        datetime := this.gui.Add("DateTime", 
            "x" . xPos . " y" . yPos . " w" . width . 
            " c" . textColor . " Background" . bgHex . " " . format)
        datetime.SetFont("s10", "Segoe UI")
        
        this.currentY += 42
        
        return datetime
    }
    
    ;==========================================================================
    ; ADD MONTH CALENDAR
    ;==========================================================================
    AddMonthCal(x := 0) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        monthCal := this.gui.Add("MonthCal", "x" . xPos . " y" . yPos)
        
        this.currentY += 180
        
        return monthCal
    }
    
    ;==========================================================================
    ; ADD SPACE
    ;==========================================================================
    AddSpace(height := 20) {
        this.currentY += height
    }
    
    ;==========================================================================
    ; SHOW
    ;==========================================================================
    Show(options := "") {
        if (options = "") {
            this.gui.Show("Center")
        } else {
            this.gui.Show(options)
        }
        
        WinSetAlwaysOnTop(1, "ahk_id " . this.gui.Hwnd)
    }
    
    ;==========================================================================
    ; Helper: Create rounded box bitmap
    ;==========================================================================
    _CreateRoundedBoxBitmap(width, height, color, radius) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        pBrush := Gdip_BrushCreateSolid(Format("0xFF{:06x}", color))
        Gdip_FillRoundedRectangle(G, pBrush, 1, 1, width - 2, height - 2, radius)
        Gdip_DeleteBrush(pBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
}

;==============================================================================
; DEMO - Run this file to see the template in action
;==============================================================================
if (!A_IsCompiled && A_LineFile = A_ScriptFullPath) {
    ShowDemo()
}

ShowDemo(themeName := "Standard") {
    ; Create GUI with selected theme
    themeLabel := themeName = "Standard" ? "Vibrant" : (themeName = "Muted" ? "Subtle" : "Warm")
    demo := PALSearchGUI("PAL GUI Template - " . themeName . " Theme", 680, 1000, themeName)
    
    demo.AddSpace(10)
    demo.AddText("✨ Complete PAL GUI Library - " . themeLabel, 30, 16, false, 620)
    demo.AddText("All GUI elements themed and ready for PAL Actions", 30, 10, true, 620)
    
    demo.AddSpace(15)
    
    ; Theme Switcher
    demo.AddText("🎨 Theme Switcher:", 30, 11, false)
    demo.AddSpace(5)
    currentTheme := themeName = "Standard" ? 1 : (themeName = "Muted" ? 2 : 3)
    themeDropdown := demo.AddDropDown(["Standard - Vibrant (Cyan/Purple/Pink)", "Muted - Subtle (Low Opacity)", "Alternate - Warm (Orange/Gold/Red)"], currentTheme, 30, 620)
    themeDropdown.OnEvent("Change", (*) => SwitchTheme(themeDropdown, demo))
    
    demo.AddDivider(30, 620)
    demo.AddSpace(5)
    
    ; Text Input
    demo.AddText("📝 Text Input:", 30, 11, false)
    demo.AddEdit("Type something here...", 30, 620)
    
    demo.AddSpace(5)
    
    ; Checkboxes
    demo.AddText("☑️ Checkboxes:", 30, 11, false)
    demo.AddCheckbox("Enable advanced features", true)
    demo.AddCheckbox("Show notifications")
    
    demo.AddSpace(5)
    
    ; Radio Buttons
    demo.AddText("🔘 Radio Buttons:", 30, 11, false)
    demo.AddRadio("Option A", true, 30, "")  ; First in group
    demo.AddRadio("Option B", false, 30, "group1")
    demo.AddRadio("Option C", false, 30, "group1")
    
    demo.AddSpace(5)
    
    ; Slider
    demo.AddText("🎚️ Slider (50%):", 30, 11, false)
    slider := demo.AddSlider(30, 620, 0, 100, 50)
    
    demo.AddSpace(5)
    
    ; Progress Bar
    demo.AddText("📊 Progress Bar (75%):", 30, 11, false)
    progress := demo.AddProgress(30, 620, 25, 75)
    
    demo.AddDivider(30, 620)
    demo.AddSpace(5)
    
    ; Buttons
    demo.AddText("🔘 Button Styles:", 30, 11, false)
    demo.AddSpace(5)
    
    ; Row 1: Primary, Success, Danger
    demo.AddButton("Primary", (*) => MsgBox("Primary clicked!", "Demo", 64), "primary", 30, 195)
    demo.currentY -= 54
    demo.AddButton("Success", (*) => MsgBox("Success!", "Demo", 64), "success", 240, 195)
    demo.currentY -= 54
    demo.AddButton("Danger", (*) => MsgBox("Danger!", "Demo", 48), "danger", 450, 195)
    
    ; Row 2: Ghost
    demo.AddButton("Ghost Button", (*) => MsgBox("Ghost clicked!", "Demo", 64), "ghost", 30, 280)
    
    demo.AddDivider(30, 620)
    demo.AddSpace(5)
    
    ; ListView
    demo.AddText("📋 ListView:", 30, 11, false)
    demo.AddSpace(5)
    listView := demo.AddListView(["Type", "Name", "Description"], 30, 620, 120)
    listView.ModifyCol(1, 80)
    listView.ModifyCol(2, 220)
    listView.ModifyCol(3, 300)
    listView.Add("", "JW", "Dashboard", "Go to JW Dashboard")
    listView.Add("", "APP", "Chrome", "Open/Focus on Chrome")
    listView.Add("", "URL", "Google", "Go to Google")
    listView.Add("", "PAL", "Smile", "Have PAL tell you a joke")
    listView.Add("", "Form", "Request", "Submit a request form")
    
    demo.AddSpace(5)
    demo.AddText("🚀 Complete themed GUI library for all PAL Actions!", 30, 10, true, 620)
    demo.AddSpace(10)
    demo.AddText("💡 Use #Include to add this styling to any PAL Action script", 30, 9, true, 620)
    
    demo.Show()
    
    global currentDemo := demo
}

SwitchTheme(dropdown, oldDemo) {
    themeNames := ["Standard", "Muted", "Alternate"]
    selectedTheme := themeNames[dropdown.Value]
    
    try oldDemo.gui.Destroy()
    
    ShowDemo(selectedTheme)
}