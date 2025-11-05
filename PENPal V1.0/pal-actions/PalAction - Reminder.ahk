; PAL Action: Reminder
; Purpose: Task timer and reminder system with warnings
; Required function: ExecutePALAction()

#Requires AutoHotkey v2.0
#Include ..\pal-personality\PAL GUI Template.ahk

; Global task storage
global reminderTasks := Map()
global nextTaskId := 1
global reminderGui := ""
global taskRowMap := Map()  ; Maps row numbers to task IDs

; This function is called by PALSearch when user selects this action
ExecutePALAction() {
    ShowReminderApp()
    return true
}

; Main reminder application
ShowReminderApp() {
    global reminderGui, reminderTasks, nextTaskId
    
    ; Create PAL-themed GUI with Muted theme - taller to prevent cutoffs
    reminderGui := PALSearchGUI("PAL Reminder & Timer 🔔", 700, 620, "Muted")
    
    ; Header section - more compact with explicit heights
    reminderGui.AddSpace(5)
    headerLabel := reminderGui.gui.Add("Text", "x40 y" . reminderGui.currentY . " w620 h28 BackgroundTrans cWhite", "Stay on track with PAL! ⏰")
    headerLabel.SetFont("s13 w600", "Segoe UI")
    reminderGui.currentY += 28
    
    reminderGui.AddSpace(3)
    subtitleLabel := reminderGui.gui.Add("Text", "x40 y" . reminderGui.currentY . " w620 h22 BackgroundTrans c" . Format("{:06x}", PALSearchThemes.Muted.textMuted), "Set timers and get alerts when time is running out!")
    subtitleLabel.SetFont("s9", "Segoe UI")
    reminderGui.currentY += 22
    
    reminderGui.AddDivider(40, 620)
    reminderGui.AddSpace(5)
    
    ; Add task section - with proper heights
    addSectionLabel := reminderGui.gui.Add("Text", "x40 y" . reminderGui.currentY . " w620 h24 BackgroundTrans cWhite", "➕ Add New Task")
    addSectionLabel.SetFont("s11 w600", "Segoe UI")
    reminderGui.currentY += 24
    
    reminderGui.AddSpace(5)
    
    ; Task name input with label
    currentY := reminderGui.currentY
    taskNameLabel := reminderGui.gui.Add("Text", "x40 y" . currentY . " w90 h22 BackgroundTrans c" . Format("{:06x}", PALSearchThemes.Muted.textMuted), "Task Name:")
    taskNameLabel.SetFont("s10", "Segoe UI")
    
    taskNameEdit := reminderGui.gui.Add("Edit", "x135 y" . currentY . " w525 h32 BackgroundFFFFFF c000000", "What do you need to do?")
    taskNameEdit.SetFont("s10", "Segoe UI")
    reminderGui.currentY += 37
    
    reminderGui.AddSpace(5)
    
    ; Time inputs - Hours and Minutes side by side
    currentY := reminderGui.currentY
    hoursLabel := reminderGui.gui.Add("Text", "x40 y" . (currentY + 5) . " w50 h22 BackgroundTrans cWhite", "Hours:")
    hoursLabel.SetFont("s10", "Segoe UI")
    
    hoursEdit := reminderGui.gui.Add("Edit", "x95 y" . currentY . " w60 h32 BackgroundFFFFFF c000000 Number", "0")
    hoursEdit.SetFont("s10", "Segoe UI")
    
    minutesLabel := reminderGui.gui.Add("Text", "x170 y" . (currentY + 5) . " w60 h22 BackgroundTrans cWhite", "Minutes:")
    minutesLabel.SetFont("s10", "Segoe UI")
    
    minutesEdit := reminderGui.gui.Add("Edit", "x235 y" . currentY . " w60 h32 BackgroundFFFFFF c000000 Number", "15")
    minutesEdit.SetFont("s10", "Segoe UI")
    
    reminderGui.currentY += 37
    reminderGui.AddSpace(5)
    
    ; Add task button
    addBtn := reminderGui.AddButton("➕ Add Task", (*) => AddTask(taskNameEdit, hoursEdit, minutesEdit), "success", 40, 180, 38)
    
    reminderGui.AddDivider(40, 620)
    reminderGui.AddSpace(5)
    
    ; Active tasks section with proper height
    tasksLabel := reminderGui.gui.Add("Text", "x40 y" . reminderGui.currentY . " w620 h24 BackgroundTrans cWhite", "📋 Your Tasks")
    tasksLabel.SetFont("s11 w600", "Segoe UI")
    reminderGui.currentY += 24
    
    ; Tasks list container (scrollable area)
    global tasksContainer
    tasksContainer := reminderGui.gui.Add("ListView", "x40 y" . reminderGui.currentY . " w620 h220 Background2e3139 cWhite", ["Task", "Time Left", "Status"])
    tasksContainer.SetFont("s10", "Segoe UI")
    
    ; Set column widths
    tasksContainer.ModifyCol(1, 340)  ; Task name - wider
    tasksContainer.ModifyCol(2, 140)  ; Time left
    tasksContainer.ModifyCol(3, 120)  ; Status
    
    ; Style the ListView
    StyleTaskList(tasksContainer)
    
    ; Context menu for tasks - use row click event
    tasksContainer.OnEvent("DoubleClick", (*) => EditSelectedTask())
    tasksContainer.OnEvent("ContextMenu", TaskContextMenu)
    
    reminderGui.currentY += 225
    reminderGui.AddSpace(10)
    
    ; Action buttons for selected task
    completeBtn := reminderGui.AddButton("✓ Complete", (*) => CompleteSelectedTask(), "success", 40, 150, 38)
    reminderGui.currentY -= 50
    deleteBtn := reminderGui.AddButton("🗑️ Delete", (*) => DeleteSelectedTask(), "danger", 205, 150, 38)
    reminderGui.currentY -= 50
    editBtn := reminderGui.AddButton("✏️ Edit", (*) => EditSelectedTask(), "primary", 370, 150, 38)
    
    reminderGui.currentY += 50
    reminderGui.AddSpace(8)
    
    ; Info text with proper height
    infoLabel := reminderGui.gui.Add("Text", "x40 y" . reminderGui.currentY . " w620 h22 BackgroundTrans c" . Format("{:06x}", PALSearchThemes.Muted.textMuted), "💡 Double-click to edit, right-click for menu, or use buttons above")
    infoLabel.SetFont("s9", "Segoe UI")
    reminderGui.currentY += 22
    
    ; Add visible close button
    closeBtn := reminderGui.gui.Add("Text", "x648 y12 w40 h40 BackgroundTrans cWhite Center +0x200", "✕")
    closeBtn.SetFont("s18 w700", "Segoe UI")
    closeBtn.OnEvent("Click", (*) => CloseReminderApp())
    
    ; Handle window close events
    reminderGui.gui.OnEvent("Close", (*) => CloseReminderApp())
    reminderGui.gui.OnEvent("Escape", (*) => CloseReminderApp())
    
    ; Show GUI
    reminderGui.Show()
    
    ; Start update timer (updates every second)
    SetTimer(UpdateAllTasks, 1000)
}

