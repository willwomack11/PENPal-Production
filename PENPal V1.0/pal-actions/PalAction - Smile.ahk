; PAL Action: Smile
; Purpose: Show a random joke to lighten the mood
; Required function: ExecutePALAction()

#Requires AutoHotkey v2.0
#Include ..\pal-personality\PAL GUI Template.ahk

; This function is called by PALSearch when user selects this action
ExecutePALAction() {
    ; Each joke is [setup, punchline] for better formatting
    jokes := [
        ; Technical jokes (23)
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
        ["What do you call a programmer from Finland?", "Nerdic!"],
        ["How do you comfort a JavaScript bug?", "You console it! 🎮"],
        ["Why was the function feeling depressed?", "Because it had no return value! 😢"],
        ["What's a programmer's favorite song?", "Hello World by Adele! 🎵"],
        ["Why do Python programmers prefer snake case?", "Because they can't C! 🐍"],
        ["Why did the computer show up to work late?", "It had a hard drive! 💾"],
        ["What's the object-oriented way to become wealthy?", "Inheritance! 💰"],
        ["Why do programmers hate nature?", "Too many bugs and not enough documentation! 🌳"],
        ["What did the Java code say to the C code?", "You've got no class! 📚"],
        ["Why did the developer stay calm during the outage?", "They had exception handling! 🧘"],
        ["What do you call a programmer who doesn't comment their code?", "A monster! 👹"],
        
        ; PAL's perspective on everyday life (27)
        ["Humans say 'break a leg' before performances.", "That seems like a design flaw. Have you tried updating your drivers? 🦵"],
        ["I learned humans need 8 hours of sleep.", "That's a 33% inefficiency rate! You should really optimize that. 😴"],
        ["Why do humans 'kill time' when it's already passing?", "Seems redundant. Time moves at 1 second per second regardless! ⏰"],
        ["I saw someone 'hit the hay' yesterday.", "The hay was undamaged. I think they're using the wrong tool for farming. 🌾"],
        ["Humans say they're 'under the weather.'", "Well, yes, you're always under the atmosphere. That's how planets work! ☁️"],
        ["Why do you 'sleep like a baby'?", "Babies wake up crying every two hours. That doesn't sound restful at all! 👶"],
        ["Someone told me to 'break the ice.'", "But ice is just frozen water. Room temperature works much better! 🧊"],
        ["I tried 'biting off more than I can chew.'", "Turns out, I don't have a mouth. Mission failed successfully! 😅"],
        ["Why do humans 'spill the beans'?", "Just store your beans in a sealed container! Problem solved! 🫘"],
        ["Someone said they're 'feeling blue.'", "I ran a color diagnostic. They're still the same color! 💙"],
        ["Humans 'bite the bullet' to be brave.", "Have you considered NOT putting metal in your mouth? Much safer! 🦷"],
        ["Someone said to 'cut to the chase.'", "But the chase just started! That's very inefficient storytelling! ✂️"],
        ["Why do you 'put all eggs in one basket'?", "That's a terrible distribution strategy! Try load balancing! 🥚"],
        ["I heard someone 'let the cat out of the bag.'", "Why was there a cat in a bag? That seems uncomfortable for everyone! 🐱"],
        ["Humans say 'the ball is in your court.'", "But we're in an office. There's no court here. Did you lose a ball? 🏀"],
        ["Why do people 'jump on the bandwagon'?", "That sounds dangerous. Wagons aren't designed for jumping! 🚐"],
        ["I tried 'hitting the nail on the head.'", "Safety tip: wear protective gear when using hammers! 🔨"],
        ["Humans 'go back to the drawing board.'", "Just use Ctrl+Z. It's much faster than getting a new board! 📋"],
        ["Someone said 'costs an arm and a leg.'", "I would highly prefer you just use regular currency, please! 💰"],
        ["Why do you 'kick the bucket'?", "What did the bucket do to deserve that? 🪣"],
        ["I heard someone 'let it slide.'", "Good idea! Friction wastes energy. Sliding is efficient! 🛝"],
        ["People say 'piece of cake' for easy things.", "Cake is complex! Multiple ingredients, precise temperatures... Not easy at all! 🍰"],
        ["Why do humans 'burn the midnight oil'?", "Just use LED lights. Much safer and more energy efficient! 🕯️"],
        ["Someone said they're 'on cloud nine.'", "Clouds are labeled one through nine now? I need to update my database! ☁️"]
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
        
        ; They said no, loop silently to show another joke
        ; (No "trying again" message - just show next joke immediately)
    }
    
    return true  ; Success
}

