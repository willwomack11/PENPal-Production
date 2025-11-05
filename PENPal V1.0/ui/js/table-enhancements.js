// ui/js/table-enhancements.js
// Shared table enhancements: multi-select, right-click context menus

/**
 * Context menu for table rows
 */
class TableContextMenu {
    constructor() {
        this.menu = null;
        this.currentTable = null;
        this.callbacks = {};
        this.init();
    }

    init() {
        // Create context menu element
        this.menu = document.createElement('div');
        this.menu.id = 'table-context-menu';
        this.menu.className = 'context-menu';
        this.menu.style.cssText = `
            position: fixed;
            z-index: 10000;
            background: var(--color-surface-2);
            border: 1px solid var(--color-border);
            border-radius: var(--radius-sm);
            box-shadow: var(--shadow-2);
            padding: var(--space-2) 0;
            min-width: 150px;
            display: none;
        `;
        document.body.appendChild(this.menu);

        // Close menu on outside click or escape
        document.addEventListener('click', (e) => {
            if (!this.menu.contains(e.target)) {
                this.hide();
            }
        });

        document.addEventListener('contextmenu', (e) => {
            if (!this.menu.contains(e.target)) {
                // Let the row context menu handler show the menu
            }
        });

        document.addEventListener('keydown', (e) => {
            if (e.key === 'Escape') {
                this.hide();
            }
        });
    }

    show(x, y, options) {
        this.menu.innerHTML = '';
        
        options.forEach(option => {
            if (option.separator) {
                const separator = document.createElement('div');
                separator.style.cssText = `
                    height: 1px;
                    background: var(--color-border);
                    margin: var(--space-2) 0;
                `;
                this.menu.appendChild(separator);
            } else {
                const item = document.createElement('div');
                item.className = 'context-menu-item';
                item.textContent = option.label;
                item.style.cssText = `
                    padding: var(--space-3) var(--space-5);
                    cursor: pointer;
                    font-size: var(--font-size-sm);
                    color: var(--color-text);
                    transition: background 0.15s ease;
                `;
                
                if (option.disabled) {
                    item.style.opacity = '0.5';
                    item.style.cursor = 'not-allowed';
                } else {
                    item.addEventListener('mouseenter', () => {
                        item.style.background = 'var(--row-selected)';
                        item.style.color = 'var(--row-selected-text)';
                    });
                    item.addEventListener('mouseleave', () => {
                        item.style.background = 'transparent';
                        item.style.color = 'var(--color-text)';
                    });
                    item.addEventListener('click', () => {
                        option.action();
                        this.hide();
                    });
                }
                
                this.menu.appendChild(item);
            }
        });

        // Position menu
        this.menu.style.display = 'block';
        this.menu.style.left = x + 'px';
        this.menu.style.top = y + 'px';

        // Adjust if menu goes off screen
        const rect = this.menu.getBoundingClientRect();
        if (rect.right > window.innerWidth) {
            this.menu.style.left = (x - rect.width) + 'px';
        }
        if (rect.bottom > window.innerHeight) {
            this.menu.style.top = (y - rect.height) + 'px';
        }
    }

    hide() {
        this.menu.style.display = 'none';
    }
}

// Create singleton instance
const contextMenu = new TableContextMenu();

/**
 * Multi-select functionality for tables
 */
class TableMultiSelect {
    constructor(tbody, options = {}) {
        this.tbody = tbody;
        this.options = {
            onSelectionChange: options.onSelectionChange || (() => {}),
            onModify: options.onModify || null,
            onDelete: options.onDelete || null,
            getItemName: options.getItemName || ((row) => 'item'),
            ...options
        };
        this.lastClickedIndex = -1;
        this.init();
    }

