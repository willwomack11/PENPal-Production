// ui/js/remap-operations.js
// Remap-related bridge methods factored out of app.js.

const RemapOperations = {
    async loadRemaps() {
        if (!this.ready) return;

        try {
            const payload = await api.data.listRemaps();
            let remaps = (payload.ok ? (payload.data || []) : []).map(r => {
                const actionLabel = this.describeAction(r);
                return {
                    ...r,
                    use_count: Number(r.use_count) || 0,
                    source_chord: r.source_chord || '',
                    name: r.name || 'Custom Remap',
                    actionLabel: actionLabel
                };
            });
            const collator = new Intl.Collator(undefined, { numeric: true, sensitivity: 'base' });
            remaps = remaps.sort((a, b) => collator.compare(a.source_chord, b.source_chord));
            store.set({ remaps });
            this.renderRemaps(remaps);
        } catch (error) {
            console.error('Failed to load remaps:', error.code || error.message);
        }
    },

    describeAction(remap) {
        try {
            const actionType = String(remap?.action_type || '').toLowerCase();
            const actionData = remap?.action_data || '';
            const targetKeys = remap?.target_keys || '';
            const trigger = remap?.source_chord || 'this trigger';
            
            // Keyboard/mouse shortcuts: if target_keys exists and no action_type, it's a keyboard shortcut
            if (targetKeys && (!actionType || actionType === 'keys' || actionType === '')) {
                return `Use ${trigger} to send ${targetKeys}`;
            }
            
            // Application launch
            if ((actionType === 'app' || actionType === 'app.launch' || actionType === 'program') && actionData) {
                return `Use ${trigger} to open ${actionData}`;
            }
            
            // URL open
            if ((actionType === 'url' || actionType === 'url.open' || actionType === 'browser.open') && actionData) {
                return `Use ${trigger} to open ${actionData}`;
            }
            
            // Window actions
            if (actionType === 'window' && actionData) {
                return `Use ${trigger} for window action: ${actionData}`;
            }
            
            return '—';
        } catch {
            return '—';
        }
    },

    renderRemaps(remaps) {
        const tbody = document.getElementById('remap-list');
        // Static empty state - no animations to avoid continuous CPU usage
        const emptyHtml = `<tr><td colspan="4" class="empty-state">
            <svg viewBox="0 0 120 120" style="width: 80px; height: 80px; margin: 0 auto 1rem; display: block; opacity: 0.4;">
                <rect x="25" y="40" width="30" height="20" rx="4" fill="none" stroke="currentColor" stroke-width="2"/>
                <rect x="65" y="40" width="30" height="20" rx="4" fill="none" stroke="currentColor" stroke-width="2"/>
                <path d="M 55 50 L 65 50" stroke="currentColor" stroke-width="2" stroke-linecap="round"/>
                <path d="M 62 47 L 65 50 L 62 53" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
                <circle cx="40" cy="50" r="2" fill="currentColor"/>
                <circle cx="80" cy="50" r="2" fill="currentColor"/>
            </svg>
            <div style="color: var(--color-text-muted); font-size: 0.9rem;">No remaps configured. Click "Add Remap" to create your first one.</div>
        </td></tr>`;
        updateTable(
            tbody,
            remaps || [],
            (r) => r.id,
            (r) => `
                    <td>${this.escape(r.name || 'Custom Remap')}</td>
                    <td>${this.escape(r.source_chord || '')}</td>
                    <td>${this.escape(r.actionLabel || '—')}</td>
                    <td>${r.use_count || 0}</td>
                `,
            emptyHtml
        );

        // Initialize multi-select functionality
        if (!this.remapSelectionInited && tbody) {
            this.remapSelectionInited = true;
            
            // Initialize multi-select functionality
            this.remapMultiSelect = new window.TableMultiSelect(tbody, {
                onSelectionChange: (selectedRows) => {
                    // Update detail panel only when single row is selected
                    if (selectedRows.length === 1) {
                        const id = selectedRows[0].getAttribute('data-id');
                        this.renderRemapDetail(id, remaps);
                    } else {
                        // Clear detail panel when multiple or no rows selected
                        this.renderRemapDetail(null, []);
                    }
                },
                onModify: (id) => {
                    this.showModifyRemap();
                },
                showDeleteConfirmation: (id) => {
                    // Use the existing modal confirmation
                    return this.showDeleteRemapConfirmation(id);
                },
                onDelete: async (id) => {
                    // Delete without additional confirmation (confirmation is handled by showDeleteRemapConfirmation)
                    try {
                        await api.data.deleteRemap(id);
                        await this.loadRemaps();
                    } catch (error) {
                        console.error('Failed to delete remap:', error);
                        throw error; // Re-throw to let TableMultiSelect handle error display
                    }
                },
                onQuickShare: async (id) => {
                    // Quick Share Link - use RemapOperations directly
                    await RemapOperations.quickShareLink(id);
                },
                getItemName: () => 'remap'
            });
        }
        
        // Clear detail panel if no remaps
        if (!remaps || remaps.length === 0) {
            this.renderRemapDetail(null, []);
        }
        
        // Enable column resizing (do once)
        if (!this.remapTableResizeEnabled && tbody) {
            this.remapTableResizeEnabled = true;
            const table = document.querySelector('#tab-remaps .data-table table');
            if (table && window.enableTableResize) {
                enableTableResize(table);
            }
        }
    },

    renderRemapDetail(id, remaps) {
        const panel = document.getElementById('remap-detail-panel');
        if (!panel) return;

        if (!id) {
            panel.innerHTML = '<p class="detail-placeholder">Select a row to preview remap details</p>';
            return;
        }

        const remap = (remaps || []).find(r => r.id === id);
        if (!remap) {
            panel.innerHTML = '<p class="detail-placeholder text-muted">Remap not found</p>';
            return;
        }

        // Build detail HTML
        const name = this.escape(remap.name || 'Custom Remap');
        const trigger = this.escape(remap.source_chord || '');
        const actionLabel = this.escape(remap.actionLabel || '—');
        const enabled = remap.enabled == 1 || remap.enabled === '1' || remap.enabled === true;
        const uses = Number(remap.use_count) || 0;
        const tags = remap.tags ? this.escape(String(remap.tags)) : '';
        
        let html = '<div class="detail-content">';
        html += `<div class="detail-row"><strong>${name}</strong></div>`;
        html += `<div class="detail-row"><span class="detail-label">Trigger:</span> <code class="detail-code">${trigger}</code></div>`;
        html += `<div class="detail-row"><span class="detail-label">Action:</span> ${actionLabel}</div>`;
        html += `<div class="detail-row"><span class="detail-label">Status:</span> <span class="badge ${enabled ? 'badge-success' : 'badge-inactive'}">${enabled ? 'Enabled' : 'Disabled'}</span></div>`;
        html += `<div class="detail-row"><span class="detail-label">Uses:</span> ${uses}</div>`;
        if (tags) {
            html += `<div class="detail-row"><span class="detail-label">Tags:</span> <span class="text-muted">${tags}</span></div>`;
        }
        html += '</div>';

        panel.innerHTML = html;
    },

    filterRemaps(query) {
        const q = String(query || '').toLowerCase();
        const { remaps } = store.get();
        const filtered = !q ? remaps : remaps.filter(r =>
            (r.source_chord || '').toLowerCase().includes(q) ||
            (r.target_keys || '').toLowerCase().includes(q) ||
            (r.tags || '').toLowerCase().includes(q)
        );
        this.renderRemaps(filtered);
    },

    async updateRemapUsage(id) {
        const row = document.querySelector(`#remap-list tr[data-id="${id}"]`);
        if (row) {
            const useCountCell = row.cells[3]; // Uses is the 4th column (Name, Trigger, Action, Uses)
            if (useCountCell) {
                const currentCount = Number(useCountCell.textContent) || 0;
                useCountCell.textContent = String(currentCount + 1);
            }
        }
        const { remaps } = store.get();
        const remap = remaps.find(r => r.id === id);
        if (remap) {
            const current = Number(remap.use_count) || 0;
            remap.use_count = current + 1;
            store.set({ remaps });
        }
    },

    async toggleRemap(id) {
        if (!this.ready) return;

        try {
            await api.data.toggleRemap(id);
            this.loadRemaps();
        } catch (error) {
            console.error('Failed to toggle remap:', error.code || error.message);
        }
    },

    async deleteRemap(id) {
        if (!this.ready) return;
        // When called from button/menu (not from multi-select), show confirmation
        const confirmed = await this.showDeleteRemapConfirmation(id);
        if (!confirmed) return;
        try {
            await api.data.deleteRemap(id);
            this.loadRemaps();
        } catch (error) {
            console.error('Failed to delete remap:', error.code || error.message);
        }
    },

    showDeleteRemapConfirmation(id) {
        return new Promise((resolve) => {
            const { remaps } = window.store.get();
            const remap = (remaps || []).find(r => String(r.id) === String(id));
            const modal = document.getElementById('modal-delete-remap');
            if (!remap || !modal) { resolve(confirm('Delete this remap?')); return; }
            const sourceEl = modal.querySelector('#delete-remap-source');
            const targetEl = modal.querySelector('#delete-remap-target');
            const btnCancel = modal.querySelector('#delete-remap-cancel');
            const btnConfirm = modal.querySelector('#delete-remap-confirm');
            if (sourceEl) sourceEl.textContent = remap.source_chord || '';
            if (targetEl) targetEl.textContent = remap.target_keys || '';
            modal.classList.remove('hidden');
            modal.removeAttribute('hidden');
            modal.setAttribute('aria-hidden', 'false');
            const close = () => {
                modal.classList.add('hidden');
                modal.setAttribute('hidden', '');
                modal.setAttribute('aria-hidden', 'true');
                modal.onclick = null;
                btnCancel && (btnCancel.onclick = null);
                btnConfirm && (btnConfirm.onclick = null);
            };
            modal.onclick = (e) => { if (e.target === modal) { close(); resolve(false); } };
            btnCancel && (btnCancel.onclick = () => { close(); resolve(false); });
            btnConfirm && (btnConfirm.onclick = () => { close(); resolve(true); });
        });
    },

    showAddRemap(prefillData) {
        // reuse the same modal DOM
        const overlay = document.getElementById('modal-add-remap');
        const form = document.getElementById('form-add-remap');
        const btnCancel = document.getElementById('add-remap-cancel');
        const btnRecord = document.getElementById('btn-record-source');
        const srcInput = document.getElementById('add-remap-source');
        const tgtInput = document.getElementById('add-remap-target');
        const nameInput = document.getElementById('add-remap-name');
        const enabledCheck = document.getElementById('add-remap-enabled');
        const actionTypeSel = document.getElementById('add-remap-action-type');
        const actionKeys = document.getElementById('remap-action-keys');
        const actionApp = document.getElementById('remap-action-app');
        const actionUrl = document.getElementById('remap-action-url');
        const appSel = document.getElementById('add-remap-app');
        const urlInput = document.getElementById('add-remap-url');
        const statusEl = document.getElementById('add-remap-status');
        const titleEl = document.getElementById('add-remap-title');
        if (!overlay || !form || !srcInput || !tgtInput) return;

        titleEl && (titleEl.textContent = 'Add Remap');
        
        // Prefill from Quick Share if data provided
        if (prefillData) {
            nameInput && (nameInput.value = prefillData.name || 'Custom Remap');
            srcInput.value = prefillData.source_chord || '';
            
            // Handle action_type and populate appropriate fields
            const actionType = prefillData.action_type || 'keys';
            actionTypeSel && (actionTypeSel.value = actionType);
            
            if (actionType === 'keys') {
                // For keys, use target_keys field (not action_data)
                tgtInput.value = prefillData.target_keys || '';
            } else if (actionType === 'app') {
                appSel && (appSel.value = prefillData.action_data || '');
            } else if (actionType === 'url') {
                urlInput && (urlInput.value = prefillData.action_data || '');
            }
        } else {
            // Default values for manual add
            nameInput && (nameInput.value = 'Custom Remap');
            srcInput.value = '';
            tgtInput.value = '';
            actionTypeSel && (actionTypeSel.value = 'keys');
        }
        
        enabledCheck && (enabledCheck.checked = true);
        
        // Show/hide action type sections based on selection
        const currentActionType = actionTypeSel ? actionTypeSel.value : 'keys';
        if (actionKeys) actionKeys.style.display = (currentActionType === 'keys') ? '' : 'none';
        if (actionApp) actionApp.style.display = (currentActionType === 'app') ? '' : 'none';
        if (actionUrl) actionUrl.style.display = (currentActionType === 'url') ? '' : 'none';
        if (statusEl) statusEl.textContent = '';

        // Auto-focus the first input field (name)
        setTimeout(() => {
            if (nameInput) {
                try { nameInput.focus(); } catch {}
            }
        }, 50);

        const close = () => {
            overlay.classList.add('hidden');
            overlay.setAttribute('hidden', '');
            overlay.setAttribute('aria-hidden', 'true');
            document.removeEventListener('keydown', onKey);
            overlay.onclick = null;
            btnCancel && (btnCancel.onclick = null);
            btnRecord && (btnRecord.onclick = null);
            form.onsubmit = null;
            // Notify host that modal is closed
            try { window.api?.bridge?.notifyModalClosed?.('remap'); } catch {}
        };

        const onKey = (e) => { if (e.key === 'Escape') close(); };
        document.addEventListener('keydown', onKey);
        overlay.onclick = (e) => { if (e.target === overlay) close(); };
        btnCancel && (btnCancel.onclick = (e) => { e.preventDefault(); close(); });

        // Use shared chord recorder with mouse button support
        btnRecord && (btnRecord.onclick = createChordRecorder(srcInput, btnRecord));

        // Clear source chord
        const btnClearSource = document.getElementById('btn-clear-source');
        btnClearSource && (btnClearSource.onclick = () => {
            srcInput.value = '';
        });

        // Record target chord
        const btnRecordTarget = document.getElementById('btn-record-target');
        btnRecordTarget && (btnRecordTarget.onclick = createChordRecorder(tgtInput, btnRecordTarget));

        // Clear target chord
        const btnClearTarget = document.getElementById('btn-clear-target');
        btnClearTarget && (btnClearTarget.onclick = () => {
            tgtInput.value = '';
        });

        // Action type change handler
        const onActionType = () => {
            const v = actionTypeSel ? actionTypeSel.value : 'keys';
            if (actionKeys) actionKeys.style.display = (v === 'keys') ? '' : 'none';
            if (actionApp) actionApp.style.display = (v === 'app') ? '' : 'none';
            if (actionUrl) actionUrl.style.display = (v === 'url') ? '' : 'none';
            if (statusEl) {
                if (v === 'keys') statusEl.textContent = 'Select a keyboard/mouse shortcut to perform a specific action';
                else if (v === 'app') statusEl.textContent = 'Open or focus the selected application when the chord is used';
                else if (v === 'url') statusEl.textContent = 'Open the specified URL when the chord is used';
            }
        };
        actionTypeSel && (actionTypeSel.onchange = onActionType);
        onActionType();

        form.onsubmit = async (e) => {
            e.preventDefault();
            const source_chord = String(srcInput.value || '').trim();
            const actionType = actionTypeSel ? actionTypeSel.value : 'keys';
            let target_keys = '';
            let atype = '';
            let adata = '';
            if (!source_chord) { alert('Source chord is required.'); return; }
            if (actionType === 'keys') {
                target_keys = String(tgtInput.value || '');
            } else if (actionType === 'app') {
                atype = 'app';
                adata = String(appSel && appSel.value || '');
                if (!adata) { alert('Select an application'); return; }
            } else if (actionType === 'url') {
                atype = 'url';
                adata = String(urlInput && urlInput.value || '');
                if (!adata) { alert('Enter a URL'); return; }
            }
            try {
                const name = String(nameInput && nameInput.value || 'Custom Remap');
                const payload = await api.data.saveRemap({ name, source_chord, target_keys, action_type: atype, action_data: adata, enabled: enabledCheck ? (enabledCheck.checked ? 1 : 0) : 1, tags: '' });
                
                // Handle duplicate chord error
                if (!payload.ok && payload.error?.code === 'E_DUPLICATE_CHORD') {
                    const existing = payload.error.existing || {};
                    const msg = `A remap with the chord "${existing.source_chord || source_chord}" already exists.\n\n` +
                                `Name: ${existing.name || 'Custom Remap'}\n` +
                                `Action: ${existing.action || 'N/A'}\n\n` +
                                `Please use a different chord or modify the existing remap.`;
                    alert(msg);
                    return;
                }
                
                if (!payload.ok) throw new Error(payload.error?.message || 'Failed to save remap');
                const newId = payload.data?.id;
                close();
                await this.loadRemaps();
                // Auto-select the newly created remap and show preview
                if (newId) {
                    setTimeout(() => {
                        const tbody = document.getElementById('remap-list');
                        if (tbody) {
                            const row = tbody.querySelector(`tr[data-id="${newId}"]`);
                            if (row) {
                                row.classList.add('selected');
                                const { remaps } = window.store.get();
                                this.renderRemapDetail(newId, remaps);
                            }
                        }
                    }, 50);
                }
            } catch (err) {
                console.error('Failed to save remap:', err.code || err.message);
                alert('Failed to save remap: ' + (err.code ? `${err.code}: ${err.message}` : err.message));
            }
        };

        overlay.classList.remove('hidden');
        overlay.removeAttribute('hidden');
        overlay.setAttribute('aria-hidden', 'false');
    },
    
    deleteSelectedRemap() {
        const tbody = document.getElementById('remap-list');
        if (!tbody) return;
        const selected = tbody.querySelector('tr.selected');
        if (!selected) { alert('Please select a remap to delete.'); return; }
        const id = selected.getAttribute('data-id');
        this.deleteRemap(id);
    },

    async saveRemap(remapDto) {
        if (!this.ready) return;
        try {
            const payload = await api.data.saveRemap(remapDto);
            if (!payload.ok) throw new Error(payload.error?.message || 'Failed to save remap');
            this.loadRemaps();
        } catch (err) {
            console.error('Failed to save remap:', err.code || err.message);
            alert('Failed to save remap: ' + (err.code ? `${err.code}: ${err.message}` : err.message));
        }
    },

    showModifyRemap() {
        const tbody = document.getElementById('remap-list');
        if (!tbody) return;
        const selected = tbody.querySelector('tr.selected');
        if (!selected) { alert('Please select a remap to modify.'); return; }
        const selectedId = selected.getAttribute('data-id');
        const { remaps } = window.store.get();
        const remap = (remaps || []).find(r => r.id === selectedId);
        if (!remap) { alert('Selected remap not found.'); return; }
        
        console.log('[showModifyRemap] Selected ID:', selectedId);
        console.log('[showModifyRemap] Remap object:', remap);

        // DOM refs
        const overlay = document.getElementById('modal-add-remap');
        const form = document.getElementById('form-add-remap');
        const btnCancel = document.getElementById('add-remap-cancel');
        const btnRecord = document.getElementById('btn-record-source');
        const srcInput = document.getElementById('add-remap-source');
        const tgtInput = document.getElementById('add-remap-target');
        const nameInput = document.getElementById('add-remap-name');
        const enabledCheck = document.getElementById('add-remap-enabled');
        const actionTypeSel = document.getElementById('add-remap-action-type');
        const actionKeys = document.getElementById('remap-action-keys');
        const actionApp = document.getElementById('remap-action-app');
        const actionUrl = document.getElementById('remap-action-url');
        const appSel = document.getElementById('add-remap-app');
        const urlInput = document.getElementById('add-remap-url');
        const statusEl = document.getElementById('add-remap-status');
        const titleEl = document.getElementById('add-remap-title');
        if (!overlay || !form || !srcInput || !tgtInput) return;

        titleEl && (titleEl.textContent = 'Modify Remap');
        nameInput && (nameInput.value = String(remap.name || 'Custom Remap'));
        srcInput.value = String(remap.source_chord || '');
        tgtInput.value = String(remap.target_keys || '');
        enabledCheck && (enabledCheck.checked = remap.enabled !== 0);

        // Set action type and show appropriate fields
        let currentActionType = 'keys';
        if (remap.action_type === 'app') {
            currentActionType = 'app';
            if (appSel) appSel.value = String(remap.action_data || '');
        } else if (remap.action_type === 'url') {
            currentActionType = 'url';
            if (urlInput) urlInput.value = String(remap.action_data || '');
        }
        
        if (actionTypeSel) actionTypeSel.value = currentActionType;
        
        // Show/hide appropriate action fields
        if (actionKeys) actionKeys.style.display = (currentActionType === 'keys') ? '' : 'none';
        if (actionApp) actionApp.style.display = (currentActionType === 'app') ? '' : 'none';
        if (actionUrl) actionUrl.style.display = (currentActionType === 'url') ? '' : 'none';
        
        if (statusEl) statusEl.textContent = '';

        const close = () => {
            overlay.classList.add('hidden');
            overlay.setAttribute('hidden', '');
            overlay.setAttribute('aria-hidden', 'true');
            document.removeEventListener('keydown', onKey);
            overlay.onclick = null;
            btnCancel && (btnCancel.onclick = null);
            btnRecord && (btnRecord.onclick = null);
            form.onsubmit = null;
        };

        const onKey = (e) => { if (e.key === 'Escape') close(); };
        document.addEventListener('keydown', onKey);
        overlay.onclick = (e) => { if (e.target === overlay) close(); };
        btnCancel && (btnCancel.onclick = (e) => { e.preventDefault(); close(); });

        // Use shared chord recorder with mouse button support
        btnRecord && (btnRecord.onclick = createChordRecorder(srcInput, btnRecord));

        // Clear source chord
        const btnClearSource = document.getElementById('btn-clear-source');
        btnClearSource && (btnClearSource.onclick = () => {
            srcInput.value = '';
        });

        // Record target chord
        const btnRecordTarget = document.getElementById('btn-record-target');
        btnRecordTarget && (btnRecordTarget.onclick = createChordRecorder(tgtInput, btnRecordTarget));

        // Clear target chord
        const btnClearTarget = document.getElementById('btn-clear-target');
        btnClearTarget && (btnClearTarget.onclick = () => {
            tgtInput.value = '';
        });

        // Action type change handler
        const onActionTypeChange = () => {
            const v = actionTypeSel ? actionTypeSel.value : 'keys';
            if (actionKeys) actionKeys.style.display = (v === 'keys') ? '' : 'none';
            if (actionApp) actionApp.style.display = (v === 'app') ? '' : 'none';
            if (actionUrl) actionUrl.style.display = (v === 'url') ? '' : 'none';
            if (statusEl) {
                if (v === 'keys') statusEl.textContent = 'Select a keyboard/mouse shortcut to perform a specific action';
                else if (v === 'app') statusEl.textContent = 'Open or focus the selected application when the chord is used';
                else if (v === 'url') statusEl.textContent = 'Open the specified URL when the chord is used';
            }
        };
        actionTypeSel && (actionTypeSel.onchange = onActionTypeChange);

        form.onsubmit = async (e) => {
            e.preventDefault();
            const source_chord = String(srcInput.value || '').trim();
            const actionType = actionTypeSel ? actionTypeSel.value : 'keys';
            let target_keys = '';
            let atype = '';
            let adata = '';
            if (!source_chord) { alert('Source chord is required.'); return; }
            if (actionType === 'keys') {
                target_keys = String(tgtInput.value || '');
            } else if (actionType === 'app') {
                atype = 'app';
                adata = String(appSel && appSel.value || '');
                if (!adata) { alert('Select an application'); return; }
            } else if (actionType === 'url') {
                atype = 'url';
                adata = String(urlInput && urlInput.value || '');
                if (!adata) { alert('Enter a URL'); return; }
            }
            try {
                const name = String(nameInput && nameInput.value || 'Custom Remap');
                // Explicitly include id from the remap we're modifying (reset use_count to 0 on update)
                const savePayload = { 
                    id: selectedId,  // CRITICAL: Use the ID from the selected row, not a new ID
                    name, 
                    source_chord, 
                    target_keys, 
                    action_type: atype, 
                    action_data: adata, 
                    enabled: enabledCheck ? (enabledCheck.checked ? 1 : 0) : 1, 
                    tags: remap.tags || '',
                    use_count: 0  // Reset use count on modification
                };
                console.log('[showModifyRemap] Saving remap with payload:', savePayload);
                const payload = await api.data.saveRemap(savePayload);
                
                // Handle duplicate chord error
                if (!payload.ok && payload.error?.code === 'E_DUPLICATE_CHORD') {
                    const existing = payload.error.existing || {};
                    const msg = `A remap with the chord "${existing.source_chord || source_chord}" already exists.\n\n` +
                                `Name: ${existing.name || 'Custom Remap'}\n` +
                                `Action: ${existing.action || 'N/A'}\n\n` +
                                `Please use a different chord or modify the existing remap.`;
                    alert(msg);
                    return;
                }
                
                if (!payload.ok) throw new Error(payload.error?.message || 'Failed to save remap');
                close();
                await this.loadRemaps();
                // Re-select the modified remap and update preview
                setTimeout(() => {
                    const tbody = document.getElementById('remap-list');
                    if (tbody) {
                        const row = tbody.querySelector(`tr[data-id="${selectedId}"]`);
                        if (row) {
                            row.classList.add('selected');
                            const { remaps } = window.store.get();
                            this.renderRemapDetail(selectedId, remaps);
                        }
                    }
                }, 50);
            } catch (err) {
                console.error('Failed to save remap:', err.code || err.message);
                alert('Failed to save remap: ' + (err.code ? `${err.code}: ${err.message}` : err.message));
            }
        };

        overlay.classList.remove('hidden');
        overlay.removeAttribute('hidden');
        overlay.setAttribute('aria-hidden', 'false');
    },
    
    /**
     * Share the currently selected Remap
     */
    async shareSelectedRemap() {
        const selectedRow = document.querySelector('#remap-list tr.selected');
        if (!selectedRow) {
            alert('Please select a remap to share.');
            return;
        }
        
        const id = selectedRow.getAttribute('data-id');
        if (id) {
            await this.quickShareLink(id);
        }
    },

    /**
     * Generate and copy Quick Share link for a Remap
     * @param {String} id - Remap ID
     */
    async quickShareLink(id) {
        try {
            const { remaps } = window.store.get();
            const remap = (remaps || []).find(r => r.id === id);
            
            if (!remap) {
                alert('Remap not found');
                return;
            }
            
            // Validate action_type is supported for sharing
            const actionType = remap.action_type || 'keys';
            if (actionType !== 'keys' && actionType !== 'app' && actionType !== 'url') {
                alert('Only remaps with Keys, App, or URL actions can be shared.');
                return;
            }
            
            // Call RPC to generate link
            const result = await api.quickshare.generate({type: 'remap', item: remap});
            
            if (!result.ok) {
                throw new Error(result.error?.message || 'Failed to generate share link');
            }
            
            // Show success toast (reuse KBA toast function)
            if (window.KBAOperations && window.KBAOperations.showToast) {
                window.KBAOperations.showToast('✓ Share copied to clipboard! Paste in Teams, Slack, or another PENPal.');
            }
            
        } catch (error) {
            console.error('Quick Share error:', error);
            alert('Failed to generate share link: ' + (error.message || error));
        }
    }
};

