# Radial Mouse Menu Clipboard Feature

**Status**: 📝 Specification Phase Complete - Awaiting Decisions  
**Branch**: `001-radial-mouse-menu`  
**Created**: 2025-10-07  
**Progress**: 30% (3 of 10 phases complete)

---

## 📂 Feature Files

| File | Purpose | Status |
|------|---------|--------|
| **spec.md** | Complete feature specification with 40 requirements | ✅ COMPLETE |
| **DECISIONS-NEEDED.md** | 10 critical decisions requiring input | ⏳ **NEEDS REVIEW** |
| **WALKTHROUGH.md** | Complete process walkthrough and timeline | ✅ COMPLETE |
| **README.md** | This file - quick reference | ✅ COMPLETE |
| plan.md | Technical implementation plan | ⏹️ Not Started |
| research.md | Technology research findings | ⏹️ Not Started |
| data-model.md | Data structures and schema | ⏹️ Not Started |
| tasks.md | Implementation task breakdown | ⏹️ Not Started |

---

## 🎯 Feature Summary

**What It Does:**
A radial mouse menu that stores 8 clipboard items in memory, allowing users to copy multiple pieces of information and paste them sequentially without re-copying.

**Problem It Solves:**
Users who copy/paste multiple items (filling forms, compiling reports) currently have to switch between applications repeatedly. This feature eliminates that friction.

**Key Benefits:**
- ✅ Store 8 clipboard items simultaneously
- ✅ Quick access via radial menu (default: CapsLock+V)
- ✅ Visual preview of all stored items
- ✅ Click or press 1-8 to paste any item
- ✅ Works system-wide in any application
- ✅ Integrates with existing PENPal themes and settings

---

## 🚦 Current Status: Decision Point

**What's Complete:**
1. ✅ `.specify` folder reorganized (app/ and features/ structure)
2. ✅ Git branch `001-radial-mouse-menu` created
3. ✅ Feature specification written (40 requirements, 10 scenarios)
4. ✅ Edge cases identified and documented
5. ✅ Integration requirements defined
6. ✅ Next steps documented

**What's Needed:**
- **You must review `DECISIONS-NEEDED.md`** and provide answers to 10 critical questions
- These decisions affect implementation approach and timeline

**Time Required:** 15-30 minutes to review and decide

---

## 📋 Quick Start Guide

### For First-Time Readers

1. **Read This First**: Start with `WALKTHROUGH.md` (comprehensive explanation)
2. **Make Decisions**: Review `DECISIONS-NEEDED.md` and provide your choices
3. **Review Spec**: Read `spec.md` to understand full requirements
4. **Wait for Planning**: Once decisions are made, the `/plan` phase begins

### For Reviewers

**Key Questions to Consider:**
- Are the 40 functional requirements complete and testable?
- Are there any missing edge cases?
- Do the acceptance scenarios cover all user workflows?
- Is the feature scope appropriate (not too large, not too small)?
- Does it align with PENPal's constitution and existing patterns?

**Review Checklist:**
- [ ] Requirements are clear and unambiguous
- [ ] No implementation details in spec (focuses on WHAT, not HOW)
- [ ] Success criteria are measurable
- [ ] Edge cases are comprehensive
- [ ] Integration points with existing PENPal features identified

---

## 🔄 Process Overview

```
┌─────────────────────────────────────────────────────────────┐
│  CURRENT PHASE: Specification (✅ COMPLETE)                  │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  NEXT PHASE: Decision Making (⏳ PENDING YOUR INPUT)         │
│  Action: Review DECISIONS-NEEDED.md and provide answers     │
│  Time: 15-30 minutes                                        │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  THEN: Planning Phase                                       │
│  - Run /plan command (automated)                            │
│  - Generate technical approach                              │
│  - Research AHK v2 patterns                                 │
│  - Design data model                                        │
│  Time: 3 hours (mostly automated)                           │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  THEN: Implementation                                       │
│  - Generate tasks (automated)                               │
│  - Build feature (5-7 days)                                 │
│  - Test and validate (2 days)                               │
│  - Merge to main                                            │
└─────────────────────────────────────────────────────────────┘
```

