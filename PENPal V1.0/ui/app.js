// PENPal Static UI Bridge
import { rpc } from './js/rpc.js';

(function() {
    'use strict';

    // Startup diagnostics helpers
    if (!window.BOOT_T0) {
        try { window.BOOT_T0 = performance.now(); } catch { window.BOOT_T0 = 0; }
    }
    const bootNow = () => { try { return performance.now(); } catch { return 0; } };
    const bootMark = (label) => {
        const dt = (bootNow() - (window.BOOT_T0 || 0)).toFixed(1);
        console.log(`[BOOT] +${dt}ms ${label}`);
    };
    bootMark('app.js evaluated');

    // Modules loaded globally via script tags:
    // - window.updateTable from js/lib/table.js (table reconciliation helper)
    // - window.KBAOperations, RemapOperations, StatsOperations for feature domains
    // - window.UIControls for navigation/theme/window behaviors

    // Tiny store for shared UI state
    const store = {
        state: { kbas: [], remaps: [], stats: {}, settings: {}, updateInfo: {} },
        listeners: new Set(),
        get() { return this.state; },
        set(partial) {
            this.state = Object.assign({}, this.state, partial || {});
            this.listeners.forEach(fn => { try { fn(this.state); } catch(e) {} });
        },
        subscribe(fn) { this.listeners.add(fn); return () => this.listeners.delete(fn); }
    };
    // Expose store for feature modules loaded via global script tags
    window.store = store;

    // Direct RPC calls
    const api = {
        data: {
            listKBAs: () => rpc.call('kbas', 'list'),
            saveKBA: (kba) => rpc.call('kbas', 'save', kba),
            toggleKBA: (id) => rpc.call('kbas', 'toggle', { id }),
            deleteKBA: (id) => rpc.call('kbas', 'delete', { id }),
            listRemaps: () => rpc.call('remaps', 'list'),
            saveRemap: (remap) => rpc.call('remaps', 'save', remap),
            toggleRemap: (id) => rpc.call('remaps', 'toggle', { id }),
            deleteRemap: (id) => rpc.call('remaps', 'delete', { id }),
            listPALs: () => rpc.call('pal', 'list', { includeDisabled: true }),
            savePAL: (pal) => rpc.call('pal', 'save', pal),
            togglePAL: (id) => rpc.call('pal', 'toggle', { id }),
            deletePAL: (id) => rpc.call('pal', 'delete', { id }),
        },
        stats: { get: (range) => rpc.call('stats', 'get', { range }) },
        settings: {
            getAll: () => rpc.call('settings', 'list'),
            get: (key) => rpc.call('settings', 'get', { key }),
            set: (key, value) => rpc.call('settings', 'set', { key, value }),
        },
        theme: {
            set: (theme) => rpc.call('theme', 'set', { theme }),
            cycle: () => rpc.call('theme', 'cycle')
        },
        window: {
            minimize: () => rpc.call('window', 'minimize'),
            maximize: () => rpc.call('window', 'maximize'),
            close: () => rpc.call('window', 'close'),
            startDrag: () => rpc.call('window', 'startDrag'),
        },
        devtools: {
            open: () => rpc.call('devtools', 'open')
        },
        tools: {
            exportToAHK: () => rpc.call('tools', 'exportToAHK'),
            standardizeKBAs: (args) => rpc.call('tools', 'standardizeKBAs', args),
            findDuplicates: () => rpc.call('tools', 'findDuplicates'),
            getRunningApps: () => rpc.call('tools', 'getRunningApps')
        },
        support: {
            getLogContent: () => rpc.call('support', 'getLogContent'),
            sendEmail: (args) => rpc.call('support', 'sendEmail', args),
            showInExplorer: () => rpc.call('support', 'showInExplorer'),
            copyToDesktop: () => rpc.call('support', 'copyToDesktop')
        },
        quickshare: {
            generate: (args) => rpc.call('quickshare', 'generate', args)
        },
        updates: {
            download: () => rpc.call('updates', 'download'),
            install: () => rpc.call('updates', 'install'),
            ignore: (version) => rpc.call('updates', 'ignore', { version })
        },
        notify: (event, data = {}) => rpc.call('ui', 'notify', { event, data })
    };
    // Make RPC helpers available to non-module scripts (UIControls, KBA/Remap/Stats modules)
    window.api = api;

    // Global bridge object composed of feature modules and shared store/API
    const bridge = {
        ...UIControls,
        ...KBAOperations,
        ...RemapOperations,
        ...PALOperations,
        ...StatsOperations,
        store,
        api,
        // Host connection state
        host: null,
        ready: false,
        kbaSelectionInited: false,

        // Initialize bridge
        async init() {
            try {
                bootMark('bridge.init start');
                // Initialize RPC
                console.time('rpc.init');
                const handshakeResult = await rpc.init({ timeoutMs: 5000 });
                console.timeEnd('rpc.init');
                bootMark('rpc.init done');
                
                // Store host information (including updateInfo)
                this.host = handshakeResult || {};
                console.log('Host info received:', this.host);
                console.log('UpdateInfo details:', this.host.updateInfo);

                this.ready = true;
                // Set ready flag on modules that are called directly (not through bridge)
                if (window.PALOperations) window.PALOperations.ready = true;
                bootMark('bridge ready');

                // Set up UI
                console.time('bridge.setupUI');
                this.setupNavigation();
                this.setupTitlebar();
                this.setupWindowControls();
                // Theme is already loaded from URL parameter in index.html inline script
                // Don't call loadTheme() here as it would overwrite the correct theme
                console.time('bridge.loadInitialData');
                this.loadInitialData().finally(() => {
                    console.timeEnd('bridge.loadInitialData');
                });
                this.setupKeyboardShortcuts();
                console.timeEnd('bridge.setupUI');

                // Listen for AHK events
                this.setupEventListeners();
                bootMark('bridge event listeners ready');
                
                // Initialize update banner
                this.initUpdateBanner();
                bootMark('update banner initialized');
            } catch (error) {
                console.error('Failed to initialize RPC:', error);
                // Could show an error modal here
            }
        },

        // Navigation setup
        setupNavigation: UIControls.setupNavigation,
        setupTitlebar: UIControls.setupTitlebar,
        setupWindowControls: UIControls.setupWindowControls,
        setupKeyboardShortcuts: UIControls.setupKeyboardShortcuts,

        // Event listeners for AHK-initiated events
        setupEventListeners() {
            const dispatch = (type, payload) => {
                switch(type) {
                    case 'kbas.changed':
                        // Preserve selected KBA ID before reload
                        const selectedRow = document.querySelector('#kba-list tr.selected');
                        const selectedId = selectedRow ? selectedRow.dataset.id : null;
                        
                        this.loadKBAs().then(() => {
                            // Re-select and update preview after reload
                            if (selectedId) {
                                const newRow = document.querySelector(`#kba-list tr[data-id="${selectedId}"]`);
                                if (newRow) {
                                    newRow.classList.add('selected');
                                    KBAOperations.updateKbaPreview(selectedId);
                                } else {
                                    // KBA was deleted, clear preview
                                    KBAOperations.updateKbaPreview('');
                                }
                            }
                        });
                        break;
                    case 'remaps.changed':
                        this.loadRemaps();
                        break;
                    case 'pal.changed':
                        this.loadPALs();
                        break;
                    case 'theme.changed':
                        // Theme already changed on AHK side, update theme selector
                        if (payload && payload.theme) {
                            const themeSelect = document.getElementById('theme-select');
                            if (themeSelect) {
                                themeSelect.value = payload.theme;
                            }
                        }
                        break;
                    case 'ui.showAddKBA':
                        this.showAddKBA();
                        break;
                    case 'ui.showAddRemap':
                        this.showAddRemap();
                        break;
                    case 'ui.closeAddKBA':
                        this.closeAddKBA();
                        break;
                    case 'ui.closeAddRemap':
                        this.closeAddRemap();
                        break;
                    case 'stats.updated':
                        this.loadStats();
                        break;
                    case 'kba.used':
                        // Update the specific KBA's use count
                        if (payload && payload.id) {
                            this.updateKbaUsage(payload.id);
                        }
                        break;
                    case 'remap.used':
                        // Update the specific remap's use count
                        if (payload && payload.id) {
                            this.updateRemapUsage(payload.id);
                        }
                        break;
                }
            };

            // RPC event listeners
            rpc.on('kbas.changed', (data) => dispatch('kbas.changed', data));
            rpc.on('remaps.changed', (data) => dispatch('remaps.changed', data));
            rpc.on('pal.changed', (data) => dispatch('pal.changed', data));
            rpc.on('stats.updated', (data) => dispatch('stats.updated', data));
            rpc.on('theme.changed', (data) => dispatch('theme.changed', data));
            rpc.on('ui.showAddKBA', (data) => dispatch('ui.showAddKBA', data));
            rpc.on('ui.showAddRemap', (data) => dispatch('ui.showAddRemap', data));
            rpc.on('ui.closeAddKBA', (data) => dispatch('ui.closeAddKBA', data));
            rpc.on('ui.closeAddRemap', (data) => dispatch('ui.closeAddRemap', data));
            rpc.on('kba.used', (data) => dispatch('kba.used', data));
            rpc.on('remap.used', (data) => dispatch('remap.used', data));
        },

        // Load initial data
        async loadInitialData() {
            await Promise.all([
                this.loadKBAs(),
                this.loadRemaps(),
                this.loadPALs(),
                this.loadStats(),
                this.loadSettings(),
                this.loadRadialMenuState(),
                this.loadProfile()
            ]);
        },

        // Data loading methods
        async loadKBAs() {
            return KBAOperations.loadKBAs.call(this);
        },

        async loadRemaps() {
            return RemapOperations.loadRemaps.call(this);
        },

        async loadPALs() {
            return PALOperations.loadPALs();
        },

        async loadStats() {
            return StatsOperations.loadStats.call(this);
        },

        async loadSettings() {
            return StatsOperations.loadSettings.call(this);
        },
        
        async loadProfile() {
            try {
                // Load profile data from settings
                const [nameResult, emailResult, teamCodeResult, deptResult, phoneResult, photoResult] = await Promise.all([
                    api.settings.get('user_name'),
                    api.settings.get('user_email'),
                    api.settings.get('user_team_code'),
                    api.settings.get('user_department'),
                    api.settings.get('user_phone'),
                    api.settings.get('user_photo')
                ]);
                
                const nameEl = document.getElementById('profile-name');
                const emailEl = document.getElementById('profile-email');
                const teamCodeEl = document.getElementById('profile-team-code');
                const deptEl = document.getElementById('profile-department');
                const phoneEl = document.getElementById('profile-phone');
                const photoPreview = document.getElementById('profile-photo-preview');
                const photoPlaceholder = document.getElementById('profile-photo-placeholder');
                
                if (nameEl && nameResult?.ok) nameEl.value = nameResult.data || '';
                if (emailEl && emailResult?.ok) emailEl.value = emailResult.data || '';
                if (teamCodeEl && teamCodeResult?.ok) teamCodeEl.value = teamCodeResult.data || '';
                if (deptEl && deptResult?.ok) deptEl.value = deptResult.data || '';
                if (phoneEl && phoneResult?.ok) phoneEl.value = phoneResult.data || '';
                
                // Load profile photo
                if (photoResult?.ok && photoResult.data) {
                    photoPreview.src = photoResult.data;
                    photoPreview.style.display = 'block';
                    photoPlaceholder.style.display = 'none';
                    // Update titlebar photo
                    this.updateTitlebarPhoto(photoResult.data);
                } else {
                    photoPreview.style.display = 'none';
                    photoPlaceholder.style.display = 'block';
                    // Reset titlebar to default PAL
                    this.updateTitlebarPhoto(null);
                }
                
                // Set up form handlers
                this.setupProfileHandlers();
            } catch (error) {
                console.error('Failed to load profile:', error);
            }
        },
        
        setupProfileHandlers() {
            const form = document.getElementById('profile-form');
            const editToggle = document.getElementById('profile-edit-toggle');
            const cancelBtn = document.getElementById('profile-cancel');
            const photoUploadBtn = document.getElementById('profile-photo-upload-btn');
            const photoRemoveBtn = document.getElementById('profile-photo-remove-btn');
            const photoInput = document.getElementById('profile-photo-input');
            
            if (form) {
                form.onsubmit = async (e) => {
                    e.preventDefault();
                    await this.saveProfile();
                };
            }
            
            if (editToggle) {
                editToggle.onclick = () => this.toggleProfileEdit();
            }
            
            if (cancelBtn) {
                cancelBtn.onclick = () => {
                    this.loadProfile();
                    this.toggleProfileEdit(false);
                };
            }
            
            if (photoUploadBtn && photoInput) {
                photoUploadBtn.onclick = () => photoInput.click();
                photoInput.onchange = (e) => this.handlePhotoUpload(e);
            }
            
            if (photoRemoveBtn) {
                photoRemoveBtn.onclick = () => this.removeProfilePhoto();
            }
        },
        
        toggleProfileEdit(enable) {
            const isEditing = enable !== undefined ? enable : document.getElementById('profile-name').hasAttribute('readonly');
            const editBtn = document.getElementById('profile-edit-toggle');
            const editHint = document.getElementById('profile-edit-hint');
            const actions = document.getElementById('profile-actions');
            const photoUploadBtn = document.getElementById('profile-photo-upload-btn');
            const photoRemoveBtn = document.getElementById('profile-photo-remove-btn');
            const photoContainer = document.getElementById('profile-photo-container');
            const photoPreview = document.getElementById('profile-photo-preview');
            const inputs = ['profile-name', 'profile-email', 'profile-team-code', 'profile-department', 'profile-phone'];
            
            if (isEditing) {
                // Enable editing
                inputs.forEach(id => {
                    const el = document.getElementById(id);
                    if (el) {
                        el.removeAttribute('readonly');
                        // Add visual highlight to editable fields
                        el.style.borderColor = 'var(--color-primary)';
                        el.style.background = 'var(--color-surface-3)';
                    }
                });
                if (actions) actions.style.display = 'flex';
                if (editHint) editHint.style.display = 'block';
                if (photoUploadBtn) photoUploadBtn.style.display = 'flex';
                // Show remove button only if photo exists
                if (photoRemoveBtn && photoPreview && photoPreview.style.display !== 'none') {
                    photoRemoveBtn.style.display = 'flex';
                }
                if (photoContainer) photoContainer.style.borderColor = 'var(--color-primary)';
                if (editBtn) {
                    editBtn.textContent = 'Cancel Edit';
                    editBtn.classList.remove('btn-primary');
                    editBtn.classList.add('btn-secondary');
                }
            } else {
                // Disable editing
                inputs.forEach(id => {
                    const el = document.getElementById(id);
                    if (el) {
                        el.setAttribute('readonly', '');
                        // Remove visual highlight
                        el.style.borderColor = '';
                        el.style.background = '';
                    }
                });
                if (actions) actions.style.display = 'none';
                if (editHint) editHint.style.display = 'none';
                if (photoUploadBtn) photoUploadBtn.style.display = 'none';
                if (photoRemoveBtn) photoRemoveBtn.style.display = 'none';
                if (photoContainer) photoContainer.style.borderColor = '';
                if (editBtn) {
                    editBtn.textContent = 'Edit';
                    editBtn.classList.remove('btn-secondary');
                    editBtn.classList.add('btn-primary');
                }
            }
        },
        
        handlePhotoUpload(event) {
            const file = event.target.files?.[0];
            if (!file) return;
            
            const reader = new FileReader();
            reader.onload = (e) => {
                if (e.target?.result) {
                    // Open photo editor modal instead of directly applying
                    this.openPhotoEditor(e.target.result);
                }
            };
            reader.readAsDataURL(file);
        },
        
        openPhotoEditor(photoDataUrl) {
            const modal = document.getElementById('modal-photo-editor');
            const preview = document.getElementById('photo-editor-preview');
            const zoomSlider = document.getElementById('photo-zoom-slider');
            const applyBtn = document.getElementById('photo-editor-apply');
            const cancelBtn = document.getElementById('photo-editor-cancel');
            
            if (!modal || !preview) return;
            
            // Reset and show modal
            preview.src = photoDataUrl;
            zoomSlider.value = '100';
            let scale = 1;
            let posX = 0;
            let posY = 0;
            let isDragging = false;
            let startX = 0;
            let startY = 0;
            
            const updateTransform = () => {
                preview.style.transform = `scale(${scale}) translate(${posX}px, ${posY}px)`;
            };
            
            // Zoom handler
            zoomSlider.oninput = (e) => {
                scale = parseInt(e.target.value) / 100;
                updateTransform();
            };
            
            // Drag handlers
            preview.onmousedown = (e) => {
                isDragging = true;
                startX = e.clientX - posX;
                startY = e.clientY - posY;
                e.preventDefault();
            };
            
            document.onmousemove = (e) => {
                if (isDragging) {
                    posX = e.clientX - startX;
                    posY = e.clientY - startY;
                    updateTransform();
                }
            };
            
            document.onmouseup = () => {
                isDragging = false;
            };
            
            const close = () => {
                modal.classList.add('hidden');
                modal.setAttribute('aria-hidden', 'true');
                document.onmousemove = null;
                document.onmouseup = null;
            };
            
            // Apply adjusted photo
            applyBtn.onclick = () => {
                this.applyAdjustedPhoto(photoDataUrl, scale, posX, posY);
                close();
            };
            
            cancelBtn.onclick = close;
            
            modal.classList.remove('hidden');
            modal.setAttribute('aria-hidden', 'false');
            updateTransform();
        },
        
        applyAdjustedPhoto(originalDataUrl, scale, posX, posY) {
            // Create canvas to render adjusted photo
            const canvas = document.createElement('canvas');
            const ctx = canvas.getContext('2d');
            const img = new Image();
            
            img.onload = () => {
                const size = 300; // Final output size
                canvas.width = size;
                canvas.height = size;
                
                // Draw with transformations applied
                ctx.save();
                ctx.translate(size / 2, size / 2);
                ctx.scale(scale, scale);
                ctx.translate(posX, posY);
                ctx.translate(-size / 2, -size / 2);
                ctx.drawImage(img, 0, 0, size, size);
                ctx.restore();
                
                // Get adjusted image as data URL
                const adjustedDataUrl = canvas.toDataURL('image/jpeg', 0.9);
                
                // Update profile photo
                const photoPreview = document.getElementById('profile-photo-preview');
                const photoPlaceholder = document.getElementById('profile-photo-placeholder');
                const photoRemoveBtn = document.getElementById('profile-photo-remove-btn');
                
                if (photoPreview) {
                    photoPreview.src = adjustedDataUrl;
                    photoPreview.style.display = 'block';
                    if (photoPlaceholder) photoPlaceholder.style.display = 'none';
                    if (photoRemoveBtn) photoRemoveBtn.style.display = 'flex';
                    this.updateTitlebarPhoto(adjustedDataUrl);
                }
            };
            
            img.src = originalDataUrl;
        },
        
        removeProfilePhoto() {
            const photoPreview = document.getElementById('profile-photo-preview');
            const photoPlaceholder = document.getElementById('profile-photo-placeholder');
            const photoRemoveBtn = document.getElementById('profile-photo-remove-btn');
            const photoInput = document.getElementById('profile-photo-input');
            
            // Clear photo
            if (photoPreview) {
                photoPreview.src = '';
                photoPreview.style.display = 'none';
            }
            if (photoPlaceholder) {
                photoPlaceholder.style.display = 'block';
            }
            if (photoRemoveBtn) {
                photoRemoveBtn.style.display = 'none';
            }
            if (photoInput) {
                photoInput.value = '';
            }
            
            // Reset titlebar to Happy PAL
            this.updateTitlebarPhoto(null);
        },
        
        updateTitlebarPhoto(photoDataUrl) {
            const titlebarImg = document.getElementById('titlebar-photo-img');
            const titlebarDefault = document.getElementById('titlebar-photo-default');
            
            if (photoDataUrl && titlebarImg && titlebarDefault) {
                // Show user photo, hide PAL
                titlebarImg.src = photoDataUrl;
                titlebarImg.style.display = 'block';
                titlebarDefault.style.display = 'none';
            } else if (titlebarImg && titlebarDefault) {
                // Show PAL, hide user photo
                titlebarImg.style.display = 'none';
                titlebarDefault.style.display = 'block';
            }
        },
        
        async saveProfile() {
            try {
                const nameEl = document.getElementById('profile-name');
                const emailEl = document.getElementById('profile-email');
                const teamCodeEl = document.getElementById('profile-team-code');
                const deptEl = document.getElementById('profile-department');
                const phoneEl = document.getElementById('profile-phone');
                const photoPreview = document.getElementById('profile-photo-preview');
                const saveBtn = document.getElementById('profile-save');
                
                if (saveBtn) {
                    saveBtn.disabled = true;
                    saveBtn.textContent = 'Saving...';
                }
                
                await Promise.all([
                    api.settings.set('user_name', nameEl?.value || ''),
                    api.settings.set('user_email', emailEl?.value || ''),
                    api.settings.set('user_team_code', teamCodeEl?.value || ''),
                    api.settings.set('user_department', deptEl?.value || ''),
                    api.settings.set('user_phone', phoneEl?.value || ''),
                    api.settings.set('user_photo', photoPreview?.src || '')
                ]);
                
                // Show success feedback and exit edit mode
                if (saveBtn) {
                    saveBtn.textContent = 'Saved!';
                    setTimeout(() => {
                        saveBtn.textContent = 'Save Profile';
                        saveBtn.disabled = false;
                        this.toggleProfileEdit(false);
                    }, 1000);
                }
            } catch (error) {
                console.error('Failed to save profile:', error);
                alert('Failed to save profile: ' + (error.message || error));
                const saveBtn = document.getElementById('profile-save');
                if (saveBtn) {
                    saveBtn.textContent = 'Save Profile';
                    saveBtn.disabled = false;
                }
            }
        },
        
        
        // Update banner initialization and management
        initUpdateBanner() {
            try {
                // Check if update info is available from host
                const updateInfo = this.host?.updateInfo || {};
                
                if (updateInfo.available) {
                    const banner = document.getElementById('update-banner');
                    const message = document.getElementById('update-message');
                    const btnInstall = document.getElementById('btn-install-update');
                    const btnLater = document.getElementById('btn-update-later');
                    const btnChangelog = document.getElementById('btn-view-changelog');
                    
                    if (!banner || !message) return;
                    
                    // Update message
                    message.textContent = `Update available: v${updateInfo.version}`;
                    
                    // Show banner
                    banner.classList.remove('hidden');
                    
                    // Store update info in store
                    store.set({ updateInfo });
                    
                    // Wire up button handlers
                    if (btnInstall) {
                        btnInstall.addEventListener('click', () => this.handleUpdateInstall(updateInfo));
                    }
                    
                    if (btnLater) {
                        btnLater.addEventListener('click', () => this.handleUpdateLater(banner, updateInfo));
                    }
                    
                    if (btnChangelog) {
                        btnChangelog.addEventListener('click', () => this.handleUpdateChangelog(updateInfo));
                    }
                    
                    console.log('Update banner initialized:', updateInfo);
                } else {
                    console.log('No update available');
                }
            } catch (error) {
                console.error('Failed to initialize update banner:', error);
            }
        },
        
        async handleUpdateInstall(updateInfo) {
            try {
                const banner = document.getElementById('update-banner');
                const btnInstall = document.getElementById('btn-install-update');
                const message = document.getElementById('update-message');
                
                // Change to downloading state
                if (banner) banner.setAttribute('data-state', 'downloading');
                if (btnInstall) {
                    btnInstall.disabled = true;
                    btnInstall.textContent = 'Downloading...';
                }
                if (message) message.textContent = `Downloading v${updateInfo.version}...`;
                
                // Download update
                const result = await api.updates.download();
                
                if (result.data?.success) {
                    // Change to ready state
                    if (banner) banner.setAttribute('data-state', 'ready');
                    if (btnInstall) {
                        btnInstall.disabled = false;
                        btnInstall.textContent = 'Install & Restart';
                    }
                    if (message) message.textContent = `Ready to install v${updateInfo.version}`;
                    
                    // Update click handler to install
                    if (btnInstall) {
                        btnInstall.onclick = async () => {
                            const confirmed = confirm('PENPal will restart to install the update. Continue?');
                            if (confirmed) {
                                await api.updates.install();
                                // PENPal will close and restart
                            }
                        };
                    }
                } else {
                    // Error state
                    if (banner) banner.removeAttribute('data-state');
                    if (btnInstall) {
                        btnInstall.disabled = false;
                        btnInstall.textContent = 'Retry Download';
                    }
                    if (message) message.textContent = `Download failed: ${result.error || 'Unknown error'}`;
                }
            } catch (error) {
                console.error('Update installation error:', error);
                const banner = document.getElementById('update-banner');
                const btnInstall = document.getElementById('btn-install-update');
                const message = document.getElementById('update-message');
                
                if (banner) banner.removeAttribute('data-state');
                if (btnInstall) {
                    btnInstall.disabled = false;
                    btnInstall.textContent = 'Retry Download';
                }
                if (message) message.textContent = 'Update failed. Please try again.';
            }
        },
        
        handleUpdateLater(banner, updateInfo) {
            // Hide banner
            if (banner) {
                banner.classList.add('hidden');
            }
            
            // Optionally: Set a flag to not show again this session
            // Or offer to skip this version
            const skip = confirm('Would you like to skip this version permanently?\n\nClick OK to skip v' + updateInfo.version + ' or Cancel to be reminded later.');
            if (skip) {
                api.updates.ignore(updateInfo.version);
            }
        },
        
        async checkForUpdatesNow() {
            // Manual update check - just reload the app
            const btn = document.getElementById('btn-check-updates-now');
            if (btn) {
                btn.disabled = true;
                btn.textContent = 'Checking...';
            }
            
            // Reload the app to trigger update check
            setTimeout(() => {
                window.location.reload();
            }, 500);
        },
        
        handleUpdateChangelog(updateInfo) {
            // Show changelog in modal
            const modal = document.getElementById('modal-changelog');
            const title = document.getElementById('changelog-title');
            const content = document.getElementById('changelog-content');
            const closeBtn = document.getElementById('changelog-close');
            const modalCloseBtn = modal?.querySelector('.modal-close');
            
            if (!modal || !content) return;
            
            // Set title
            if (title) {
                title.textContent = `What's New in v${updateInfo.version}`;
            }
            
            // Set content
            if (updateInfo.changelog) {
                // Convert markdown-like formatting to HTML
                let html = updateInfo.changelog
                    .replace(/### (.*)/g, '<h4>$1</h4>')
                    .replace(/## (.*)/g, '<h3>$1</h3>')
                    .replace(/- (.*)/g, '<li>$1</li>')
                    .replace(/\n\n/g, '</p><p>')
                    .replace(/`([^`]+)`/g, '<code>$1</code>');
                
                // Wrap orphaned list items in <ul>
                html = html.replace(/<li>/g, '<ul><li>').replace(/<\/li>/g, '</li></ul>');
                // Clean up nested ul tags
                html = html.replace(/<\/ul>\s*<ul>/g, '');
                
                content.innerHTML = '<p>' + html + '</p>';
            } else {
                content.innerHTML = '<p>Changelog not available for this version.</p>';
            }
            
            // Show modal
            modal.classList.remove('hidden');
            modal.setAttribute('aria-hidden', 'false');
            
            // Wire up close buttons
            const closeModal = () => {
                modal.classList.add('hidden');
                modal.setAttribute('aria-hidden', 'true');
            };
            
            if (closeBtn) {
                closeBtn.onclick = closeModal;
            }
            
            if (modalCloseBtn) {
                modalCloseBtn.onclick = closeModal;
            }
            
            // Close on overlay click
            modal.onclick = (e) => {
                if (e.target === modal) {
                    closeModal();
                }
            };
        },

        // Rendering methods
        renderKBAs(kbas) {
            return KBAOperations.renderKBAs.call(this, kbas);
        },

        renderRemaps(remaps) {
            return RemapOperations.renderRemaps.call(this, remaps);
        },

        renderStats(stats) {
            return StatsOperations.renderStats.call(this, stats);
        },

        applySettings(settings) {
            // Theme is already loaded from URL parameter and database
            // Don't apply theme from settings to avoid overwriting the correct theme
            // But DO sync the theme dropdown to show the current theme
            const themeSelect = document.getElementById('theme-select');
            if (themeSelect) {
                const currentTheme = document.documentElement.getAttribute('data-theme') || 'schwab-pro';
                themeSelect.value = currentTheme;
            }
            
            // Apply feature toggles
            const palsearchShortcut = document.getElementById('enable-palsearch-shortcut');
            const penpalShortcut = document.getElementById('enable-penpal-shortcut');
            const quickAddKba = document.getElementById('enable-quick-add-kba');
            const quickAddRemap = document.getElementById('enable-quick-add-remap');
            const quickThemeSwitch = document.getElementById('enable-quick-theme-switch');
            const openAtLaunch = document.getElementById('open-at-launch');

            if (palsearchShortcut) {
                palsearchShortcut.checked = settings.enablePALSearchShortcut !== undefined ? settings.enablePALSearchShortcut : true;
            }
            if (penpalShortcut) {
                penpalShortcut.checked = settings.enablePenPalShortcut !== undefined ? settings.enablePenPalShortcut : true;
            }
            if (quickAddKba) {
                quickAddKba.checked = settings.enableQuickAddKba !== undefined ? settings.enableQuickAddKba : true;
            }
            if (quickAddRemap) {
                quickAddRemap.checked = settings.enableQuickAddRemap !== undefined ? settings.enableQuickAddRemap : true;
            }
            if (quickThemeSwitch) {
                quickThemeSwitch.checked = settings.enableQuickThemeSwitch !== undefined ? settings.enableQuickThemeSwitch : true;
            }
            if (openAtLaunch) {
                openAtLaunch.checked = settings.openAtLaunch !== undefined ? settings.openAtLaunch : false;
            }

            // Apply other settings
            const startupCheckbox = document.getElementById('startup-checkbox');
            const sharedFolderPath = document.getElementById('shared-folder-path');

            if (startupCheckbox && settings.runAtStartup !== undefined) {
                startupCheckbox.checked = settings.runAtStartup;
            }

            if (sharedFolderPath && settings.sharedFolderPath !== undefined) {
                sharedFolderPath.value = settings.sharedFolderPath;
            }
        },

        // Theme management
        loadTheme: UIControls.loadTheme,
        setTheme: UIControls.setTheme,
        cycleTheme: UIControls.cycleTheme,

        minimize: UIControls.minimize,
        maximize: UIControls.maximize,
        close: UIControls.close,
        startDrag: UIControls.startDrag,
        toggleMaximize: UIControls.toggleMaximize,

        // UI action methods
        showAddKBA(prefillData) {
            return KBAOperations.showAddKBA.call(this, prefillData);
        },

        showAddRemap(prefillData) {
            return RemapOperations.showAddRemap.call(this, prefillData);
        },

        showAddPAL(prefillData) {
            const overlay = document.getElementById('modal-add-pal');
            const form = document.getElementById('form-add-pal');
            const titleEl = document.getElementById('modal-pal-title');
            const typeSelect = document.getElementById('pal-type');
            const idInput = document.getElementById('pal-id');
            const nameInput = document.getElementById('pal-name');
            const enabledCheck = document.getElementById('pal-enabled');
            const errorDiv = document.getElementById('pal-error-message');

            if (!overlay || !form) return;

            // Reset form
            titleEl && (titleEl.textContent = 'Add PAL Item');
            idInput && (idInput.value = '');
            errorDiv && (errorDiv.style.display = 'none');
            enabledCheck && (enabledCheck.checked = true);
            
            // Prefill from Quick Share if data provided
            if (prefillData) {
                typeSelect && (typeSelect.value = prefillData.type || '');
                nameInput && (nameInput.value = prefillData.name || '');
                
                // Update dynamic fields for the type
                this.updatePALFormFields();
                
                // Prefill primary value after fields are created
                setTimeout(() => {
                    const primaryValueInput = document.getElementById('pal-primary-value');
                    if (primaryValueInput && prefillData.primary_value) {
                        primaryValueInput.value = prefillData.primary_value;
                    }
                }, 50);
            } else {
                // Default empty state
                typeSelect && (typeSelect.value = '');
                nameInput && (nameInput.value = '');
                
                // Clear dynamic fields and reset name field to editable
                const dynamicContainer = document.getElementById('pal-dynamic-fields');
                if (dynamicContainer) dynamicContainer.innerHTML = '';
                if (nameInput) {
                    nameInput.readOnly = false;
                    nameInput.style.background = '';
                    nameInput.style.cursor = '';
                }
            }

            // Show modal
            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            // Focus type selector
            setTimeout(() => {
                if (typeSelect) {
                    try { typeSelect.focus(); } catch {}
                }
            }, 50);

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                form.onsubmit = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };

            form.onsubmit = async (e) => {
                e.preventDefault();
                await this.savePAL();
                close();
            };
        },

        showModifyPAL() {
            const tbody = document.getElementById('pal-list');
            if (!tbody) {
                alert('PAL list not available.');
                return;
            }
            const selected = tbody.querySelector('tr.selected');
            if (!selected) {
                alert('Please select a PAL item to modify.');
                return;
            }

            const pal = window.selectedPAL;
            if (!pal) {
                alert('Selected PAL item data not available.');
                return;
            }

            const overlay = document.getElementById('modal-add-pal');
            const form = document.getElementById('form-add-pal');
            const titleEl = document.getElementById('modal-pal-title');
            const typeSelect = document.getElementById('pal-type');
            const idInput = document.getElementById('pal-id');
            const nameInput = document.getElementById('pal-name');
            const enabledCheck = document.getElementById('pal-enabled');
            const errorDiv = document.getElementById('pal-error-message');

            if (!overlay || !form) return;

            // Populate form
            titleEl && (titleEl.textContent = 'Modify PAL Item');
            idInput && (idInput.value = pal.id || '');
            typeSelect && (typeSelect.value = pal.type || '');
            nameInput && (nameInput.value = pal.name || '');
            enabledCheck && (enabledCheck.checked = pal.enabled !== 0);
            errorDiv && (errorDiv.style.display = 'none');

            // Populate dynamic fields for this type
            this.updatePALFormFields();

            // Pre-fill the primary value field
            setTimeout(() => {
                const primaryValueInput = document.getElementById('pal-primary-value');
                if (primaryValueInput) {
                    primaryValueInput.value = pal.primary_value || '';
                }
                const windowTitleInput = document.getElementById('pal-window-title');
                if (windowTitleInput && pal.metadata) {
                    const match = pal.metadata.match(/window_title=([^|]+)/);
                    if (match) windowTitleInput.value = match[1];
                }
            }, 50);

            // Show modal
            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                form.onsubmit = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };

            form.onsubmit = async (e) => {
                e.preventDefault();
                await this.savePAL();
                close();
            };
        },

        closeAddKBA() {
            const overlay = document.getElementById('modal-add-kba');
            if (overlay && !overlay.classList.contains('hidden')) {
                const btnCancel = document.getElementById('add-kba-cancel');
                if (btnCancel) btnCancel.click();
            }
        },

        closeAddRemap() {
            const overlay = document.getElementById('modal-add-remap');
            if (overlay && !overlay.classList.contains('hidden')) {
                const btnCancel = document.getElementById('add-remap-cancel');
                if (btnCancel) btnCancel.click();
            }
        },

        closeModal(modalId) {
            const overlay = document.getElementById(modalId);
            if (overlay && !overlay.classList.contains('hidden')) {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
            }
        },

        notifyModalClosed(modalType) {
            // Notify host that a modal was closed
            try {
                rpc.call('ui', 'modalClosed', { modalType });
            } catch (e) {
                console.error('Failed to notify host of modal close:', e);
            }
        },

        async toggleKBA(id) {
            return KBAOperations.toggleKBA.call(this, id);
        },

        async deleteKBA(id) {
            return KBAOperations.deleteKBA.call(this, id);
        },
        
        showDeleteConfirmation(id) {
            return new Promise((resolve) => {
                const { kbas } = store.get();
                const kba = kbas.find(k => k.id === id);
                if (!kba) {
                    resolve(false);
                    return;
                }

                const modal = document.getElementById('modal-delete-kba');
                if (!modal) {
                    // Fallback to native confirm
                    resolve(confirm(`Are you sure you want to delete the KBA "${kba.trigger}"?`));
                    return;
                }

                const triggerSpan = modal.querySelector('#delete-kba-trigger');
                const replacementSpan = modal.querySelector('#delete-kba-replacement');
                const btnCancel = modal.querySelector('#delete-kba-cancel');
                const btnConfirm = modal.querySelector('#delete-kba-confirm');

                if (triggerSpan) triggerSpan.textContent = kba.trigger || '';
                if (replacementSpan) replacementSpan.textContent = kba.replacement || '';

                modal.classList.remove('hidden');
                modal.removeAttribute('hidden');
                modal.setAttribute('aria-hidden', 'false');

                const close = () => {
                    modal.classList.add('hidden');
                    modal.setAttribute('hidden', '');
                    modal.setAttribute('aria-hidden', 'true');
                    document.removeEventListener('keydown', onKey);
                };

                const onKey = (e) => {
                    if (e.key === 'Escape') {
                        close();
                        resolve(false);
                    }
                };

                document.addEventListener('keydown', onKey);

                btnCancel.onclick = () => {
                    close();
                    resolve(false);
                };

                btnConfirm.onclick = () => {
                    close();
                    resolve(true);
                };

                modal.onclick = (e) => {
                    if (e.target === modal) {
                        close();
                        resolve(false);
                    }
                };
            });
        },
        
        async deleteSelectedKBA() {
            const selectedRow = document.querySelector('#kba-list tr.selected');
            if (!selectedRow) {
                alert('Please select a KBA to delete.');
                return;
            }
            
            const id = selectedRow.getAttribute('data-id');
            if (id) {
                await this.deleteKBA(id);
            }
        },

        async deleteRemap(id) {
            return RemapOperations.deleteRemap.call(this, id);
        },

        async deleteSelectedPAL() {
            const selectedRow = document.querySelector('#pal-list tr.selected');
            if (!selectedRow) {
                alert('Please select a PAL item to delete.');
                return;
            }
            
            const id = selectedRow.getAttribute('data-id');
            if (!id) return;
            
            // Get PAL details for confirmation
            const pal = window.selectedPAL;
            const name = pal ? pal.name : 'this item';
            
            if (confirm(`Are you sure you want to delete "${name}"?`)) {
                try {
                    await PALOperations.deletePAL(id);
                } catch (error) {
                    alert('Failed to delete PAL item: ' + (error.message || error));
                }
            }
        },

        // Filter methods
        filterKBAs(query) {
            return KBAOperations.filterKBAs.call(this, query);
        },

        filterRemaps(query) {
            return RemapOperations.filterRemaps.call(this, query);
        },

        filterPALs(query) {
            return PALOperations.filterPALs(query);
        },

        // PAL form field logic
        updatePALFormFields() {
            const typeSelect = document.getElementById('pal-type');
            const dynamicContainer = document.getElementById('pal-dynamic-fields');
            const nameInput = document.getElementById('pal-name');
            
            if (!typeSelect || !dynamicContainer) return;
            
            const type = typeSelect.value;
            dynamicContainer.innerHTML = '';
            
            if (!type) return;
            
            // Create fields based on type
            let html = '';
            
            switch(type) {
                case 'jw':
                    html = `
                        <div class="form-group">
                            <label for="pal-primary-value">Jumpword</label>
                            <input type="text" id="pal-primary-value" class="input-field" placeholder="ex: MyQ" required oninput="bridge.generatePALName()" />
                            <small class="text-muted">Type the jumpword exactly, including any spaces between words</small>
                        </div>
                    `;
                    // Make name field readonly for jumpwords (auto-generated)
                    if (nameInput) {
                        nameInput.readOnly = true;
                        nameInput.style.background = 'var(--color-surface-2)';
                        nameInput.style.cursor = 'not-allowed';
                    }
                    break;
                    
                case 'url':
                    html = `
                        <div class="form-group">
                            <label for="pal-primary-value">URL</label>
                            <input type="text" id="pal-primary-value" class="input-field" placeholder="example.com or https://example.com" required />
                            <small class="text-muted">Enter URL with or without https:// (will be added automatically)</small>
                        </div>
                    `;
                    // Make name field editable for URLs
                    if (nameInput) {
                        nameInput.readOnly = false;
                        nameInput.style.background = '';
                        nameInput.style.cursor = '';
                        nameInput.placeholder = 'Enter a name for this URL';
                    }
                    break;
                    
                case 'app':
                    html = `
                        <div class="form-group">
                            <label for="pal-primary-value">Application</label>
                            <div style="display: flex; gap: 8px;">
                                <input type="text" id="pal-primary-value" class="input-field" placeholder="calc.exe" required style="flex: 1;" />
                                <button type="button" class="btn btn-secondary" onclick="bridge.findApplication()" style="white-space: nowrap;">Find Application</button>
                            </div>
                            <small class="text-muted">
                                Enter the executable name or click Find Application to choose from installed apps. 
                                <a href="#" onclick="event.preventDefault(); bridge.showFindExeHelp();" style="color: var(--color-primary); text-decoration: none;">How to find .exe</a>
                            </small>
                        </div>
                        <input type="hidden" id="pal-window-title" />
                    `;
                    // Make name field editable for apps
                    if (nameInput) {
                        nameInput.readOnly = false;
                        nameInput.style.background = '';
                        nameInput.style.cursor = '';
                        nameInput.placeholder = 'Enter a name for this app';
                    }
                    break;
            }
            
            dynamicContainer.innerHTML = html;
        },

        generatePALName() {
            const typeSelect = document.getElementById('pal-type');
            const primaryValueInput = document.getElementById('pal-primary-value');
            const nameInput = document.getElementById('pal-name');
            
            if (!typeSelect || !primaryValueInput || !nameInput) return;
            
            const type = typeSelect.value;
            const value = primaryValueInput.value.trim();
            
            if (!value) {
                nameInput.value = '';
                return;
            }
            
            let name = '';
            
            switch(type) {
                case 'jw':
                    // Use the jumpword value directly as the name
                    name = value.replace(/^jw\//, '').replace(/\/$/, '');
                    break;
                    
                case 'url':
                    // Extract domain or use full URL
                    try {
                        // Normalize URL first to ensure it has a protocol
                        let urlToProcess = value;
                        if (!/^https?:\/\//i.test(urlToProcess)) {
                            urlToProcess = 'https://' + urlToProcess;
                        }
                        const url = new URL(urlToProcess);
                        name = url.hostname.replace('www.', '');
                    } catch {
                        // If URL parsing fails, just use the value
                        name = value.replace(/^(https?:\/\/)?(www\.)?/, '').split('/')[0];
                    }
                    break;
                    
                case 'app':
                    // Remove .exe and capitalize
                    name = value.replace(/\.exe$/i, '').replace(/[-_]/g, ' ');
                    // Capitalize first letter of each word
                    name = name.split(' ').map(word => 
                        word.charAt(0).toUpperCase() + word.slice(1).toLowerCase()
                    ).join(' ');
                    break;
            }
            
            nameInput.value = name;
        },

        async savePAL() {
            const idInput = document.getElementById('pal-id');
            const typeSelect = document.getElementById('pal-type');
            const nameInput = document.getElementById('pal-name');
            const primaryValueInput = document.getElementById('pal-primary-value');
            const enabledCheck = document.getElementById('pal-enabled');
            const errorDiv = document.getElementById('pal-error-message');
            
            // Hide previous errors
            if (errorDiv) errorDiv.style.display = 'none';
            
            // Validate
            if (!typeSelect || !typeSelect.value) {
                if (errorDiv) {
                    errorDiv.textContent = 'Please select a type';
                    errorDiv.style.display = 'block';
                }
                return;
            }
            
            if (!primaryValueInput || !primaryValueInput.value.trim()) {
                if (errorDiv) {
                    errorDiv.textContent = 'Please enter a value';
                    errorDiv.style.display = 'block';
                }
                return;
            }
            
            const type = typeSelect.value;
            let name = nameInput ? nameInput.value.trim() : '';
            let primaryValue = primaryValueInput.value.trim();
            
            // Generate name only if not set (always for jumpwords, optional for others)
            if (!name || type === 'jw') {
                this.generatePALName();
                name = nameInput ? nameInput.value.trim() : '';
            }
            let metadata = '';
            
            // Normalize jumpword format - ensure jw/[value]/ format
            if (type === 'jw') {
                // Remove existing jw/ prefix and / suffix if present
                primaryValue = primaryValue.replace(/^jw\//, '').replace(/\/$/, '');
                // Add proper format
                primaryValue = 'jw/' + primaryValue + '/';
            }
            
            // Normalize URL format - ensure proper protocol prefix
            if (type === 'url' || type === 'form' || type === 'dept') {
                // Check if URL already has a protocol
                if (!/^https?:\/\//i.test(primaryValue)) {
                    // Remove www. prefix if present (we'll add it back with protocol)
                    const urlWithoutWww = primaryValue.replace(/^www\./i, '');
                    // Add https:// prefix and restore www. if it was there
                    if (primaryValue.toLowerCase().startsWith('www.')) {
                        primaryValue = 'https://www.' + urlWithoutWww;
                    } else {
                        primaryValue = 'https://' + urlWithoutWww;
                    }
                }
            }
            
            // For app type, include window_title in metadata if specified
            if (type === 'app') {
                const windowTitleInput = document.getElementById('pal-window-title');
                if (windowTitleInput && windowTitleInput.value.trim()) {
                    const windowTitle = windowTitleInput.value.trim();
                    metadata = `window_title=${windowTitle}`;
                }
            }
            
            // Validate name
            if (!name) {
                if (errorDiv) {
                    errorDiv.textContent = 'Please enter a name';
                    errorDiv.style.display = 'block';
                }
                return;
            }
            
            try {
                const palData = {
                    id: idInput ? idInput.value : '',
                    type,
                    name,
                    primary_value: primaryValue,
                    metadata,
                    enabled: enabledCheck ? (enabledCheck.checked ? 1 : 0) : 1
                };
                
                const result = await PALOperations.savePAL(palData);
                
                // Handle duplicate PAL item error
                if (result && !result.ok && result.error?.code === 'E_DUPLICATE_PAL') {
                    const existing = result.error.existing || {};
                    const typeLabel = existing.type_label || existing.type || 'PAL item';
                    const msg = `A ${typeLabel} with the value "${existing.primary_value || primaryValue}" already exists.\n\n` +
                                `Name: ${existing.name || 'N/A'}\n\n` +
                                `Please use a different value or modify the existing item.`;
                    if (errorDiv) {
                        errorDiv.textContent = msg.replace(/\n/g, ' ');
                        errorDiv.style.display = 'block';
                    } else {
                        alert(msg);
                    }
                    return;
                }
                
                // Auto-select the newly created/modified PAL
                const palId = palData.id || (await this.getLastPALId());
                if (palId) {
                    setTimeout(() => {
                        const tbody = document.getElementById('pal-list');
                        if (tbody) {
                            const row = tbody.querySelector(`tr[data-id="${palId}"]`);
                            if (row) {
                                row.classList.add('selected');
                                window.selectedPAL = window.store.get().pals.find(p => p.id === palId);
                            }
                        }
                    }, 100);
                }
            } catch (error) {
                if (errorDiv) {
                    errorDiv.textContent = 'Failed to save: ' + (error.message || error);
                    errorDiv.style.display = 'block';
                }
                console.error('Failed to save PAL item:', error);
            }
        },

        async findApplication() {
            try {
                // Get all installed applications from shell:AppsFolder
                const result = await api.tools.getRunningApps();
                if (!result.ok) {
                    alert('Failed to get applications: ' + (result.error?.message || 'Unknown error'));
                    return;
                }
                
                const apps = result.data || [];
                if (apps.length === 0) {
                    alert('No applications found.');
                    return;
                }
                
                // Show modal picker
                const selectedApp = await this.showApplicationPicker(apps);
                if (!selectedApp) return; // User cancelled
                
                // Populate form with selected app
                const primaryValueInput = document.getElementById('pal-primary-value');
                if (primaryValueInput) {
                    primaryValueInput.value = selectedApp.exe || '';
                    this.generatePALName();
                }
            } catch (error) {
                console.error('findApplication error:', error);
                alert('Failed to find applications: ' + (error.message || error));
            }
        },

        showApplicationPicker(apps) {
            return new Promise((resolve) => {
                const overlay = document.getElementById('modal-app-picker');
                const searchInput = document.getElementById('app-picker-search');
                const tbody = document.getElementById('app-picker-list');
                const btnCancel = document.getElementById('app-picker-cancel');
                const btnSelect = document.getElementById('app-picker-select');
                
                if (!overlay || !tbody) {
                    resolve(null);
                    return;
                }
                
                let selectedApp = null;
                let filteredApps = [...apps];
                
                // Render app list
                const renderApps = (appList) => {
                    if (!appList || appList.length === 0) {
                        tbody.innerHTML = '<tr><td colspan="2" class="empty-state">No applications found</td></tr>';
                        return;
                    }
                    
                    tbody.innerHTML = '';
                    appList.forEach(app => {
                        const tr = document.createElement('tr');
                        tr.innerHTML = `
                            <td>${this.escape(app.name || app.exe || '')}</td>
                            <td><code style="font-size: 0.85em;">${this.escape(app.exe || '')}</code></td>
                        `;
                        tr.addEventListener('click', () => {
                            tbody.querySelectorAll('tr').forEach(r => r.classList.remove('selected'));
                            tr.classList.add('selected');
                            selectedApp = app;
                        });
                        tr.addEventListener('dblclick', () => {
                            selectedApp = app;
                            close();
                            resolve(selectedApp);
                        });
                        tbody.appendChild(tr);
                    });
                };
                
                // Search filter
                const onSearch = () => {
                    const query = (searchInput.value || '').toLowerCase();
                    if (!query) {
                        filteredApps = [...apps];
                    } else {
                        filteredApps = apps.filter(app => 
                            (app.name || '').toLowerCase().includes(query) ||
                            (app.exe || '').toLowerCase().includes(query)
                        );
                    }
                    renderApps(filteredApps);
                    selectedApp = null;
                };
                
                searchInput.value = '';
                searchInput.oninput = onSearch;
                renderApps(apps);
                
                // Show modal
                overlay.classList.remove('hidden');
                overlay.removeAttribute('hidden');
                overlay.setAttribute('aria-hidden', 'false');
                
                // Focus search
                setTimeout(() => {
                    if (searchInput) {
                        try { searchInput.focus(); } catch {}
                    }
                }, 50);
                
                const close = () => {
                    overlay.classList.add('hidden');
                    overlay.setAttribute('hidden', '');
                    overlay.setAttribute('aria-hidden', 'true');
                    document.removeEventListener('keydown', onKey);
                    overlay.onclick = null;
                    searchInput.oninput = null;
                    if (btnCancel) btnCancel.onclick = null;
                    if (btnSelect) btnSelect.onclick = null;
                };
                
                const onKey = (e) => {
                    if (e.key === 'Escape') {
                        close();
                        resolve(null);
                    }
                };
                
                document.addEventListener('keydown', onKey);
                overlay.onclick = (e) => {
                    if (e.target === overlay) {
                        close();
                        resolve(null);
                    }
                };
                
                if (btnCancel) {
                    btnCancel.onclick = () => {
                        close();
                        resolve(null);
                    };
                }
                
                if (btnSelect) {
                    btnSelect.onclick = () => {
                        if (!selectedApp) {
                            alert('Please select an application first.');
                            return;
                        }
                        close();
                        resolve(selectedApp);
                    };
                }
            });
        },

        showFindExeHelp() {
            const overlay = document.getElementById('modal-find-exe-help');
            const btnClose = document.getElementById('find-exe-help-close');
            
            if (!overlay) return;
            
            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');
            
            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                if (btnClose) btnClose.onclick = null;
            };
            
            const onKey = (e) => {
                if (e.key === 'Escape') close();
            };
            
            document.addEventListener('keydown', onKey);
            overlay.onclick = (e) => {
                if (e.target === overlay) close();
            };
            
            if (btnClose) {
                btnClose.onclick = close;
            }
        },

        async getLastPALId() {
            try {
                const { pals } = window.store.get();
                if (pals && pals.length > 0) {
                    return pals[pals.length - 1].id;
                }
            } catch {
                return null;
            }
            return null;
        },
        
        // Update specific KBA usage count in the UI
        async updateKbaUsage(id) {
            return KBAOperations.updateKbaUsage.call(this, id);
        },
        
        // Update specific remap usage count in the UI
        async updateRemapUsage(id) {
            return RemapOperations.updateRemapUsage.call(this, id);
        },

        // Settings methods
        async setSetting(key, value) {
            if (!this.ready) return;

            try {
                await api.settings.set(key, value);
            } catch (error) {
                console.error('Failed to save setting:', error.code || error.message);
            }
        },

        async saveSettings() {
            if (!this.ready) return;

            try {
                // Gather all settings from the form
                const settings = {
                    enablePALSearchShortcut: document.getElementById('enable-palsearch-shortcut')?.checked ?? true,
                    enablePenPalShortcut: document.getElementById('enable-penpal-shortcut')?.checked ?? true,
                    enableQuickAddKba: document.getElementById('enable-quick-add-kba')?.checked ?? true,
                    enableQuickAddRemap: document.getElementById('enable-quick-add-remap')?.checked ?? true,
                    enableQuickThemeSwitch: document.getElementById('enable-quick-theme-switch')?.checked ?? true,
                    openAtLaunch: document.getElementById('open-at-launch')?.checked ?? false,
                    runAtStartup: document.getElementById('startup-checkbox')?.checked ?? false,
                    sharedFolderPath: document.getElementById('shared-folder-path')?.value ?? '',
                };

                // Save all settings
                for (const [key, value] of Object.entries(settings)) {
                    await api.settings.set(key, value);
                }

                alert('Settings saved successfully!');
            } catch (error) {
                console.error('Failed to save settings:', error);
                alert('Failed to save settings: ' + (error.message || error));
            }
        },

        async testSharing() {
            if (!this.ready) return;

            try {
                const path = document.getElementById('shared-folder-path')?.value;
                if (!path) {
                    alert('Please enter a sharing folder path first.');
                    return;
                }

                // Test if the path is accessible
                const result = await rpc.call('settings', 'testSharing', { path });
                
                if (result.ok) {
                    alert('Sharing folder is accessible! ✓');
                } else {
                    alert('Sharing folder is not accessible: ' + (result.error?.message || 'Unknown error'));
                }
            } catch (error) {
                console.error('Failed to test sharing:', error);
                alert('Failed to test sharing: ' + (error.message || error));
            }
        },

        // Stats methods
        async updateStatsRange(range) {
            if (!this.ready) return;

            try {
                const payload = await api.stats.get(range);
                const stats = payload.ok ? (payload.data || {}) : {};
                store.set({ stats });
                this.renderStats(stats);
            } catch (error) {
                console.error('Failed to update stats:', error.code || error.message);
            }
        },

        // Tools methods
        showImportDialog() {
            return StatsOperations.importData.call(this);
        },

        async exportToAHK() {
            try {
                const result = await api.tools.exportToAHK();
                if (result.ok) {
                    const data = result.data || {};
                    const kbaPath = data.kbaPath || 'KbaPENPalExport.ahk';
                    const remapPath = data.remapPath || 'RemapPENPalExport.ahk';
                    const exportFolder = data.exportFolder || 'Desktop\\PENPal Export Files';
                    
                    // Extract just the filename from the path
                    const kbaFilename = kbaPath.split('\\').pop();
                    const remapFilename = remapPath.split('\\').pop();
                    
                    alert('✅ Export successful!\n\n' + 
                          'Saved to: ' + exportFolder + '\n\n' +
                          '📄 ' + kbaFilename + '\n' + 
                          '📄 ' + remapFilename + '\n\n' +
                          'Backup copies also saved to app folder.');
                } else {
                    throw new Error(result.error?.message || 'Export failed');
                }
            } catch (error) {
                console.error('Export failed:', error);
                alert('Export failed: ' + (error.message || error));
            }
        },

        showStandardizeDialog() {
            const overlay = document.getElementById('modal-standardize-kbas');
            const btnCancel = document.getElementById('standardize-kbas-cancel');
            const btnConfirm = document.getElementById('standardize-kbas-confirm');
            if (!overlay) return;

            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                if (btnCancel) btnCancel.onclick = null;
                if (btnConfirm) btnConfirm.onclick = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };
            if (btnCancel) btnCancel.onclick = close;
            
            if (btnConfirm) {
                btnConfirm.onclick = async () => {
                    const selectedOption = document.querySelector('input[name="standardize-spacing"]:checked');
                    if (!selectedOption) return;

                    const addSpace = selectedOption.value === 'with-space';
                    
                    try {
                        btnConfirm.disabled = true;
                        btnConfirm.textContent = 'Standardizing...';
                        
                        const result = await api.tools.standardizeKBAs({ addSpace });
                        
                        if (result.ok) {
                            const count = result.data?.count || 0;
                            close();
                            alert(`Successfully standardized ${count} KBA${count !== 1 ? 's' : ''}!`);
                            await KBAOperations.loadKBAs();
                        } else {
                            throw new Error(result.error?.message || 'Standardization failed');
                        }
                    } catch (error) {
                        console.error('Standardize failed:', error);
                        alert('Standardization failed: ' + (error.message || error));
                    } finally {
                        btnConfirm.disabled = false;
                        btnConfirm.textContent = 'Standardize All KBAs';
                    }
                };
            }
        },

        async findDuplicateKBAs() {
            try {
                const result = await api.tools.findDuplicates();
                
                if (!result.ok) {
                    throw new Error(result.error?.message || 'Failed to find duplicates');
                }
                
                const duplicates = result.data?.duplicates || [];
                
                if (duplicates.length === 0) {
                    alert('No duplicate KBA triggers found!');
                    return;
                }
                
                // Start the duplicate resolution workflow
                await this.resolveDuplicates(duplicates);
                
            } catch (error) {
                console.error('Find duplicates failed:', error);
                alert('Failed to find duplicates: ' + (error.message || error));
            }
        },

        async resolveDuplicates(duplicates) {
            let currentIndex = 0;
            const toDelete = [];
            
            const showDuplicate = (index) => {
                if (index >= duplicates.length) {
                    // All duplicates resolved
                    this.finishDuplicateResolution(toDelete);
                    return;
                }
                
                const duplicate = duplicates[index];
                const overlay = document.getElementById('modal-find-duplicates');
                const btnCancel = document.getElementById('find-duplicates-cancel');
                const btnSkip = document.getElementById('find-duplicates-skip');
                const btnKeep = document.getElementById('find-duplicates-keep');
                const card1 = document.getElementById('duplicate-card-1');
                const card2 = document.getElementById('duplicate-card-2');
                
                if (!overlay) return;
                
                // Track selected card
                let selectedCard = null;
                
                // Update UI with duplicate info
                document.getElementById('duplicate-current').textContent = index + 1;
                document.getElementById('duplicate-total').textContent = duplicates.length;
                document.getElementById('duplicate-trigger').textContent = duplicate.trigger;
                
                document.getElementById('duplicate-kba1-trigger').textContent = duplicate.kba1.trigger;
                document.getElementById('duplicate-kba1-replacement').textContent = duplicate.kba1.replacement;
                document.getElementById('duplicate-kba1-tags').textContent = duplicate.kba1.tags || 'None';
                
                document.getElementById('duplicate-kba2-trigger').textContent = duplicate.kba2.trigger;
                document.getElementById('duplicate-kba2-replacement').textContent = duplicate.kba2.replacement;
                document.getElementById('duplicate-kba2-tags').textContent = duplicate.kba2.tags || 'None';
                
                // Reset card selection
                if (card1) card1.classList.remove('selected');
                if (card2) card2.classList.remove('selected');
                if (btnKeep) btnKeep.disabled = true;
                
                overlay.classList.remove('hidden');
                overlay.removeAttribute('hidden');
                overlay.setAttribute('aria-hidden', 'false');
                
                const close = () => {
                    overlay.classList.add('hidden');
                    overlay.setAttribute('hidden', '');
                    overlay.setAttribute('aria-hidden', 'true');
                    document.removeEventListener('keydown', onKey);
                    if (btnCancel) btnCancel.onclick = null;
                    if (btnSkip) btnSkip.onclick = null;
                    if (btnKeep) btnKeep.onclick = null;
                    if (card1) card1.onclick = null;
                    if (card2) card2.onclick = null;
                };
                
                const onKey = (e) => { if (e.key === 'Escape') close(); };
                document.addEventListener('keydown', onKey);
                
                // Card selection handlers
                if (card1) {
                    card1.onclick = () => {
                        card1.classList.add('selected');
                        card2.classList.remove('selected');
                        selectedCard = 1;
                        if (btnKeep) btnKeep.disabled = false;
                    };
                }
                
                if (card2) {
                    card2.onclick = () => {
                        card2.classList.add('selected');
                        card1.classList.remove('selected');
                        selectedCard = 2;
                        if (btnKeep) btnKeep.disabled = false;
                    };
                }
                
                if (btnCancel) {
                    btnCancel.onclick = () => {
                        close();
                        // Cancel entire process
                    };
                }
                
                if (btnSkip) {
                    btnSkip.onclick = () => {
                        currentIndex++;
                        close();
                        showDuplicate(currentIndex);
                    };
                }
                
                if (btnKeep) {
                    btnKeep.onclick = () => {
                        if (selectedCard === 1) {
                            toDelete.push(duplicate.kba2.id);
                        } else if (selectedCard === 2) {
                            toDelete.push(duplicate.kba1.id);
                        }
                        currentIndex++;
                        close();
                        showDuplicate(currentIndex);
                    };
                }
            };
            
            showDuplicate(0);
        },

        async finishDuplicateResolution(toDelete) {
            if (toDelete.length === 0) {
                alert('No duplicates were removed.');
                return;
            }
            
            try {
                // Delete all selected KBAs
                for (const id of toDelete) {
                    await api.data.deleteKBA(id);
                }
                
                alert(`Successfully removed ${toDelete.length} duplicate KBA${toDelete.length !== 1 ? 's' : ''}!`);
                await KBAOperations.loadKBAs();
            } catch (error) {
                console.error('Failed to delete duplicates:', error);
                alert('Failed to delete some duplicates: ' + (error.message || error));
            }
        },

        showFindReplaceDialog() {
            const overlay = document.getElementById('modal-find-replace');
            const findInput = document.getElementById('find-text');
            const replaceInput = document.getElementById('replace-text');
            const caseSensitiveCheckbox = document.getElementById('find-replace-case-sensitive');
            const previewBtn = document.getElementById('find-replace-preview-btn');
            const confirmBtn = document.getElementById('find-replace-confirm');
            const cancelBtn = document.getElementById('find-replace-cancel');
            const statusDiv = document.getElementById('find-replace-status');
            const previewDiv = document.getElementById('find-replace-preview');
            const resultsDiv = document.getElementById('find-replace-results');

            if (!overlay) return;

            // Reset form
            if (findInput) findInput.value = '';
            if (replaceInput) replaceInput.value = '';
            if (caseSensitiveCheckbox) caseSensitiveCheckbox.checked = false;
            if (confirmBtn) confirmBtn.disabled = true;
            if (statusDiv) statusDiv.innerHTML = '';
            if (previewDiv) previewDiv.style.display = 'none';
            if (resultsDiv) resultsDiv.innerHTML = '';

            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            // Auto-focus the find input
            setTimeout(() => {
                if (findInput) {
                    try { findInput.focus(); } catch {}
                }
            }, 50);

            let matchingKBAs = [];

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                if (cancelBtn) cancelBtn.onclick = null;
                if (previewBtn) previewBtn.onclick = null;
                if (confirmBtn) confirmBtn.onclick = null;
            };

            const onKey = (e) => {
                if (e.key === 'Escape') close();
            };
            document.addEventListener('keydown', onKey);

            // Preview button handler
            if (previewBtn) {
                previewBtn.onclick = async () => {
                    const findText = findInput ? findInput.value : '';
                    const replaceText = replaceInput ? replaceInput.value : '';
                    const caseSensitive = caseSensitiveCheckbox ? caseSensitiveCheckbox.checked : false;

                    if (!findText) {
                        if (statusDiv) statusDiv.innerHTML = '<p class="text-warning">Please enter text to find.</p>';
                        return;
                    }

                    if (statusDiv) statusDiv.innerHTML = '<p class="text-muted">Searching...</p>';

                    try {
                        // Load all KBAs
                        const payload = await api.data.listKBAs();
                        const kbas = payload.ok ? (payload.data || []) : [];

                        // Find matching KBAs
                        matchingKBAs = [];
                        const searchRegex = caseSensitive 
                            ? new RegExp(findText.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'g')
                            : new RegExp(findText.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'gi');

                        for (const kba of kbas) {
                            const triggerMatches = (kba.trigger || '').match(searchRegex);
                            const replacementMatches = (kba.replacement || '').match(searchRegex);
                            
                            if (triggerMatches || replacementMatches) {
                                const newTrigger = (kba.trigger || '').replace(searchRegex, replaceText);
                                const newReplacement = (kba.replacement || '').replace(searchRegex, replaceText);
                                
                                matchingKBAs.push({
                                    ...kba,
                                    newTrigger,
                                    newReplacement,
                                    triggerChanged: newTrigger !== kba.trigger,
                                    replacementChanged: newReplacement !== kba.replacement
                                });
                            }
                        }

                        if (matchingKBAs.length === 0) {
                            if (statusDiv) statusDiv.innerHTML = '<p class="text-muted">No matches found.</p>';
                            if (previewDiv) previewDiv.style.display = 'none';
                            if (confirmBtn) confirmBtn.disabled = true;
                        } else {
                            if (statusDiv) statusDiv.innerHTML = `<p class="text-success">Found ${matchingKBAs.length} KBA${matchingKBAs.length !== 1 ? 's' : ''} with matches.</p>`;
                            
                            // Show preview
                            if (resultsDiv) {
                                let html = '<div class="space-y-3">';
                                matchingKBAs.forEach((kba, index) => {
                                    html += '<div class="card" style="padding: var(--space-3); background: var(--color-surface-1);">';
                                    html += `<div class="text-xs text-muted mb-2">KBA #${index + 1}</div>`;
                                    
                                    if (kba.triggerChanged) {
                                        html += '<div class="mb-2">';
                                        html += '<div class="text-xs font-medium mb-1">Trigger:</div>';
                                        html += `<div class="text-sm" style="color: var(--color-error);">− ${this.escape(kba.trigger)}</div>`;
                                        html += `<div class="text-sm" style="color: var(--color-success);">+ ${this.escape(kba.newTrigger)}</div>`;
                                        html += '</div>';
                                    }
                                    
                                    if (kba.replacementChanged) {
                                        html += '<div>';
                                        html += '<div class="text-xs font-medium mb-1">Replacement:</div>';
                                        html += `<div class="text-sm" style="color: var(--color-error);">− ${this.escape(kba.replacement)}</div>`;
                                        html += `<div class="text-sm" style="color: var(--color-success);">+ ${this.escape(kba.newReplacement)}</div>`;
                                        html += '</div>';
                                    }
                                    
                                    html += '</div>';
                                });
                                html += '</div>';
                                resultsDiv.innerHTML = html;
                            }
                            
                            if (previewDiv) previewDiv.style.display = 'block';
                            if (confirmBtn) confirmBtn.disabled = false;
                        }
                    } catch (error) {
                        console.error('Preview failed:', error);
                        if (statusDiv) statusDiv.innerHTML = '<p class="text-error">Failed to preview changes.</p>';
                    }
                };
            }

            // Confirm button handler
            if (confirmBtn) {
                confirmBtn.onclick = async () => {
                    if (matchingKBAs.length === 0) return;

                    const confirmed = confirm(`Are you sure you want to replace text in ${matchingKBAs.length} KBA${matchingKBAs.length !== 1 ? 's' : ''}?\n\nThis action cannot be undone.`);
                    if (!confirmed) return;

                    if (statusDiv) statusDiv.innerHTML = '<p class="text-muted">Updating KBAs...</p>';
                    if (confirmBtn) confirmBtn.disabled = true;
                    if (previewBtn) previewBtn.disabled = true;

                    try {
                        let successCount = 0;
                        let errorCount = 0;

                        for (const kba of matchingKBAs) {
                            try {
                                await api.data.saveKBA({
                                    id: kba.id,
                                    trigger: kba.newTrigger,
                                    replacement: kba.newReplacement,
                                    action_type: kba.action_type || 'text',
                                    action_data: kba.newReplacement,
                                    tags: kba.tags || '',
                                    enabled: kba.enabled
                                });
                                successCount++;
                            } catch (err) {
                                console.error(`Failed to update KBA ${kba.id}:`, err);
                                errorCount++;
                            }
                        }

                        // Reload KBAs
                        await KBAOperations.loadKBAs();

                        close();
                        
                        if (errorCount === 0) {
                            alert(`Successfully updated ${successCount} KBA${successCount !== 1 ? 's' : ''}!`);
                        } else {
                            alert(`Updated ${successCount} KBA${successCount !== 1 ? 's' : ''}, but ${errorCount} failed.`);
                        }
                    } catch (error) {
                        console.error('Replace failed:', error);
                        if (statusDiv) statusDiv.innerHTML = '<p class="text-error">Failed to update KBAs.</p>';
                        if (confirmBtn) confirmBtn.disabled = false;
                        if (previewBtn) previewBtn.disabled = false;
                    }
                };
            }

            // Cancel button handler
            if (cancelBtn) {
                cancelBtn.onclick = close;
            }

            // Handle clicking outside modal
            overlay.onclick = (e) => {
                if (e.target === overlay) close();
            };
        },

        // Utility methods
        escape(text) {
            const div = document.createElement('div');
            div.textContent = text;
            return div.innerHTML;
        },

        openDevTools() {
            api.devtools.open().catch(err => console.error('Open dev tools failed:', err.code || err.message));
        },

        openDocumentation() {
            const overlay = document.getElementById('modal-documentation');
            const btnClose = document.getElementById('documentation-close');
            if (!overlay) return;

            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');
            
            // Scroll to top when opening
            const modalBody = overlay.querySelector('.modal-body');
            if (modalBody) {
                modalBody.scrollTop = 0;
            }

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                if (btnClose) btnClose.onclick = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };
            if (btnClose) btnClose.onclick = close;
        },

        openDocumentationToSection(sectionId) {
            // Open documentation modal
            this.openDocumentation();
            
            // Wait for modal to be visible, then scroll to section
            setTimeout(() => {
                const section = document.getElementById(sectionId);
                if (section) {
                    section.scrollIntoView({ behavior: 'smooth', block: 'start' });
                }
            }, 100);
        },

        toggleDocSection(sectionName) {
            const section = document.getElementById(`doc-section-${sectionName}`);
            const arrow = document.getElementById(`doc-arrow-${sectionName}`);
            
            if (section && arrow) {
                if (section.style.display === 'none') {
                    section.style.display = 'grid';
                    arrow.style.transform = 'rotate(0deg)';
                } else {
                    section.style.display = 'none';
                    arrow.style.transform = 'rotate(-90deg)';
                }
            }
        },

        async toggleRadialMenu() {
            try {
                // Get current radial menu state from settings
                const result = await api.settings.get('radialMenuEnabled');
                let currentState = false;
                
                if (result.ok && result.data) {
                    // Handle both direct value and nested value property
                    const value = result.data.value !== undefined ? result.data.value : result.data;
                    // Convert string to boolean if needed
                    if (typeof value === 'string') {
                        currentState = value === 'true';
                    } else {
                        currentState = Boolean(value);
                    }
                }
                
                // Toggle the state
                const newState = !currentState;
                console.log('Toggling radial menu from', currentState, 'to', newState);
                
                await api.settings.set('radialMenuEnabled', newState);
                
                // Update UI
                this.updateRadialMenuButton(newState);
                
                // Show success message
                const message = newState ? 'Radial Menu enabled!' : 'Radial Menu disabled!';
                const toast = document.createElement('div');
                toast.style.cssText = 'position: fixed; bottom: 20px; right: 20px; background: var(--color-success); color: white; padding: 1rem 1.5rem; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.15); z-index: 10000;';
                toast.textContent = message;
                document.body.appendChild(toast);
                setTimeout(() => toast.remove(), 3000);
            } catch (error) {
                console.error('Failed to toggle radial menu:', error);
                alert('Failed to toggle radial menu: ' + (error.message || error));
            }
        },

        updateRadialMenuButton(isEnabled) {
            const btn = document.getElementById('toggle-radial-menu-btn');
            const text = document.getElementById('toggle-radial-menu-text');
            
            if (btn && text) {
                if (isEnabled) {
                    text.textContent = 'Disable Client Hub';
                    btn.classList.remove('btn-primary');
                    btn.classList.add('btn-secondary');
                } else {
                    text.textContent = 'Enable Client Hub';
                    btn.classList.remove('btn-secondary');
                    btn.classList.add('btn-primary');
                }
            }
        },

        async loadRadialMenuState() {
            try {
                const result = await api.settings.get('radialMenuEnabled');
                let isEnabled = true; // Default to enabled
                
                if (result.ok && result.data) {
                    // Handle both direct value and nested value property
                    const value = result.data.value !== undefined ? result.data.value : result.data;
                    // Convert string to boolean if needed
                    if (typeof value === 'string') {
                        isEnabled = value === 'true';
                    } else if (value !== undefined && value !== null && value !== '') {
                        isEnabled = Boolean(value);
                    }
                }
                
                console.log('Loaded radial menu state:', isEnabled);
                this.updateRadialMenuButton(isEnabled);
            } catch (error) {
                console.error('Failed to load radial menu state:', error);
                // Default to enabled on error
                this.updateRadialMenuButton(true);
            }
        },

        openAboutModal() {
            const overlay = document.getElementById('modal-about');
            const btnClose = document.getElementById('about-close');
            if (!overlay) return;

            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                if (btnClose) btnClose.onclick = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };
            if (btnClose) btnClose.onclick = close;
        },

        async openSupportModal(type) {
            const overlay = document.getElementById('modal-support');
            const title = document.getElementById('support-title');
            const description = document.getElementById('support-description');
            const message = document.getElementById('support-message');
            const logInfo = document.getElementById('support-log-info');
            const logPath = document.getElementById('support-log-path');
            const btnCancel = document.getElementById('support-cancel');
            const btnSubmit = document.getElementById('support-submit');

            if (!overlay) return;

            // Set content based on type
            let titleText, descText, template;
            switch (type) {
                case 'bug':
                    titleText = 'Report a Bug';
                    descText = 'Help me improve PENPal by reporting any issues you encounter.';
                    template = `What happened?
[Describe the issue]

What did you expect to happen?
[Expected behavior]

Steps to reproduce:
1. 
2. 
3. 

Additional context:
[Any other relevant information]`;
                    break;
                case 'feedback':
                    titleText = 'Give Feedback';
                    descText = 'Share your thoughts and suggestions to help me improve PENPal.';
                    template = `What I liked:
[Your positive feedback]

What could be improved:
[Suggestions for improvement]

Additional thoughts:
[Any other feedback]`;
                    break;
                case 'feature':
                    titleText = 'Request a Feature';
                    descText = 'Tell me about new features you\'d like to see in PENPal.';
                    template = `Feature description:
[What feature would you like to see?]

How would this help you?
[Benefits and use cases]

Additional context:
[Any other relevant details]`;
                    break;
            }

            title.textContent = titleText;
            description.textContent = descText;
            message.value = template;

            // Reset response preference to unchecked (no response by default)
            const responseCheckbox = document.getElementById('support-response-checkbox');
            if (responseCheckbox) responseCheckbox.checked = false;

            // Show modal
            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                if (btnCancel) btnCancel.onclick = null;
                if (btnSubmit) btnSubmit.onclick = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };
            if (btnCancel) btnCancel.onclick = close;

            if (btnSubmit) {
                btnSubmit.onclick = async () => {
                    const messageText = message.value.trim();
                    if (!messageText) {
                        alert('Please enter a message.');
                        return;
                    }

                    const responseCheckbox = document.getElementById('support-response-checkbox');
                    const wantsResponse = responseCheckbox && responseCheckbox.checked;
                    
                    // Build email subject
                    let subject;
                    switch (type) {
                        case 'bug':
                            subject = 'PENPal - Bug Report (Please ensure to paste/attach your penpal.log)';
                            break;
                        case 'feedback':
                            subject = 'PENPal - Feedback';
                            break;
                        case 'feature':
                            subject = 'PENPal - Feature Request';
                            break;
                    }

                    // Build body with response preference
                    const body = `Response requested: ${wantsResponse ? 'YES' : 'NO'}\n\n${messageText}`;

                    // For bug reports, show log copy modal first
                    if (type === 'bug') {
                        close();
                        this.showLogCopyModal(subject, body);
                    } else {
                        // For feedback/features, send directly
                        try {
                            const result = await api.support.sendEmail({
                                to: 'will.womack@schwab.com',
                                subject: subject,
                                body: body
                            });

                            if (result.ok) {
                                const toast = document.createElement('div');
                                toast.style.cssText = 'position: fixed; bottom: 20px; right: 20px; background: var(--color-success); color: white; padding: 1rem 1.5rem; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.15); z-index: 10000; max-width: 400px;';
                                toast.textContent = 'Outlook opened! Click Send to submit your ' + (type === 'feedback' ? 'feedback' : 'feature request') + '.';
                                document.body.appendChild(toast);
                                setTimeout(() => toast.remove(), 5000);

                                close();
                            } else {
                                alert('Failed to open Outlook. Please make sure Outlook is installed.');
                            }
                        } catch (error) {
                            console.error('Failed to send email:', error);
                            alert('Failed to open Outlook: ' + (error.message || error));
                        }
                    }
                };
            }
        },

        async showLogCopyModal(emailSubject, emailBody) {
            const overlay = document.getElementById('modal-log-copy');
            const logFilePath = document.getElementById('log-file-path');
            const btnShowExplorer = document.getElementById('log-show-explorer');
            const btnCopyDesktop = document.getElementById('log-copy-desktop');
            const btnContinue = document.getElementById('log-copy-continue');

            if (!overlay) return;

            try {
                // Get log file path
                const result = await api.support.getLogContent();
                if (result.ok) {
                    logFilePath.value = result.data.path || result.data.content;
                } else {
                    logFilePath.value = 'Failed to load log file path.';
                }
            } catch (error) {
                console.error('Failed to load log path:', error);
                logFilePath.value = 'Error loading log file path: ' + (error.message || error);
            }

            // Show modal
            overlay.classList.remove('hidden');
            overlay.removeAttribute('hidden');
            overlay.setAttribute('aria-hidden', 'false');

            const close = () => {
                overlay.classList.add('hidden');
                overlay.setAttribute('hidden', '');
                overlay.setAttribute('aria-hidden', 'true');
                document.removeEventListener('keydown', onKey);
                overlay.onclick = null;
                if (btnShowExplorer) btnShowExplorer.onclick = null;
                if (btnCopyDesktop) btnCopyDesktop.onclick = null;
                if (btnContinue) btnContinue.onclick = null;
            };

            const onKey = (e) => { if (e.key === 'Escape') close(); };
            document.addEventListener('keydown', onKey);

            overlay.onclick = (e) => { if (e.target === overlay) close(); };

            // Show in Explorer button handler
            if (btnShowExplorer) {
                btnShowExplorer.onclick = async () => {
                    try {
                        const result = await api.support.showInExplorer();
                        if (result.ok) {
                            const toast = document.createElement('div');
                            toast.style.cssText = 'position: fixed; bottom: 20px; right: 20px; background: var(--color-success); color: white; padding: 1rem 1.5rem; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.15); z-index: 10000; max-width: 400px;';
                            toast.textContent = 'Log file opened in Explorer!';
                            document.body.appendChild(toast);
                            setTimeout(() => toast.remove(), 3000);
                        } else {
                            alert('Failed to open Explorer: ' + (result.error || 'Unknown error'));
                        }
                    } catch (error) {
                        console.error('Failed to show in explorer:', error);
                        alert('Failed to open Explorer: ' + (error.message || error));
                    }
                };
            }

            // Copy to Desktop button handler
            if (btnCopyDesktop) {
                btnCopyDesktop.onclick = async () => {
                    try {
                        const result = await api.support.copyToDesktop();
                        if (result.ok) {
                            const toast = document.createElement('div');
                            toast.style.cssText = 'position: fixed; bottom: 20px; right: 20px; background: var(--color-success); color: white; padding: 1rem 1.5rem; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.15); z-index: 10000; max-width: 400px;';
                            toast.innerHTML = `<strong>Log file copied to Desktop!</strong><br><span style="font-size: 0.9em;">${result.data.filename || 'penpal-log.txt'}</span>`;
                            document.body.appendChild(toast);
                            setTimeout(() => toast.remove(), 5000);
                        } else {
                            alert('Failed to copy to Desktop: ' + (result.error || 'Unknown error'));
                        }
                    } catch (error) {
                        console.error('Failed to copy to desktop:', error);
                        alert('Failed to copy to Desktop: ' + (error.message || error));
                    }
                };
            }

            // Continue button handler
            if (btnContinue) {
                btnContinue.onclick = async () => {
                    try {
                        const result = await api.support.sendEmail({
                            to: 'will.womack@schwab.com',
                            subject: emailSubject,
                            body: emailBody
                        });

                        if (result.ok) {
                            const toast = document.createElement('div');
                            toast.style.cssText = 'position: fixed; bottom: 20px; right: 20px; background: var(--color-success); color: white; padding: 1rem 1.5rem; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.15); z-index: 10000; max-width: 400px;';
                            toast.textContent = 'Outlook opened! Paste the log content into the email and click Send.';
                            document.body.appendChild(toast);
                            setTimeout(() => toast.remove(), 6000);

                            close();
                        } else {
                            alert('Failed to open Outlook. Please make sure Outlook is installed.');
                        }
                    } catch (error) {
                        console.error('Failed to send email:', error);
                        alert('Failed to open Outlook: ' + (error.message || error));
                    }
                };
            }
        }
    };

    // Make bridge globally available
    window.bridge = bridge;

    // Initialize on DOM ready with async IIFE
    (async () => {
        bootMark(`document.readyState=${document.readyState}`);
        if (document.readyState === 'loading') {
            await new Promise(resolve => document.addEventListener('DOMContentLoaded', () => {
                bootMark('DOMContentLoaded');
                resolve();
            }));
        }
        bootMark('before bridge.init');
        await bridge.init();
        bootMark('after bridge.init');
        const appRoot = document.getElementById('app');
        if (appRoot) {
            appRoot.dataset.sidebar = 'collapsed';
        }
    })();
})();
