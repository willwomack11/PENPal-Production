; PAL GUI Template - Professional Edition
; Purpose: Stunning, professionally-styled GUI components for PAL Actions
; Features: Three sophisticated themes with advanced GDI+ effects
; Libraries: Gdip_All.ahk for pixel-perfect graphics

#Requires AutoHotkey v2.0
#Include ..\libs\GuiEnhancerKit.ahk
#Include ..\libs\Gdip_All.ahk

;==============================================================================
; PAL GUI THEMES - Professional Edition
;==============================================================================
class PALThemes {
    ;==========================================================================
    ; PAL MIDNIGHT LUXE - Flagship theme with sophisticated gradients
    ;==========================================================================
    static PALMidnightLuxe := {
        name: "PAL Midnight Luxe",
        
        ; Backgrounds
        bg: 0x2a2d35,              ; Deep charcoal
        surface1: 0x32353d,        ; Content area
        titleBar: 0x3d4049,        ; Title bar
        
        ; Text
        text: 0xe0e4ea,            ; Bright text
        textMuted: 0x9ca3af,       ; Muted gray
        
        ; Premium gradient: Cyan → Magenta → Coral
        gradientColors: [
            0xFF06b6d4,  ; Vibrant cyan
            0xFFd946ef,  ; Fuchsia/magenta
            0xFFff6b6b   ; Coral/salmon
        ],
        
        ; Button styling
        primaryGradient: [0xFF0ea5e9, 0xFF0284c7],      ; Cyan gradient
        successGradient: [0xFF10b981, 0xFF059669],      ; Green gradient
        dangerGradient: [0xFFef4444, 0xFFdc2626],       ; Red gradient
        ghostBg: 0x4a4f5a,
        
        ; Colors
        primary: 0x06b6d4,
        success: 0x10b981,
        danger: 0xef4444,
        
        ; Effects
        useGradientGlow: true,     ; Glow behind gradient line
        useButtonGlow: true,       ; Inner glow on buttons
        useShadows: true,          ; Drop shadows
        useBackgroundGradient: true, ; Subtle background gradient
        
        glowIntensity: 0x60,       ; Glow alpha
        shadowIntensity: 0x50,     ; Shadow alpha
        
        rounded: 12,
        acrylic: true
    }
    
    ;==========================================================================
    ; PAL EMBER - Warm, energetic fire theme
    ;==========================================================================
    static PALEmber := {
        name: "PAL Ember",
        
        ; Backgrounds - warm earth tones
        bg: 0x2d2428,              ; Deep warm gray
        surface1: 0x332a2d,        ; Warm dark surface
        titleBar: 0x3d3438,        ; Warm title
        
        ; Text
        text: 0xfff4e6,            ; Warm white
        textMuted: 0xd4c5b0,       ; Warm muted
        
        ; Fire gradient: Deep Red → Orange → Golden Yellow
        gradientColors: [
            0xFFdc2626,  ; Deep red
            0xFFf97316,  ; Vibrant orange
            0xFFfbbf24   ; Golden yellow
        ],
        
        ; Button styling
        primaryGradient: [0xFFf97316, 0xFFea580c],      ; Orange gradient
        successGradient: [0xFF84cc16, 0xFF65a30d],      ; Lime gradient
        dangerGradient: [0xFFdc2626, 0xFFb91c1c],       ; Red gradient
        ghostBg: 0x4a3f42,
        
        ; Colors
        primary: 0xf97316,
        success: 0x84cc16,
        danger: 0xdc2626,
        
        ; Effects
        useGradientGlow: true,
        useButtonGlow: true,
        useShadows: true,
        useBackgroundGradient: true,
        
        glowIntensity: 0x70,       ; Stronger glow for fire effect
        shadowIntensity: 0x50,
        
        rounded: 12,
        acrylic: true
    }
    
    ;==========================================================================
    ; PAL FROST - Ultra-modern ice/glass theme
    ;==========================================================================
    static PALFrost := {
        name: "PAL Frost",
        
        ; Backgrounds - cool, icy tones
        bg: 0x252a30,              ; Cool dark blue-gray
        surface1: 0x2d3238,        ; Icy surface
        titleBar: 0x353c42,        ; Cool title
        
        ; Text
        text: 0xf0f9ff,            ; Ice white
        textMuted: 0xbdcfe0,       ; Cool muted blue
        
        ; Ice gradient: Bright Cyan → Arctic Blue → Deep Indigo
        gradientColors: [
            0xFF22d3ee,  ; Bright cyan
            0xFF3b82f6,  ; Sky blue
            0xFF6366f1   ; Indigo
        ],
        
        ; Button styling
        primaryGradient: [0xFF0ea5e9, 0xFF0284c7],      ; Sky blue gradient
        successGradient: [0xFF14b8a6, 0xFF0d9488],      ; Teal gradient
        dangerGradient: [0xFFf43f5e, 0xFFe11d48],       ; Rose gradient
        ghostBg: 0x455058,
        
        ; Colors
        primary: 0x0ea5e9,
        success: 0x14b8a6,
        danger: 0xf43f5e,
        
        ; Effects
        useGradientGlow: true,
        useButtonGlow: true,
        useShadows: true,
        useBackgroundGradient: true,
        
        glowIntensity: 0x60,
        shadowIntensity: 0x40,     ; Lighter shadows for frost
        
        rounded: 12,
        acrylic: true
    }
    
