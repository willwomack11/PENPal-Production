# PAL Personality Repository

**Version:** 1.0  
**Date:** 2025-10-05  
**Purpose:** Centralized PAL character resources for consistent implementation across PENPal

---

## What is This?

This folder contains everything you need to implement PAL (Productivity Assistant & Librarian) consistently across PENPal features.

PAL is PENPal's robot assistant who helps users learn features, provides guidance, and makes automation approachable.

---

## Files in This Repository

### 1. PAL-CHARACTER-GUIDE.md
**Complete character bible**

Contains:
- Core personality traits
- Voice and language patterns
- Image usage guide (all 26 images)
- Sound effects guide
- Do's and don'ts
- Writing examples
- Integration guide

**Use this when:**
- Creating new PAL dialogue
- Choosing PAL images
- Maintaining consistent tone
- Training new developers

### 2. pal-dialogue-library.json
**Reusable phrase library**

Contains:
- Greetings (formal, enthusiastic, returning)
- Transitions (introducing, explaining, continuing)
- Encouragement (positive, motivational, celebratory)
- Instructions (simple, detailed, tips)
- Questions (confirmation, choice, help)
- Reactions (surprise, thinking, understanding)
- Errors (mild, moderate, reassuring)
- Data enthusiasm (statistics, insights, trends)
- Closing (helpful, completion, farewell)
- Robot actions (sounds, physical, modes)

**Use this when:**
- Need a quick PAL phrase
- Want to maintain voice consistency
- Building new PAL interactions
- Looking for inspiration

### 3. pal-image-mapping.json
**Complete image reference**

Contains:
- All 26 PAL images catalogued
- Emotion/intensity ratings
- Appropriate contexts
- Inappropriate contexts
- Usage frequency guidelines
- Example use cases

**Use this when:**
- Selecting PAL image for a scene
- Unsure which emotion fits context
- Need usage frequency guidance
- Verifying professional appropriateness

---

## Quick Start Guide

### Adding PAL to a New Feature

**1. Include PAL Controller:**
```javascript
// Use existing implementation
import { PALController } from '../welcome/pal-controller.js';
const pal = new PALController();
```

**2. Choose Image:**
```javascript
// Reference: pal-image-mapping.json
await pal.setImage('Happy PAL - Edited.png');
pal.moveTo('rightSidebar');
```

**3. Write Dialogue:**
```javascript
// Reference: pal-dialogue-library.json and PAL-CHARACTER-GUIDE.md
await pal.speak("Let me show you this feature! My systems are ready to help! ⚡");
```

**4. Add Sound:**
```javascript
// Reference: ui/welcome/sounds/pal-sounds.json
await pal.playSound('beep-happy');
```

**5. Verify:**
- Check tone against PAL-CHARACTER-GUIDE.md
- Ensure image fits context (pal-image-mapping.json)
- Test with real users

---

## Best Practices

### Choosing Images

1. **Start with emotion:** What is PAL feeling/expressing?
2. **Check mapping:** Look up emotion in pal-image-mapping.json
3. **Verify context:** Does "appropriateFor" match your use case?
4. **Default wisely:** Use "Happy PAL - Edited.png" when unsure

### Writing Dialogue

1. **Be concise:** 1-3 sentences typical
2. **Stay professional:** Always workplace-appropriate
3. **Add personality:** Use robot references, actions in asterisks
4. **Check library:** See if reusable phrase exists
5. **Test readability:** Read aloud to verify tone

### Using Sounds

1. **Subtle:** Complement, don't overpower
2. **Consistent:** Same sounds for same contexts
3. **Optional:** Feature should work without sound
4. **Frequency:** Don't beep constantly (every 3-4 interactions max)

---

## Current Implementations

### Welcome Sequence (ui/welcome/)
**Status:** ✅ Complete  
**PAL Usage:**
- 13 scenes with PAL guidance
- 11 approved images used
- Dynamic positioning throughout
- Complete import assistance

**Reference for:**
- Multi-scene PAL flow
- Image transition patterns
- Speech bubble styling
- Typing animation integration

---

## Future Feature Ideas

### PAL in Help System
- Contextual tips when user seems stuck
- Guided troubleshooting
- Interactive documentation

### PAL in Statistics
- Analyzes user productivity patterns
- Suggests optimization opportunities
- Celebrates milestones

### PAL Quick Tips
- Random productivity tips on startup
- Keyboard shortcut reminders
- Feature discovery prompts

### PAL Onboarding for New Features
- Introduce new features when added
- Brief tutorials for updates
- What's new announcements

---

## Maintenance

### When Adding New PAL Images

1. Add to `ui/images/pal/` folder
2. Update `pal-image-mapping.json` with new entry
3. Document emotion and appropriate contexts
4. Update PAL-CHARACTER-GUIDE.md if new emotion type
5. Test in multiple contexts

### When Adding New Sound Effects

1. Add .mp3 to `ui/welcome/sounds/`
2. Update `ui/welcome/sounds/pal-sounds.json`
3. Document usage context and volume
4. Update PAL-CHARACTER-GUIDE.md sound section
5. Test playback and timing

### When Creating New Dialogue

1. Reference pal-dialogue-library.json for patterns
2. Follow voice guidelines in PAL-CHARACTER-GUIDE.md
3. Use robot references appropriately
4. Keep workplace-appropriate
5. Add successful patterns back to library

---

## Support & Questions

**For Character Consistency:**
- Review PAL-CHARACTER-GUIDE.md first
- Check dialogue library for similar phrases
- Test with team for appropriateness

**For Technical Implementation:**
- See welcome sequence code (ui/welcome/)
- PAL controller is fully documented
- RPC handlers show integration patterns

**For Assets:**
- Images: ui/images/pal/ (26 available)
- Sounds: ui/welcome/sounds/ (manifest defined)
- Screenshots: ui/welcome/scenes/screenshots/ (templates provided)

---

## Version History

**v1.0 (2025-10-05):**
- Initial PAL personality repository
- Character guide complete
- Dialogue library established
- Image mapping documented
- Welcome sequence implementation complete

---

**PAL says:** "My systems are delighted to help maintain consistency! Reference these docs anytime you need guidance. *beep boop* 🤖"

