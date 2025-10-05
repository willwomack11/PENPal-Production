; PAL Action: Smile
; Purpose: Show a random joke to lighten the mood
; Required function: ExecutePALAction()

#Requires AutoHotkey v2.0

; This function is called by PALSearch when user selects this action
ExecutePALAction() {
    ; Each joke is [setup, punchline] for better formatting
    jokes := [
        ["Why do programmers prefer dark mode?", "Because light attracts bugs! 🐛"],
        ["I asked my circuits for a joke.", "They said: Error 404 - Humor not found. 🤖"],
        ["What's a robot's favorite snack?", "Microchips! 🍪"],
        ["Why did the developer go broke?", "Because they used up all their cache. 💸"],
        ["There are 10 kinds of people in this world.", "Those who understand binary and those who don't. 😄"],
        ["Why do Java developers wear glasses?", "Because they don't C#! 👓"],
        ["How many programmers does it take to change a light bulb?", "None, that's a hardware problem! 💡"],
        ["What do you call 8 hobbits?", "A hobbyte! 🧙‍♂️"],
        ["Why do programmers always mix up Halloween and Christmas?", "Because Oct 31 = Dec 25! 🎃🎄"],
        ["What's a programmer's favorite exercise?", "Running scripts and catching exceptions! 🏃‍♂️"],
        ["Why did the programmer quit their job?", "They didn't get arrays! 💼"],
        ["What do you call a programmer from Finland?", "Nerdic! 🇫🇮"],
        ["How do you comfort a JavaScript bug?", "You console it! 🎮"],
        ["Why was the function feeling depressed?", "Because it had no return value! 😢"],
        ["What's a programmer's favorite song?", "Hello World by Adele! 🎵"],
        ["Why do Python programmers prefer snake case?", "Because they can't C! 🐍"],
        ["What did the router say to the doctor?", "It hurts when IP! 🏥"],
        ["Why did the computer show up to work late?", "It had a hard drive! 💾"],
        ["What's the object-oriented way to become wealthy?", "Inheritance! 💰"],
        ["Why do programmers hate nature?", "Too many bugs and not enough documentation! 🌳"],
        ["What did the Java code say to the C code?", "You've got no class! 📚"],
        ["Why did the developer stay calm during the outage?", "They had exception handling! 🧘"],
        ["What do you call a programmer who doesn't comment their code?", "A monster! 👹"]
    ]
    
    ; Track which jokes have been shown to avoid immediate repeats
    shownJokes := []
    
    ; Keep showing jokes until user says yes
    loop {
        ; Pick random joke (avoid immediate repeats if possible)
        attempts := 0
        loop {
            randomIndex := Random(1, jokes.Length)
            ; If we've shown all jokes or haven't shown this one recently, use it
            if (shownJokes.Length >= jokes.Length || !HasValue(shownJokes, randomIndex) || attempts > 10) {
                break
            }
            attempts++
        }
        
        jokeData := jokes[randomIndex]
        shownJokes.Push(randomIndex)
        
        ; Keep only last 5 shown jokes in history
        if (shownJokes.Length > 5) {
            shownJokes.RemoveAt(1)
        }
        
        ; Show joke in custom GUI
        result := ShowJoke(jokeData[1], jokeData[2])
        
        ; If they said yes, success!
        if (result = "Yes") {
            ShowMessage("Success", "Glad I could help! 😊`n`n*happy beeps*")
            break
        }
        
        ; They said no, show encouraging message and loop
        ShowMessage("Trying Again", "I'll try harder! 😤`n`n*determined beeps*")
    }
    
    return true  ; Success
}

; Show a joke in a nice custom GUI
ShowJoke(setup, punchline) {
    result := "No"
    
    ; Create custom GUI
    jokeGui := Gui("+AlwaysOnTop -MinimizeBox", "PAL Says Hi! 🤖")
    jokeGui.SetFont("s13", "Segoe UI")
    jokeGui.BackColor := "F5F5F5"
    jokeGui.MarginX := 30
    jokeGui.MarginY := 25
    
    ; Setup text
    jokeGui.SetFont("s14 w400", "Segoe UI")
    jokeGui.Add("Text", "w500 Center c333333", setup)
    
    ; Spacing
    jokeGui.Add("Text", "w500 h15")
    
    ; Punchline text
    jokeGui.SetFont("s15 w600", "Segoe UI")
    jokeGui.Add("Text", "w500 Center c1a5490", punchline)
    
    ; Spacing before question
    jokeGui.Add("Text", "w500 h25")
    
    ; Question text
    jokeGui.SetFont("s12 w400", "Segoe UI")
    jokeGui.Add("Text", "w500 Center c666666", "Was that funny?")
    
    ; Spacing before buttons
    jokeGui.Add("Text", "w500 h20")
    
    ; Buttons
    jokeGui.SetFont("s11 w500", "Segoe UI")
    yesBtn := jokeGui.Add("Button", "w120 h40 x140 Default", "😊 Yes!")
    noBtn := jokeGui.Add("Button", "w120 h40 x280", "😅 No")
    
    ; Button handlers
    yesBtn.OnEvent("Click", (*) => (result := "Yes", jokeGui.Destroy()))
    noBtn.OnEvent("Click", (*) => (result := "No", jokeGui.Destroy()))
    
    ; Center and show
    jokeGui.Show()
    WinWaitClose("ahk_id " jokeGui.Hwnd)
    
    return result
}

; Show a message in a custom GUI
ShowMessage(title, message) {
    msgGui := Gui("+AlwaysOnTop -MinimizeBox", "PAL - " . title)
    msgGui.SetFont("s13", "Segoe UI")
    msgGui.BackColor := "F5F5F5"
    msgGui.MarginX := 40
    msgGui.MarginY := 30
    
    ; Message text
    msgGui.SetFont("s14 w500", "Segoe UI")
    msgGui.Add("Text", "w400 Center c333333", message)
    
    ; Spacing
    msgGui.Add("Text", "w400 h20")
    
    ; OK button
    msgGui.SetFont("s11 w500", "Segoe UI")
    okBtn := msgGui.Add("Button", "w120 h40 x180 Default", "OK")
    okBtn.OnEvent("Click", (*) => msgGui.Destroy())
    
    ; Center and show
    msgGui.Show()
    
    ; Auto-close after 2 seconds
    SetTimer(() => (WinExist("ahk_id " msgGui.Hwnd) ? msgGui.Destroy() : 0), -2000)
}

; Helper function to check if array contains value
HasValue(arr, val) {
    for item in arr {
        if (item = val)
            return true
    }
    return false
}

; Execute the action
ExecutePALAction()
