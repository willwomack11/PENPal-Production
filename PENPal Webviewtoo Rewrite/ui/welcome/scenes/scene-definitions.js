/**
 * scene-definitions.js
 * 
 * Purpose: Declarative configuration for all 13 welcome sequence scenes
 * - Scene text/dialogue
 * - PAL image for each moment
 * - PAL position
 * - Sound effects
 * - Screenshot references
 * - CTA buttons and actions
 */

const WELCOME_SCENES = [
    // Scene 1: Welcome & Introduction (~20s)
    {
        id: 1,
        name: 'Introduction',
        duration: 20,
        layout: 'fullscreen-pal-text',
        content: [
            {
                text: "Greetings, colleague! Welcome to P.E.N.P.A.L. — your Productivity Enhancement Nook and Personal Autohotkey Librarian!",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: ['beep-excited']
            },
            {
                text: "I'm P.A.L. — your productivity assistant! *beep boop* Think of me as your friendly guide through this powerful automation suite!",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: []
            },
            {
                text: "PENPal will help you manage text shortcuts, create custom keyboard commands, access resources instantly, and boost your productivity! Let me show you around! ⚡",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy']
            }
        ],
        quickBenefits: [
            { icon: '⚡', text: 'Manage KBAs in seconds' },
            { icon: '⌨️', text: 'Custom shortcuts' },
            { icon: '🔍', text: 'Quick resource access' },
            { icon: '🤝', text: 'Team sharing' },
            { icon: '📊', text: 'Productivity insights' }
        ],
        buttons: [
            { text: "Let's Go!", action: 'next' }
        ]
    },
    
    // Scene 2: Core Benefits (~40s)
    {
        id: 2,
        name: 'Benefits',
        duration: 40,
        layout: 'sidebar-pal-cards',
        content: [
            {
                text: "What can PENPal do for you? Let me count the ways...",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topRight',
                sounds: ['beep-thinking']
            }
        ],
        benefits: [
            {
                icon: '⚡',
                title: 'Manage KBAs',
                description: 'Text shortcuts that save hours every week',
                palImage: 'Cool PAL - Edited.png'
            },
            {
                icon: '⌨️',
                title: 'Custom Shortcuts',
                description: 'Keyboard and mouse shortcuts to personalize your workflow',
                palImage: 'Content PAL - Edited.png'
            },
            {
                icon: '🔍',
                title: 'PALSearch',
                description: 'Navigate to key resources in milliseconds',
                palImage: 'Surprised PAL - Edited.png'
            },
            {
                icon: '🤝',
                title: 'Team Sharing',
                description: 'Share automations with your team instantly',
                palImage: 'Happy PAL - Edited.png'
            },
            {
                icon: '📊',
                title: 'Statistics',
                description: 'Gain insights into your productivity',
                palImage: 'Teasing PAL - Edited.png'
            }
        ],
        buttons: [
            { text: 'Show Me More', action: 'next' }
        ]
    },
    
    // Scene 3: Dashboard Overview (~25s)
    {
        id: 3,
        name: 'Dashboard',
        duration: 25,
        layout: 'screenshot-with-pal',
        content: [
            {
                text: "Here's your command center! Navigation tabs at the top, your data in the middle, and controls on the right. Simple and efficient!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'bottomRight',
                sounds: ['whoosh-transition']
            }
        ],
        screenshot: 'dashboard-overview.png',
        buttons: [
            { text: 'Got It', action: 'next' }
        ]
    },
    
    // Scene 4: KBAs Tab (~30s)
    {
        id: 4,
        name: 'KBAs',
        duration: 30,
        layout: 'screenshot-with-pal',
        content: [
            {
                text: "KBAs — your text expansion shortcuts!",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-happy']
            },
            {
                text: "Type a trigger like ';email' and your full email appears instantly.",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: []
            },
            {
                text: "Add, edit, and organize — your typing efficiency is about to skyrocket! 🚀",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-excited']
            }
        ],
        screenshot: 'kbas-tab.png',
        buttons: [
            { text: 'Next', action: 'next' }
        ]
    },
    
    // Scene 5: Remaps Tab (~30s)
    {
        id: 5,
        name: 'Remaps',
        duration: 30,
        layout: 'screenshot-with-pal',
        content: [
            {
                text: "Create shortcuts for anything: apps, URLs, key sequences.",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-thinking']
            },
            {
                text: "Your keyboard, your rules!",
                palImage: 'Very Happy PAL.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-happy']
            }
        ],
        screenshot: 'remaps-tab.png',
        buttons: [
            { text: 'Continue', action: 'next' }
        ]
    },
    
    // Scene 6: PAL Tab (~25s)
    {
        id: 6,
        name: 'PAL Tab',
        duration: 25,
        layout: 'screenshot-with-pal',
        content: [
            {
                text: "The PAL tab! Named after yours truly! Store your most-used resources here: apps, websites, forms, departments. It's like speed-dial for your workflow! 📞",
                palImage: 'Very Happy PAL.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-excited']
            }
        ],
        screenshot: 'pal-tab.png',
        buttons: [
            { text: 'Next', action: 'next' }
        ]
    },
    
    // Scene 7: Sharing Tab (~25s)
    {
        id: 7,
        name: 'Sharing',
        duration: 25,
        layout: 'screenshot-with-pal',
        content: [
            {
                text: "The Sharing tab is coming soon, but imagine: see and share KBAs, Remaps, and PAL items with your team in real-time!",
                palImage: 'Surprised PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['whoosh-transition']
            },
            {
                text: "Collaboration makes productivity even better!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-happy']
            }
        ],
        screenshot: 'sharing-tab.png',
        buttons: [
            { text: 'Continue', action: 'next' }
        ]
    },
    
    // Scene 8: Stats Tab (~20s)
    {
        id: 8,
        name: 'Stats',
        duration: 20,
        layout: 'screenshot-with-pal',
        content: [
            {
                text: "Stats! See how many shortcuts you've used, which ones are most popular, and track your productivity gains. Data doesn't lie! 📊",
                palImage: 'Teasing PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-thinking']
            }
        ],
        screenshot: 'stats-tab.png',
        buttons: [
            { text: 'Next', action: 'next' }
        ]
    },
    
    // Scene 9: Tools & Help (~20s)
    {
        id: 9,
        name: 'Tools & Help',
        duration: 20,
        layout: 'dual-screenshot-pal',
        content: [
            {
                text: "Tools: Export your data, standardize KBAs, find duplicates — maintenance made easy! Help: Access documentation, report bugs, get support. I'm always here! 🛠️",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'bottomRight',
                sounds: ['beep-neutral']
            }
        ],
        screenshots: ['tools-tab.png', 'help-tab.png'],
        buttons: [
            { text: 'Continue', action: 'next' }
        ]
    },
    
    // Scene 10: PALSearch Demo (~35s)
    {
        id: 10,
        name: 'PALSearch',
        duration: 35,
        layout: 'demo-with-pal',
        content: [
            {
                text: "Now for the STAR feature: PALSearch! Press CapsLock+Space ANYWHERE for instant access!",
                palImage: 'Surprised PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-excited']
            },
            {
                text: "Type a few letters, hit Enter, DONE. Faster than my processors can calculate! ⚡",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['whoosh-transition']
            },
            {
                text: "It's my personal favorite feature!",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'rightSidebar',
                sounds: ['beep-happy']
            }
        ],
        demo: 'palsearch',
        buttons: [
            { text: 'Amazing!', action: 'next' }
        ]
    },
    
    // Scene 11: Keyboard Shortcuts (~25s)
    {
        id: 11,
        name: 'Shortcuts',
        duration: 25,
        layout: 'cards-with-pal',
        content: [
            {
                text: "Here are your productivity power-ups! Memorize these and you'll be operating at maximum efficiency! 🚀",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topRight',
                sounds: ['beep-thinking']
            }
        ],
        shortcuts: [
            { keys: 'CapsLock + Space', description: 'Open PALSearch' },
            { keys: 'CapsLock + P', description: 'Minimize/Restore PENPal' },
            { keys: 'CapsLock + A', description: 'Quick Add KBA' },
            { keys: 'CapsLock + R', description: 'Quick Add Remap' },
            { keys: 'CapsLock + T', description: 'Cycle Theme' }
        ],
        buttons: [
            { text: 'Got It!', action: 'next' }
        ]
    },
    
    // Scene 12: Import Decision (~30s + variable)
    {
        id: 12,
        name: 'Import Decision',
        duration: 30,
        layout: 'pal-with-buttons',
        content: [
            {
                text: "One last thing! Do you have existing KBAs to import? My systems are ready to help!",
                palImage: 'Incredulous PAL - Edited.png',
                palPosition: 'center',
                sounds: ['beep-thinking']
            }
        ],
        buttons: [
            { text: 'I have KBAs to import', action: 'import' },
            { text: 'Start fresh', action: 'next' }
        ],
        replayContent: [
            {
                text: "That's the import process! During your first setup, you could import existing KBAs here. Pretty handy, right?",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'center',
                sounds: ['beep-happy']
            }
        ],
        replayButtons: [
            { text: 'Continue', action: 'next' }
        ]
    },
    
    // Scene 13: Celebration (~20s)
    {
        id: 13,
        name: 'Celebration',
        duration: 20,
        layout: 'celebration-fullscreen',
        content: [
            {
                text: "CONGRATULATIONS! You've successfully completed PENPal orientation! 🎊",
                palImage: 'Very Happy PAL.png',
                palPosition: 'center',
                sounds: ['celebration']
            },
            {
                text: "You've learned: How to manage KBAs & Remaps, PALSearch, essential shortcuts, and where to find help. My systems are registering 'PROUD'! 🤖",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'center',
                sounds: ['beep-excited']
            }
        ],
        checklist: [
            'Manage KBAs & Remaps',
            'PALSearch (your new best friend!)',
            'Essential keyboard shortcuts',
            'Where to find help'
        ],
        helpResources: [
            { icon: '📚', text: 'Documentation', action: 'docs' },
            { icon: '🐛', text: 'Report Bug', action: 'bug-report' },
            { icon: '💡', text: 'Quick Tips', action: 'tips' },
            { icon: '✉️', text: 'Contact Support', action: 'support' }
        ],
        buttons: [
            { text: "Let's Get Started!", action: 'complete' }
        ]
    }
];

console.log('Scene definitions loaded - ' + WELCOME_SCENES.length + ' scenes defined');
