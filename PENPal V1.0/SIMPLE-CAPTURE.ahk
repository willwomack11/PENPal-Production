; Simple PNG Background Capture Script
; Generates all 3 PAL GUI backgrounds directly without GUI creation

#Requires AutoHotkey v2.0
#Include libs\Gdip_All.ahk

; Ensure images directory exists
if (!DirExist(A_ScriptDir . "\ui\images")) {
    DirCreate(A_ScriptDir . "\ui\images")
}

pToken := Gdip_Startup()

; Standard Theme - Vibrant
CreatePALBackground("standard", 640, 480, 95, [
    {x: -80, y: -120, w: 480, h: 450, center: 0x0c00bcd4, edge: 0x00000000},
    {x: -40, y: -90, w: 500, h: 470, center: 0x0b00bcd4, edge: 0x00000000},
    {x: 0, y: -60, w: 480, h: 450, center: 0x0d00bcd4, edge: 0x00000000},
    {x: -50, y: -30, w: 460, h: 430, center: 0x0a00bcd4, edge: 0x00000000},
    {x: 30, y: -10, w: 450, h: 420, center: 0x0b00bcd4, edge: 0x00000000},
    {x: 256, y: -80, w: 550, h: 520, center: 0x18bb82dc, edge: 0x00000000},
    {x: 307, y: -50, w: 580, h: 550, center: 0x16bb82dc, edge: 0x00000000},
    {x: 282, y: -10, w: 560, h: 530, center: 0x1abb82dc, edge: 0x00000000},
    {x: 333, y: 30, w: 540, h: 510, center: 0x15bb82dc, edge: 0x00000000},
    {x: 307, y: 70, w: 520, h: 490, center: 0x17bb82dc, edge: 0x00000000},
    {x: 128, y: 0, w: 420, h: 400, center: 0x15663399, edge: 0x00000000},
    {x: 160, y: 19, w: 440, h: 420, center: 0x13663399, edge: 0x00000000},
    {x: 179, y: 38, w: 420, h: 400, center: 0x17663399, edge: 0x00000000},
    {x: 147, y: 58, w: 400, h: 380, center: 0x14663399, edge: 0x00000000},
    {x: -100, y: 144, w: 540, h: 510, center: 0x12ff5050, edge: 0x00000000},
    {x: -70, y: 173, w: 560, h: 530, center: 0x11ff5050, edge: 0x00000000},
    {x: -40, y: 202, w: 550, h: 520, center: 0x14ff5050, edge: 0x00000000},
    {x: -55, y: 230, w: 530, h: 500, center: 0x10ff5050, edge: 0x00000000},
    {x: -10, y: 192, w: 520, h: 490, center: 0x12ff5050, edge: 0x00000000},
    {x: 192, y: 192, w: 520, h: 490, center: 0x1abb82dc, edge: 0x00000000},
    {x: 243, y: 221, w: 540, h: 510, center: 0x18bb82dc, edge: 0x00000000},
    {x: 218, y: 250, w: 530, h: 500, center: 0x1cbb82dc, edge: 0x00000000},
    {x: 269, y: 230, w: 510, h: 480, center: 0x17bb82dc, edge: 0x00000000},
    {x: 230, y: 269, w: 500, h: 470, center: 0x19bb82dc, edge: 0x00000000},
    {x: 320, y: 278, w: 520, h: 490, center: 0x1200bcd4, edge: 0x00000000},
    {x: 358, y: 302, w: 540, h: 510, center: 0x1100bcd4, edge: 0x00000000},
    {x: 339, y: 326, w: 530, h: 500, center: 0x1400bcd4, edge: 0x00000000},
    {x: 384, y: 312, w: 510, h: 480, center: 0x1000bcd4, edge: 0x00000000},
    {x: 371, y: 346, w: 500, h: 470, center: 0x1200bcd4, edge: 0x00000000}
])