; Context menu handler for tasks
TaskContextMenu(ctrl, item, isRightClick, x, y) {
    global tasksContainer, taskRowMap
    
    ; Get selected row
    rowNum := tasksContainer.GetNext(0)
    if (!rowNum || rowNum = 0)
        return
    
    ; Get task ID from map
    if (!taskRowMap.Has(rowNum))
        return
    
    taskId := taskRowMap[rowNum]
    
    ; Create context menu
    contextMenu := Menu()
    contextMenu.Add("✓ Mark Complete", (*) => MarkTaskComplete(taskId))
    contextMenu.Add("✏️ Edit Task", (*) => EditTask(taskId))
    contextMenu.Add()  ; Separator
    contextMenu.Add("🗑️ Delete Task", (*) => DeleteTask(taskId))
    
    ; Show menu at cursor
    contextMenu.Show()
}

; Add a new task
AddTask(taskNameEdit, hoursEdit, minutesEdit) {
    global reminderTasks, nextTaskId, tasksContainer
    
    taskName := Trim(taskNameEdit.Value)
    hours := hoursEdit.Value != "" ? Number(hoursEdit.Value) : 0
    minutes := minutesEdit.Value != "" ? Number(minutesEdit.Value) : 0
    
    ; Validation
    if (taskName = "" || taskName = "What do you need to do?") {
        MsgBox("Please enter a task name!", "PAL Reminder", "Icon!")
        return
    }
    
    if (hours = 0 && minutes = 0) {
        MsgBox("Please set a time greater than 0!", "PAL Reminder", "Icon!")
        return
    }
    
    ; Calculate total seconds
    totalSeconds := (hours * 3600) + (minutes * 60)
    
    ; Create task object
    task := Map(
        "id", nextTaskId,
        "name", taskName,
        "totalSeconds", totalSeconds,
        "remainingSeconds", totalSeconds,
        "status", "Active",
        "warned30", false,
        "warned5", false,
        "warned0", false,
        "startTime", A_TickCount
    )
    
    ; Add to storage
    reminderTasks[nextTaskId] := task
    nextTaskId++
    
    ; Add to ListView
    RefreshTaskList()
    
    ; Clear inputs
    taskNameEdit.Value := "What do you need to do?"
    hoursEdit.Value := "0"
    minutesEdit.Value := "15"
    
    ; Play confirmation sound
    SoundBeep(800, 100)
}