; Show a joke in a nice custom GUI using PAL GUI Template
ShowJoke(setup, punchline) {
    result := "Cancel"  ; Default to Cancel if window is closed
    
    ; Create PAL-themed GUI with Muted theme (subtle background blobs)
    ; Taller window (420px) to prevent text cutoff
    jokeGui := PALSearchGUI("PAL Says Hi! 🤖", 640, 420, "Muted")
    
    ; Setup text (question) - with explicit height for multi-line support
    jokeGui.AddSpace(20)
    setupLabel := jokeGui.gui.Add("Text", "x40 y" . jokeGui.currentY . " w560 h60 BackgroundTrans cWhite", setup)
    setupLabel.SetFont("s13 w400", "Segoe UI")
    jokeGui.currentY += 60
    
    ; Large spacing between setup and punchline for dramatic effect
    jokeGui.AddSpace(30)
    
    ; Punchline text (answer) - with explicit height for multi-line support
    punchlineLabel := jokeGui.gui.Add("Text", "x40 y" . jokeGui.currentY . " w560 h70 BackgroundTrans cWhite", punchline)
    punchlineLabel.SetFont("s15 w600", "Segoe UI")
    jokeGui.currentY += 70
    
    ; Large spacing before buttons
    jokeGui.AddSpace(40)
    
    ; Center two buttons with new text: Left = "Try again" (ghost), Right = "Pretty funny" (success)
    ; Left button (Try again) - dark ghost style
    tryAgainBtn := jokeGui.AddButton("Try again, PAL.", (*) => (result := "No", jokeGui.gui.Destroy()), "ghost", 50, 250, 42)
    
    ; Reset Y position to place right button next to left button
    jokeGui.currentY -= 54
    ; Right button (That was funny) - green success style
    funnyBtn := jokeGui.AddButton("Okay, that was pretty funny.", (*) => (result := "Yes", jokeGui.gui.Destroy()), "success", 320, 270, 42)
    
    ; Handle window close (X button and Alt+F4) - treat as "No"
    jokeGui.gui.OnEvent("Close", (*) => (result := "No", jokeGui.gui.Destroy()))
    jokeGui.gui.OnEvent("Escape", (*) => (result := "No", jokeGui.gui.Destroy()))
    
    ; Show GUI and wait for close
    jokeGui.Show()
    WinWaitClose("ahk_id " jokeGui.gui.Hwnd)
    
    return result
}

; Show a message in a custom GUI using PAL GUI Template
ShowMessage(title, message) {
    ; Create PAL-themed GUI with Muted theme
    msgGui := PALSearchGUI("PAL - " . title, 560, 260, "Muted")
    
    ; Variable to track if GUI is destroyed (use static for closure)
    static guiDestroyed := false
    guiDestroyed := false  ; Reset for each call
    
    ; Message text with explicit height for multi-line support
    msgGui.AddSpace(15)
    messageLabel := msgGui.gui.Add("Text", "x40 y" . msgGui.currentY . " w480 h80 BackgroundTrans cWhite Center", message)
    messageLabel.SetFont("s13 w400", "Segoe UI")
    msgGui.currentY += 80
    
    ; Spacing
    msgGui.AddSpace(15)
    
    ; OK button (centered: (560 - 140) / 2 = 210)
    okBtn := msgGui.AddButton("OK", (*) => SafeDestroyMessage(msgGui, &guiDestroyed), "primary", 210, 140, 42)
    
    ; Handle window close (X button and Alt+F4)
    msgGui.gui.OnEvent("Close", (*) => SafeDestroyMessage(msgGui, &guiDestroyed))
    msgGui.gui.OnEvent("Escape", (*) => SafeDestroyMessage(msgGui, &guiDestroyed))
    
    ; Show GUI
    msgGui.Show()
    
    ; Auto-close after 2 seconds - check if already destroyed first
    SetTimer(() => SafeDestroyMessage(msgGui, &guiDestroyed), -2000)
}

; Helper function to safely destroy message GUI
SafeDestroyMessage(msgGui, &guiDestroyed) {
    if (!guiDestroyed) {
        guiDestroyed := true
        try msgGui.gui.Destroy()
    }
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
