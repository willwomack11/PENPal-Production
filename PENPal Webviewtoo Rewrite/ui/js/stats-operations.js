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
        const kbaCount = document.getElementById('stat-kba-count');
        const remapCount = document.getElementById('stat-remap-count');
        const topKba = document.getElementById('stat-top-kba');

        if (kbaCount) kbaCount.textContent = stats.kba_total || '0';
        if (remapCount) remapCount.textContent = stats.remap_total || '0';
        if (topKba) topKba.textContent = stats.top_kba_name || 'None';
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