; Muted Theme - Subtle
CreatePALBackground("muted", 640, 480, 100, [
    {x: -80, y: -120, w: 480, h: 450, center: 0x0600bcd4, edge: 0x00000000},
    {x: -40, y: -90, w: 500, h: 470, center: 0x0500bcd4, edge: 0x00000000},
    {x: 0, y: -60, w: 480, h: 450, center: 0x0700bcd4, edge: 0x00000000},
    {x: -50, y: -30, w: 460, h: 430, center: 0x0500bcd4, edge: 0x00000000},
    {x: 30, y: -10, w: 450, h: 420, center: 0x0600bcd4, edge: 0x00000000},
    {x: 256, y: -80, w: 550, h: 520, center: 0x0abb82dc, edge: 0x00000000},
    {x: 307, y: -50, w: 580, h: 550, center: 0x09bb82dc, edge: 0x00000000},
    {x: 282, y: -10, w: 560, h: 530, center: 0x0bbb82dc, edge: 0x00000000},
    {x: 333, y: 30, w: 540, h: 510, center: 0x08bb82dc, edge: 0x00000000},
    {x: 307, y: 70, w: 520, h: 490, center: 0x0abb82dc, edge: 0x00000000},
    {x: 128, y: 0, w: 420, h: 400, center: 0x08663399, edge: 0x00000000},
    {x: 160, y: 19, w: 440, h: 420, center: 0x07663399, edge: 0x00000000},
    {x: 179, y: 38, w: 420, h: 400, center: 0x09663399, edge: 0x00000000},
    {x: 147, y: 58, w: 400, h: 380, center: 0x08663399, edge: 0x00000000},
    {x: -100, y: 144, w: 540, h: 510, center: 0x07ff5050, edge: 0x00000000},
    {x: -70, y: 173, w: 560, h: 530, center: 0x06ff5050, edge: 0x00000000},
    {x: -40, y: 202, w: 550, h: 520, center: 0x08ff5050, edge: 0x00000000},
    {x: -55, y: 230, w: 530, h: 500, center: 0x06ff5050, edge: 0x00000000},
    {x: -10, y: 192, w: 520, h: 490, center: 0x07ff5050, edge: 0x00000000},
    {x: 192, y: 192, w: 520, h: 490, center: 0x0cbb82dc, edge: 0x00000000},
    {x: 243, y: 221, w: 540, h: 510, center: 0x0bbb82dc, edge: 0x00000000},
    {x: 218, y: 250, w: 530, h: 500, center: 0x0dbb82dc, edge: 0x00000000},
    {x: 269, y: 230, w: 510, h: 480, center: 0x0abb82dc, edge: 0x00000000},
    {x: 230, y: 269, w: 500, h: 470, center: 0x0cbb82dc, edge: 0x00000000},
    {x: 320, y: 278, w: 520, h: 490, center: 0x0700bcd4, edge: 0x00000000},
    {x: 358, y: 302, w: 540, h: 510, center: 0x0600bcd4, edge: 0x00000000},
    {x: 339, y: 326, w: 530, h: 500, center: 0x0800bcd4, edge: 0x00000000},
    {x: 384, y: 312, w: 510, h: 480, center: 0x0500bcd4, edge: 0x00000000},
    {x: 371, y: 346, w: 500, h: 470, center: 0x0700bcd4, edge: 0x00000000}
])

; Alternate Theme - Warm
CreatePALBackground("alternate", 640, 480, 100, [
    {x: -80, y: -120, w: 480, h: 450, center: 0x0cff8c00, edge: 0x00000000},
    {x: -40, y: -90, w: 500, h: 470, center: 0x0bff8c00, edge: 0x00000000},
    {x: 0, y: -60, w: 480, h: 450, center: 0x0dff8c00, edge: 0x00000000},
    {x: -50, y: -30, w: 460, h: 430, center: 0x0aff8c00, edge: 0x00000000},
    {x: 30, y: -10, w: 450, h: 420, center: 0x0bff8c00, edge: 0x00000000},
    {x: 256, y: -80, w: 550, h: 520, center: 0x18ffd700, edge: 0x00000000},
    {x: 307, y: -50, w: 580, h: 550, center: 0x16ffd700, edge: 0x00000000},
    {x: 282, y: -10, w: 560, h: 530, center: 0x1affd700, edge: 0x00000000},
    {x: 333, y: 30, w: 540, h: 510, center: 0x15ffd700, edge: 0x00000000},
    {x: 307, y: 70, w: 520, h: 490, center: 0x17ffd700, edge: 0x00000000},
    {x: 128, y: 0, w: 420, h: 400, center: 0x15cc6600, edge: 0x00000000},
    {x: 160, y: 19, w: 440, h: 420, center: 0x13cc6600, edge: 0x00000000},
    {x: 179, y: 38, w: 420, h: 400, center: 0x17cc6600, edge: 0x00000000},
    {x: 147, y: 58, w: 400, h: 380, center: 0x14cc6600, edge: 0x00000000},
    {x: -100, y: 144, w: 540, h: 510, center: 0x12ff4500, edge: 0x00000000},
    {x: -70, y: 173, w: 560, h: 530, center: 0x11ff4500, edge: 0x00000000},
    {x: -40, y: 202, w: 550, h: 520, center: 0x14ff4500, edge: 0x00000000},
    {x: -55, y: 230, w: 530, h: 500, center: 0x10ff4500, edge: 0x00000000},
    {x: -10, y: 192, w: 520, h: 490, center: 0x12ff4500, edge: 0x00000000},
    {x: 192, y: 192, w: 520, h: 490, center: 0x1affa500, edge: 0x00000000},
    {x: 243, y: 221, w: 540, h: 510, center: 0x18ffa500, edge: 0x00000000},
    {x: 218, y: 250, w: 530, h: 500, center: 0x1cffa500, edge: 0x00000000},
    {x: 269, y: 230, w: 510, h: 480, center: 0x17ffa500, edge: 0x00000000},
    {x: 230, y: 269, w: 500, h: 470, center: 0x19ffa500, edge: 0x00000000},
    {x: 320, y: 278, w: 520, h: 490, center: 0x12ff6347, edge: 0x00000000},
    {x: 358, y: 302, w: 540, h: 510, center: 0x11ff6347, edge: 0x00000000},
    {x: 339, y: 326, w: 530, h: 500, center: 0x14ff6347, edge: 0x00000000},
    {x: 384, y: 312, w: 510, h: 480, center: 0x10ff6347, edge: 0x00000000},
    {x: 371, y: 346, w: 500, h: 470, center: 0x12ff6347, edge: 0x00000000}
])

