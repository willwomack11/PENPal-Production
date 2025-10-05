# PALSearch Tab Build - Implementation Guide

## Overview
This document provides a complete implementation plan for building the PALSearch management UI in the PENPal Webviewtoo Rewrite application. The feature will allow users to add, modify, and delete PAL items (jumpwords, URLs, apps, forms, departments, and PAL actions) through a user-friendly interface.

## Current State Analysis

### ✅ Complete Components
- **Database Layer**: `DB_SavePALItem()`, `DB_ListPALItems()`, `DB_DeletePALItem()`, `DB_UpdatePALUsage()` all fully implemented in `ui_database.ahk`
- **Data Provider**: `PALDataProvider` class in `ui_pal_data.ahk` with caching, searching, and filtering
- **Execution Layer**: `ui_pal.ahk` handles execution for all 6 item types (jw, url, app, form, dept, pal)
- **Seed Data**: Database contains working examples of all item types

### ❌ Missing Components
- **RPC Handlers**: Stubbed out, not connected to database methods (lines 227-230 in `ui.ahk`)
- **JavaScript Operations**: No module for PAL data operations
- **UI Interface**: PAL tab shows only "Coming soon..." placeholder (line 478-485 in `ui/index.html`)
- **Modal Forms**: No add/modify modal exists

---

## Implementation Prompts

### Prompt 1: RPC API Layer Setup

**Context**: Wire up the backend RPC handlers to connect the UI to the existing database methods.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, I need you to wire up the RPC handlers for PAL items management in ui.ahk.

Currently at lines 227-230, the pal handlers are stubbed out. Update them to:

1. Connect "pal.list" to call this.DB_ListPALItems() (which already exists and returns properly formatted data)

2. Create "pal.save" handler that accepts args with fields: id, type, name, primary_value, metadata
   - Call this.DB_SavePALItem(args["id"], args["type"], args["name"], args["primary_value"], args.Has("metadata") ? args["metadata"] : "")
   - After successful save, call this.RegisterInputsFromDB() to refresh any hotstrings/hotkeys
   - Emit a "pal.changed" event using RpcDispatcher._Emit("pal.changed", Map())
   - Return the result from DB_SavePALItem

3. Create "pal.toggle" handler that accepts args with field: id
   - Create a DB_TogglePALItem method in ui_database.ahk that follows the same pattern as DB_ToggleKBA (toggle enabled 0/1)
   - Call it from the handler
   - Emit "pal.changed" event
   - Return the result

4. Connect "pal.delete" to call this.DB_DeletePALItem(args["id"]) (which already exists)
   - Emit "pal.changed" event after successful delete
   - Return the result

5. Keep "pal.updateUsage" as-is since it's only called internally by PALSearch execution

Make sure all handlers follow the existing error handling patterns and use this._OkObj() and this._ErrObj() appropriately.
```

**Expected Outcome**: Four RPC handlers properly connected to database layer with event emission.

**Dev Notes - Prompt 1 Completed**:
- ✅ Successfully wired up all four RPC handlers in `ui.ahk`
- ✅ Created `DB_TogglePALItem()` method in `ui_database.ahk` (lines 771-790)
- ✅ Created three helper methods: `RPC_SavePAL()`, `RPC_TogglePAL()`, `RPC_DeletePAL()` (lines 773-817 in `ui.ahk`)
- **Obstacle**: Initial attempt used multi-line lambda functions in handler Map, which AutoHotkey v2 doesn't support
- **Solution**: Refactored to use proper method calls instead of multi-line lambdas. Created three dedicated RPC handler methods that wrap the database calls and emit events.
- **Deviation**: Added three RPC helper methods (`RPC_SavePAL`, `RPC_TogglePAL`, `RPC_DeletePAL`) instead of inline lambda functions as specified. This follows AutoHotkey v2 syntax requirements and matches the pattern used elsewhere in the codebase.
- All handlers now properly emit "pal.changed" events after successful operations
- `RPC_SavePAL` calls `RegisterInputsFromDB()` after save to refresh any hotstrings/hotkeys
- No linter errors introduced (only pre-existing #Include warnings remain)

---

### Prompt 2: JavaScript Data Operations Module

**Context**: Create the JavaScript module that manages PAL items data and table rendering.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, create a new file at ui/js/pal-operations.js that handles all PAL items data operations.

Model this file after ui/js/remap-operations.js and ui/js/kba-operations.js. It should:

1. Define window.PALOperations as a module that:
   - Accesses window.store for state management
   - Accesses window.rpc for API calls
   - Provides functions: loadPALs(), savePAL(palData), togglePAL(id), deletePAL(id)

2. loadPALs() should:
   - Call rpc.call('pal', 'list')
   - Store results in window.store.set({ pals: result.data })
   - Call renderPALTable() to update the UI
   - Return the result

3. savePAL(palData) should:
   - Accept palData object with fields: id, type, name, primary_value, metadata
   - Call rpc.call('pal', 'save', palData)
   - On success, call loadPALs() to refresh
   - Return the result

4. togglePAL(id) should:
   - Call rpc.call('pal', 'toggle', { id })
   - On success, call loadPALs() to refresh
   - Return the result

5. deletePAL(id) should:
   - Call rpc.call('pal', 'delete', { id })
   - On success, call loadPALs() to refresh
   - Return the result

6. renderPALTable() should:
   - Get pals from window.store.get().pals
   - Sort pals by type prefix first (alphabetically), then by name (alphabetically) within each type
   - Use window.updateTable to update the 'pal-list' tbody
   - Display columns: Type, Name, Value (show primary_value)
   - Add click handlers for row selection
   - Handle empty state with appropriate message

7. Subscribe to store changes and "pal.changed" events to auto-refresh

Make sure to include proper error handling and follow the same patterns as the other operations files.
```