    init() {
        // Handle row clicks
        this.tbody.addEventListener('click', (e) => {
            const tr = e.target.closest('tr');
            if (!tr || !this.tbody.contains(tr)) return;

            const rows = Array.from(this.tbody.querySelectorAll('tr'));
            const clickedIndex = rows.indexOf(tr);

            if (e.ctrlKey || e.metaKey) {
                // Ctrl+Click: Toggle individual row
                tr.classList.toggle('selected');
                this.lastClickedIndex = clickedIndex;
            } else if (e.shiftKey && this.lastClickedIndex >= 0) {
                // Shift+Click: Select range
                const start = Math.min(this.lastClickedIndex, clickedIndex);
                const end = Math.max(this.lastClickedIndex, clickedIndex);
                
                // Clear all selections first
                rows.forEach(row => row.classList.remove('selected'));
                
                // Select range
                for (let i = start; i <= end; i++) {
                    if (rows[i]) {
                        rows[i].classList.add('selected');
                    }
                }
            } else {
                // Regular click: Select only this row
                rows.forEach(row => row.classList.remove('selected'));
                tr.classList.add('selected');
                this.lastClickedIndex = clickedIndex;
            }

            this.options.onSelectionChange(this.getSelectedRows());
        });

        // Handle right-click context menu
        this.tbody.addEventListener('contextmenu', (e) => {
            const tr = e.target.closest('tr');
            if (!tr || !this.tbody.contains(tr)) return;

            e.preventDefault();
            e.stopPropagation();

            const selectedRows = this.getSelectedRows();
            
            // If right-clicked row is not selected, select only that row
            if (!tr.classList.contains('selected')) {
                Array.from(this.tbody.querySelectorAll('tr')).forEach(row => 
                    row.classList.remove('selected')
                );
                tr.classList.add('selected');
                selectedRows.length = 0;
                selectedRows.push(tr);
            }

            this.showContextMenu(e.clientX, e.clientY, selectedRows);
        });

        // Handle Delete key
        document.addEventListener('keydown', (e) => {
            if (e.key === 'Delete' && !this.isInputFocused()) {
                const selectedRows = this.getSelectedRows();
                if (selectedRows.length > 0 && this.options.onDelete) {
                    this.handleDelete(selectedRows);
                }
            }
        });
    }

    getSelectedRows() {
        return Array.from(this.tbody.querySelectorAll('tr.selected'));
    }

    getSelectedIds() {
        return this.getSelectedRows().map(tr => tr.getAttribute('data-id')).filter(Boolean);
    }

    showContextMenu(x, y, selectedRows) {
        const options = [];

        if (selectedRows.length === 1) {
            // Single selection: show Modify, Delete, and Quick Share
            if (this.options.onModify) {
                options.push({
                    label: 'Modify',
                    action: () => {
                        const id = selectedRows[0].getAttribute('data-id');
                        this.options.onModify(id);
                    }
                });
            }

            if (this.options.onDelete) {
                options.push({
                    label: 'Delete',
                    action: () => this.handleDelete(selectedRows)
                });
            }
            
            // Quick Share Link (single item only)
            if (this.options.onQuickShare) {
                if (options.length > 0) {
                    options.push({ separator: true });
                }
                options.push({
                    label: 'Quick Share Link',
                    action: () => {
                        const id = selectedRows[0].getAttribute('data-id');
                        this.options.onQuickShare(id);
                    }
                });
            }
        } else if (selectedRows.length > 1) {
            // Multiple selection: show only Delete
            if (this.options.onDelete) {
                options.push({
                    label: `Delete ${selectedRows.length} items`,
                    action: () => this.handleDelete(selectedRows)
                });
            }
        }

        if (options.length > 0) {
            contextMenu.show(x, y, options);
        }
    }

    async handleDelete(rows) {
        if (!this.options.onDelete || rows.length === 0) return;

        const ids = rows.map(tr => tr.getAttribute('data-id')).filter(Boolean);
        
        if (ids.length === 0) return;

        // For single item, use custom confirmation if provided
        if (ids.length === 1 && this.options.showDeleteConfirmation) {
            const confirmed = await this.options.showDeleteConfirmation(ids[0]);
            if (!confirmed) return;
            
            try {
                await this.options.onDelete(ids[0]);
            } catch (error) {
                console.error('Failed to delete item:', error);
                alert('Failed to delete item. Please try again.');
            }
        } else {
            // For multiple items, use simple confirmation
            const itemName = this.options.getItemName(rows[0]);
            const message = ids.length === 1 
                ? `Are you sure you want to delete this ${itemName}?`
                : `Are you sure you want to delete ${ids.length} ${itemName}s?`;

            if (!confirm(message)) return;

            // Delete all selected items
            try {
                for (const id of ids) {
                    await this.options.onDelete(id);
                }
            } catch (error) {
                console.error('Failed to delete items:', error);
                alert('Failed to delete some items. Please try again.');
            }
        }
    }

    isInputFocused() {
        const active = document.activeElement;
        return active && (
            active.tagName === 'INPUT' ||
            active.tagName === 'TEXTAREA' ||
            active.isContentEditable
        );
    }

    clearSelection() {
        this.getSelectedRows().forEach(row => row.classList.remove('selected'));
        this.lastClickedIndex = -1;
    }
}

// Export for use in other modules
window.TableMultiSelect = TableMultiSelect;
window.tableContextMenu = contextMenu;