---

## 📊 Feature Metrics

**Specification Completeness:**
- ✅ 40 Functional Requirements defined
- ✅ 10 Acceptance Scenarios written
- ✅ 3 Key Entities identified
- ✅ 10 Edge case categories documented
- ⏳ 10 Decision points awaiting clarification
- ✅ Performance requirements specified (<1% CPU, <100ms display)

**Estimated Implementation:**
- **Complexity**: Medium-High
- **Timeline**: 10 working days (after decisions)
- **Files to Create**: ~8-10 new files
- **Files to Modify**: ~5 existing files
- **Constitution Compliance**: To be verified in planning phase

---

## 🔗 Related PENPal Features

**Similar Patterns to Reference:**
- **PALSearch** (`ui_pal.ahk`) - Popup overlay window pattern
- **Hotkey Management** (`main.ahk`) - Global hotkey registration
- **Settings Integration** (`ui.ahk`) - Enable/disable toggles
- **Theme System** (`ui/themes/`) - Visual consistency
- **RPC Communication** (`ui/js/rpc.js`) - Configuration backend

**Integration Points:**
- Settings tab: Add "Radial Menu" section
- Global hotkeys: Register CapsLock+V (or user choice)
- Statistics: Track usage (activations, paste counts)
- Themes: Respect current theme colors
- Database: Store clipboard history (if persistence enabled)

---

## 🎓 Learning Resources

**AutoHotkey v2 - Clipboard:**
- [OnClipboardChange](https://www.autohotkey.com/docs/v2/lib/OnClipboardChange.htm) - Monitor clipboard changes
- [ClipboardAll](https://www.autohotkey.com/docs/v2/lib/ClipboardAll.htm) - Store full clipboard content
- [A_Clipboard](https://www.autohotkey.com/docs/v2/lib/A_Clipboard.htm) - Access clipboard text

**AutoHotkey v2 - GUI:**
- [Gui Objects](https://www.autohotkey.com/docs/v2/lib/Gui.htm) - Create windows
- [GDI+ Library](https://www.autohotkey.com/boards/viewtopic.php?f=83&t=6517) - Draw graphics
- [Mouse Coordinates](https://www.autohotkey.com/docs/v2/lib/MouseGetPos.htm) - Get cursor position

**PENPal Patterns:**
- `.specify/specs/app/current.md` - Current application architecture
- `.specify/constitution.md` - Development standards
- `ui_pal.ahk` - Similar overlay window implementation

---

## ❓ FAQ

**Q: Why do we need to make decisions before planning?**  
A: The planning phase creates technical designs. We can't design the solution until we know the requirements (e.g., text-only vs images affects memory management).

**Q: Can we change decisions after implementation starts?**  
A: Yes, but it may require rework. Best to finalize early.

**Q: Why 8 slots specifically?**  
A: Based on research, 8 slots fit well in a radial layout, map to number keys 1-8, and handle most multi-paste scenarios without overwhelming users.

**Q: Will this conflict with Windows 11 clipboard history (Win+V)?**  
A: No, this is complementary. Windows clipboard history is sequential list, ours is radial quick-access for active work session.

**Q: Can we add more slots later?**  
A: Yes! That would be a v2 enhancement (new feature branch: `002-radial-menu-enhanced`).

---

## 🚀 Next Action Required

**👉 REVIEW `DECISIONS-NEEDED.md` AND PROVIDE YOUR ANSWERS 👈**

**Example Response:**
```
"I've reviewed DECISIONS-NEEDED.md. I agree with all recommendations 
except #3 and #8:
- #3: Use 1MB max size instead of 100KB
- #8: Always persist clipboard history, don't make it optional

Let's proceed with planning."
```

**Once You Provide Decisions:**
1. I'll update spec.md with final requirements (15 min)
2. Run `/plan` command automatically (3 hours)
3. Review technical plan together (1 hour)
4. Begin implementation

---

**Questions?** Review `WALKTHROUGH.md` for detailed explanations of each phase.

**Ready?** Open `DECISIONS-NEEDED.md` and let me know your choices! 🎯