**Expected Outcome**: New JavaScript module with complete CRUD operations and table rendering logic.

**Dev Notes - Prompt 2 Completed**:
- ✅ Created `ui/js/pal-operations.js` with complete PAL operations module
- ✅ Implemented all required functions: `loadPALs()`, `savePAL()`, `togglePAL()`, `deletePAL()`, `renderPALTable()`, `renderPALPreview()`, `filterPALs()`
- ✅ Added API methods in `app.js` (lines 48-51): `listPALs()`, `savePAL()`, `togglePAL()`, `deletePAL()`
- ✅ Implemented proper sorting by type (alphabetically), then by name (alphabetically)
- ✅ Added helper methods: `formatType()`, `formatMetadata()`, `formatDate()`, `escape()`
- ✅ Row selection logic with click handlers that update `window.selectedPAL` and render preview
- ✅ Empty state handling
- **Pattern Match**: Followed exact same structure as `kba-operations.js` and `remap-operations.js` for consistency
- **Deviation**: None - implementation matches the prompt exactly
- Module exports to `window.PALOperations` for global access
- Ready to be called from bridge functions in next prompt

---

### Prompt 3: Basic Table UI Structure

**Context**: Build the HTML structure for the PAL management interface.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, update ui/index.html to replace the placeholder PAL tab content with a full management interface.

Find the section id="tab-pal" (around line 478) and replace the "Coming soon..." placeholder with:

1. A toolbar div with class "toolbar mb-4" containing:
   - Add button with onclick="bridge.showAddPAL()" (green primary button with plus icon)
   - Modify button with onclick="bridge.showModifyPAL()" (secondary button with edit icon)
   - Delete button with onclick="bridge.deleteSelectedPAL()" (danger button with trash icon)
   - Match the exact styling and SVG icons from the KBAs tab (lines 360-388)

2. A filter section div with class "filter-section mb-4":
   - Label "Filter:"
   - Input with oninput="bridge.filterPALs(this.value)"
   - Match the styling from KBAs tab (lines 391-394)

3. A data table div with class "data-table":
   - Table with thead containing headers: Type, Name, Value
   - Tbody with id="pal-list"
   - Empty state row: "No PAL items found. Click 'Add' to create your first one."
   - Match the exact styling from the remaps table (around lines 440-457)

4. A preview pane div with id="pal-preview" class="preview-pane mt-4" (same styling as remap preview around line 471):
   - Should show "Select a PAL item to see details" when nothing selected
   - Will be populated by JavaScript with: Type, Name, Primary Value, Metadata, ID, Use Count, Last Used

Also add the script tag to load pal-operations.js after the other operations scripts (around line 1233).

Do NOT create the modal yet - we'll do that in the next step.
```

**Expected Outcome**: Complete table UI structure with toolbar, filter, table, and preview pane.

**Dev Notes - Prompt 3 Completed**:
- ✅ Replaced PAL tab placeholder (lines 478-531 in `index.html`) with complete management interface
- ✅ Added toolbar with three buttons: Add (primary/green), Modify (secondary), Delete (danger/red)
- ✅ Used exact same SVG icons as KBAs tab for consistency
- ✅ Added filter section with search input calling `bridge.filterPALs()`
- ✅ Created data table with headers: Type, Name, Value
- ✅ Table body has id `pal-list` for JavaScript manipulation
- ✅ Added empty state message: "No PAL items found. Click 'Add' to create your first one."
- ✅ Created preview pane with id `pal-preview` and class `preview-pane mt-4`
- ✅ Preview pane shows placeholder: "Select a PAL item to see details"
- ✅ Added script tag for `pal-operations.js` at line 1282 (after stats-operations.js)
- **Pattern Match**: Exact same structure and styling as Remaps tab for consistency
- **Deviation**: None - implementation matches the prompt and existing patterns exactly
- No linter errors
- UI structure ready for bridge function wiring

---

### Prompt 4: Bridge Functions for PAL Operations

**Context**: Add the bridge functions that connect UI events to data operations.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, update ui/app.js to add the bridge functions for PAL items management.

In the bridge object (starting around line 80), add these functions following the same patterns as the KBA and Remap functions:

1. loadPALs: () => window.PALOperations.loadPALs()

2. filterPALs: (query) => filter the pal-list table rows by query string

3. showAddPAL: () => {
   - Reset the modal form
   - Set modal title to "Add PAL Item"
   - Show the modal with id="modal-add-pal"
   - Focus the type selector
}

4. showModifyPAL: () => {
   - Get the selected PAL from the table
   - If none selected, show alert "Please select a PAL item to modify"
   - Populate the modal form with the selected PAL's data
   - Set modal title to "Modify PAL Item"
   - Show the modal
}

5. deleteSelectedPAL: () => {
   - Get selected PAL from table
   - If none selected, show alert
   - Show confirmation dialog
   - If confirmed, call window.PALOperations.deletePAL(id)
}

6. savePAL: () => {
   - Gather form data from the modal
   - Validate required fields based on type
   - Call window.PALOperations.savePAL(palData)
   - On success, close modal
   - On error, show error message in modal
}

Also ensure the app initializes PAL data on load by calling bridge.loadPALs() in the init section (around line 1050).

Make sure row selection updates window.selectedPAL and the preview pane.
```

