// ui/js/kba-operations.js
// KBA-related bridge methods factored out of app.js.

const KBAOperations = {
    async loadKBAs() {
        if (!this.ready) return;

        try {
            const payload = await api.data.listKBAs();
            let kbas = payload.ok ? (payload.data || []) : [];
            const collator = new Intl.Collator(undefined, { numeric: true, sensitivity: 'base' });
            kbas = kbas.map(r => ({
                ...r,
                use_count: Number(r.use_count) || 0,
                trigger: (r.trigger || '')
            })).sort((a, b) => {
                const ta = a.trigger.trim();
                const tb = b.trigger.trim();
                const ad = /^\d/.test(ta);
                const bd = /^\d/.test(tb);
                if (ad !== bd) return ad ? -1 : 1;
                return collator.compare(ta, tb);
            });
            store.set({ kbas });
            this.renderKBAs(kbas);
        } catch (error) {
            console.error('Failed to load KBAs:', error.code || error.message);
        }
    },

    async importKBAs() {
        // Create ephemeral file input
        const input = document.createElement('input');
        input.type = 'file';
        input.accept = '.ahk,.txt';
        input.style.display = 'none';
        document.body.appendChild(input);

        const readFile = (file) => new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result || '');
            reader.onerror = () => reject(reader.error || new Error('Failed to read file'));
            reader.readAsText(file);
        });

        input.onchange = async () => {
            try {
                const file = input.files && input.files[0];
                if (!file) return;
                const text = await readFile(file);
                const items = parseAHKHotstrings(text);
                if (!items.length) {
                    alert('No hotstrings found in the selected file.');
                    return;
                }

                let imported = 0, skipped = 0;
                for (const it of items) {
                    try {
                        const trigger = String(it.trigger || '').trim();
                        const replacement = String(it.replacement || '');
                        if (!trigger || !replacement) { skipped++; continue; }
                        const payload = await window.api.data.saveKBA({
                            trigger,
                            replacement,
                            action_type: 'text',
                            action_data: replacement,
                            enabled: 1,
                            tags: '',
                            skipDuplicateCheck: true  // Allow duplicates during import
                        });
                        if (!payload || payload.ok !== true) { skipped++; continue; }
                        imported++;
                    } catch { skipped++; }
                }

                await KBAOperations.loadKBAs.call(this);
                alert(`Import complete. Imported: ${imported}, Skipped: ${skipped}`);
            } catch (e) {
                alert('Import failed: ' + (e && (e.message || e.toString())));
            } finally {
                document.body.removeChild(input);
            }
        };

        input.click();

        // Parser supports ::trigger::replacement and :flags:trigger::replacement, with optional ( ... ) blocks
        function parseAHKHotstrings(text) {
            const list = [];
            if (!text) return list;
            const norm = text.replace(/\r\n/g, '\n').replace(/\r/g, '\n');
            const lines = norm.split('\n');
            for (let i = 0; i < lines.length; i++) {
                let line = lines[i].trim();
                if (!line) continue;
                if (line.startsWith(';')) continue; // comment line

                // :flags:trigger::rest
                let m = line.match(/^\s*:([^:]*)[:]([^:]+)::(.*)$/);
                if (m) {
                    const trigger = (m[2] || '').trim();
                    let rest = m[3] || '';
                    let replacement = '';
                    if (rest === '') {
                        // look for multiline block
                        let j = i + 1;
                        while (j < lines.length && lines[j].trim() === '') j++;
                        if (j < lines.length && lines[j].trim() === '(') {
                            j++;
                            const block = [];
                            while (j < lines.length && lines[j].trim() !== ')') { block.push(lines[j]); j++; }
                            replacement = block.join('\r\n');
                            i = j; // advance to ')'
                        }
                    } else {
                        replacement = rest;
                    }
                    if (trigger && replacement) list.push({ trigger, replacement });
                    continue;
                }

                // ::trigger::rest
                m = line.match(/^\s*::([^:]+)::(.*)$/);
                if (m) {
                    const trigger = (m[1] || '').trim();
                    let rest = m[2] || '';
                    let replacement = '';
                    if (rest === '') {
                        let j = i + 1;
                        while (j < lines.length && lines[j].trim() === '') j++;
                        if (j < lines.length && lines[j].trim() === '(') {
                            j++;
                            const block = [];
                            while (j < lines.length && lines[j].trim() !== ')') { block.push(lines[j]); j++; }
                            replacement = block.join('\r\n');
                            i = j;
                        }
                    } else {
                        replacement = rest;
                    }
                    if (trigger && replacement) list.push({ trigger, replacement });
                    continue;
                }
            }
            return list;
        }
    },
    renderKBAs(kbas) {
        const tbody = document.getElementById('kba-list');
        const emptyHtml = '<tr><td colspan="3" class="empty-state">No KBAs found. Click "Add KBA" to create your first one.</td></tr>';
        updateTable(
            tbody,
            kbas || [],
            (r) => r.id,
            (r) => `
                    <td>${this.escape(r.trigger || '')}</td>
                    <td>${this.escape(r.replacement || '')}</td>
                    <td>${Number(r.use_count) || 0}</td>
                `,
            emptyHtml
        );

        if (!this.kbaSelectionInited && tbody) {
            this.kbaSelectionInited = true;
            tbody.addEventListener('click', (e) => {
                const tr = e.target && e.target.closest ? e.target.closest('tr') : null;
                if (!tr || !tbody.contains(tr)) return;
                const wasSelected = tr.classList.contains('selected');
                Array.from(tbody.querySelectorAll('tr')).forEach(row => row.classList.remove('selected'));
                if (!wasSelected) tr.classList.add('selected');

                const current = tbody.querySelector('tr.selected');
                const id = current ? current.getAttribute('data-id') : '';
                this.updateKbaPreview(id);
            });
            // Initialize preview to placeholder on first render
            this.updateKbaPreview('');
        }
    },

    filterKBAs(query) {
        const q = String(query || '').toLowerCase();
        const { kbas } = store.get();
        const filtered = !q ? kbas : kbas.filter(k =>
            (k.trigger || '').toLowerCase().includes(q) ||
            (k.replacement || '').toLowerCase().includes(q)
        );
        this.renderKBAs(filtered);
    },

    updateKbaPreview(id) {
        const panel = document.querySelector('#tab-kbas .detail-panel');
        if (!panel) return;

        const header = '<div class="text-md font-medium mb-2" style="font-family: var(--font-sans);">Replacement Text:</div>';

        if (!id) {
            panel.innerHTML = header + '<p class="detail-placeholder">Select a row to preview KBA details</p>';
            return;
        }

        const { kbas } = window.store.get();
        const kba = (kbas || []).find(k => String(k.id) === String(id));
        if (!kba) {
            panel.innerHTML = header + '<p class="detail-placeholder">Select a row to preview KBA details</p>';
            return;
        }

        const safeReplacement = this.escape(kba.replacement || '');
        panel.innerHTML = header + `<div class="text-md" style="white-space: pre-wrap; font-family: var(--font-sans);">${safeReplacement}</div>`;
    },

    async updateKbaUsage(id) {
        const row = document.querySelector(`#kba-list tr[data-id="${id}"]`);
        if (row) {
            const useCountCell = row.cells[2];
            if (useCountCell) {
                const currentCount = Number(useCountCell.textContent) || 0;
                useCountCell.textContent = String(currentCount + 1);
            }
        }
        const { kbas } = store.get();
        const kba = kbas.find(k => k.id === id);
        if (kba) {
            const current = Number(kba.use_count) || 0;
            kba.use_count = current + 1;
            store.set({ kbas });
        }
    },

    async toggleKBA(id) {
        if (!this.ready) return;

        try {
            await api.data.toggleKBA(id);
            await this.loadKBAs();
        } catch (error) {
            console.error('Failed to toggle KBA:', error.code || error.message);
        }
    },

    async deleteKBA(id) {
        if (!this.ready) return;

        const confirmed = await this.showDeleteConfirmation(id);
        if (!confirmed) return;

        try {
            await api.data.deleteKBA(id);
            await this.loadKBAs();
        } catch (error) {
            console.error('Failed to delete KBA:', error.code || error.message);
        }
    },

    showAddKBA() {
        const overlay = document.getElementById('modal-add-kba');
        const form = document.getElementById('form-add-kba');
        const btnCancel = document.getElementById('add-kba-cancel');
        if (!overlay || !form) return;

        form.reset();
        const enabledCheckbox = document.getElementById('add-kba-enabled');
        if (enabledCheckbox) enabledCheckbox.checked = true;

        overlay.classList.remove('hidden');
        overlay.removeAttribute('hidden');
        overlay.setAttribute('aria-hidden', 'false');

        // Auto-focus the first input field
        setTimeout(() => {
            const triggerInput = document.getElementById('add-kba-trigger');
            if (triggerInput) {
                try { triggerInput.focus(); } catch {}
            }
        }, 50);

        const close = () => {
            overlay.classList.add('hidden');
            overlay.setAttribute('hidden', '');
            overlay.setAttribute('aria-hidden', 'true');
            form.onsubmit = null;
            btnCancel && (btnCancel.onclick = null);
            overlay.onclick = null;
            document.removeEventListener('keydown', onKey);
            // Notify host that modal is closed
            try { window.api?.bridge?.notifyModalClosed?.('kba'); } catch {}
        };

        const onKey = (e) => {
            if (e.key === 'Escape') close();
        };
        document.addEventListener('keydown', onKey);

        overlay.onclick = (e) => { if (e.target === overlay) close(); };
        btnCancel && (btnCancel.onclick = (e) => { e.preventDefault(); close(); });

        form.onsubmit = async (e) => {
            e.preventDefault();
            const trigger = document.getElementById('add-kba-trigger').value.trim();
            const replacement = document.getElementById('add-kba-replacement').value;
            const tags = '';
            const enabled = 1;

            if (!trigger || !replacement) {
                alert('Trigger and Replacement are required.');
                return;
            }

            try {
                const kbaData = { trigger, replacement, action_type: 'text', action_data: replacement, tags, enabled };
                const payload = await api.data.saveKBA(kbaData);
                
                // Handle duplicate trigger error
                if (!payload.ok && payload.error?.code === 'E_DUPLICATE_TRIGGER') {
                    const existing = payload.error.existing || {};
                    const msg = `A KBA with the trigger "${existing.trigger || trigger}" already exists.\n\n` +
                                `Replacement: ${existing.replacement || 'N/A'}\n\n` +
                                `Please use a different trigger or modify the existing KBA.`;
                    alert(msg);
                    return;
                }
                
                if (!payload.ok) throw new Error(payload.error?.message || 'Failed to save KBA');
                const newId = payload.data?.id;
                close();
                await KBAOperations.loadKBAs();
                // Auto-select the newly created KBA and show preview
                if (newId) {
                    setTimeout(() => {
                        const tbody = document.getElementById('kba-list');
                        if (tbody) {
                            const row = tbody.querySelector(`tr[data-id="${newId}"]`);
                            if (row) {
                                row.classList.add('selected');
                                KBAOperations.updateKbaPreview(newId);
                            }
                        }
                    }, 50);
                }
            } catch (err) {
                console.error('Failed to save KBA:', err.code || err.message);
                alert('Failed to save KBA: ' + (err.code ? `${err.code}: ${err.message}` : err.message));
            }
        };
    },

    showModifyKBA() {
        const tbody = document.getElementById('kba-list');
        if (!tbody) {
            alert('KBA list not available.');
            return;
        }
        const selected = tbody.querySelector('tr.selected');
        if (!selected) {
            alert('Please select a KBA to modify.');
            return;
        }

        const id = selected.getAttribute('data-id');
        const { kbas } = window.store.get();
        const kba = (kbas || []).find(k => k.id === id);
        if (!kba) {
            alert('Selected KBA not found.');
            return;
        }

        const overlay = document.getElementById('modal-add-kba');
        const form = document.getElementById('form-add-kba');
        const btnCancel = document.getElementById('add-kba-cancel');
        const titleEl = document.getElementById('add-kba-title');
        if (!overlay || !form) return;

        // Prefill
        titleEl && (titleEl.textContent = 'Modify KBA');
        const trigEl = document.getElementById('add-kba-trigger');
        const replEl = document.getElementById('add-kba-replacement');
        if (trigEl) trigEl.value = String(kba.trigger || '');
        if (replEl) replEl.value = String(kba.replacement || '');

        // Open
        overlay.classList.remove('hidden');
        overlay.removeAttribute('hidden');
        overlay.setAttribute('aria-hidden', 'false');

        const close = () => {
            overlay.classList.add('hidden');
            overlay.setAttribute('hidden', '');
            overlay.setAttribute('aria-hidden', 'true');
            form.onsubmit = null;
            btnCancel && (btnCancel.onclick = null);
            overlay.onclick = null;
            document.removeEventListener('keydown', onKey);
            // Restore title
            titleEl && (titleEl.textContent = 'Add KBA');
        };

        const onKey = (e) => {
            if (e.key === 'Escape') close();
        };
        document.addEventListener('keydown', onKey);

        overlay.onclick = (e) => { if (e.target === overlay) close(); };
        btnCancel && (btnCancel.onclick = (e) => { e.preventDefault(); close(); });

        form.onsubmit = async (e) => {
            e.preventDefault();
            const trigger = document.getElementById('add-kba-trigger').value.trim();
            const replacement = document.getElementById('add-kba-replacement').value;
            const tags = kba.tags || '';
            const enabled = 1;

            if (!trigger || !replacement) {
                alert('Trigger and Replacement are required.');
                return;
            }

            try {
                // Pass id to update existing row. DB layer uses INSERT OR REPLACE,
                // which resets use_count to default (0) on changes.
                const kbaData = { id, trigger, replacement, action_type: 'text', action_data: replacement, tags, enabled };
                const payload = await window.api.data.saveKBA(kbaData);
                
                // Handle duplicate trigger error
                if (!payload.ok && payload.error?.code === 'E_DUPLICATE_TRIGGER') {
                    const existing = payload.error.existing || {};
                    const msg = `A KBA with the trigger "${existing.trigger || trigger}" already exists.\n\n` +
                                `Replacement: ${existing.replacement || 'N/A'}\n\n` +
                                `Please use a different trigger or modify the existing KBA.`;
                    alert(msg);
                    return;
                }
                
                if (!payload.ok) throw new Error(payload.error?.message || 'Failed to save KBA');
                close();
                // Ensure immediate UI refresh while AHK emits kbas.changed
                await KBAOperations.loadKBAs.call(this);
                // Re-select the modified KBA and update preview
                setTimeout(() => {
                    const tbody = document.getElementById('kba-list');
                    if (tbody) {
                        const row = tbody.querySelector(`tr[data-id="${id}"]`);
                        if (row) {
                            row.classList.add('selected');
                            KBAOperations.updateKbaPreview(id);
                        }
                    }
                }, 50);
            } catch (err) {
                console.error('Failed to modify KBA:', err.code || err.message);
                alert('Failed to modify KBA: ' + (err.code ? `${err.code}: ${err.message}` : err.message));
            }
        };
    }
};

window.KBAOperations = KBAOperations;