; Refresh the task list display
RefreshTaskList() {
    global tasksContainer, reminderTasks, taskRowMap
    
    ; Clear and rebuild
    tasksContainer.Delete()
    taskRowMap := Map()  ; Clear the row map
    
    rowNum := 1
    for taskId, task in reminderTasks {
        timeLeft := FormatTimeLeft(task["remainingSeconds"])
        status := task["status"]
        
        ; Add row
        rowIndex := tasksContainer.Add("", task["name"], timeLeft, status)
        
        ; Map row number to task ID
        taskRowMap[rowIndex] := taskId
        rowNum++
    }
}

; Update all active tasks (called every second)
UpdateAllTasks() {
    global reminderTasks, tasksContainer
    
    if (!reminderTasks || reminderTasks.Count = 0)
        return
    
    for taskId, task in reminderTasks {
        if (task["status"] = "✓ Completed")
            continue
        
        ; Decrease remaining time
        task["remainingSeconds"] := task["remainingSeconds"] - 1
        
        ; Check for warnings
        minutes := task["remainingSeconds"] / 60
        
        ; 30 minute warning
        if (minutes <= 30 && minutes > 29.5 && !task["warned30"]) {
            task["warned30"] := true
            ShowWarning(task["name"], "30 minutes remaining")
        }
        
        ; 5 minute warning
        if (minutes <= 5 && minutes > 4.5 && !task["warned5"]) {
            task["warned5"] := true
            ShowWarning(task["name"], "5 minutes remaining")
        }
        
        ; Time's up!
        if (task["remainingSeconds"] <= 0 && !task["warned0"]) {
            task["warned0"] := true
            task["status"] := "⏰ Time's Up!"
            task["remainingSeconds"] := 0
            ShowTimeUpAlert(task["name"])
        }
    }
    
    ; Refresh display
    RefreshTaskList()
}

; Format seconds into readable time
FormatTimeLeft(seconds) {
    if (seconds <= 0)
        return "Time's Up!"
    
    hours := Floor(seconds / 3600)
    minutes := Floor(Mod(seconds, 3600) / 60)
    secs := Mod(seconds, 60)
    
    if (hours > 0)
        return Format("{}h {}m {}s", hours, minutes, secs)
    else if (minutes > 0)
        return Format("{}m {}s", minutes, secs)
    else
        return Format("{}s", secs)
}

; Show warning notification
ShowWarning(taskName, warningText) {
    ; Visual warning
    TrayTip(taskName, warningText, "Iconi Mute")
    
    ; Audio warning (3 beeps)
    SoundBeep(1000, 200)
    Sleep(100)
    SoundBeep(1000, 200)
    Sleep(100)
    SoundBeep(1000, 200)
}

; Show time's up alert
ShowTimeUpAlert(taskName) {
    ; Visual alert
    TrayTip(taskName, "Time is up! ⏰", "Icon!")
    
    ; Audio alert (5 beeps)
    Loop 5 {
        SoundBeep(1200, 300)
        Sleep(150)
    }
    
    ; Flash the window if minimized
    global reminderGui
    if (reminderGui && reminderGui.gui) {
        try {
            WinActivate("ahk_id " . reminderGui.gui.Hwnd)
        }
    }
}

; Complete selected task (button click)
CompleteSelectedTask() {
    global tasksContainer, taskRowMap
    
    rowNum := tasksContainer.GetNext(0)
    if (!rowNum || rowNum = 0) {
        MsgBox("Please select a task first!", "PAL Reminder", "Icon!")
        return
    }
    
    ; Get task ID from map
    if (!taskRowMap.Has(rowNum))
        return
    
    taskId := taskRowMap[rowNum]
    MarkTaskComplete(taskId)
}

; Delete selected task (button click)
DeleteSelectedTask() {
    global tasksContainer, taskRowMap
    
    rowNum := tasksContainer.GetNext(0)
    if (!rowNum || rowNum = 0) {
        MsgBox("Please select a task first!", "PAL Reminder", "Icon!")
        return
    }
    
    ; Get task ID from map
    if (!taskRowMap.Has(rowNum))
        return
    
    taskId := taskRowMap[rowNum]
    DeleteTask(taskId)
}

; Edit selected task (double-click)
EditSelectedTask() {
    global tasksContainer, taskRowMap
    
    rowNum := tasksContainer.GetNext(0)
    if (!rowNum || rowNum = 0)
        return
    
    ; Get task ID from map
    if (!taskRowMap.Has(rowNum))
        return
    
    taskId := taskRowMap[rowNum]
    EditTask(taskId)
}