window.RemapOperations = RemapOperations;

// Shared function to create a chord recorder with mouse button support
function createChordRecorder(inputEl, buttonEl) {
    const pressed = new Set();
    let isRecording = false;
    let mouseButtonPressed = null;

    const startRecording = () => {
        if (isRecording) return;
        isRecording = true;
        pressed.clear();
        mouseButtonPressed = null;
        inputEl.placeholder = 'Press keys/mouse buttons together...';
        buttonEl.textContent = 'Recording...';
        buttonEl.classList.add('recording');

        const handleKeyDown = (e) => {
            if (!isRecording) return;
            e.preventDefault();
            e.stopPropagation();

            const key = e.key;
            if (key === 'Escape') {
                stopRecording();
                return;
            }
            pressed.add(key);
        };

        const handleKeyUp = (e) => {
            if (!isRecording) return;
            e.preventDefault();
            e.stopPropagation();

            const key = e.key;
            // Only commit if this was the last key released and no mouse button is held
            if (pressed.has(key) && !mouseButtonPressed) {
                const chord = formatChordReact(pressed);
                const prev = parseTokens(inputEl.value);
                const add = parseTokens(chord);
                const merged = [];
                const seen = new Set();
                for (const t of prev) { const n = t.trim(); if (n && !seen.has(n)) { merged.push(n); seen.add(n); } }
                for (const t of add) { const n = t.trim(); if (n && !seen.has(n)) { merged.push(n); seen.add(n); } }
                const limited = merged.slice(0, 5);
                inputEl.value = limited.join('+');
                stopRecording();
            }
        };

        const handleMouseDown = (e) => {
            if (!isRecording) return;
            e.preventDefault();
            e.stopPropagation();

            const btn = MOUSE_BUTTONS[e.button];
            if (btn) {
                mouseButtonPressed = btn.display;
                pressed.add(btn.display);
            }
        };

        const handleMouseUp = (e) => {
            if (!isRecording) return;
            e.preventDefault();
            e.stopPropagation();

            const btn = MOUSE_BUTTONS[e.button];
            if (btn && pressed.has(btn.display)) {
                const chord = formatChordReact(pressed);
                const prev = parseTokens(inputEl.value);
                const add = parseTokens(chord);
                const merged = [];
                const seen = new Set();
                for (const t of prev) { const n = t.trim(); if (n && !seen.has(n)) { merged.push(n); seen.add(n); } }
                for (const t of add) { const n = t.trim(); if (n && !seen.has(n)) { merged.push(n); seen.add(n); } }
                const limited = merged.slice(0, 5);
                inputEl.value = limited.join('+');
                stopRecording();
            }
        };

        const handleContextMenu = (e) => {
            if (isRecording) {
                e.preventDefault();
                e.stopPropagation();
            }
        };

        const stopRecording = () => {
            isRecording = false;
            pressed.clear();
            mouseButtonPressed = null;
            inputEl.placeholder = 'Record your Input (ex: Ctrl+LButton)';
            buttonEl.textContent = 'Record Input';
            buttonEl.classList.remove('recording');
            document.removeEventListener('keydown', handleKeyDown, true);
            document.removeEventListener('keyup', handleKeyUp, true);
            document.removeEventListener('mousedown', handleMouseDown, true);
            document.removeEventListener('mouseup', handleMouseUp, true);
            document.removeEventListener('contextmenu', handleContextMenu, true);
        };

        document.addEventListener('keydown', handleKeyDown, true);
        document.addEventListener('keyup', handleKeyUp, true);
        document.addEventListener('mousedown', handleMouseDown, true);
        document.addEventListener('mouseup', handleMouseUp, true);
        document.addEventListener('contextmenu', handleContextMenu, true);
    };

    return startRecording;
}

