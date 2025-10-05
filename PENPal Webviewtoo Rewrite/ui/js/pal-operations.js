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
        const emptyHtml = '<tr><td colspan="3" class="empty-state">No PAL items found. Click "Add" to create your first one.</td></tr>';
        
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
            
            tr.innerHTML = `
                <td data-type="${this.escape(p.type)}">${this.escape(this.formatType(p.type))}</td>
                <td>${this.escape(p.name || '')}</td>
                <td>${this.escape(p.primary_value || '')}</td>
            `;
            
            tbody.appendChild(tr);
        });

        // Row selection (match KBA/Remap behavior)
        if (!this.palSelectionInited && tbody) {
            this.palSelectionInited = true;
            tbody.addEventListener('click', (e) => {
                const tr = e.target && e.target.closest ? e.target.closest('tr') : null;
                if (!tr || !tbody.contains(tr)) return;
                const wasSelected = tr.classList.contains('selected');
                Array.from(tbody.querySelectorAll('tr')).forEach(row => row.classList.remove('selected'));
                if (!wasSelected) {
                    tr.classList.add('selected');
                    const id = tr.getAttribute('data-id');
                    window.selectedPAL = (pals || []).find(p => p.id === id);
                } else {
                    // Deselected
                    window.selectedPAL = null;
                }
            });
        }
        
        // Clear selection if no pals
        if (!pals || pals.length === 0) {
            window.selectedPAL = null;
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
            const payload = await api.data.savePAL(palData);
            
            // Return payload directly so caller can handle duplicate errors
            if (!payload.ok) {
                // For duplicate errors, return the payload without throwing
                if (payload.error?.code === 'E_DUPLICATE_PAL') {
                    return payload;
                }
                throw new Error(payload.error?.message || 'Failed to save PAL item');
            }
            
            await this.loadPALs();
            return payload;
        } catch (err) {
            console.error('Failed to save PAL item:', err.code || err.message);
            throw err;
        }
    },

    async togglePAL(id) {
        if (!this.ready) return;
        try {
            const payload = await api.data.togglePAL(id);
            if (!payload.ok) throw new Error(payload.error?.message || 'Failed to toggle PAL item');
            await this.loadPALs();
        } catch (error) {
            console.error('Failed to toggle PAL item:', error.code || error.message);
        }
    },

    async deletePAL(id) {
        if (!this.ready) return;
        try {
            const payload = await api.data.deletePAL(id);
            if (!payload.ok) throw new Error(payload.error?.message || 'Failed to delete PAL item');
            await this.loadPALs();
        } catch (error) {
            console.error('Failed to delete PAL item:', error.code || error.message);
            throw error;
        }
    }
};

window.PALOperations = PALOperations;