    ;==========================================================================
    ; PAL GLASS - Frosted glass with gradient color blobs
    ;==========================================================================
    static PALGlass := {
        name: "PAL Glass",
        
        ; Darker backgrounds for frosted glass overlay
        bg: 0x1a1d24,              ; Dark base
        surface1: 0x22252c,        ; Glass panels
        titleBar: 0x282b32,        ; Title glass
        
        ; Text - high contrast
        text: 0xffffff,            ; Pure white
        textMuted: 0xb0b8c0,       ; Light gray
        
        ; Iridescent gradient: Cyan → Violet → Rose
        gradientColors: [
            0xFF06d6e9,  ; Bright cyan
            0xFF8b5cf6,  ; Vibrant violet
            0xFFec4899   ; Rose pink
        ],
        
        ; Gradient blob colors (same as gradient line)
        blobColors: [0x06d6e9, 0x8b5cf6, 0xec4899],  ; Cyan, Violet, Rose
        
        ; Button styling
        primaryGradient: [0xFF06d6e9, 0xFF0891b2],
        successGradient: [0xFF10b981, 0xFF059669],
        dangerGradient: [0xFFf43f5e, 0xFFe11d48],
        ghostBg: 0x3a3f48,
        
        ; Colors
        primary: 0x06d6e9,
        success: 0x10b981,
        danger: 0xf43f5e,
        
        ; Effects
        useGradientGlow: true,
        useButtonGlow: true,
        useShadows: true,
        useBackgroundGradient: true,  ; Use custom blob background
        useGlassBlobs: true,           ; Enable gradient blob effect
        
        glowIntensity: 0x80,
        shadowIntensity: 0x60,
        
        rounded: 14,
        acrylic: false  ; Use custom blur instead
    }
}

;==============================================================================
; PAL GUI CLASS - Professional Edition
;==============================================================================
class PALGui {
    gui := ""
    theme := ""
    pToken := 0
    currentY := 0
    
    __New(title := "PAL Action", themeName := "PALMidnightLuxe", width := 540, height := 680) {
        this.pToken := Gdip_Startup()
        
        ; Load theme
        switch themeName {
            case "PALMidnightLuxe":
                this.theme := PALThemes.PALMidnightLuxe
            case "PALEmber":
                this.theme := PALThemes.PALEmber
            case "PALFrost":
                this.theme := PALThemes.PALFrost
            case "PALGlass":
                this.theme := PALThemes.PALGlass
            default:
                this.theme := PALThemes.PALMidnightLuxe
        }
        
        ; Create GUI
        this.gui := GuiExt("-Caption +Resize", title)
        this.gui.BackColor := this.theme.bg
        this.gui.MarginX := 0
        this.gui.MarginY := 0
        
        textColor := Format("{:06x}", this.theme.text)
        this.gui.SetFont("s10 c" . textColor, "Segoe UI")
        
        ; Build UI
        this._CreateBackgroundEffects(width, height)
        this._CreateTitleBar(title, width)
        this._CreateContentArea(width, height)
        this._ApplyStyling()
        
        return this
    }
    
    __Delete() {
        if (this.pToken) {
            Gdip_Shutdown(this.pToken)
        }
    }
    
    ;==========================================================================
    ; Create Sophisticated Background with gradient blobs or subtle effects
    ;==========================================================================
    _CreateBackgroundEffects(width, height) {
        if (!this.theme.useBackgroundGradient) {
            return
        }
        
        ; Create combined background with all effects
        bgPic := this.gui.Add("Picture", "x0 y0 w" . width . " h" . height)
        hBgBitmap := this._CreateBackgroundBitmap(width, height)
        bgPic.Value := "HBITMAP:*" . hBgBitmap
    }
    
    ;==========================================================================
    ; Create Background Bitmap - Gradient blobs or subtle radial
    ;==========================================================================
    _CreateBackgroundBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        ; Base color
        pBaseBrush := Gdip_BrushCreateSolid(Format("0xFF{:06x}", this.theme.bg))
        Gdip_FillRectangle(G, pBaseBrush, 0, 0, width, height)
        Gdip_DeleteBrush(pBaseBrush)
        
