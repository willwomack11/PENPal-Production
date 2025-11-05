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
    // Scene 1: Welcome & Introduction with Benefits (~30s)
    {
        id: 1,
        name: 'Introduction',
        duration: 30,
        layout: 'fullscreen-pal-text',
        content: [
            {
                text: "Hello there, colleague! *excited beeps* I'm PAL, and I'm absolutely thrilled to meet you!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-excited']
            },
            {
                text: " Welcome to P.E.N.P.A.L. — that's Productivity Enhancement Nook & Personal Autohotkey Librarian! Pretty neat acronym, right?",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true
            },
            {
                text: " I'll be your personal guide as we explore this powerful automation suite together!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            },
            {
                text: " What can PENPal do for you? Let me count the ways.",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-thinking'],
                append: true
            },
            {
                text: "..",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                delay: 600
            },
            {
                text: "..",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                delay: 600
            },
            {
                text: " 5 results counted. Task complete!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true,
                waitForBenefits: true
            }
        ],
        additive: true,
        benefits: [
            {
                icon: '⚡',
                title: 'Manage KBAs',
                description: 'Manage your KBAs with quick access and watch them go live instantly, no saving required!',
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
                description: 'Share your KBAs, Remaps, and PAL Items with your team instantly',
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
            { text: "Let's Go!", action: 'next' }
        ]
    },
    
    // Scene 3: KBAs Tab with Demo (~45s)
    {
        id: 3,
        name: 'KBAs',
        duration: 45,
        layout: 'demo-with-pal',
        additive: true,
        content: [
            {
                text: "KBAs — your text shortcuts! Watch this...",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                demoStep: 'intro'
            },
            {
                text: " Let's say you type ';email' all the time for your full email address.",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'setup'
            },
            {
                text: " Just add it once to the KBA table...",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-thinking'],
                append: true,
                demoStep: 'add'
            },
            {
                text: " ...and now whenever you type ';email' ANYWHERE — it expands instantly! Magic! ✨",
                palImage: 'Surprised PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['whoosh-transition'],
                append: true,
                demoStep: 'expand'
            },
            {
                text: " Works in emails, documents, browsers, ANYWHERE you type! Multi-line text? No problem!",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: ['beep-excited'],
                append: true,
                demoStep: 'done'
            }
        ],
        demo: 'kba',
        buttons: [
            { text: 'Amazing! Continue', action: 'next' }
        ]
    },
    
    // Scene 4: Remaps Tab with Demo (~40s)
    {
        id: 4,
        name: 'Remaps',
        duration: 40,
        layout: 'demo-with-pal',
        additive: true,
        content: [
            {
                text: "Next up: Remaps! These let you reassign keyboard shortcuts to do ANYTHING.",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-thinking'],
                demoStep: 'intro'
            },
            {
                text: " Want Ctrl+Shift+V to paste without formatting? Done!",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'example1'
            },
            {
                text: " Want a shortcut to launch Calculator? Easy!",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true,
                demoStep: 'example2'
            },
            {
                text: " Want to open a specific website with one key combo? You got it!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'example3'
            },
            {
                text: " Remaps give you total control over your keyboard and mouse! 🎮",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: ['beep-excited'],
                append: true,
                demoStep: 'done'
            }
        ],
        demo: 'remap',
        buttons: [
            { text: 'Cool! Continue', action: 'next' }
        ]
    },
    
    // Scene 5: PAL Tab with Demo (~35s)
    {
        id: 5,
        name: 'PAL Tab',
        duration: 35,
        layout: 'demo-with-pal',
        additive: true,
        content: [
            {
                text: "The PAL tab! Named after yours truly! *proud beeps*",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: ['beep-excited'],
                demoStep: 'intro'
            },
            {
                text: " This is where you organize everything you need quick access to!",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'explain'
            },
            {
                text: " Add apps like Calculator or Excel...",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'apps'
            },
            {
                text: " Add websites you visit daily...",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'urls'
            },
            {
                text: " Add jumpwords (like department codes or forms)...",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'jumpwords'
            },
            {
                text: " Then access ALL of it instantly through PALSearch! It's like speed-dial for your entire workflow! 🚀",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true,
                demoStep: 'done'
            }
        ],
        demo: 'pal',
        buttons: [
            { text: 'Perfect! Continue', action: 'next' }
        ]
    },
    
    // Scene 6: Navigation Overview (~35s)
    {
        id: 6,
        name: 'Navigation',
        duration: 35,
        layout: 'fullscreen-pal-text',
        additive: true,
        content: [
            {
                text: "Let me quickly walk you through the other tabs!",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['whoosh-transition']
            },
            {
                text: " Profile: Customize your PENPal experience and manage your personal settings.",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            },
            {
                text: " Statistics: Track your productivity gains and see which shortcuts you use most.",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            },
            {
                text: " Tools: Export data, standardize KBAs, find duplicates, and enable advanced features.",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            },
            {
                text: " Settings: Customize themes, shortcuts, and startup behavior.",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            },
            {
                text: " Help: Access documentation and support anytime you need it!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true
            }
        ],
        buttons: [
            { text: 'Got It!', action: 'next' }
        ]
    },
    
    // Scene 7: PALSearch Demo (~45s)
    {
        id: 7,
        name: 'PALSearch',
        duration: 45,
        layout: 'demo-with-pal',
        additive: true,
        content: [
            {
                text: "Now for the STAR feature: PALSearch!",
                palImage: 'Surprised PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-excited'],
                demoStep: 'intro'
            },
            {
                text: " Step 1: Press CapsLock+Space ANYWHERE.",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'open'
            },
            {
                text: " Step 2: Type a few letters to search.",
                palImage: 'Cool PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true,
                demoStep: 'search'
            },
            {
                text: " Step 3: Hit Enter to launch!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['whoosh-transition'],
                append: true,
                demoStep: 'launch'
            },
            {
                text: " It's THAT fast! My personal favorite!",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true,
                demoStep: 'done'
            },
            {
                text: " You can launch apps, websites, files, folders, PAL items, and even KBAs in seconds with this tool! ⚡",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            }
        ],
        demo: 'palsearch',
        buttons: [
            { text: 'Love It!', action: 'next' }
        ]
    },
    
    // Scene 8: Keyboard Shortcuts (~30s)
    {
        id: 8,
        name: 'Shortcuts',
        duration: 30,
        layout: 'cards-with-pal',
        additive: true,
        content: [
            {
                text: "Here are your productivity power-ups! If you ever forget, just remember: you never want SPACE to PART from your shortcuts!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-thinking']
            },
            {
                text: " Memorize these and you'll be operating at maximum efficiency! 🚀",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true
            }
        ],
        shortcuts: [
            { key1: 'CapsLock', key2: '+', key3: 'Space', description: 'Open PALSearch' },
            { key1: 'CapsLock', key2: '+', key3: 'P', description: 'Minimize/Restore PENPal' },
            { key1: 'CapsLock', key2: '+', key3: 'A', description: 'Quick Add KBA' },
            { key1: 'CapsLock', key2: '+', key3: 'R', description: 'Quick Add Remap' },
            { key1: 'CapsLock', key2: '+', key3: 'T', description: 'Cycle Theme' }
        ],
        buttons: [
            { text: 'Got It!', action: 'next' }
        ]
    },
    
    // Scene 9: Celebration (~25s)
    {
        id: 9,
        name: 'Celebration',
        duration: 25,
        layout: 'celebration-fullscreen',
        additive: true,
        content: [
            {
                text: "🎊 Congratulations! You've completed the PENPal welcome tour!",
                palImage: 'Very Happy PAL.png',
                palPosition: 'topLeft',
                sounds: ['celebration']
            },
            {
                text: " You now know how to manage KBAs, create shortcuts, use PALSearch, and much more! You're all set to boost your productivity!",
                palImage: 'Happy PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-happy'],
                append: true
            },
            {
                text: " 💡 Pro Tip: If you have existing KBAs in an .ahk file, head to the Tools tab and use 'Import from AHK' to bring them in!",
                palImage: 'Content PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: ['beep-thinking'],
                append: true
            },
            {
                text: " Remember: I'm always here if you need help. Check the Help tab anytime. Ready to get started? 🚀",
                palImage: 'Winking PAL - Edited.png',
                palPosition: 'topLeft',
                sounds: [],
                append: true
            }
        ],
        checklist: [
            'Navigate PENPal\'s tabs and features',
            'Manage text shortcuts (KBAs) in real-time',
            'Create custom keyboard and mouse remaps',
            'Use PALSearch (CapsLock+Space) for instant access',
            'Share automation with your team',
            'Track your productivity with Statistics',
            'Access Tools and Help whenever you need them'
        ],
        helpResources: [
            { icon: '📚', text: 'Documentation' },
            { icon: '🐛', text: 'Report Bug' },
            { icon: '💡', text: 'Quick Tips' },
            { icon: '✉️', text: 'Get Support' }
        ],
        buttons: [
            { text: 'Take me to PENPal!', action: 'complete' }
        ],
        extraButtons: []
    }
];

console.log('Scene definitions loaded - ' + WELCOME_SCENES.length + ' scenes defined');