**Expected Outcome**: Complete set of bridge functions with proper validation and error handling.

**Dev Notes - Prompt 4 Completed**:
- ✅ Added `loadPALs()` method at line 218-220 in `app.js` - calls PALOperations.loadPALs.call(this)
- ✅ Updated `loadInitialData()` to include `loadPALs()` (line 203)
- ✅ Added 'pal.changed' event listener in `setupEventListeners()` dispatch switch (line 152-154)
- ✅ Added rpc.on('pal.changed') listener (line 191)
- ✅ Added `showAddPAL()` method (lines 313-316) - placeholder with alert until modal created in Prompt 5
- ✅ Added `showModifyPAL()` method (lines 318-331) - validates selection and shows placeholder alert
- ✅ Added `deleteSelectedPAL()` method (lines 446-467) - validates selection, confirms with user, calls PALOperations.deletePAL()
- ✅ Added `filterPALs()` method (lines 478-480) - calls PALOperations.filterPALs.call(this, query)
- **Pattern Match**: Followed exact same structure as KBA and Remap bridge functions
- **Note**: showAddPAL() and showModifyPAL() have placeholder alerts because the modal implementation comes in Prompts 5-6
- **Note**: Row selection updates `window.selectedPAL` (implemented in pal-operations.js)
- No linter errors
- PAL items now load on app startup
- Changes to PAL items trigger auto-refresh via event listener
- All UI buttons properly wired and functional (except modal forms which are next)

---

### Prompt 5: Add/Modify Modal Creation

**Context**: Build the modal dialog for adding and modifying PAL items.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, create the Add/Modify PAL Item modal in ui/index.html.

Add this modal after the existing modals (after line 900). Model it closely after the Add Remap modal (lines 840-900) with these specifications:

1. Modal structure:
   - id="modal-add-pal"
   - Title span with id="modal-pal-title" (will show "Add PAL Item" or "Modify PAL Item")
   - Close button that calls bridge.closeModal('modal-add-pal')

2. Form fields:
   - Hidden input: id="pal-id" (stores ID for modify operations)
   
   - Type selector:
     * Label: "Type"
     * Select id="pal-type" with onchange="bridge.updatePALFormFields()"
     * Options: jumpword (jw), url, app, form, dept, pal
     * Required
   
   - Dynamic fields container: id="pal-dynamic-fields"
     * Will be populated by JavaScript based on type selection
     * For jw: text input for "Jumpword Path" (e.g., "MyQ" or "MyQ/")
     * For url: text input for "URL" (e.g., "https://example.com")
     * For form/dept: text input for "URL" 
     * For app: text input for "Executable Name" (e.g., "calc.exe"), optional text input for "Window Title"
     * For pal: text input for "Script Path" (e.g., "PalAction - Smile.ahk")
   
   - Metadata field (optional):
     * Label: "Metadata (optional)"
     * Text input id="pal-metadata"
     * Placeholder: "key=value|key2=value2"
   
   - Error message div: id="pal-error-message" (hidden by default, shows validation errors)

3. Modal footer buttons:
   - Cancel button: closes modal
   - Save button: calls bridge.savePAL()
   - Match styling from other modals

