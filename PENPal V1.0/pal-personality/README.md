# PAL GUI Template Library

**Complete themed GUI library for creating beautiful PAL Actions with consistent styling**

---

## 📋 Overview

The PAL GUI Template Library provides a complete set of themed GUI components based on the PALSearch design. All elements feature:
- **Background gradient blobs** (Cyan, Purple, Pink/Red or customizable)
- **Smooth gradient accent lines**
- **Dark theme styling**
- **Windows 11 effects** (rounded corners, Acrylic blur)
- **Automatic layout management**

---

## 🎨 Available Themes

### 1. **Standard** (Default)
- **Colors**: Vibrant Cyan → Purple → Pink/Red
- **Use case**: Eye-catching, modern interfaces
- **Blob opacity**: High (0x30-0x50)

### 2. **Muted**
- **Colors**: Same palette, subtle opacity
- **Use case**: Professional, conservative interfaces
- **Blob opacity**: Low (0x10-0x20)

### 3. **Alternate**
- **Colors**: Warm Orange → Gold → Red
- **Use case**: Alternative warm color scheme
- **Blob opacity**: High (0x30-0x50)

---

## 🚀 Quick Start

### Basic Usage

```ahk
#Requires AutoHotkey v2.0
#Include ..\pal-personality\PAL GUI Template.ahk

; Create a styled GUI
myGui := PALSearchGUI("My PAL Action", 640, 480, "Standard")

; Add controls
myGui.AddText("Welcome!", 30, 14)
myGui.AddEdit("Enter text...")
myGui.AddButton("Click Me", (*) => MsgBox("Hello!"), "primary")

; Show the GUI
myGui.Show()
```

---

## 📦 Available Components

### Text & Layout
```ahk
; Add text label
myGui.AddText("Label text", x := 30, fontSize := 10, muted := false, width := 580)

; Add horizontal divider
myGui.AddDivider(x := 30, width := 580)

; Add vertical spacing
myGui.AddSpace(height := 20)

; Add group box
myGui.AddGroupBox("Group Title", x := 30, y := 0, width := 580, height := 100)
```

### Input Controls
```ahk
; Text input
edit := myGui.AddEdit("Placeholder text", x := 30, width := 580, height := 46)

; Checkbox
checkbox := myGui.AddCheckbox("Enable feature", checked := false, x := 30)

; Radio buttons (first in group doesn't specify group name)
radio1 := myGui.AddRadio("Option A", checked := true, x := 30, group := "")
radio2 := myGui.AddRadio("Option B", checked := false, x := 30, group := "group1")

; Dropdown list
dropdown := myGui.AddDropDown(["Item 1", "Item 2", "Item 3"], selected := 1, x := 30, width := 580)

; Slider
slider := myGui.AddSlider(x := 30, width := 580, min := 0, max := 100, value := 50)

; Hotkey input
hotkey := myGui.AddHotkey(x := 30, width := 580)

; Date/Time picker
datetime := myGui.AddDateTime(x := 30, width := 580, format := "LongDate")

; Month calendar
monthcal := myGui.AddMonthCal(x := 30)
```

### Buttons
```ahk
; Button with callback
myGui.AddButton("Button Text", callback, style := "primary", x := 30, width := 150, height := 42)

; Available styles:
; - "primary"  : Cyan (theme primary color)
; - "success"  : Green
; - "danger"   : Red
; - "ghost"    : Gray/transparent
```

### Lists & Displays
```ahk
; ListView
lv := myGui.AddListView(["Col1", "Col2", "Col3"], x := 30, width := 580, height := 200)
lv.Add("", "Row1Col1", "Row1Col2", "Row1Col3")

; Progress bar
progress := myGui.AddProgress(x := 30, width := 580, height := 30, value := 50)

; Tab control
tab := myGui.AddTab(["Tab 1", "Tab 2", "Tab 3"], x := 30, width := 580, height := 300)
```

---

## 🎯 Complete Example

