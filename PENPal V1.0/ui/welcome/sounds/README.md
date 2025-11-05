# PAL Sound Effects Library

This folder contains audio files for PAL's personality and the welcome sequence typing effects.

## Required Sound Files

Place the following .mp3 files in this directory:

### Typing Sounds (Looped)
- **typing-soft.mp3** - Gentle keyboard typing (0.5-1s loop)
- **typing-fast.mp3** - Rapid keyboard typing (0.3-0.5s loop)

### Robot Beeps (One-shot, ~0.3-0.5s each)
- **beep-happy.mp3** - Cheerful, upbeat beep
- **beep-thinking.mp3** - Contemplative, measured beep
- **beep-excited.mp3** - High-energy, enthusiastic chirp
- **beep-neutral.mp3** - Standard acknowledgment beep

### Transitions & Effects
- **whoosh-transition.mp3** - Swift scene transition sound (~0.5s)
- **celebration.mp3** - Victory fanfare for completion (~2-3s)

## Sound Requirements

- **Format:** MP3 (WebView2 compatible)
- **Quality:** 128-192 kbps (balance of quality and file size)
- **Length:** Keep short for responsiveness
  - Beeps: 0.3-0.5 seconds
  - Typing loops: 0.3-1 second
  - Whoosh: ~0.5 seconds
  - Celebration: 2-3 seconds
- **Volume:** Normalize to -3dB (volumes are adjusted via code)
- **Tone:** Professional, workplace-appropriate

## Integration

Sounds are automatically loaded by `PALController` via the manifest in `pal-sounds.json`.

**Usage in code:**
```javascript
// Play a sound effect
await palController.playSound('beep-happy');

// Typing sounds play automatically
palController.speak('Hello!');  // typing-soft plays automatically
```

## Persona Guidelines

PAL's sounds should feel:
- **Professional** - suitable for workplace
- **Friendly** - warm but not overly casual
- **Robotic** - subtle electronic/synthetic quality
- **Subtle** - complement, don't overpower the experience

## Free Sound Resources

Suggested sources for workplace-appropriate sounds:
- **Freesound.org** - Community audio library (CC licenses)
- **Mixkit.co** - Free sound effects
- **ZapSplat** - Free SFX with attribution
- **BBC Sound Effects** - Professional library

Search terms:
- "soft keyboard typing loop"
- "robot beep ui"
- "gentle notification sound"
- "whoosh transition"
- "success fanfare short"

## Testing

After adding sound files:
1. Open `welcome.html` in browser
2. Use demo "Sound Control" buttons to test each sound
3. Verify volumes are appropriate
4. Check for smooth playback without stuttering
5. Confirm typing sounds loop cleanly

## File Checklist

- [ ] typing-soft.mp3
- [ ] typing-fast.mp3
- [ ] beep-happy.mp3
- [ ] beep-thinking.mp3
- [ ] beep-excited.mp3
- [ ] beep-neutral.mp3
- [ ] whoosh-transition.mp3
- [ ] celebration.mp3

Once all files are added, the welcome sequence will have full audio support!