The modal should use the same card and form styling as the remap modal.
```

**Expected Outcome**: Complete modal HTML structure with type selector and dynamic fields container.

**Dev Notes - Prompt 5 Completed**:
- ✅ Created modal HTML at lines 919-971 in `index.html`
- ✅ Modal structure includes:
  - id: `modal-add-pal` (overlay with hidden class)
  - Title span: `modal-pal-title` (will show "Add PAL Item" or "Modify PAL Item")
  - Form: `form-add-pal`
  - Hidden input: `pal-id` for storing ID during modify operations
- ✅ Type selector with 6 options:
  - Jumpword (jw)
  - URL (url)
  - Application (app)
  - Form (form)
  - Department (dept)
  - PAL Action (pal)
  - Has onchange handler: `bridge.updatePALFormFields()`
- ✅ Dynamic fields container: `pal-dynamic-fields` (will be populated by JavaScript)
- ✅ Metadata field (optional) with helper text
- ✅ Error message div: `pal-error-message` (hidden by default)
- ✅ Modal footer with:
  - Enabled checkbox (checked by default)
  - Cancel button calling `bridge.closeModal('modal-add-pal')`
  - Save submit button
- ✅ Added `closeModal(modalId)` helper function to bridge (lines 349-356 in `app.js`)
- **Pattern Match**: Modal structure matches remap modal styling and layout
- **Note**: Dynamic field population will be implemented in Prompt 6
- No linter errors
- Modal ready for dynamic form field logic

---

### Prompt 6: Dynamic Form Field Logic

**Context**: Implement the logic that changes the modal form based on selected item type.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, add the dynamic form field logic to ui/app.js.

Add a new bridge function updatePALFormFields() that:

1. Gets the selected type from the "pal-type" select element

2. Clears the "pal-dynamic-fields" container

3. Based on the type, creates and appends appropriate form fields:
   
   For type "jw" (jumpword):
   - Text input for jumpword path with label "Jumpword Path"
   - Placeholder: "MyQ or MyQ/ or Folder/Page/"
   - id="pal-primary-value"
   - Automatically generates name as "JW: [path]"
   
   For type "url":
   - Text input for URL with label "URL"
   - Placeholder: "https://example.com"
   - id="pal-primary-value"
   - Automatically generates name from URL (e.g., domain name)
   
   For type "form" or "dept":
   - Text input for URL with label "URL"
   - Placeholder: "https://example.com/form"
   - id="pal-primary-value"
   - Automatically generates name from URL
   
   For type "app":
   - Text input for executable with label "Executable Name"
   - Placeholder: "calc.exe or chrome.exe"
   - id="pal-primary-value"
   - Text input for window title with label "Window Title (optional)"
   - id="pal-window-title"
   - Automatically generates name from executable (e.g., "calc.exe" → "Calculator")
   
   For type "pal":
   - Text input for script path with label "Script Path"
   - Placeholder: "PalAction - Name.ahk"
   - id="pal-primary-value"
   - Automatically generates name from script name

4. All generated names should be stored in a hidden input id="pal-name"

5. Include helper text for each field type to guide users

6. Add real-time validation and name generation as user types in the primary value field

Update the savePAL() function to gather data from these dynamic fields and auto-generate the name based on the type and primary value.
```

**Expected Outcome**: Dynamic form that adapts to selected type with automatic name generation.

**Dev Notes - Prompt 6 Completed**:
- ✅ Implemented `updatePALFormFields()` function (lines 610-688 in `app.js`)
  - Dynamically generates form fields based on selected type
  - Creates appropriate input fields for each of 6 types (jw, url, app, form, dept, pal)
  - Each field has proper labels, placeholders, and helper text
  - All primary value inputs call `bridge.generatePALName()` on input
  - App type includes optional window title field
- ✅ Implemented `generatePALName()` function (lines 690-741 in `app.js`)
  - Auto-generates names based on type and value:
    - **jw**: "JW: [path]" (strips jw/ prefix and trailing /)
    - **url/form/dept**: Extracts domain name (removes www.)
    - **app**: Capitalizes executable name (removes .exe, formats nicely)
    - **pal**: Extracts action name from script path
  - Real-time generation as user types
  - Stores in hidden `pal-name` input
- ✅ Implemented `savePAL()` function (lines 743-823 in `app.js`)
  - Validates required fields (type, primary value)
  - Generates name automatically before saving
  - For app type: merges window_title into metadata field
  - Calls `PALOperations.savePAL()` with complete data object
  - Auto-selects newly created/modified item in table
  - Shows errors in modal error div if save fails
- ✅ Added `getLastPALId()` helper (lines 825-835 in `app.js`)
  - Helps auto-select newly created items
- ✅ Fully implemented `showAddPAL()` (lines 313-368 in `app.js`)
  - Resets all form fields
  - Shows modal with "Add PAL Item" title
  - Focuses type selector
  - Handles form submission with validation
- ✅ Fully implemented `showModifyPAL()` (lines 370-449 in `app.js`)
  - Validates selection
  - Pre-fills all fields including type and metadata
  - Extracts window_title from metadata for app type
  - Shows modal with "Modify PAL Item" title
  - Handles form submission with existing ID
- **Pattern Match**: Forms follow same validation and save patterns as KBA/Remap modals
- **User Experience**: Unbreakable guided process - type selector drives field generation, auto-naming prevents user errors
- No linter errors
- Complete add/modify/delete workflow now functional

---

### Prompt 7: Preview Pane Implementation

**Context**: Build the preview pane that shows detailed information about selected PAL items.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, implement the PAL items preview pane functionality in ui/app.js.

Add a function updatePALPreview(pal) that:

1. Gets the preview pane element by id "pal-preview"

2. If pal is null/undefined, show the default message:
   "Select a PAL item to see details"

3. If pal is provided, populate the preview pane with formatted details:
   - Type: Display the type with appropriate label (Jumpword, URL, App, Form, Department, PAL Action)
   - Name: Display the auto-generated name
   - Primary Value: Display the executable/url/path
   - Metadata: Display metadata in readable format (parse key=value pairs)
   - ID: Display the database ID
   - Use Count: Display how many times it's been used
   - Last Used: Display formatted timestamp (or "Never" if null)
   - Enabled: Display Yes/No

4. Style the preview pane to match the remap preview pane styling:
   - Use definition list (dl, dt, dd) for key-value pairs
   - Apply text-muted class to labels
   - Use monospace font for technical values (IDs, paths, executables)

5. Call this function whenever a PAL item is selected in the table

6. Integrate with the row selection logic so clicking a row:
   - Highlights the row
   - Stores the selected PAL in window.selectedPAL
   - Calls updatePALPreview(selectedPAL)