        ; Glass theme: Multi-colored radial blobs with overlapping, varied sizes
        if (this.theme.HasOwnProp("useGlassBlobs") && this.theme.useGlassBlobs) {
            blobColors := this.theme.blobColors
            
            ; Large blobs (background layer)
            ; BLOB 1: Top-left LARGE (Cyan→Violet) - 600px
            this._CreateRadialBlob(G, -150, -120, 600, 540, 
                Format("0x50{:06x}", blobColors[1]),  ; Cyan center
                Format("0x00{:06x}", blobColors[2]))  ; Violet edge
            
            ; BLOB 2: Top-right LARGE (Rose→Violet) - 580px
            this._CreateRadialBlob(G, width*0.45, -100, 580, 520,
                Format("0x52{:06x}", blobColors[3]),  ; Rose center
                Format("0x00{:06x}", blobColors[2]))  ; Violet edge
            
            ; Medium blobs (middle layer) - overlap with large ones
            ; BLOB 3: Left-center MEDIUM (Violet→Cyan) - 450px
            this._CreateRadialBlob(G, -100, height*0.3, 450, 420,
                Format("0x58{:06x}", blobColors[2]),  ; Violet center
                Format("0x00{:06x}", blobColors[1]))  ; Cyan edge
            
            ; BLOB 4: Center MEDIUM (Cyan→Rose) - 480px - Main focal area
            this._CreateRadialBlob(G, width*0.35, height*0.45, 480, 450,
                Format("0x60{:06x}", blobColors[1]),  ; Cyan center (brightest)
                Format("0x00{:06x}", blobColors[3]))  ; Rose edge
            
            ; BLOB 5: Right-center MEDIUM (Rose→Cyan) - 420px
            this._CreateRadialBlob(G, width*0.6, height*0.35, 420, 400,
                Format("0x55{:06x}", blobColors[3]),  ; Rose center
                Format("0x00{:06x}", blobColors[1]))  ; Cyan edge
            
            ; Small blobs (accent layer) - fill gaps
            ; BLOB 6: Bottom-left SMALL (Violet accent) - 320px
            this._CreateRadialBlob(G, -60, height*0.68, 320, 300,
                Format("0x48{:06x}", blobColors[2]),  ; Violet center
                0x00000000)  ; Transparent edge
            
            ; BLOB 7: Bottom-center SMALL (Cyan accent) - 280px
            this._CreateRadialBlob(G, width*0.3, height*0.75, 280, 260,
                Format("0x45{:06x}", blobColors[1]),  ; Cyan center
                0x00000000)  ; Transparent edge
            
            ; BLOB 8: Bottom-right SMALL (Rose→Violet) - 300px
            this._CreateRadialBlob(G, width*0.65, height*0.72, 300, 280,
                Format("0x50{:06x}", blobColors[3]),  ; Rose center
                Format("0x00{:06x}", blobColors[2]))  ; Violet edge
            
            ; Apply moderate blur for soft frosted diffusion
            Gdip_DeleteGraphics(G)
            Gdip_BlurBitmap(pBitmap, 70)
            G := Gdip_GraphicsFromImage(pBitmap)
            
            ; Very subtle frosted overlay (keep colors vibrant)
            pFrostBrush := Gdip_BrushCreateSolid(0x12FFFFFF)
            Gdip_FillRectangle(G, pFrostBrush, 0, 0, width, height)
            Gdip_DeleteBrush(pFrostBrush)
            
        } else {
            ; Standard themes: Subtle radial highlight
            centerX := width * 0.5
            centerY := height * 0.3
            
            pPath1 := Gdip_CreatePath()
            Gdip_AddPathEllipse(pPath1, centerX - 200, centerY - 100, 400, 200)
            
            lighterBg := this._LightenColor(this.theme.bg, 1.08)
            pGlowBrush := Gdip_BrushCreateSolid(Format("0x{:02x}{:06x}", 0x20, lighterBg))
            Gdip_FillPath(G, pGlowBrush, pPath1)
            Gdip_DeleteBrush(pGlowBrush)
            Gdip_DeletePath(pPath1)
        }
        
        ; Cleanup and return (G might be recreated after blur for glass theme)
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        
        ; Delete graphics if it still exists
        try Gdip_DeleteGraphics(G)
        