See `PalAction - Example Styled.ahk` for a full working example:

```ahk
#Include ..\pal-personality\PAL GUI Template.ahk

PalActionMain() {
    gui := PALSearchGUI("My Action", 600, 500, "Standard")
    
    gui.AddText("✨ My Cool PAL Action", 30, 16)
    
    gui.AddDivider()
    
    gui.AddText("Enter your name:", 30, 11)
    nameEdit := gui.AddEdit("John Doe")
    
    gui.AddButton("Submit", (*) => ProcessForm(nameEdit.Value), "primary")
    
    gui.Show()
}

ProcessForm(name) {
    MsgBox("Hello, " . name . "!", "Welcome")
}

PalActionMain()
```

---

## 🎨 Theme Customization

To add your own theme, edit `PALSearchThemes` class in the template:

```ahk
class PALSearchThemes {
    static MyCustomTheme := {
        name: "MyCustom",
        
        ; Core colors
        bg: 0x3c3f48,
        titleBar: 0x3d4049,
        searchBox: 0x4a5055,
        listBg: 0x2e3139,
        
        ; Gradient colors
        gradientCyan: 0x00ff00,      ; Your color 1
        gradientPurple: 0x00aa00,    ; Your color 2
        gradientPink: 0x005500,      ; Your color 3
        
        ; Button colors
        buttonPrimary: 0x00ff00,
        buttonSuccess: 0x10b981,
        buttonDanger: 0xff5050,
        buttonGhost: 0x4a4f5a,
        
        ; Blobs array
        blobs: [
            {x: -5, y: -60, w: 420, h: 380, center: 0x3000ff00, edge: 0x00000000},
            ; ... more blobs
        ],
        
        ; Effects
        rounded: 12,
        useAcrylic: true,
        useBlobs: true,
        blurAmount: 70
    }
}
```

Then use: `PALSearchGUI("Title", 640, 480, "MyCustom")`

---

## 💡 Tips & Best Practices

### Layout Management
- The library uses automatic Y-positioning via `currentY`
- To place controls side-by-side, manipulate `currentY`:
  ```ahk
  gui.AddButton("Button 1", callback, "primary", 30, 150)
  gui.currentY -= 54  ; Move Y back up
  gui.AddButton("Button 2", callback, "success", 195, 150)
  ```

### Spacing
- Use `AddSpace()` for consistent vertical spacing
- Use `AddDivider()` to separate sections visually

### Control Width
- Default controls are 580px wide (good for 640px window with 30px margins)
- Adjust widths for your window size: `windowWidth - 60` (30px margins each side)

### Theme Selection
- Use `"Standard"` for most PAL Actions (vibrant, engaging)
- Use `"Muted"` for professional/business contexts
- Use `"Alternate"` for variety or warm-themed actions

### Window Sizing
- Recommended minimum: 640x480
- Template demo: 680x1000 (shows many controls)
- Adjust based on your content needs

---

## 📁 Files

- **PAL GUI Template.ahk** - Main template library (include this)
- **PalAction - Example Styled.ahk** - Complete working example
- **README.md** - This documentation

---

## 🔧 Dependencies

Required libraries (automatically included):
- `GuiEnhancerKit.ahk` - Window styling enhancements
- `Gdip_All.ahk` - GDI+ graphics for rounded controls and blobs

These are already in the `libs` folder and will be included automatically.

---

## 📝 Notes

- All GUIs are **always-on-top** by default
- Windows 11 effects (Acrylic, rounded corners) require Windows 11 Build 22000+
- GDI+ startup/shutdown is handled automatically
- Dark theme is applied to all system controls (scrollbars, headers, etc.)

---

## ✨ Example Gallery

Run the template directly to see all components:
```bash
AutoHotkey "PAL GUI Template.ahk"
```

This shows:
- All three themes with live switcher
- All control types styled and functional
- Complete working examples

---

**Created for PENPal PAL Actions - Make beautiful, consistent GUIs effortlessly!**