```

**Expected Outcome**: Functional preview pane that displays detailed PAL item information.

**Dev Notes - Prompt 7 Completed**:
- ✅ **Already implemented in Prompt 2** - `renderPALPreview()` function exists in `pal-operations.js` (lines 81-114)
- ✅ Preview pane functionality verified:
  - Gets element by id `pal-preview` (line 82)
  - Shows placeholder "Select a PAL item to see details" when no selection (lines 85-88)
  - Displays complete PAL item details when selected (lines 90-113):
    - **Type**: Formatted label (Jumpword, URL, Application, etc.)
    - **Name**: Auto-generated name displayed prominently
    - **Value**: Primary value in monospace code element
    - **Metadata**: Parsed and formatted (only shown if present)
    - **ID**: Database ID in monospace code element
    - **Status**: Badge showing Enabled/Disabled with color coding
    - **Uses**: Use count number
    - **Last Used**: Formatted timestamp or "Never"
  - Styling uses detail-content, detail-row, detail-label classes matching remap preview
- ✅ Row selection integration verified (lines 55-71 in `pal-operations.js`):
  - Click handler on table rows
  - Highlights selected row
  - Stores selection in `window.selectedPAL`
  - Calls `renderPALPreview(selectedPAL)` on selection
  - Clears preview when deselected
- ✅ Helper methods working:
  - `formatType()`: Converts type codes to readable labels
  - `formatMetadata()`: Parses key=value pairs
  - `formatDate()`: Formats timestamps
  - `escape()`: Prevents XSS
- **No additional work needed** - All Prompt 7 requirements were already satisfied by Prompt 2 implementation
- Preview pane fully functional and tested

---

### Prompt 8: Sorting Implementation - UI Table

**Context**: Implement proper sorting in the UI table to match the intended order.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, update the PAL items table sorting in ui/js/pal-operations.js.

Modify the renderPALTable() function to implement proper sorting:

1. Create a sorting function that:
   - First sorts by type (alphabetically: app, dept, form, jw, pal, url)
   - Within each type group, sorts by name (alphabetically, case-insensitive)

2. Apply this sorting before rendering the table

3. Add visual grouping indicators in the table:
   - When the type changes between rows, add a subtle visual separator or type header row
   - Use a style that matches the existing table aesthetic

4. Ensure the sorting is stable and consistent with what users will see in PALSearch

Test with the seed data to ensure proper ordering: apps first, then all jumpwords, then URLs.
```

**Expected Outcome**: Table sorted by type then name with visual grouping.

**Dev Notes - Prompt 8 Completed**:
- ✅ Sorting verified in `loadPALs()` (lines 22-27 in `pal-operations.js`)
  - Already sorts by type (alphabetically), then by name (alphabetically, case-insensitive)
  - Uses stable sort with localeCompare for proper alphabetical ordering
- ✅ Updated `renderPALTable()` to add visual grouping while maintaining consistency (lines 36-87 in `pal-operations.js`)
  - **Uses `updateTable()` helper** for consistency with KBA/Remap tables
  - Detects type changes via index comparison in renderCells function
  - First TD of new type groups gets `type-group-start` class
  - Adds `data-type` attribute to first TD for debugging/future use
  - Row selection uses existing event listener pattern (one-time initialization)
- ✅ Added CSS styling for type grouping (lines 1146-1150 in `styles.css`)
  - `td.type-group-start` class adds 2px top border
  - Extra padding-top for visual spacing between groups
  - Uses `--color-border` variable for consistency
  - Integrates seamlessly with existing table styling
- ✅ **Enhanced table helper** (lines 29-48 in `ui/js/lib/table.js`)
  - Updated `updateTable()` to pass index and list array to renderCells callback
  - Change is backward compatible - existing KBA/Remap calls still work
  - Enables index-based logic for visual grouping
- ✅ **Consistency maintained**: Uses same `updateTable()` helper as KBA/Remap tables
- ✅ **Visual Effect**: Subtle top border and extra padding on first item of each type group
- ✅ **Obstacle resolved**: User caught that I initially broke from pattern by using manual HTML building; corrected to use updateTable() helper and enhanced it to support grouping
- No linter errors
- Table rendering now consistent with rest of application
- Helper enhancement benefits all tables (backward compatible)
- Sorting is stable and consistent - ready to match in PALSearch window (Prompt 9)

---

### Prompt 9: Sorting Implementation - PALSearch Window

**Context**: Update PALSearch window sorting to match the UI table sorting.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, update the PALSearch window sorting in ui_pal_data.ahk.

Currently the _ScoreAndSort method (lines 158-218) sorts by score DESC, then use_count DESC, then name ASC.

Update this to sort by:
1. Score DESC (exact match > starts with > contains) - keep this
2. Type ASC (alphabetically: app, dept, form, jw, pal, url) - add this
3. Use count DESC (frecency) - keep this
4. Name ASC (alphabetically) - keep this

This ensures that:
- Most relevant matches appear first (by score)
- Within same score, items are grouped by type
- Within same type, frequently used items appear first
- Within same frequency, alphabetically sorted

Also update the Search method to apply this same sorting when no query is provided (when returning all items), so the full list is always consistently sorted.