// Helper functions matching React ChordPicker behavior
const MODIFIERS = ['Control', 'Alt', 'Shift', 'Meta'];
const SPECIAL_KEYS = {
    ' ': 'Space',
    'Escape': 'Esc',
    'Enter': 'Enter',
    'Tab': 'Tab',
    'Backspace': 'Backspace',
    'Delete': 'Del',
    'Insert': 'Ins',
    'Home': 'Home',
    'End': 'End',
    'PageUp': 'PgUp',
    'PageDown': 'PgDn',
    'ArrowUp': 'Up',
    'ArrowDown': 'Down',
    'ArrowLeft': 'Left',
    'ArrowRight': 'Right',
    'F1': 'F1', 'F2': 'F2', 'F3': 'F3', 'F4': 'F4',
    'F5': 'F5', 'F6': 'F6', 'F7': 'F7', 'F8': 'F8',
    'F9': 'F9', 'F10': 'F10', 'F11': 'F11', 'F12': 'F12'
};

// Mouse button mappings (display name -> AHK button code)
const MOUSE_BUTTONS = {
    0: { display: 'LButton', ahk: 'LButton' },      // Left click
    1: { display: 'MButton', ahk: 'MButton' },      // Middle click
    2: { display: 'RButton', ahk: 'RButton' },      // Right click
    3: { display: 'XButton1', ahk: 'XButton1' },    // Browser back
    4: { display: 'XButton2', ahk: 'XButton2' }     // Browser forward
};

