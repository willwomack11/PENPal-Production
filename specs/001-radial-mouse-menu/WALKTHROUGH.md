# Radial Mouse Menu - Complete Walkthrough

**Feature**: Radial Mouse Menu Clipboard Manager  
**Branch**: `001-radial-mouse-menu`  
**Date**: 2025-10-07

---

## What We've Accomplished So Far ✅

### Phase 1: Folder Organization (COMPLETE)

**Before:**
```
.specify/
└── specs/
    └── current.md  (single file, unorganized)
```

**After:**
```
.specify/
└── specs/
    ├── README.md  (documentation)
    ├── app/
    │   └── current.md  (baseline application spec)
    └── features/
        └── 001-radial-mouse-menu/
            ├── spec.md (✅ COMPLETE)
            ├── DECISIONS-NEEDED.md (✅ COMPLETE)
            └── WALKTHROUGH.md (this file)
```

**What This Means:**
- Clean separation between overall app specs and individual features
- Each feature gets its own numbered folder (001, 002, etc.)
- Future features will follow same pattern
- Easy to track feature development lifecycle

---

### Phase 2: Feature Branch Creation (COMPLETE)

**Git Branch Created**: `001-radial-mouse-menu`

**Files Created:**
- `specs/001-radial-mouse-menu/spec.md`
- `specs/001-radial-mouse-menu/DECISIONS-NEEDED.md`
- `specs/001-radial-mouse-menu/WALKTHROUGH.md`

**What This Means:**
- All work on this feature is isolated to this branch
- Can develop without affecting main production code
- Easy to review before merging
- Can abandon or pause feature without disrupting other work

---

### Phase 3: Feature Specification (COMPLETE)

**Specification Completed:**
- ✅ 40 Functional Requirements (FR-001 through FR-040)
- ✅ 10 Acceptance Scenarios (testable user stories)
- ✅ 3 Key Entities (Clipboard Slot, Radial Menu Session, Clipboard History)
- ✅ Comprehensive edge case analysis
- ✅ Performance and reliability requirements
- ✅ Integration requirements with existing PENPal features

**What This Document Covers:**
- **WHAT** the feature does (not HOW to build it)
- **WHY** users need it (problem it solves)
- **WHEN** it succeeds (acceptance criteria)
- **WHO** it's for (knowledge workers who copy/paste frequently)