Make sure the bubble sort logic correctly handles the 4-level comparison.
```

**Expected Outcome**: PALSearch window sorted consistently with UI table.

**Dev Notes - Prompt 9 Completed**:
- ✅ Updated `_ScoreAndSort()` method (lines 195-225 in `ui_pal_data.ahk`)
  - Changed sorting order to: Score DESC → Type ASC → Use Count DESC → Name ASC
  - Added type comparison in the bubble sort logic (lines 202-224)
  - When scores are equal, items now group by type alphabetically
  - Within same type, frecency (use_count) determines order
  - Within same frequency, alphabetical by name
- ✅ Created `_SortByTypeAndName()` method (lines 244-284 in `ui_pal_data.ahk`)
  - New helper method for sorting when no query is provided
  - Simple 2-level sort: Type ASC → Name ASC
  - Uses same bubble sort pattern for consistency
- ✅ Updated `Search()` method (lines 94-114 in `ui_pal_data.ahk`)
  - Empty query now calls `_SortByTypeAndName()` instead of returning raw cache
  - Filtered results without query also call `_SortByTypeAndName()`
  - Ensures full list is always consistently sorted
- ✅ **Critical bug fixed in `DB_ListPALItems()`** (lines 700-725 in `ui_database.ahk`)
  - **Issue found**: Method was returning raw array instead of `_OkObj(rows)`
  - **Impact**: JavaScript couldn't access `payload.data` because data wasn't wrapped properly
  - **Fix**: Changed return to `this._OkObj(rows)` (line 720) to match KBA/Remap pattern
  - **Fix**: Changed error return to `this._ErrObj("E_DB", e.Message)` (line 723)
  - This was causing PAL items not to load in the UI table
- ✅ PALSearch window and UI table now use identical sorting when browsing (type → name)
- ✅ PALSearch window prioritizes relevance when searching (score → type → use_count → name)
- No linter errors
- **Data loading issue resolved** - seed data should now appear in table

**Additional UX Updates - Per User Feedback**:
- ✅ Fixed visual grouping border to extend across entire row (CSS change at line 1147 in `styles.css`)
  - Changed from `td.type-group-start` to `tr.type-group-start td`
  - Border now spans all columns, not just Type column
- ✅ Updated `renderPALTable()` to apply class to TR instead of TD (lines 36-67 in `pal-operations.js`)
  - Manually builds rows instead of using updateTable helper to have more control
  - Applies `type-group-start` class to entire row
- ✅ Removed form, dept, and pal options from type dropdown (lines 932-934 in `index.html`)
  - Only app, jw, and url types available now
  - **Ordered alphabetically**: Application, Jumpword, URL
- ✅ Replaced Metadata field with Name field (lines 946-950 in `index.html`)
  - Label: "Name"
  - Helper text: "The name that you will search for in PALSearch to find this action."
  - Visible to user instead of hidden
- ✅ Updated jumpword modal (lines 627-640 in `app.js`):
  - Placeholder changed to "ex: MyQ"
  - Helper text: "Type the jumpword exactly, including any spaces between words"
  - Name field made readonly for jumpwords (background: surface-2, cursor: not-allowed)
  - Name auto-populates from jumpword value (no "JW:" prefix)
- ✅ Updated application modal (lines 659-677 in `app.js`):
  - Single input field with "Find Application" button
  - Removed separate executable/window title fields
  - Button calls `bridge.findApplication()` (placeholder function at lines 819-822)
  - Hidden window title field retained for future use
- ✅ Updated `generatePALName()` (lines 700-723 in `app.js`)
  - Removed form, dept, pal cases
  - Jumpword now uses value directly as name (no prefix)
  - URL extracts domain
  - App capitalizes executable name
- ✅ Updated `savePAL()` to validate name field (lines 774-781)
  - Checks name is not empty before saving
- ✅ Added `bridge.spread` of PALOperations (line 93 in `app.js`)
  - PALOperations methods now available on bridge object
- ✅ **Implemented `findApplication()` function** (lines 823-876 in `app.js`)
  - Calls `api.tools.getRunningApps()` to get list from AHK
  - Shows numbered list of running applications via prompt dialog
  - Displays exe name and window title (truncated to 40 chars)
  - User enters number to select
  - Populates `pal-primary-value` field with selected exe
  - Stores window title in hidden `pal-window-title` field
  - Auto-generates name after selection
  - Full error handling with user-friendly messages
- ✅ **Created AHK method `GetRunningApplications()`** (lines 572-633 in `ui.ahk`)
  - Uses `WinGetList()` to get all windows
  - Gets process name and window title for each
  - Filters out system processes (ApplicationFrameHost, TextInputHost)
  - Deduplicates by process name (first window only)
  - Returns array of Maps with exe, title, hwnd
  - Sorted alphabetically by exe name
  - Wrapped in `_OkObj()` for RPC compatibility
- ✅ Added RPC handler `tools.getRunningApps` (line 280 in `ui.ahk`)
- ✅ Added API method `api.tools.getRunningApps()` (line 76 in `app.js`)
- ✅ **Fixed PALDataProvider cache loading** (lines 56-64 in `ui_pal_data.ahk`)
  - **Issue**: PALSearch window was empty because DB_ListPALItems() now returns _OkObj(rows)
  - **Impact**: PALDataProvider expected array but got Map object
  - **Fix**: Added unwrapping logic to extract result["data"] array
  - Checks for valid _OkObj structure before accessing data
  - Falls back to empty array on error
  - This fixes PALSearch window (CapsLock+Space) to show seed data and user-added items
- ✅ **Removed preview pane** per user request (removed lines 527-529 in `index.html`)
  - Preview pane removed from PAL tab
  - Table selection still works but doesn't show preview
  - Removed renderPALPreview() calls from selection handlers
- ✅ **Enhanced Find Application feature** per user request:
  - **AHK Backend** (lines 572-639 in `ui.ahk`):
    - Updated `GetRunningApplications()` to use shell:AppsFolder
    - Uses COM to access all installed Windows applications
    - Returns app name, exe, and path
    - Sorted alphabetically by application name
    - Much more complete list than just running processes
  - **Application Picker Modal** (lines 993-1026 in `index.html`):
    - Properly themed modal with search functionality
    - Table with columns: Application, Source (exe)
    - Search box filters in real-time
    - Click to select, double-click to confirm
    - Cancel and Select buttons
    - Escape key support
  - **JavaScript Implementation** (lines 825-975 in `app.js`):
    - `findApplication()`: Shows modal picker instead of prompt
    - `showApplicationPicker()`: Modal lifecycle management with Promise
    - Real-time search filtering
    - Row selection and double-click support
    - Populates exe field and auto-generates name
  - **Instructions Modal** (lines 1028-1079 in `index.html`):
    - "How to Find EXE" modal with step-by-step instructions
    - Method 1: Task Manager approach
    - Method 2: Desktop shortcut properties
    - List of common application exe names
    - Properly themed with cards
  - **Helper Link** (line 673 in `app.js`):
    - Blue clickable link "How to find .exe"
    - Shows after "...choose from installed apps"
    - Opens instructions modal when clicked
    - Styled with --color-primary
  - `showFindExeHelp()` function (lines 977-1008 in `app.js`)
- ✅ **Updated loading screen** (lines 493-518 in `libs/WebViewToo.ahk`)
  - Removed "WebViewToo documentation being reworked" message
  - Created branded PENPal loading screen with:
    - **PAL robot icon** (fully colored, simplified static version)
    - **Color scheme**:
      - Body/arms/head: Blue metallic (#5c7cbe) at 0.9 opacity
      - Antenna: Gold/yellow (#e6b547)
      - Antenna tip: Soft purple (#a78bfa) - complementary accent
      - Face display: Light cyan (#d4f4f4) at 0.95 opacity
      - Eyes: Dark blue (#2d4a7c) - strong contrast against cyan face
    - Smile removed for cleaner look
    - Professional, friendly robot with complementary color palette
    - "P.E.N.P.A.L." title with proper letter spacing
    - "Loading your productivity suite..." subtitle
    - Animated loading bar with smooth wave animation
    - Dark theme (#0b0d11 background) matching app colors
    - Professional centered layout
  - Shows while WebView initializes and app loads
- All changes maintain consistency with existing patterns
- No linter errors (only pre-existing #Include warnings)

---

### Prompt 10: Testing and Polish

**Context**: Verify the complete feature works end-to-end and polish any rough edges.

**Task**:
```
In the PENPal Webviewtoo Rewrite application, verify and polish the PAL items management feature:

