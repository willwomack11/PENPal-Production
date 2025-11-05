// ui/js/ui-controls.js
// Navigation, window, and theme controls extracted from app.js.

const UIControls = {
    setupNavigation() {
        const navItems = document.querySelectorAll('.nav-item');
        const tabs = document.querySelectorAll('.tab');
        const titleCenter = document.getElementById('title-center');

        navItems.forEach(item => {
            item.addEventListener('click', (e) => {
                e.preventDefault();

                const route = item.dataset.route;
                if (!route) return;

                // Trigger custom About animation when clicking the About nav-item
                if (route === 'about') {
                    if (typeof window.triggerAboutAnimation === 'function') {
                        window.triggerAboutAnimation();
                    }
                } else {
                    // For all other icons, trigger their animations
                    const anims = item.querySelectorAll('animate, animateTransform');
                    anims.forEach(el => {
                        if (typeof el.beginElement === 'function') {
                            el.beginElement();
                        }
                    });
                }

                navItems.forEach(nav => {
                    nav.classList.remove('active');
                    nav.querySelector('.kinetic-bar')?.classList.remove('active');
                });

                tabs.forEach(tab => {
                    tab.classList.remove('active');
                });

                item.classList.add('active');
                item.querySelector('.kinetic-bar')?.classList.add('active');

                const targetTab = document.getElementById(`tab-${route}`);
                if (targetTab) {
                    targetTab.classList.add('active');
                }

                const customTitle = item.getAttribute('data-title');
                const label = item.querySelector('.nav-label')?.textContent || 'PENPal';
                if (titleCenter) {
                    titleCenter.textContent = customTitle || `Manage ${label}`;
                }

                // Reload data when switching to certain tabs to ensure fresh display
                if (route === 'remaps' && window.bridge && window.bridge.loadRemaps) {
                    window.bridge.loadRemaps();
                } else if (route === 'kbas' && window.bridge && window.bridge.loadKBAs) {
                    window.bridge.loadKBAs();
                } else if (route === 'stats' && window.bridge && window.bridge.loadStats) {
                    window.bridge.loadStats();
                }

                window.location.hash = route;
            });
        });

        const hash = window.location.hash.slice(1);
        if (hash) {
            const navItem = document.querySelector(`[data-route="${hash}"]`);
            if (navItem) {
                navItem.click();
            }
        }
    },

    setupTitlebar() {
        const titlebar = document.querySelector('.titlebar');

        if (titlebar) {
            titlebar.addEventListener('mousedown', (e) => {
                const isControl = e.target.closest('button, input, .window-controls, .sidebar-toggle-btn');
                if (!isControl) {
                    this.startDrag();
                }
            });

            titlebar.addEventListener('dblclick', (e) => {
                const isControl = e.target.closest('button, input, .window-controls, .sidebar-toggle-btn');
                if (!isControl) {
                    this.maximize();
                }
            });
        }
    },

    setupWindowControls() {
        document.querySelectorAll('.wc-btn').forEach(btn => {
            btn.addEventListener('click', () => {
                const action = btn.dataset.action;
                if (action && this[action]) {
                    this[action]();
                }
            });
        });

        const sidebarToggle = document.getElementById('sidebar-toggle');
        if (sidebarToggle) {
            sidebarToggle.addEventListener('click', () => {
                const group = sidebarToggle.querySelector('#hamburger-icon');
                if (group) {
                    group.querySelectorAll('animateTransform').forEach(el => {
                        if (typeof el.beginElement === 'function') el.beginElement();
                    });
                }

                const app = document.getElementById('app');
                const current = app.dataset.sidebar || 'expanded';
                app.dataset.sidebar = current === 'expanded' ? 'collapsed' : 'expanded';
            });
        }
    },

    setupKeyboardShortcuts() {
        document.addEventListener('keydown', (e) => {
            if (e.getModifierState('CapsLock')) {
                switch(e.key.toLowerCase()) {
                    case 'a':
                        e.preventDefault();
                        this.showAddKBA();
                        break;
                    case 'r':
                        e.preventDefault();
                        this.showAddRemap();
                        break;
                    case 't':
                        e.preventDefault();
                        this.cycleTheme();
                        break;
                }
            }
        });
    },

    loadTheme() {
        const savedTheme = localStorage.getItem('penpal-theme') || 'schwab-pro';
        this.setTheme(savedTheme);
    },

    setTheme(theme) {
        if (!theme) return;

        const allowedThemes = ['schwab-pro', 'aurora', 'minimalist-dark', 'minimalist-light'];
        if (!allowedThemes.includes(theme)) {
            theme = 'schwab-pro';
        }

        document.documentElement.setAttribute('data-theme', theme);

        const themeLink = document.getElementById('theme-css');
        if (themeLink) {
            themeLink.href = `themes/${theme}.css`;
        }

        localStorage.setItem('penpal-theme', theme);

        const themeSelect = document.getElementById('theme-select');
        if (themeSelect) {
            themeSelect.value = theme;
        }

        if (this.ready) {
            api.theme.set(theme).catch(err => console.error('Set theme failed:', err.code || err.message));
        }
    },

    cycleTheme() {
        const themes = ['schwab-pro', 'aurora', 'minimalist-dark', 'minimalist-light'];
        const current = document.documentElement.getAttribute('data-theme') || 'schwab-pro';
        const index = themes.indexOf(current);
        const next = themes[(index + 1) % themes.length];
        this.setTheme(next);
    },

    minimize() {
        api.window.minimize().catch(err => console.error('Minimize failed:', err.code || err.message));
    },

    maximize() {
        api.window.maximize().catch(err => console.error('Maximize failed:', err.code || err.message));
    },

    close() {
        api.window.close().catch(err => console.error('Close failed:', err.code || err.message));
    },

    startDrag() {
        api.window.startDrag().catch(err => console.error('Start drag failed:', err.code || err.message));
    },
    toggleMaximize() {
        const state = document.documentElement.getAttribute('data-window-state') || 'normal';
        if (state === 'maximized') {
            this.minimize();
        } else {
            this.maximize();
        }
    },

    openDevTools() {
        // Open developer tools
        api.devtools.open().catch(err => console.error('DevTools failed:', err));
    },

    replayWelcomeTour() {
        try {
            console.log('Replaying welcome tour...');
            
            // Navigate to welcome sequence with replay flag
            const welcomeUrl = 'https://app/welcome/welcome.html?replay=true';
            window.location.href = welcomeUrl;
            
        } catch (err) {
            console.error('Failed to replay welcome tour:', err);
            alert('Unable to start welcome tour. Please restart PENPal.');
        }
    }
};

window.UIControls = UIControls;

