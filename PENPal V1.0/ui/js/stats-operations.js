// ui/js/stats-operations.js
// Stats, settings, and data management helpers for bridge.

const StatsOperations = {
    async loadStats() {
        if (!this.ready) return;

        try {
            const payload = await api.stats.get();
            const stats = payload.ok ? (payload.data || {}) : {};
            store.set({ stats });
            this.renderStats(stats);
        } catch (error) {
            console.error('Failed to load stats:', error.code || error.message);
        }
    },

    renderStats(stats) {
        // Update last updated timestamp
        const lastUpdated = document.getElementById('stats-last-updated');
        if (lastUpdated) {
            const now = new Date();
            lastUpdated.textContent = `Last updated: ${now.toLocaleTimeString()}`;
        }

        // Productivity Summary
        const timeSaved = document.getElementById('stat-time-saved');
        const charsSaved = document.getElementById('stat-chars-saved');
        const quickshareCount = document.getElementById('stat-quickshare-count');
        const quickshareTime = document.getElementById('stat-quickshare-time');

        if (timeSaved) {
            const hours = Math.floor((stats.total_time_saved_hours || 0));
            const minutes = Math.floor((stats.total_time_saved_minutes || 0) % 60);
            timeSaved.textContent = `${hours}h ${minutes}m`;
        }
        if (charsSaved) {
            const chars = stats.total_chars_saved || 0;
            charsSaved.textContent = chars.toLocaleString();
        }
        if (quickshareCount) {
            quickshareCount.textContent = stats.quickshare_count || '0';
        }
        if (quickshareTime) {
            // Quick Share saves ~10 seconds per share = 0.167 minutes
            const qsMinutes = Math.round((stats.quickshare_count || 0) * 0.167);
            quickshareTime.textContent = qsMinutes;
        }

        // Usage Statistics
        const kbaUsage = document.getElementById('stat-kba-usage');
        const kbaTotal = document.getElementById('stat-kba-total');
        const remapUsage = document.getElementById('stat-remap-usage');
        const remapTotal = document.getElementById('stat-remap-total');
        const palUsage = document.getElementById('stat-pal-usage');
        const palTotal = document.getElementById('stat-pal-total');

        if (kbaUsage) kbaUsage.textContent = (stats.kba_usage_count || 0).toLocaleString();
        if (kbaTotal) kbaTotal.textContent = (stats.kba_total || 0).toLocaleString();
        if (remapUsage) remapUsage.textContent = (stats.remap_usage_count || 0).toLocaleString();
        if (remapTotal) remapTotal.textContent = (stats.remap_total || 0).toLocaleString();
        if (palUsage) palUsage.textContent = (stats.pal_usage_count || 0).toLocaleString();
        if (palTotal) palTotal.textContent = (stats.pal_total || 0).toLocaleString();

        // Top Productivity Items
        const topItemsList = document.getElementById('top-items-list');
        if (topItemsList && stats.top_items && stats.top_items.length > 0) {
            let html = '<div style="display: grid; gap: 0.75rem;">';
            
            stats.top_items.forEach((item, index) => {
                const timeSavedSec = Math.round((item.time_saved_ms || 0) / 1000);
                const timeSavedMin = Math.floor(timeSavedSec / 60);
                const timeSavedSecRemainder = timeSavedSec % 60;
                
                let timeDisplay;
                if (timeSavedMin > 0) {
                    timeDisplay = `${timeSavedMin}m ${timeSavedSecRemainder}s`;
                } else {
                    timeDisplay = `${timeSavedSec}s`;
                }
                
                // Type badge styling
                const typeBadge = item.type === 'kba' ? 'KBA' : 
                                 item.type === 'remap' ? 'Remap' : 
                                 item.type === 'pal' ? 'PAL' : 
                                 'Quick Share';
                const typeColor = item.type === 'kba' ? 'var(--color-primary)' : 
                                 item.type === 'remap' ? 'var(--color-accent)' : 
                                 item.type === 'pal' ? 'var(--color-success)' : 
                                 'var(--color-warning)';
                
                html += `
                    <div style="display: flex; justify-content: space-between; align-items: center; padding: 0.75rem; background: var(--color-surface-2); border-radius: 6px;">
                        <div style="flex: 1;">
                            <div style="display: flex; align-items: center; gap: 0.5rem;">
                                <span style="font-weight: 500;">${this._escapeHtml(item.name)}</span>
                                <span style="font-size: 0.75rem; padding: 0.125rem 0.5rem; background: ${typeColor}20; color: ${typeColor}; border-radius: 4px;">${typeBadge}</span>
                            </div>
                            <div style="font-size: 0.875rem; color: var(--color-text-muted); margin-top: 0.25rem;">
                                Used ${item.usage_count} time${item.usage_count !== 1 ? 's' : ''}
                            </div>
                        </div>
                        <div style="text-align: right;">
                            <div style="font-size: 1.25rem; font-weight: 600; color: ${typeColor};">${timeDisplay}</div>
                            <div style="font-size: 0.75rem; color: var(--color-text-muted);">saved</div>
                        </div>
                    </div>
                `;
            });
            
            html += '</div>';
            topItemsList.innerHTML = html;
        } else if (topItemsList) {
            topItemsList.innerHTML = '<p class="text-muted text-sm">No usage data yet. Start using PENPal to see your most productive items!</p>';
        }
    },

    _escapeHtml(text) {
        const div = document.createElement('div');
        div.textContent = text;
        return div.innerHTML;
    },

    async loadSettings() {
        if (!this.ready) return;

        try {
            const payload = await api.settings.getAll();
            const settings = payload.ok ? (payload.data || {}) : {};
            store.set({ settings });
            this.applySettings(settings);
        } catch (error) {
            console.error('Failed to load settings:', error.code || error.message);
        }
    },

    async importData() {
        // Placeholder for future import modal workflow
        console.log('Import data requested');
    },

    async exportData() {
        // Placeholder for future export modal workflow
        console.log('Export data requested');
    },

    async backupData() {
        try {
            alert('Backup functionality not yet implemented');
        } catch (error) {
            console.error('Failed to create backup:', error.code || error.message);
            alert('Failed to create backup: ' + (error.code ? `${error.code}: ${error.message}` : error.message));
        }
    },

    async restoreData() {
        // Placeholder for future restore modal workflow
        console.log('Restore data requested');
    }
};

window.StatsOperations = StatsOperations;