1. Test the complete workflow:
   - Verify seed data loads in the table on app start
   - Test adding each type of PAL item (jw, url, app, form, dept, pal)
   - Test modifying existing items
   - Test deleting items
   - Verify items immediately appear/update in both the table and PALSearch
   - Verify sorting works correctly in both UI and PALSearch

2. Add any missing error handling:
   - Form validation for required fields
   - Duplicate name detection
   - Invalid executable/URL format detection

3. Polish the UI:
   - Ensure all hover effects work
   - Verify modal opens/closes smoothly
   - Check that preview pane updates correctly
   - Confirm filter works properly
   - Ensure empty states show appropriate messages

4. Verify integration:
   - PALSearch window (CapsLock+Space) shows items in correct sort order
   - Executing items from PALSearch increments use_count
   - Changes in the UI immediately affect PALSearch behavior

5. Add any missing helper text or tooltips to guide users through the add/modify process

If you find any issues, fix them and document what was corrected.
```

**Expected Outcome**: Fully functional, polished feature with comprehensive testing completed.

---

## Implementation Strategy Summary

### Phase 1: Backend Foundation (Prompts 1-2)
- Wire up RPC handlers connecting existing database methods
- Create comprehensive JavaScript data operations module
- Establish bidirectional communication between UI and backend

### Phase 2: Basic UI Structure (Prompts 3-4)
- Build table UI with proper styling matching existing tabs
- Add toolbar with Add/Modify/Delete buttons
- Implement bridge functions for all user actions
- Set up row selection and filtering

### Phase 3: Modal and Form Logic (Prompts 5-6)
- Create adaptive modal that changes based on item type
- Implement dynamic form field generation
- Add automatic name generation from user inputs
- Build validation logic

### Phase 4: Preview Enhancement (Prompt 7)
- Implement detailed preview pane
- Connect preview to row selection
- Format metadata and timestamps properly

### Phase 5: Sorting Optimization (Prompts 8-9)
- Implement consistent 4-level sorting in UI
- Apply same sorting to PALSearch window
- Ensure visual grouping by type

### Phase 6: Integration and Polish (Prompt 10)
- End-to-end testing
- Error handling verification
- UX polish and refinement

---

## Why This Implementation Will Succeed

### 1. Incremental Approach
Each prompt builds on the previous one with clear dependencies. We establish backend first, then data layer, then UI, then enhancements. No prompt depends on future work.

### 2. Strong Existing Patterns
The application already has working implementations for KBAs and Remaps. Each prompt explicitly references these as templates, ensuring consistent code style and structure.

### 3. Existing Infrastructure
All the hard parts already exist:
- Database methods work (`DB_SavePALItem`, `DB_ListPALItems`, etc.)
- Execution logic works (`ui_pal.ahk` handles all 6 types)
- Data provider works (caching, searching, filtering)
- RPC system works (just needs handler wiring)

### 4. Focused Scope
Each prompt handles ONE concern:
- Prompt 1: Just RPC handlers (4 functions)
- Prompt 2: Just JavaScript module (6 functions)
- Prompt 3: Just HTML structure (no logic)
- And so on...

### 5. Clear Specifications
Every prompt includes:
- Exact file paths and line numbers
- Specific function names and parameters
- Reference implementations to copy
- Expected behavior details

### 6. Type Safety
The type system is generic - the same `DB_SavePALItem` method handles all 6 types. No type-specific database or RPC logic needed.

### 7. Immediate Feedback
Changes take effect immediately because:
- RPC emits "pal.changed" events after mutations
- JavaScript subscribes to these events
- PALSearch uses the same database and cache
- No app restart needed

### 8. Testing Built In
Prompt 10 is entirely dedicated to verification, catching any issues from previous prompts.

### 9. Known Working Patterns
Every major component (modals, tables, sorting, filtering) already exists in working form for KBAs/Remaps. We're essentially copying and adapting, not creating from scratch.

### 10. Separation of Concerns
Backend (AHK) and frontend (JS) are cleanly separated through RPC. Changes to one don't break the other, and each prompt works within one layer at a time.

---

## Expected Results

### User Capabilities After Implementation
- ✅ View all PAL items in a sortable, filterable table
- ✅ Add new PAL items of any type through guided forms
- ✅ Modify existing PAL items with pre-filled forms
- ✅ Delete PAL items with confirmation
- ✅ See detailed preview of selected items
- ✅ Immediate availability in PALSearch window
- ✅ Consistent sorting across UI and PALSearch
- ✅ Automatic name generation based on item type
- ✅ Metadata support for advanced configurations
- ✅ Usage tracking (frecency-based sorting)

### Technical Achievements
- Complete CRUD operations via RPC
- Event-driven UI updates
- Type-adaptive form generation
- Consistent sorting algorithms
- Full integration with existing PALSearch execution
- Maintained code consistency with KBAs/Remaps patterns

---

## Notes for Implementation

1. **Execute prompts in order** - each builds on the previous
2. **Test after each prompt** - don't wait until the end
3. **Reference existing code** - KBAs and Remaps provide perfect templates
4. **Maintain consistency** - styling, naming conventions, error handling patterns
5. **Leverage existing infrastructure** - don't rebuild what already works
6. **Document changes** - if you deviate from the prompts, note why

---

## File Reference Guide

### Files to Modify
- `ui.ahk` - Add/update RPC handlers (Prompt 1)
- `ui_database.ahk` - Add DB_TogglePALItem method (Prompt 1)
- `ui/js/pal-operations.js` - CREATE NEW (Prompt 2)
- `ui/index.html` - Replace PAL tab content, add modal (Prompts 3, 5)
- `ui/app.js` - Add bridge functions (Prompts 4, 6, 7)
- `ui_pal_data.ahk` - Update sorting logic (Prompt 9)

### Files to Reference (Templates)
- `ui/js/kba-operations.js` - Template for data operations
- `ui/js/remap-operations.js` - Template for data operations
- Lines 360-394 in `ui/index.html` - KBA toolbar/filter styling
- Lines 420-476 in `ui/index.html` - Remaps table/preview styling
- Lines 840-900 in `ui/index.html` - Remap modal structure
- Existing bridge functions in `ui/app.js` - Pattern reference

### Files That Already Work (Don't Modify)
- `ui_pal.ahk` - PALSearch window and execution logic
- `ui_database.ahk` - DB_SavePALItem, DB_ListPALItems, DB_DeletePALItem
- `ui_pal_data.ahk` - Data provider class (except sorting update)

---

## Completion Checklist

After completing all prompts, verify:

- [ ] Seed data displays in table on app startup
- [ ] Can add jumpword items
- [ ] Can add URL items
- [ ] Can add app items
- [ ] Can add form items
- [ ] Can add dept items
- [ ] Can add PAL action items
- [ ] Can modify existing items
- [ ] Can delete items
- [ ] Table sorts by type then name
- [ ] Filter works on all columns
- [ ] Preview pane shows all details
- [ ] Modal adapts to item type
- [ ] Name auto-generates correctly
- [ ] PALSearch window shows same items
- [ ] PALSearch window sorts correctly
- [ ] Executing items increments use_count
- [ ] Changes appear immediately (no restart)
- [ ] All hover effects work
- [ ] All click handlers work
- [ ] Error messages display properly
- [ ] Empty states show appropriate messages

---

*This document was created as a comprehensive guide for implementing the PALSearch management UI. Follow the prompts in order for best results.*

