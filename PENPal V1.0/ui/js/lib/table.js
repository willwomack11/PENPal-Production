// ui/js/lib/table.js
// Keyed table reconciliation helper shared by UI modules.

const updateTable = (tbody, rows, keyFn, renderCells, emptyHtml) => {
    if (!tbody) return;
    const list = Array.isArray(rows) ? rows : [];
    
    // Get the table element to preserve column widths
    const table = tbody.closest('table');
    const headerRow = table?.querySelector('thead tr');
    const columnWidths = [];
    
    if (headerRow) {
        const headerCells = headerRow.querySelectorAll('th');
        headerCells.forEach(th => {
            columnWidths.push({
                width: th.style.width || '',
                minWidth: th.style.minWidth || ''
            });
        });
    }
    
    if (list.length === 0) {
        tbody.innerHTML = emptyHtml || '';
        return;
    }

    const hasEmpty = tbody.querySelector('td.empty-state');
    if (hasEmpty) tbody.innerHTML = '';

    const desired = new Map(list.map(r => [String(keyFn(r)), r]));
    const existingRows = new Map();

    Array.from(tbody.children).forEach(tr => {
        const id = tr.getAttribute('data-id');
        if (!desired.has(id)) {
            tr.remove();
            return;
        }
        existingRows.set(id, tr);
    });

    tbody.innerHTML = '';

    list.forEach((row, index) => {
        const id = String(keyFn(row));
        let tr = existingRows.get(id);

        if (tr) {
            const html = renderCells(row, index, list);
            if (tr._html !== html) {
                tr.innerHTML = html;
                tr._html = html;
            }
        } else {
            tr = document.createElement('tr');
            tr.setAttribute('data-id', id);
            const html = renderCells(row, index, list);
            tr.innerHTML = html;
            tr._html = html;
        }

        // Apply preserved column widths to new cells
        if (columnWidths.length > 0) {
            const cells = tr.querySelectorAll('td, th');
            cells.forEach((cell, cellIndex) => {
                if (columnWidths[cellIndex]) {
                    if (columnWidths[cellIndex].width) {
                        cell.style.width = columnWidths[cellIndex].width;
                    }
                    if (columnWidths[cellIndex].minWidth) {
                        cell.style.minWidth = columnWidths[cellIndex].minWidth;
                    }
                }
            });
        }

        tbody.appendChild(tr);
    });
};

window.updateTable = updateTable;

/**
 * Save column widths to localStorage
 * @param {HTMLTableElement} table - The table element
 */
const saveColumnWidths = (table) => {
    if (!table) return;
    
    const tableId = table.id || table.getAttribute('data-table-id') || 'default';
    const headerRow = table.querySelector('thead tr');
    if (!headerRow) return;
    
    const columnWidths = [];
    const headerCells = headerRow.querySelectorAll('th');
    
    headerCells.forEach(th => {
        columnWidths.push({
            width: th.style.width || '',
            minWidth: th.style.minWidth || ''
        });
    });
    
    localStorage.setItem(`table-column-widths-${tableId}`, JSON.stringify(columnWidths));
};

/**
 * Load and apply saved column widths
 * @param {HTMLTableElement} table - The table element
 */
const loadColumnWidths = (table) => {
    if (!table) return;
    
    const tableId = table.id || table.getAttribute('data-table-id') || 'default';
    const savedWidths = localStorage.getItem(`table-column-widths-${tableId}`);
    
    if (!savedWidths) return;
    
    try {
        const columnWidths = JSON.parse(savedWidths);
        const headerRow = table.querySelector('thead tr');
        if (!headerRow) return;
        
        const headerCells = headerRow.querySelectorAll('th');
        
        headerCells.forEach((th, index) => {
            if (columnWidths[index]) {
                if (columnWidths[index].width) {
                    th.style.width = columnWidths[index].width;
                    th.style.minWidth = columnWidths[index].minWidth;
                }
            }
        });
        
        // Apply widths to all existing rows
        const allRows = table.querySelectorAll('tr');
        allRows.forEach(row => {
            const cells = row.querySelectorAll('td, th');
            cells.forEach((cell, cellIndex) => {
                if (columnWidths[cellIndex]) {
                    if (columnWidths[cellIndex].width) {
                        cell.style.width = columnWidths[cellIndex].width;
                        cell.style.minWidth = columnWidths[cellIndex].minWidth;
                    }
                }
            });
        });
    } catch (e) {
        console.warn('Failed to load saved column widths:', e);
    }
};

/**
 * Enable column resizing for a table
 * @param {HTMLTableElement} table - The table element to make resizable
 */
const enableTableResize = (table) => {
    if (!table) return;
    
    const thead = table.querySelector('thead');
    if (!thead) return;
    
    // Load saved column widths first
    loadColumnWidths(table);
    
    const ths = thead.querySelectorAll('th');
    
    ths.forEach((th, index) => {
        // Skip last column (no resize needed)
        if (index === ths.length - 1) return;
        
        // Create resize handle
        const handle = document.createElement('div');
        handle.style.cssText = `
            position: absolute;
            top: 0;
            right: 0;
            width: 5px;
            height: 100%;
            cursor: col-resize;
            user-select: none;
            z-index: 1;
        `;
        
        // Make th position relative for handle positioning
        th.style.position = 'relative';
        th.appendChild(handle);
        
        let startX, startWidth;
        
        const onMouseDown = (e) => {
            e.preventDefault();
            startX = e.pageX;
            startWidth = th.offsetWidth;
            
            document.addEventListener('mousemove', onMouseMove);
            document.addEventListener('mouseup', onMouseUp);
            document.body.style.cursor = 'col-resize';
            document.body.style.userSelect = 'none';
        };
        
        const onMouseMove = (e) => {
            const diff = e.pageX - startX;
            const newWidth = Math.max(50, startWidth + diff); // Min 50px
            
            // Resize the header cell
            th.style.width = newWidth + 'px';
            th.style.minWidth = newWidth + 'px';
            
            // Resize all corresponding cells in the column
            const allRows = table.querySelectorAll('tr');
            allRows.forEach(row => {
                const cells = row.querySelectorAll('td, th');
                if (cells[index]) {
                    cells[index].style.width = newWidth + 'px';
                    cells[index].style.minWidth = newWidth + 'px';
                }
            });
        };
        
        const onMouseUp = () => {
            document.removeEventListener('mousemove', onMouseMove);
            document.removeEventListener('mouseup', onMouseUp);
            document.body.style.cursor = '';
            document.body.style.userSelect = '';
            
            // Save column widths after resize
            saveColumnWidths(table);
        };
        
        handle.addEventListener('mousedown', onMouseDown);
    });
};

window.enableTableResize = enableTableResize;