Gdip_Shutdown(pToken)

MsgBox("✓ All 3 PAL backgrounds captured!`n`nFiles created in: ui\images\`n`n" .
       "- pal-bg-standard.png`n" .
       "- pal-bg-muted.png`n" .
       "- pal-bg-alternate.png", "Capture Complete", 64)

ExitApp()

CreatePALBackground(name, width, height, blurAmount, blobs) {
    global pToken
    
    OutputDebug("Creating " . name . " background...")
    
    ; Create bitmap
    pBitmap := Gdip_CreateBitmap(width, height)
    G := Gdip_GraphicsFromImage(pBitmap)
    Gdip_SetSmoothingMode(G, 4)
    
    ; Fill base color
    pBaseBrush := Gdip_BrushCreateSolid(0xFF3c3f48)
    Gdip_FillRectangle(G, pBaseBrush, 0, 0, width, height)
    Gdip_DeleteBrush(pBaseBrush)
    
    ; Create blobs
    for index, blob in blobs {
        CreateRadialBlob(G, blob.x, blob.y, blob.w, blob.h, blob.center, blob.edge)
    }
    
    ; Apply blur
    Gdip_DeleteGraphics(G)
    Gdip_BlurBitmap(pBitmap, blurAmount)
    
    ; Save PNG
    pngPath := A_ScriptDir . "\ui\images\pal-bg-" . name . ".png"
    result := Gdip_SaveBitmapToFile(pBitmap, pngPath)
    Gdip_DisposeImage(pBitmap)
    
    if (result = 0) {
        OutputDebug("✓ Saved: " . pngPath)
    } else {
        OutputDebug("✗ FAILED to save: " . pngPath . " (error: " . result . ")")
    }
}

CreateRadialBlob(G, x, y, w, h, centerColor, edgeColor) {
    pPath := Gdip_CreatePath()
    Gdip_AddPathEllipse(pPath, x, y, w, h)
    
    DllCall("Gdiplus.dll\GdipCreatePathGradientFromPath", "Ptr", pPath, "PtrP", &pBrush := 0)
    
    POINT := Buffer(8)
    NumPut("Float", x + w/2, "Float", y + h/2, POINT, 0)
    DllCall("Gdiplus.dll\GdipSetPathGradientCenterPoint", "Ptr", pBrush, "Ptr", POINT)
    
    DllCall("Gdiplus.dll\GdipSetPathGradientCenterColor", "Ptr", pBrush, "UInt", centerColor)
    
    COLOR := Buffer(4)
    NumPut("UInt", edgeColor, COLOR, 0)
    COLORS := 1
    DllCall("Gdiplus.dll\GdipSetPathGradientSurroundColorsWithCount", "Ptr", pBrush, "Ptr", COLOR, "IntP", &COLORS)
    
    Gdip_FillPath(G, pBrush, pPath)
    Gdip_DeleteBrush(pBrush)
    Gdip_DeletePath(pPath)
}

