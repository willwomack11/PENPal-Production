// ui/js/lib/table.js
// Keyed table reconciliation helper shared by UI modules.

const updateTable = (tbody, rows, keyFn, renderCells, emptyHtml) => {
    if (!tbody) return;
    const list = Array.isArray(rows) ? rows : [];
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

        tbody.appendChild(tr);
    });
};

window.updateTable = updateTable;