; Edit a task
EditTask(taskId) {
    global reminderTasks
    
    if (!reminderTasks.Has(taskId))
        return
    
    task := reminderTasks[taskId]
    
    ; Create edit dialog - taller to prevent cutoffs
    editGui := PALSearchGUI("Edit Task", 520, 280, "Muted")
    
    editGui.AddSpace(15)
    
    ; Task name with proper heights
    currentY := editGui.currentY
    nameLabel := editGui.gui.Add("Text", "x40 y" . (currentY + 5) . " w100 h22 BackgroundTrans c" . Format("{:06x}", PALSearchThemes.Muted.textMuted), "Task Name:")
    nameLabel.SetFont("s10", "Segoe UI")
    
    nameEdit := editGui.gui.Add("Edit", "x150 y" . currentY . " w330 h32 BackgroundFFFFFF c000000", task["name"])
    nameEdit.SetFont("s10", "Segoe UI")
    editGui.currentY += 37
    
    editGui.AddSpace(10)
    
    ; Add time with proper heights
    currentY := editGui.currentY
    timeLabel := editGui.gui.Add("Text", "x40 y" . (currentY + 5) . " w100 h22 BackgroundTrans c" . Format("{:06x}", PALSearchThemes.Muted.textMuted), "Add Minutes:")
    timeLabel.SetFont("s10", "Segoe UI")
    
    addTimeEdit := editGui.gui.Add("Edit", "x150 y" . currentY . " w100 h32 BackgroundFFFFFF c000000 Number", "0")
    addTimeEdit.SetFont("s10", "Segoe UI")
    editGui.currentY += 37
    
    editGui.AddSpace(20)
    
    ; Save, Delete, and Cancel buttons - three in a row
    saveBtn := editGui.AddButton("💾 Save", (*) => SaveTaskEdit(taskId, nameEdit, addTimeEdit, editGui), "success", 40, 130, 38)
    editGui.currentY -= 50
    deleteBtn := editGui.AddButton("🗑️ Delete", (*) => (editGui.gui.Destroy(), DeleteTask(taskId)), "danger", 185, 130, 38)
    editGui.currentY -= 50
    cancelBtn := editGui.AddButton("✖ Cancel", (*) => editGui.gui.Destroy(), "ghost", 330, 130, 38)
    
    editGui.gui.OnEvent("Close", (*) => editGui.gui.Destroy())
    editGui.Show()
}

; Save task edits
SaveTaskEdit(taskId, nameEdit, addTimeEdit, editGui) {
    global reminderTasks
    
    if (!reminderTasks.Has(taskId))
        return
    
    task := reminderTasks[taskId]
    newName := Trim(nameEdit.Value)
    addMinutes := addTimeEdit.Value != "" ? Number(addTimeEdit.Value) : 0
    
    if (newName != "")
        task["name"] := newName
    
    if (addMinutes > 0)
        task["remainingSeconds"] := task["remainingSeconds"] + (addMinutes * 60)
    
    RefreshTaskList()
    editGui.gui.Destroy()
    SoundBeep(900, 100)
}

; Mark task as complete
MarkTaskComplete(taskId) {
    global reminderTasks
    
    if (!reminderTasks.Has(taskId))
        return
    
    reminderTasks[taskId]["status"] := "✓ Completed"
    reminderTasks[taskId]["remainingSeconds"] := 0
    RefreshTaskList()
    SoundBeep(1200, 150)
}

; Delete a task
DeleteTask(taskId) {
    global reminderTasks
    
    if (!reminderTasks.Has(taskId))
        return
    
    reminderTasks.Delete(taskId)
    RefreshTaskList()
    SoundBeep(600, 100)
}

; Style the task list
StyleTaskList(listView) {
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
    }
}

; Close the reminder app
CloseReminderApp() {
    global reminderGui, reminderTasks
    
    ; Check for active tasks
    activeCount := 0
    for taskId, task in reminderTasks {
        if (task["status"] = "Active" || task["status"] = "⏰ Time's Up!")
            activeCount++
    }
    
    if (activeCount > 0) {
        result := MsgBox("You have " . activeCount . " active task(s). Close anyway?", "PAL Reminder", "YesNo Icon?")
        if (result = "No")
            return
    }
    
    ; Stop the update timer
    try SetTimer(UpdateAllTasks, 0)
    
    ; Destroy GUI
    if (reminderGui && reminderGui.gui) {
        try reminderGui.gui.Destroy()
    }
    
    reminderGui := ""
}

; Execute the action when script is run directly
if (!A_IsCompiled && A_LineFile = A_ScriptFullPath) {
    ExecutePALAction()
}