function formatChordReact(keys) {
    const modifiers = [];
    const regular = [];

    for (const key of keys) {
        if (MODIFIERS.includes(key)) {
            modifiers.push(key);
        } else {
            const special = SPECIAL_KEYS[key] || key.toUpperCase();
            regular.push(special);
        }
    }

    // Sort modifiers consistently
    modifiers.sort();
    return [...modifiers, ...regular].join('+');
}

function parseTokens(s) {
    if (!s) return [];
    return String(s).split('+').map(t => t.trim()).filter(Boolean);
}

// Legacy function for backwards compatibility (kept in case it's used elsewhere)
function normalizeChord(pressedSet) {
    const map = new Map();
    pressedSet.forEach(k => map.set(k.toLowerCase(), true));
    const mods = [];
    if (map.get('control') || map.get('ctrl')) mods.push('^');
    if (map.get('alt')) mods.push('!');
    if (map.get('shift')) mods.push('+');
    if (map.get('lwin') || map.get('rwin') || map.get('meta')) mods.push('#');
    // pick a non-mod key (best effort)
    const ignore = new Set(['control','ctrl','alt','shift','meta','lwin','rwin']);
    let key = '';
    for (const k of map.keys()) { if (!ignore.has(k)) { key = k; break; } }
    return mods.join('') + key;
}