        Gdip_DisposeImage(pBitmap)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; Create Title Bar with sophisticated effects
    ;==========================================================================
    _CreateTitleBar(title, width) {
        titleBarHeight := 50
        
        ; Title bar with gradient
        titleBg := this.gui.Add("Picture", "x0 y0 w" . width . " h" . titleBarHeight)
        hTitleBitmap := this._CreateTitleBarBitmap(width, titleBarHeight)
        titleBg.Value := "HBITMAP:*" . hTitleBitmap
        titleBg.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, this.gui))
        
        ; Title text
        titleColor := Format("{:06x}", this.theme.text)
        titleText := this.gui.Add("Text", "x20 y13 w" . (width - 70) . " h26 BackgroundTrans c" . titleColor, title)
        titleText.SetFont("s13 w600", "Segoe UI")
        titleText.OnEvent("Click", (*) => PostMessage(0xA1, 2,,, this.gui))
        
        ; Close button (enhanced with hover effect)
        closeBtn := this.gui.Add("Text", "x" . (width - 42) . " y9 w34 h34 Backgrounde04555 cWhite Center +0x200", "✕")
        closeBtn.SetFont("s11 w700", "Segoe UI")
        closeBtn.SetRounded(10)
        closeBtn.OnEvent("Click", (*) => this.gui.Destroy())
        
        ; Premium gradient accent line with glow
        if (this.theme.useGradientGlow) {
            ; Glow layer
            glowPic := this.gui.Add("Picture", "x10 y46 w" . (width - 20) . " h7")
            hGlowBitmap := this._CreateGradientGlowBitmap(width - 20, 7)
            glowPic.Value := "HBITMAP:*" . hGlowBitmap
        }
        
        ; Main gradient line
        gradientLine := this.gui.Add("Picture", "x12 y48 w" . (width - 24) . " h3")
        hGradBitmap := this._CreateGradientLineBitmap(width - 24, 3)
        gradientLine.Value := "HBITMAP:*" . hGradBitmap
        
        this.currentY := 75
    }
    
    ;==========================================================================
    ; Create Title Bar Bitmap - Sophisticated multi-layer gradient
    ;==========================================================================
    _CreateTitleBarBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        ; Base gradient (vertical, subtle)
        topColor := this._LightenColor(this.theme.titleBar, 1.06)
        bottomColor := this._DarkenColor(this.theme.titleBar, 0.96)
        
        pBrush := Gdip_CreateLineBrushFromRect(0, 0, width, height,
            Format("0xFF{:06x}", topColor),
            Format("0xFF{:06x}", bottomColor),
            1, 1)
        Gdip_FillRectangle(G, pBrush, 0, 0, width, height)
        Gdip_DeleteBrush(pBrush)
        
        ; Subtle horizontal highlight at very top
        pHighlightBrush := Gdip_CreateLineBrushFromRect(0, 0, width, 2,
            Format("0x{:02x}{:06x}", 0x30, this._LightenColor(this.theme.titleBar, 1.4)),
            Format("0x{:02x}{:06x}", 0x00, this.theme.titleBar),
            1, 1)
        Gdip_FillRectangle(G, pHighlightBrush, 0, 0, width, 2)
        Gdip_DeleteBrush(pHighlightBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; Create Gradient Glow Layer - Soft glow behind gradient line
    ;==========================================================================
    _CreateGradientGlowBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        colors := this.theme.gradientColors
        glowAlpha := this.theme.glowIntensity
        
        ; Create soft glow gradient
        pBrush1 := Gdip_CreateLineBrushFromRect(0, 0, width/2, height,
            Format("0x{:02x}{:06x}", glowAlpha, colors[1] & 0xFFFFFF),
            Format("0x{:02x}{:06x}", glowAlpha, colors[2] & 0xFFFFFF),
            0, 1)
        Gdip_FillRectangle(G, pBrush1, 0, 0, width/2, height)
        Gdip_DeleteBrush(pBrush1)
        
        pBrush2 := Gdip_CreateLineBrushFromRect(width/2, 0, width/2, height,
            Format("0x{:02x}{:06x}", glowAlpha, colors[2] & 0xFFFFFF),
            Format("0x{:02x}{:06x}", glowAlpha, colors[3] & 0xFFFFFF),
            0, 1)
        Gdip_FillRectangle(G, pBrush2, width/2, 0, width/2, height)
        Gdip_DeleteBrush(pBrush2)
        
        ; Blur the glow for smooth effect
        Gdip_BlurBitmap(pBitmap, 2)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; Create Gradient Line - Smooth 3-color with edge fade
    ;==========================================================================
    _CreateGradientLineBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        Gdip_SetInterpolationMode(G, 7)
        
        colors := this.theme.gradientColors
        
        ; First half
        pBrush1 := Gdip_CreateLineBrushFromRect(0, 0, width/2, height,
            Format("0x{:08x}", colors[1]),
            Format("0x{:08x}", colors[2]),
            0, 1)
        Gdip_FillRectangle(G, pBrush1, 0, 0, width/2, height)
        Gdip_DeleteBrush(pBrush1)
        
        ; Second half
        pBrush2 := Gdip_CreateLineBrushFromRect(width/2, 0, width/2, height,
            Format("0x{:08x}", colors[2]),
            Format("0x{:08x}", colors[3]),
            0, 1)
        Gdip_FillRectangle(G, pBrush2, width/2, 0, width/2, height)
        Gdip_DeleteBrush(pBrush2)
        
        ; Smooth edge fades
        fadeWidth := width * 0.12
        
        ; Left fade
        pFadeBrush1 := Gdip_CreateLineBrushFromRect(0, 0, fadeWidth, height,
            Format("0xFF{:06x}", this.theme.titleBar),
            Format("0x00{:06x}", this.theme.titleBar),
            0, 1)
        Gdip_FillRectangle(G, pFadeBrush1, 0, 0, fadeWidth, height)
        Gdip_DeleteBrush(pFadeBrush1)
        
        ; Right fade
        pFadeBrush2 := Gdip_CreateLineBrushFromRect(width - fadeWidth, 0, fadeWidth, height,
            Format("0x00{:06x}", this.theme.titleBar),
            Format("0xFF{:06x}", this.theme.titleBar),
            0, 1)
        Gdip_FillRectangle(G, pFadeBrush2, width - fadeWidth, 0, fadeWidth, height)
        Gdip_DeleteBrush(pFadeBrush2)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; Create Content Area
    ;==========================================================================
    _CreateContentArea(width, height) {
        contentY := 51
        contentHeight := height - contentY
        
        ; For glass theme, DON'T add content area - blobs are the background!
        ; Controls will be placed directly on the background picture
        if (!this.theme.HasOwnProp("useGlassBlobs") || !this.theme.useGlassBlobs) {
            ; Standard solid background for non-glass themes
            this.gui.Add("Text", "x0 y" . contentY . " w" . width . " h" . contentHeight . 
                " Background" . Format("{:06x}", this.theme.surface1))
        }
    }
    
    ;==========================================================================
    ; Apply Styling
    ;==========================================================================
    _ApplyStyling() {
        try {
            this.gui.SetDarkTitle()
            this.gui.SetDarkMenu()
            
            if (VerCompare(A_OSVersion, "10.0.22000") >= 0) {
                ; Rounded corners
                this.gui.SetWindowAttribute(33, 3)
                
                ; Window colors
                this.gui.SetWindowColor(, this.theme.bg, this.theme.bg)
                
                ; Apply backdrop blur effect
                if (this.theme.acrylic) {
                    blurType := this.theme.HasOwnProp("blurType") ? this.theme.blurType : 1
                    this.gui.SetWindowAttribute(38, blurType)  ; DWMWA_SYSTEMBACKDROP_TYPE
                }
            }
            
            this.gui.SetBorderless(6, (g, x, y) => (y <= 50), 8, 8, 8, 8)
        } catch as e {
            OutputDebug("PALGui: Styling warning - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; ADD BUTTON - Premium gradient button with effects
    ;==========================================================================
    AddButton(text, callback, style := "primary", x := 0, width := 140) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        height := 42
        
        ; Create premium button background
        btn := this.gui.Add("Picture", "x" . xPos . " y" . yPos . " w" . width . " h" . height)
        hBitmap := this._CreateButtonBitmap(width, height, style)
        btn.Value := "HBITMAP:*" . hBitmap
        btn.OnEvent("Click", callback)
        
        ; Text on top
        colors := this._GetButtonColors(style)
        textColor := Format("{:06x}", colors.text)
        textLabel := this.gui.Add("Text", 
            "x" . xPos . " y" . (yPos + 11) . " w" . width . " h20 " .
            "BackgroundTrans c" . textColor . " Center +0x200",
            text)
        textLabel.SetFont("s10 w600", "Segoe UI")
        textLabel.OnEvent("Click", callback)
        
        this.currentY += 52
        
        return btn
    }
    
    ;==========================================================================
    ; Create Button Bitmap - Multi-layer with shadows, gradients, glows
    ;==========================================================================
    _CreateButtonBitmap(width, height, style) {
        ; Extra space for shadow
        shadowOffset := 3
        totalHeight := height + shadowOffset
        
        pBitmap := Gdip_CreateBitmap(width, totalHeight)
        G := Gdip_GraphicsFromImage(pBitmap)
        Gdip_SetSmoothingMode(G, 4)
        
        colors := this._GetButtonColors(style)
        
        ; Layer 1: Drop shadow
        if (this.theme.useShadows) {
            shadowAlpha := this.theme.shadowIntensity
            pShadowBrush := Gdip_BrushCreateSolid(Format("0x{:02x}000000", shadowAlpha))
            Gdip_FillRoundedRectangle(G, pShadowBrush, 1, shadowOffset, width-2, height-1, this.theme.rounded)
            Gdip_DeleteBrush(pShadowBrush)
        }
        
        ; Layer 2: Main button gradient
        pButtonBrush := Gdip_CreateLineBrushFromRect(0, 0, width, height,
            Format("0xFF{:06x}", colors.gradient[1]),
            Format("0xFF{:06x}", colors.gradient[2]),
            1, 1)
        Gdip_FillRoundedRectangle(G, pButtonBrush, 0, 0, width, height, this.theme.rounded)
        Gdip_DeleteBrush(pButtonBrush)
        
        ; Layer 3: Inner glow (top highlight)
        if (this.theme.useButtonGlow) {
            pGlowBrush := Gdip_CreateLineBrushFromRect(0, 0, width, height/2,
                Format("0x{:02x}FFFFFF", 0x30),  ; White glow
                Format("0x{:02x}FFFFFF", 0x00),  ; Fade to transparent
                1, 1)
            Gdip_FillRoundedRectangle(G, pGlowBrush, 1, 1, width-2, height/2, this.theme.rounded)
            Gdip_DeleteBrush(pGlowBrush)
        }
        
        ; Layer 4: Subtle border/rim light
        pRimBrush := Gdip_BrushCreateSolid(Format("0x{:02x}FFFFFF", 0x25))
        Gdip_FillRoundedRectangle(G, pRimBrush, 0, 0, width, 1, this.theme.rounded)
        Gdip_DeleteBrush(pRimBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
    }
    
    ;==========================================================================
    ; ADD TEXT
    ;==========================================================================
    AddText(text, x := 0, fontSize := 10, muted := false) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        textColor := muted ? this.theme.textMuted : this.theme.text
        textColorHex := Format("{:06x}", textColor)
        
        label := this.gui.Add("Text", 
            "x" . xPos . " y" . yPos . " BackgroundTrans c" . textColorHex,
            text)
        label.SetFont("s" . fontSize, "Segoe UI")
        
        this.currentY += 32
        
        return label
    }
    
    ;==========================================================================
    ; ADD EDIT - Enhanced input field
    ;==========================================================================
    AddEdit(placeholder := "", x := 0, width := 480) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Slightly lighter input background
        inputBg := this._LightenColor(this.theme.surface1, 1.12)
        inputBgHex := Format("{:06x}", inputBg)
        textColor := Format("{:06x}", this.theme.text)
        
        edit := this.gui.Add("Edit", 
            "x" . xPos . " y" . yPos . " w" . width . " h38 " .
            "Background" . inputBgHex . " c" . textColor . " -E0x200",
            placeholder)
        edit.SetFont("s10", "Segoe UI")
        
        this.currentY += 50
        
        return edit
    }
    
    ;==========================================================================
    ; ADD DROPDOWN
    ;==========================================================================
    AddDropDown(items, selected := 1, x := 0, width := 480) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        inputBg := this._LightenColor(this.theme.surface1, 1.12)
        inputBgHex := Format("{:06x}", inputBg)
        textColor := Format("{:06x}", this.theme.text)
        
        dropdown := this.gui.Add("DropDownList", 
            "x" . xPos . " y" . yPos . " w" . width . 
            " Background" . inputBgHex . " c" . textColor . " Choose" . selected,
            items)
        dropdown.SetFont("s10", "Segoe UI")
        
        this.currentY += 42
        
        return dropdown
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
    ; ADD DIVIDER - Elegant horizontal divider with gradient
    ;==========================================================================
    AddDivider(x := 30, width := 480) {
        xPos := x
        yPos := this.currentY
        
        divider := this.gui.Add("Picture", "x" . xPos . " y" . yPos . " w" . width . " h1")
        hDividerBitmap := this._CreateDividerBitmap(width, 1)
        divider.Value := "HBITMAP:*" . hDividerBitmap
        
        this.currentY += 15
        
        return divider
    }
    
    ;==========================================================================
    ; ADD LISTVIEW - Themed list with dark mode styling
    ;==========================================================================
    AddListView(columns, x := 0, width := 480, height := 200) {
        xPos := x > 0 ? x : 30
        yPos := this.currentY
        
        ; Calculate background color (slightly lighter than surface)
        listBg := this._LightenColor(this.theme.surface1, 1.05)
        listBgHex := Format("{:06x}", listBg)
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
    ; Style ListView - Apply dark theme to headers and scrollbar
    ;==========================================================================
    _StyleListView(listView) {
        try {
            ; Enable full row select and double buffering
            static LVM_SETEXTENDEDLISTVIEWSTYLE := 0x1036
            static LVS_EX_FULLROWSELECT := 0x20
            static LVS_EX_DOUBLEBUFFER := 0x10000
            static LVS_EX_GRIDLINES := 0x1
            
            SendMessage(LVM_SETEXTENDEDLISTVIEWSTYLE, 0, 
                LVS_EX_FULLROWSELECT | LVS_EX_DOUBLEBUFFER | LVS_EX_GRIDLINES, listView.Hwnd)
            
            ; Get header control
            static LVM_GETHEADER := 0x101F
            hHeader := SendMessage(LVM_GETHEADER, 0, 0, listView.Hwnd)
            
            if (hHeader) {
                ; Apply dark theme to header
                DllCall("uxtheme\SetWindowTheme", "Ptr", hHeader, "Str", "ItemsView", "Ptr", 0)
                
                ; Set immersive dark mode for header
                static DWMWA_USE_IMMERSIVE_DARK_MODE := 20
                if (VerCompare(A_OSVersion, "10.0.17763") >= 0) {
                    DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hHeader, "Int", 
                        DWMWA_USE_IMMERSIVE_DARK_MODE, "Int*", 1, "Int", 4)
                }
                
                ; Set header background color (darker for better contrast)
                static HDM_SETBKCOLOR := 0x1200 + 20
                headerBg := this._DarkenColor(this.theme.surface1, 0.85)
                SendMessage(HDM_SETBKCOLOR, 0, headerBg, hHeader)
                
                ; Set header font for better appearance
                headerFont := this.gui.SetFont("s9 w600", "Segoe UI")
            }
            
            ; Apply dark scrollbar theme
            if (VerCompare(A_OSVersion, "10.0.22000") >= 0) {
                DllCall("uxtheme\SetWindowTheme", "Ptr", listView.Hwnd, 
                    "Str", "DarkMode_Explorer", "Ptr", 0)
            }
            
            ; Set custom selection colors
            static LVM_SETTEXTBKCOLOR := 0x1026
            static LVM_SETTEXTCOLOR := 0x1024
            static LVM_SETBKCOLOR := 0x1001
            
            ; Selection highlight color (theme primary with transparency)
            selectionColor := this._BlendColors(this.theme.surface1, this.theme.primary, 0.25)
            SendMessage(LVM_SETBKCOLOR, 0, this._LightenColor(this.theme.surface1, 1.05), listView.Hwnd)
            
        } catch as e {
            OutputDebug("PALGui: ListView styling error (non-fatal) - " . e.Message)
        }
    }
    
    ;==========================================================================
    ; Create Divider Bitmap - Subtle gradient divider
    ;==========================================================================
    _CreateDividerBitmap(width, height) {
        pBitmap := Gdip_CreateBitmap(width, height)
        G := Gdip_GraphicsFromImage(pBitmap)
        
        ; Fade from edges to center
        midAlpha := 0x60
        
        pBrush := Gdip_CreateLineBrushFromRect(0, 0, width, height,
            Format("0x00{:06x}", this.theme.text),  ; Transparent edges
            Format("0x{:02x}{:06x}", midAlpha, this.theme.text),  ; Visible center
            0, 1)
        Gdip_FillRectangle(G, pBrush, 0, 0, width, height)
        Gdip_DeleteBrush(pBrush)
        
        hBitmap := Gdip_CreateHBITMAPFromBitmap(pBitmap)
        Gdip_DisposeImage(pBitmap)
        Gdip_DeleteGraphics(G)
        
        return hBitmap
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
    ; HELPERS
    ;==========================================================================
    _GetButtonColors(style) {
        colors := {}
        
        switch style {
            case "primary":
                colors.gradient := this.theme.primaryGradient
                colors.text := 0xFFFFFF
            case "success":
                colors.gradient := this.theme.successGradient
                colors.text := 0xFFFFFF
            case "danger":
                colors.gradient := this.theme.dangerGradient
                colors.text := 0xFFFFFF
            case "ghost":
                colors.gradient := [this.theme.ghostBg, this._DarkenColor(this.theme.ghostBg, 0.95)]
                colors.text := this.theme.text
            default:
                colors.gradient := [this.theme.ghostBg, this._DarkenColor(this.theme.ghostBg, 0.95)]
                colors.text := this.theme.text
        }
        
        return colors
    }
    
    _LightenColor(color, factor) {
        r := Min(255, Round(((color >> 16) & 0xFF) * factor))
        g := Min(255, Round(((color >> 8) & 0xFF) * factor))
        b := Min(255, Round((color & 0xFF) * factor))
        
        return (r << 16) | (g << 8) | b
    }
    
    _DarkenColor(color, factor) {
        r := Round(((color >> 16) & 0xFF) * factor)
        g := Round(((color >> 8) & 0xFF) * factor)
        b := Round((color & 0xFF) * factor)
        
        return (r << 16) | (g << 8) | b
    }
    
    _BlendColors(color1, color2, ratio) {
        ; Blend two colors (ratio 0=color1, 1=color2)
        r1 := (color1 >> 16) & 0xFF
        g1 := (color1 >> 8) & 0xFF
        b1 := color1 & 0xFF
        
        r2 := (color2 >> 16) & 0xFF
        g2 := (color2 >> 8) & 0xFF
        b2 := color2 & 0xFF
        
        r := Round(r1 + (r2 - r1) * ratio)
        g := Round(g1 + (g2 - g1) * ratio)
        b := Round(b1 + (b2 - b1) * ratio)
        
        return (r << 16) | (g << 8) | b
    }
    
    _InterpolateARGBColors(color1, color2, ratio) {
        ; Interpolate RGB components only (for gradient within blobs)
        r1 := (color1 >> 16) & 0xFF
        g1 := (color1 >> 8) & 0xFF
        b1 := color1 & 0xFF
        
        r2 := (color2 >> 16) & 0xFF
        g2 := (color2 >> 8) & 0xFF
        b2 := color2 & 0xFF
        
        r := Round(r1 + (r2 - r1) * ratio)
        g := Round(g1 + (g2 - g1) * ratio)
        b := Round(b1 + (b2 - b1) * ratio)
        
        return (r << 16) | (g << 8) | b
    }
    
    ;==========================================================================
    ; Create Radial Gradient Blob - Using PathGradient API
    ;==========================================================================
    _CreateRadialBlob(G, x, y, w, h, centerColor, edgeColor) {
        pPath := Gdip_CreatePath()
        Gdip_AddPathEllipse(pPath, x, y, w, h)
        
        DllCall("Gdiplus.dll\GdipCreatePathGradientFromPath", "Ptr", pPath, "PtrP", &pBrush := 0)
        
        ; Set center point
        POINT := Buffer(8)
        NumPut("Float", x + w/2, "Float", y + h/2, POINT, 0)
        DllCall("Gdiplus.dll\GdipSetPathGradientCenterPoint", "Ptr", pBrush, "Ptr", POINT)
        
        ; Center color (bright)
        DllCall("Gdiplus.dll\GdipSetPathGradientCenterColor", "Ptr", pBrush, "UInt", centerColor)
        
        ; Edge color (transparent or different color)
        COLOR := Buffer(4)
        NumPut("UInt", edgeColor, COLOR, 0)
        COLORS := 1
        DllCall("Gdiplus.dll\GdipSetPathGradientSurroundColorsWithCount", "Ptr", pBrush, "Ptr", COLOR, "IntP", &COLORS)
        
        ; Fill the blob
        Gdip_FillPath(G, pBrush, pPath)
        Gdip_DeleteBrush(pBrush)
        Gdip_DeletePath(pPath)
    }
}

;==============================================================================
; DEMO - Professional Theme Showcase
;==============================================================================
if (!A_IsCompiled && A_LineFile = A_ScriptFullPath) {
    DemoAllThemes()
}

DemoAllThemes() {
    ; Premium theme selector
    selector := GuiExt("-Caption", "PAL GUI - Professional Edition")
    selector.BackColor := 0x2a2d35
    selector.SetFont("s11 cWhite", "Segoe UI")
    selector.MarginX := 35
    selector.MarginY := 30
    
    if (VerCompare(A_OSVersion, "10.0.22000") >= 0) {
        selector.SetDarkTitle()
        selector.SetWindowAttribute(33, 3)
    }
    
    selector.Add("Text", "w400 cFFFFFF Center", "✨ PAL GUI Templates").SetFont("s16 w700")
    selector.Add("Text", "w400 h8")
    selector.Add("Text", "w400 cbbbbbb Center", "Professional • Polished • Beautiful").SetFont("s10")
    selector.Add("Text", "w400 h25")
    
    ; Theme cards
    btn1 := selector.Add("Button", "w400 h56 Default", "PAL Midnight Luxe - Cyan • Magenta • Coral")
    btn1.SetFont("s11 w600")
    btn1.OnEvent("Click", (*) => (selector.Hide(), ShowThemeDemo("PALMidnightLuxe")))
    
    selector.Add("Text", "w400 h12")
    
    btn2 := selector.Add("Button", "w400 h56", "PAL Ember - Deep Red • Orange • Golden")
    btn2.SetFont("s11 w600")
    btn2.OnEvent("Click", (*) => (selector.Hide(), ShowThemeDemo("PALEmber")))
    
    selector.Add("Text", "w400 h12")
    
    btn3 := selector.Add("Button", "w400 h56", "PAL Frost - Cyan • Sky Blue • Indigo")
    btn3.SetFont("s11 w600")
    btn3.OnEvent("Click", (*) => (selector.Hide(), ShowThemeDemo("PALFrost")))
    
    selector.Add("Text", "w400 h12")
    
    btn4 := selector.Add("Button", "w400 h56", "PAL Glass - Frosted Blur • See-Through Magic ✨")
    btn4.SetFont("s11 w600")
    btn4.OnEvent("Click", (*) => (selector.Hide(), ShowThemeDemo("PALGlass")))
    
    selector.Show("Center")
}

ShowThemeDemo(themeName) {
    demo := PALGui("PAL Template - " . themeName, themeName, 560, 920)
    
    demo.AddSpace(25)
    demo.AddText("✨ PAL GUI - Professional Edition", 30, 15, false)
    demo.AddText("Multi-layer gradients • Glow effects • Premium polish", 30, 10, true)
    
    demo.AddSpace(20)
    demo.AddDivider()
    
    demo.AddSpace(20)
    demo.AddText("Current Theme: " . themeName, 30, 12, false)
    
    demo.AddSpace(20)
    demo.AddText("Text Input Field:", 30, 10, false)
    demo.AddEdit("Type something here...")
    
    demo.AddSpace(10)
    demo.AddText("Theme Switcher:", 30, 10, false)
    themeDropdown := demo.AddDropDown(["PAL Midnight Luxe", "PAL Ember", "PAL Frost", "PAL Glass"], 
        themeName = "PALMidnightLuxe" ? 1 : (themeName = "PALEmber" ? 2 : (themeName = "PALFrost" ? 3 : 4)))
    
    themeDropdown.OnEvent("Change", (*) => SwitchTheme(themeDropdown, demo))
    
    demo.AddSpace(10)
    demo.AddText("Options:", 30, 10, false)
    demo.AddCheckbox("Enable advanced features", true)
    demo.AddCheckbox("Show notifications")
    
    demo.AddSpace(20)
    demo.AddDivider()
    
    demo.AddSpace(20)
    demo.AddText("Themed ListView Example:", 30, 10, false)
    demo.AddSpace(5)
    
    ; Add ListView with sample data
    listView := demo.AddListView(["Name", "Type", "Status"], 30, 500, 150)
    listView.ModifyCol(1, 200)  ; Name column
    listView.ModifyCol(2, 150)  ; Type column
    listView.ModifyCol(3, 130)  ; Status column
    
    ; Add sample data (enough to trigger scrollbar)
    listView.Add("", "PAL Action: Smile", "Entertainment", "Active")
    listView.Add("", "Database Backup", "Utility", "Ready")
    listView.Add("", "Chrome Navigator", "Navigation", "Running")
    listView.Add("", "Quick Search", "Search", "Enabled")
    listView.Add("", "System Monitor", "Monitoring", "Active")
    listView.Add("", "Email Checker", "Communication", "Idle")
    listView.Add("", "File Organizer", "Utility", "Ready")
    listView.Add("", "Screenshot Tool", "Productivity", "Active")
    listView.Add("", "Clipboard Manager", "Productivity", "Running")
    listView.Add("", "Network Scanner", "Networking", "Scanning")
    listView.Add("", "Password Generator", "Security", "Ready")
    listView.Add("", "Text Expander", "Productivity", "Active")
    listView.Add("", "Window Manager", "System", "Monitoring")
    listView.Add("", "Color Picker", "Design", "Ready")
    
    demo.AddSpace(5)
    demo.AddDivider()
    
    demo.AddSpace(20)
    demo.AddText("Premium Button Styles:", 30, 10, false)
    demo.AddSpace(5)
    
    demo.AddButton("Primary Action", (*) => MsgBox("Primary!", "Demo", 64), "primary", 30, 150)
    demo.currentY -= 52
    demo.AddButton("Success", (*) => MsgBox("Success!", "Demo", 64), "success", 195, 150)
    demo.currentY -= 52
    demo.AddButton("Danger", (*) => MsgBox("Careful!", "Demo", 48), "danger", 360, 150)
    
    demo.AddSpace(10)
    demo.AddButton("Ghost Style", (*) => MsgBox("Ghost!", "Demo", 64), "ghost", 30, 240)
    
    demo.AddSpace(25)
    demo.AddText("🚀 Complete themed component library!", 30, 10, true)
    
    demo.Show()
    
    global currentDemo := demo
}

SwitchTheme(dropdown, oldDemo) {
    themeNames := ["PALMidnightLuxe", "PALEmber", "PALFrost", "PALGlass"]
    selectedTheme := themeNames[dropdown.Value]
    
    try oldDemo.gui.Destroy()
    
    ShowThemeDemo(selectedTheme)
}
