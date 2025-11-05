// ui/js/pal-operations.js
// PAL items operations module

const PALOperations = {
    async loadPALs() {
        if (!this.ready) return;

        try {
            const payload = await api.data.listPALs();
            let pals = payload.ok ? (payload.data || []) : [];
            
            // Normalize and enrich data
            pals = pals.map(p => ({
                ...p,
                use_count: Number(p.use_count) || 0,
                type: (p.type || '').toLowerCase(),
                name: p.name || '',
                primary_value: p.primary_value || '',
                enabled: p.enabled !== 0
            }));
            
            // Sort by type (alphabetically), then by name (alphabetically)
            pals = pals.sort((a, b) => {
                const typeCompare = a.type.localeCompare(b.type);
                if (typeCompare !== 0) return typeCompare;
                return a.name.localeCompare(b.name, undefined, { sensitivity: 'base' });
            });
            
            store.set({ pals });
            this.renderPALTable(pals);
        } catch (error) {
            console.error('Failed to load PAL items:', error.code || error.message);
        }
    },

    renderPALTable(pals) {
        const tbody = document.getElementById('pal-list');
        // Static empty state - no animations to avoid continuous CPU usage
        const emptyHtml = `<tr><td colspan="3" class="empty-state">
            <svg viewBox="0 0 120 120" style="width: 80px; height: 80px; margin: 0 auto 1rem; display: block; opacity: 0.4;">
                <circle cx="60" cy="60" r="25" fill="none" stroke="currentColor" stroke-width="2"/>
                <path d="M 45 55 L 50 60 L 45 65" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
                <path d="M 75 55 L 70 60 L 75 65" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none"/>
                <circle cx="60" cy="60" r="4" fill="currentColor"/>
            </svg>
            <div style="color: var(--color-text-muted); font-size: 0.9rem;">No PAL items found. Click "Add" to create your first one.</div>
        </td></tr>`;
        
        // Build table with visual grouping
        if (!pals || pals.length === 0) {
            tbody.innerHTML = emptyHtml;
            window.selectedPAL = null;
            this.renderPALPreview(null);
            return;
        }
        
        tbody.innerHTML = '';
        pals.forEach((p, index) => {
            const tr = document.createElement('tr');
            tr.setAttribute('data-id', p.id);
            
            // Add type-group-start class if this is the first item of a new type
            const prevItem = index > 0 ? pals[index - 1] : null;
            const isNewGroup = prevItem && prevItem.type !== p.type;
            if (isNewGroup) {
                tr.classList.add('type-group-start');
            }
            
            // Add disabled class for visual distinction
            if (!p.enabled) {
                tr.classList.add('disabled-row');
            }
            
            tr.innerHTML = `
                <td data-type="${this.escape(p.type)}">${this.escape(this.formatType(p.type))}</td>
                <td>${this.escape(p.name || '')}</td>
                <td>${this.escape(p.primary_value || '')}</td>
            `;
            
            tbody.appendChild(tr);
        });

        // Initialize multi-select functionality
        if (!this.palSelectionInited && tbody) {
            this.palSelectionInited = true;
            
            this.palMultiSelect = new window.TableMultiSelect(tbody, {
                onSelectionChange: (selectedRows) => {
                    // Update preview only when single row is selected
                    if (selectedRows.length === 1) {
                        const id = selectedRows[0].getAttribute('data-id');
                        const currentPals = store.get().pals || [];
                        window.selectedPAL = currentPals.find(p => p.id === id);
                        PALOperations.renderPALPreview(window.selectedPAL);
                    } else {
                        // Clear preview when multiple or no rows selected
                        window.selectedPAL = null;
                        PALOperations.renderPALPreview(null);
                    }
                },
                onModify: (id) => {
                    // Call the showModifyPAL function from bridge
                    if (window.bridge && window.bridge.showModifyPAL) {
                        window.bridge.showModifyPAL();
                    } else {
                        console.error('showModifyPAL not available');
                    }
                },
                onDelete: async (id) => {
                    // Delete without additional confirmation (confirmation is in TableMultiSelect)
                    try {
                        await api.data.deletePAL(id);
                        await PALOperations.loadPALs();
                        
                        // Force PALSearch cache invalidation for real-time updates
                        console.log('PAL Operations: Invalidating PALSearch cache after delete...');
                        try {
                            const cacheResult = await rpc.call('pal', 'invalidateCache', {});
                            console.log('PAL Operations: Cache invalidated after delete:', cacheResult);
                            if (cacheResult && cacheResult.ok && cacheResult.data) {
                                console.log('PAL Operations: New cache size:', cacheResult.data.cacheSize);
                            }
                        } catch (cacheErr) {
                            console.error('PAL Operations: FAILED to invalidate cache:', cacheErr);
                        }
                    } catch (error) {
                        console.error('Failed to delete PAL item:', error);
                        throw error; // Re-throw to let TableMultiSelect handle error display
                    }
                },
                onQuickShare: async (id) => {
                    // Quick Share Link - use PALOperations directly
                    await PALOperations.quickShareLink(id);
                },
                getItemName: () => 'PAL item'
            });
        }
        
        // Clear selection if no pals
        if (!pals || pals.length === 0) {
            window.selectedPAL = null;
        }
        
        // Enable column resizing (do once)
        if (!this.palTableResizeEnabled && tbody) {
            this.palTableResizeEnabled = true;
            const table = document.querySelector('#tab-pal .data-table table');
            if (table && window.enableTableResize) {
                enableTableResize(table);
            }
        }
    },

    renderPALPreview(pal) {
        const panel = document.getElementById('pal-preview');
        if (!panel) return;

        if (!pal) {
            panel.innerHTML = '<p class="detail-placeholder">Select a PAL item to see details</p>';
            return;
        }

        // Build detail HTML
        const typeLabel = this.formatType(pal.type);
        const name = this.escape(pal.name || '');
        const primaryValue = this.escape(pal.primary_value || '');
        const metadata = pal.metadata ? this.formatMetadata(pal.metadata) : '';
        const id = this.escape(pal.id || '');
        const enabled = pal.enabled == 1 || pal.enabled === '1' || pal.enabled === true;
        const uses = Number(pal.use_count) || 0;
        const lastUsed = pal.last_used ? this.formatDate(pal.last_used) : 'Never';
        
        let html = '<div class="detail-content">';
        html += `<div class="detail-row"><strong>${name}</strong></div>`;
        html += `<div class="detail-row"><span class="detail-label">Type:</span> ${typeLabel}</div>`;
        html += `<div class="detail-row"><span class="detail-label">Value:</span> <code class="detail-code">${primaryValue}</code></div>`;
        if (metadata) {
            html += `<div class="detail-row"><span class="detail-label">Metadata:</span> <span class="text-muted">${metadata}</span></div>`;
        }
        html += `<div class="detail-row"><span class="detail-label">ID:</span> <code class="detail-code">${id}</code></div>`;
        html += `<div class="detail-row"><span class="detail-label">Status:</span> <span class="badge ${enabled ? 'badge-success' : 'badge-inactive'}">${enabled ? 'Enabled' : 'Disabled'}</span></div>`;
        html += `<div class="detail-row"><span class="detail-label">Uses:</span> ${uses}</div>`;
        html += `<div class="detail-row"><span class="detail-label">Last Used:</span> ${lastUsed}</div>`;
        html += '</div>';

        panel.innerHTML = html;
    },

    formatType(type) {
        const typeMap = {
            'jw': 'Jumpword',
            'url': 'URL',
            'app': 'Application',
            'form': 'Form',
            'dept': 'Department',
            'pal': 'PAL Action'
        };
        return typeMap[type] || type;
    },

    formatMetadata(metaStr) {
        if (!metaStr) return '';
        try {
            // Parse key=value|key2=value2 format
            const pairs = metaStr.split('|').map(pair => {
                const [key, value] = pair.split('=');
                return `${key}: ${value}`;
            });
            return pairs.join(', ');
        } catch {
            return String(metaStr);
        }
    },

    escape(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    },

    formatDate(timestamp) {
        if (!timestamp) return 'Never';
        try {
            const date = new Date(timestamp);
            return date.toLocaleString();
        } catch {
            return String(timestamp);
        }
    },

    filterPALs(query) {
        const q = String(query || '').toLowerCase();
        const { pals } = store.get();
        const filtered = !q ? pals : pals.filter(p =>
            (p.type || '').toLowerCase().includes(q) ||
            (p.name || '').toLowerCase().includes(q) ||
            (p.primary_value || '').toLowerCase().includes(q)
        );
        this.renderPALTable(filtered);
    },

    async savePAL(palData) {
        if (!this.ready) return;
        try {
            console.log('PAL Operations: Saving PAL item:', palData);
            const payload = await api.data.savePAL(palData);
            console.log('PAL Operations: Save result:', payload);
            
            // Return payload directly so caller can handle duplicate errors
            if (!payload.ok) {
                // For duplicate errors, return the payload without throwing
                if (payload.error?.code === 'E_DUPLICATE_PAL') {
                    return payload;
                }
                throw new Error(payload.error?.message || 'Failed to save PAL item');
            }
            
            // Reload PAL tab table
            await this.loadPALs();
            
            // Force PALSearch cache invalidation - WITH AWAIT
            console.log('PAL Operations: Invalidating PALSearch cache...');
            try {
                const cacheResult = await rpc.call('pal', 'invalidateCache', {});
                console.log('PAL Operations: PALSearch cache invalidated successfully:', cacheResult);
                if (cacheResult && cacheResult.ok && cacheResult.data) {
                    console.log('PAL Operations: New cache size:', cacheResult.data.cacheSize);
                }
            } catch (cacheErr) {
                console.error('PAL Operations: FAILED to invalidate cache:', cacheErr);
            }
            
            // Small delay to ensure cache is fully reloaded
            await new Promise(resolve => setTimeout(resolve, 100));
            
            console.log('PAL Operations: Save complete, item should now be in PALSearch');
            return payload;
        } catch (err) {
            console.error('Failed to save PAL item:', err.code || err.message);
            throw err;
        }
    },

    async togglePAL(id) {
        if (!this.ready) return;
        try {
            console.log('PAL Operations: Toggling PAL item:', id);
            const payload = await api.data.togglePAL(id);
            console.log('PAL Operations: Toggle result:', payload);
            if (!payload.ok) throw new Error(payload.error?.message || 'Failed to toggle PAL item');
            
            await this.loadPALs();
            
            // Force PALSearch cache invalidation - WITH AWAIT
            console.log('PAL Operations: Invalidating PALSearch cache after toggle...');
            try {
                const cacheResult = await rpc.call('pal', 'invalidateCache', {});
                console.log('PAL Operations: Cache invalidated after toggle:', cacheResult);
                if (cacheResult && cacheResult.ok && cacheResult.data) {
                    console.log('PAL Operations: New cache size:', cacheResult.data.cacheSize);
                }
            } catch (cacheErr) {
                console.error('PAL Operations: FAILED to invalidate cache:', cacheErr);
            }
            
            await new Promise(resolve => setTimeout(resolve, 100));
            console.log('PAL Operations: Toggle complete');
        } catch (error) {
            console.error('Failed to toggle PAL item:', error.code || error.message);
        }
    },

    async deletePAL(id) {
        if (!this.ready) return;
        try {
            console.log('PAL Operations: Deleting PAL item:', id);
            const payload = await api.data.deletePAL(id);
            console.log('PAL Operations: Delete result:', payload);
            if (!payload.ok) throw new Error(payload.error?.message || 'Failed to delete PAL item');
            
            await this.loadPALs();
            
            // Force PALSearch cache invalidation - WITH AWAIT
            console.log('PAL Operations: Invalidating PALSearch cache after delete...');
            try {
                const cacheResult = await rpc.call('pal', 'invalidateCache', {});
                console.log('PAL Operations: Cache invalidated after delete:', cacheResult);
                if (cacheResult && cacheResult.ok && cacheResult.data) {
                    console.log('PAL Operations: New cache size:', cacheResult.data.cacheSize);
                }
            } catch (cacheErr) {
                console.error('PAL Operations: FAILED to invalidate cache:', cacheErr);
            }
            
            await new Promise(resolve => setTimeout(resolve, 100));
            console.log('PAL Operations: Delete complete');
        } catch (error) {
            console.error('Failed to delete PAL item:', error.code || error.message);
            throw error;
        }
    },
    
    /**
     * Share the currently selected PAL item
     */
    async shareSelectedPAL() {
        const selectedRow = document.querySelector('#pal-list tr.selected');
        if (!selectedRow) {
            alert('Please select a PAL item to share.');
            return;
        }
        
        const id = selectedRow.getAttribute('data-id');
        if (id) {
            await this.quickShareLink(id);
        }
    },

    /**
     * Generate and copy Quick Share link for a PAL item
     * @param {String} id - PAL item ID
     */
    async quickShareLink(id) {
        try {
            const pals = window.store.get().pals || [];
            const pal = pals.find(p => p.id === id);
            
            if (!pal) {
                alert('PAL item not found');
                return;
            }
            
            // Validate PAL type is shareable (not standard "pal" actions)
            const palType = pal.type || '';
            const allowedTypes = ['jw', 'app', 'url', 'form', 'dept'];
            if (!allowedTypes.includes(palType)) {
                alert('PAL actions cannot be shared. Only Jumpwords, Apps, URLs, Forms, and Departments can be shared.');
                return;
            }
            
            // Call RPC to generate link
            const result = await api.quickshare.generate({type: 'pal', item: pal});
            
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

window.PALOperations = PALOperations;