**What This Document Does NOT Cover:**
- Implementation details (that's in the planning phase)
- Code structure or technology choices
- Database schema or API endpoints
- UI mockups or wireframes (those come in planning)

**Key Insight:** This spec is written for stakeholders, not developers. Anyone can read it and understand the feature without technical knowledge.

---

## What Needs to Be Decided 🤔

**10 Critical Decisions** marked with `[NEEDS CLARIFICATION]` in the spec:

| # | Decision Point | My Recommendation |
|---|---------------|-------------------|
| 1 | Text-only vs images/files? | **Text-only** for v1 (simpler) |
| 2 | Allow duplicates or prevent? | **Prevent** (cleaner UX) |
| 3 | Max clipboard size? | **100 KB** (good balance) |
| 4 | Behavior when slots full? | **FIFO** (oldest removed) |
| 5 | Default hotkey? | **CapsLock+V** (consistent with PENPal) |
| 6 | Menu transparency? | **Opaque** (better readability) |
| 7 | Multi-monitor behavior? | **At cursor** (intuitive) |
| 8 | Persist between sessions? | **Session-only default**, configurable |
| 9 | Formatted text handling? | **Plain text only** (consistent) |
| 10 | Empty slot behavior? | **Disable empty slots** |

**See `DECISIONS-NEEDED.md` for detailed analysis of each decision.**

---

## What Happens Next 🚀

### Step 1: Make Decisions (YOU DO THIS)

**Action Required:**
1. Review `DECISIONS-NEEDED.md`
2. Confirm or modify the recommendations
3. Let me know your decisions

**Example Response:**
```
"I agree with all recommendations except #8 - I want persistence enabled by default, 
not session-only. Also for #1, let's support images in v1, not just text."
```

---

### Step 2: Update Specification (I DO THIS)

**Once you provide decisions:**
1. I'll replace all `[NEEDS CLARIFICATION]` markers with final decisions
2. Update functional requirements to be unambiguous
3. Mark review checklist as complete
4. Commit updated spec to branch

**Time Required:** 15 minutes

---

### Step 3: Run `/plan` Command (I DO THIS)

**Command:**
```bash
.\.specify\scripts\powershell\setup-plan.ps1 "specs/001-radial-mouse-menu/spec.md"
```

**This Creates:**
```
specs/001-radial-mouse-menu/
├── spec.md (already exists)
├── plan.md (NEW - technical implementation approach)
├── research.md (NEW - technology decisions & best practices)
├── data-model.md (NEW - database schema, data structures)
├── quickstart.md (NEW - how to test/validate the feature)
├── contracts/ (NEW - API contracts if needed)
└── CLAUDE.md (NEW - agent-specific context for future work)
```

**What `/plan` Does:**
1. **Research Phase (Phase 0)**:
   - Research AutoHotkey v2 clipboard monitoring (`OnClipboardChange`)
   - Research radial menu GUI patterns and examples
   - Research GDI+ for circular graphics
   - Find best practices for global hotkeys in AHK v2
   - Document technical decisions and alternatives considered

2. **Design Phase (Phase 1)**:
   - Define data model (clipboard slots in memory or database)
   - Design API contracts (if using RPC like existing PENPal features)
   - Create database schema (if persisting clipboard history)
   - Generate quickstart test scenarios
   - Check against constitution (file size limits, performance budgets, etc.)

3. **Task Planning Approach (Phase 2)**:
   - Describe how tasks will be generated (but don't generate yet)
   - Outline testing strategy
   - Identify parallel vs sequential tasks

**Time Required:** 2-3 hours (mostly automated)

---

### Step 4: Review Plan (WE DO THIS TOGETHER)

**Your Role:**
- Review `plan.md` for technical approach
- Review `research.md` to see what technologies/patterns we'll use
- Review `data-model.md` to understand data structure
- Approve or request changes

**My Role:**
- Explain any technical decisions
- Adjust approach based on your feedback
- Ensure plan follows PENPal constitution rules

**Time Required:** 30-60 minutes discussion

---

### Step 5: Run `/tasks` Command (I DO THIS)

**Command:**
```bash
.\.specify\scripts\powershell\generate-tasks.ps1 "specs/001-radial-mouse-menu/"
```

**This Creates:**
```
specs/001-radial-mouse-menu/
└── tasks.md (NEW - numbered, ordered implementation tasks)
```

**What `tasks.md` Contains:**
- 25-35 implementation tasks, each with:
  - Clear objective
  - Dependencies (which tasks must complete first)
  - Success criteria (how to know it's done)
  - [P] markers for tasks that can run in parallel

**Example Tasks:**
```markdown
## Task 1: Create ClipboardMonitor Class [P]
**File**: `libs/ClipboardMonitor.ahk`
**Dependencies**: None
**Objective**: Monitor Windows clipboard using OnClipboardChange callback
**Success Criteria**: 
- Detects when user copies text
- Fires callback with clipboard content
- Handles errors gracefully

## Task 2: Create ClipboardSlotManager Class [P]
**File**: `libs/ClipboardSlotManager.ahk`
**Dependencies**: None
**Objective**: Manage 8 clipboard slots in memory
...
```

**Time Required:** 15 minutes

---

### Step 6: Implementation (WE DO THIS TOGETHER)

**Process:**
1. Open `tasks.md`
2. Work through tasks in order (1 → 35)
3. Mark each task complete as we go
4. Test after each task
5. Commit working code incrementally

**Typical Task Flow:**
```
Task 1: Create ClipboardMonitor [P]      ✅ DONE (30 min)
Task 2: Create ClipboardSlotManager [P]  ✅ DONE (45 min)
Task 3: Create RadialMenuGUI             ⏳ IN PROGRESS (90 min est.)
Task 4: Integrate with main.ahk          ⏹️ PENDING
...
```

**Time Required:** 5-7 days (based on complexity)

---

### Step 7: Testing & Validation (WE DO THIS TOGETHER)

**Test Levels:**
1. **Unit Tests** - Individual component testing
2. **Integration Tests** - Components working together
3. **User Acceptance Tests** - Real-world usage scenarios from spec.md
4. **Performance Tests** - Meet constitution requirements (<100ms response time)

**Validation Checklist:**
- [ ] All 40 functional requirements met
- [ ] All 10 acceptance scenarios pass
- [ ] Edge cases handled
- [ ] Performance budgets met (<1% CPU idle, <100ms menu display)
- [ ] Integration with existing PENPal features works
- [ ] No constitution violations
- [ ] User documentation complete

**Time Required:** 2 days

---

### Step 8: Merge to Main (I DO THIS)

**Pre-Merge Checklist:**
- [ ] All tasks complete
- [ ] All tests passing
- [ ] Documentation updated
- [ ] No linter errors
- [ ] Constitution compliance verified
- [ ] User approval received

**Merge Process:**
```bash
git checkout main
git merge 001-radial-mouse-menu
git push origin main
```

**Time Required:** 30 minutes

---

## Total Estimated Timeline ⏱️

| Phase | Time | Status |
|-------|------|--------|
| 1. Folder Organization | 30 min | ✅ COMPLETE |
| 2. Branch Creation | 5 min | ✅ COMPLETE |
| 3. Specification Writing | 2 hours | ✅ COMPLETE |
| 4. Decision Making | 1 hour | ⏳ **PENDING** |
| 5. Planning (`/plan`) | 3 hours | ⏹️ NOT STARTED |
| 6. Plan Review | 1 hour | ⏹️ NOT STARTED |
| 7. Task Generation (`/tasks`) | 15 min | ⏹️ NOT STARTED |
| 8. Implementation | 5-7 days | ⏹️ NOT STARTED |
| 9. Testing & Validation | 2 days | ⏹️ NOT STARTED |
| 10. Merge to Main | 30 min | ⏹️ NOT STARTED |
| **TOTAL** | **~10 working days** | **30% COMPLETE** |

---

## Key Resources for Implementation

### AutoHotkey v2 Documentation
- **OnClipboardChange**: https://www.autohotkey.com/docs/v2/lib/OnClipboardChange.htm
- **ClipboardAll**: https://www.autohotkey.com/docs/v2/lib/ClipboardAll.htm
- **Gui Objects**: https://www.autohotkey.com/docs/v2/lib/Gui.htm
- **Global Hotkeys**: https://www.autohotkey.com/docs/v2/Hotkeys.htm

### Radial Menu Resources
- Research circular GUI layouts
- GDI+ for drawing pie-shaped segments
- Mouse position detection and highlighting
- Keyboard navigation for accessibility

### Existing PENPal Patterns to Follow
- **PALSearchWindow** (`ui_pal.ahk`) - Similar popup window pattern
- **RPC Communication** (`ui/js/rpc.js`) - For settings/configuration
- **Theme Integration** (`ui/themes/`) - Match current theme
- **Global Hotkeys** (`main.ahk`) - CapsLock+V pattern
- **Settings Management** (`ui.ahk`) - Enable/disable toggle

---

## Success Criteria 🎯

**This feature is successful when:**

1. ✅ User can copy 8 different text items
2. ✅ User presses CapsLock+V and radial menu appears
3. ✅ User can see previews of all 8 items in circular layout
4. ✅ User can select any item by clicking or pressing 1-8
5. ✅ Selected item pastes at cursor in any application
6. ✅ Feature integrates seamlessly with existing PENPal
7. ✅ Performance is imperceptible (<1% CPU, <100ms display)
8. ✅ Users report increased productivity (measured via stats)

---

## Questions?

**Common Questions:**

**Q: Can I modify the spec after we start planning?**  
A: Yes, but changes after implementation starts may require rework. Best to finalize spec before coding.

**Q: What if we discover a technical limitation during implementation?**  
A: We update the spec with the constraint, adjust requirements, and document the decision.

**Q: Can we add features beyond the spec later?**  
A: Yes! This is v1. We can create `002-radial-menu-v2` feature branch for enhancements.

**Q: How do we handle conflicts with the constitution?**  
A: We either adjust the approach to comply, or document an exception with justification.

---

## Ready to Proceed? 🚦

**Your Next Action:**

Review `DECISIONS-NEEDED.md` and tell me your decisions for the 10 clarification points.

Once you provide decisions, I'll:
1. Update the spec (15 min)
2. Run `/plan` command (3 hours)
3. Review plan with you (1 hour)
4. Begin implementation

**Say something like:**
```
"I agree with all your recommendations in DECISIONS-NEEDED.md. 
Let's proceed with the plan phase."
```

Or:
```
"I want to change decisions #3 and #8:
- #3: 1MB max size instead of 100KB
- #8: Always persist, no session-only option
Everything else looks good."
```

---

**End of Walkthrough** 📋

