/**
 * welcome.js
 * 
 * Purpose: Main welcome sequence controller
 * - Manages scene progression (current scene, navigation)
 * - Handles RPC communication with AHK backend
 * - Coordinates PAL controller, typing effect, and scene rendering
 * - Preloads assets for smooth transitions
 * - Tracks completion state
 */

// State management
const WelcomeState = {
    currentSceneIndex: 0,
    currentContentIndex: 0,
    totalScenes: 13,
    canSkip: true,
    canNavigate: true,
    importChosen: false,
    isReplay: false,  // Set to true if ?replay=true in URL
    tutorialProgress: {
        completed: false,
        kbasImported: 0,
        standardized: false,
        duplicatesChecked: false
    }
};

// Global instances
let palController;
let container;
let confetti;

// Performance tracking
const PERF = {
    sceneLoadTimes: [],
    assetLoadTimes: [],
    memoryChecks: []
};

/**
 * Initialize the welcome sequence
 */
async function initWelcome() {
    console.log('Initializing welcome sequence...');
    
    // Check if this is a replay (from settings menu)
    const urlParams = new URLSearchParams(window.location.search);
    WelcomeState.isReplay = urlParams.get('replay') === 'true';
    
    if (WelcomeState.isReplay) {
        console.log('Welcome sequence replay mode enabled');
    }
    
    // Get container
    container = document.getElementById('welcome-container');
    if (!container) {
        console.error('Welcome container not found!');
        return;
    }
    
    // Clear demo content
    container.innerHTML = '';
    
    // Initialize PAL controller and confetti
    palController = new PALController();
    confetti = new ConfettiCelebration();
    
    // Load first scene
    await loadScene(0);
    
    // Add keyboard listener for skipping
    document.addEventListener('click', (e) => {
        if (e.target.closest('.scene-container')) {
            skipCurrentContent();
        }
    });
    
    console.log('Welcome sequence initialized!');
}

/**
 * Load and render a scene with smooth transitions
 * @param {number} sceneIndex - Index of scene in WELCOME_SCENES array
 */
async function loadScene(sceneIndex) {
    if (sceneIndex < 0 || sceneIndex >= WELCOME_SCENES.length) {
        console.warn('Invalid scene index:', sceneIndex);
        return;
    }
    
    // Performance tracking
    const loadStartTime = performance.now();
    
    WelcomeState.currentSceneIndex = sceneIndex;
    WelcomeState.currentContentIndex = 0;
    
    const scene = WELCOME_SCENES[sceneIndex];
    console.log('Loading scene:', scene.name);
    
    // Preload assets for THIS scene and NEXT scene (non-blocking)
    const preloadStart = performance.now();
    await preloadSceneAssets(sceneIndex);
    PERF.assetLoadTimes.push({
        scene: sceneIndex + 1,
        time: performance.now() - preloadStart
    });
    
    // Cleanup old scenes (memory optimization)
    // Keep only current scene in DOM, remove older ones
    cleanupOldScenes(sceneIndex);
    
    // Fade out current scene (if exists)
    const currentScene = container.querySelector('.scene-container');
    const currentProgress = document.querySelector('.scene-progress');
    const currentNav = document.querySelector('.scene-nav');
    const currentHint = document.querySelector('.click-hint');
    
    if (currentScene) {
        currentScene.classList.remove('fade-in');
        currentScene.classList.add('fade-out');
        if (currentProgress) currentProgress.classList.remove('visible');
        if (currentNav) currentNav.classList.remove('visible');
        
        // Wait for fade-out (300ms)
        await new Promise(resolve => setTimeout(resolve, 300));
        
        // Remove old elements
        currentScene.remove();
        if (currentProgress) currentProgress.remove();
        if (currentNav) currentNav.remove();
        if (currentHint) currentHint.remove();
    }
    
    // Clear container
    container.innerHTML = '';
    
    // Create scene container
    const sceneContainer = document.createElement('div');
    sceneContainer.className = 'scene-container';
    sceneContainer.dataset.layout = scene.layout;
    
    // Scene 13 (Celebration) can scroll, others should fit
    const allowScroll = scene.id === 13;
    
    sceneContainer.style.cssText = `
        width: 100%;
        height: 100vh;
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 200px 40px 100px 40px;
        box-sizing: border-box;
        overflow: hidden;
    `;
    
    // Create content area
    const contentArea = document.createElement('div');
    contentArea.className = 'scene-content';
    contentArea.style.cssText = `
        max-width: min(1100px, 92vw);
        width: 100%;
        margin: 0 auto;
        max-height: calc(100vh - 300px);
        overflow-y: ${allowScroll ? 'auto' : 'hidden'};
    `;
    
    // Add progress indicator
    const progress = document.createElement('div');
    progress.className = 'scene-progress';
    progress.textContent = `${sceneIndex + 1} / ${WELCOME_SCENES.length}`;
    
    // Add navigation buttons
    const nav = createNavButtons(scene);
    nav.className = 'scene-nav';
    
    // Add click hint
    const clickHint = document.createElement('div');
    clickHint.className = 'click-hint';
    clickHint.textContent = 'Click anywhere to skip typing';
    
    sceneContainer.appendChild(contentArea);
    document.body.appendChild(progress);
    document.body.appendChild(nav);
    document.body.appendChild(clickHint);
    container.appendChild(sceneContainer);
    
    // Fade in new scene
    requestAnimationFrame(() => {
        sceneContainer.classList.add('fade-in');
        progress.classList.add('visible');
        
        // Show nav after a brief delay
        setTimeout(() => {
            nav.classList.add('visible');
        }, 300);
    });
    
    // Play through content blocks
    await playSceneContent(scene, contentArea);
    
    // Remove click hint after content plays
    clickHint.remove();
    
    // Trigger confetti for celebration scene (Scene 13)
    if (scene.id === 13) {
        setTimeout(() => {
            confetti.start();
            console.log('🎊 Celebration confetti triggered!');
        }, 500); // Small delay after content completes
    }
    
    // Performance tracking
    const loadEndTime = performance.now();
    const loadTime = loadEndTime - loadStartTime;
    PERF.sceneLoadTimes.push({
        scene: sceneIndex + 1,
        name: scene.name,
        time: loadTime
    });
    
    console.log(`Scene ${sceneIndex + 1} loaded in ${loadTime.toFixed(1)}ms`);
    
    // Memory check every 3 scenes
    if (sceneIndex % 3 === 0) {
        checkMemoryUsage();
    }
}

/**
 * Check and log memory usage (development tool)
 */
function checkMemoryUsage() {
    if (performance.memory) {
        const memoryMB = (performance.memory.usedJSHeapSize / 1048576).toFixed(1);
        PERF.memoryChecks.push({
            scene: WelcomeState.currentSceneIndex + 1,
            memoryMB: memoryMB
        });
        console.log(`Memory check: ${memoryMB}MB used`);
        
        // Warn if memory exceeds 50MB (conservative threshold)
        if (memoryMB > 50) {
            console.warn('High memory usage detected:', memoryMB, 'MB');
        }
    }
}

/**
 * Preload assets for current and next scenes
 * Performance optimization: preload next scene while current scene plays
 * @param {number} sceneIndex - Current scene index
 */
async function preloadSceneAssets(sceneIndex) {
    const scenes = [];
    
    // Current scene (priority)
    if (WELCOME_SCENES[sceneIndex]) {
        scenes.push(WELCOME_SCENES[sceneIndex]);
    }
    
    // Next scene (preload for smooth transition)
    if (WELCOME_SCENES[sceneIndex + 1]) {
        scenes.push(WELCOME_SCENES[sceneIndex + 1]);
    }
    
    // Collect all images and sounds
    const imagesToPreload = [];
    const soundsToPreload = [];
    
    scenes.forEach(scene => {
        // Images from content blocks
        scene.content.forEach(c => {
            if (c.palImage && !imagesToPreload.includes(c.palImage)) {
                imagesToPreload.push(c.palImage);
            }
            if (c.sounds && c.sounds.length > 0) {
                c.sounds.forEach(s => {
                    if (!soundsToPreload.includes(s)) {
                        soundsToPreload.push(s);
                    }
                });
            }
        });
        
        // Images from benefits
        if (scene.benefits) {
            scene.benefits.forEach(b => {
                if (b.palImage && !imagesToPreload.includes(b.palImage)) {
                    imagesToPreload.push(b.palImage);
                }
            });
        }
    });
    
    // Preload in parallel (non-blocking)
    if (imagesToPreload.length > 0) {
        palController.preloadImages(imagesToPreload).catch(() => {
            console.warn('Image preloading failed, will load on demand');
        });
    }
    
    if (soundsToPreload.length > 0) {
        palController.preloadSounds(soundsToPreload).catch(() => {
            console.warn('Sound preloading failed, will load on demand');
        });
    }
    
    console.log(`Preloaded assets for scene ${sceneIndex + 1}:`, 
                imagesToPreload.length, 'images,', 
                soundsToPreload.length, 'sounds');
}

/**
 * Play through all content blocks in a scene
 * @param {object} scene - Scene definition
 * @param {HTMLElement} contentArea - Content container
 */
async function playSceneContent(scene, contentArea) {
    // Use replay content if available and in replay mode
    const contentBlocks = (WelcomeState.isReplay && scene.replayContent) 
        ? scene.replayContent 
        : scene.content;
    
    for (let i = 0; i < contentBlocks.length; i++) {
        WelcomeState.currentContentIndex = i;
        const content = contentBlocks[i];
        
        // Set PAL image and position
        if (content.palImage) {
            await palController.setImage(content.palImage);
        }
        if (content.palPosition) {
            palController.moveTo(content.palPosition);
        }
        
        // Play sounds
        if (content.sounds && content.sounds.length > 0) {
            for (const sound of content.sounds) {
                await palController.playSound(sound);
            }
        }
        
        // Make PAL speak
        if (content.text) {
            await palController.speak(content.text, true);
        }
        
        // Wait a bit between content blocks
        if (i < scene.content.length - 1) {
            await new Promise(resolve => setTimeout(resolve, 500));
        }
    }
    
    // Content complete - show scene-specific elements
    renderSceneElements(scene, contentArea);
    
    // Show PALSearch demo if scene has it (Scene 10)
    if (scene.demo === 'palsearch') {
        renderPALSearchDemo(contentArea);
    }
}

/**
 * Render PALSearch demo visual (Scene 10)
 * @param {HTMLElement} contentArea - Content container
 */
function renderPALSearchDemo(contentArea) {
    const demoContainer = document.createElement('div');
    demoContainer.className = 'palsearch-demo';
    
    const demoWindow = document.createElement('div');
    demoWindow.className = 'palsearch-demo-window';
    demoWindow.innerHTML = `
        <div style="display: flex; align-items: center; gap: 10px; margin-bottom: 10px;">
            <div style="font-size: 24px;">🔍</div>
            <input type="text" 
                   placeholder="Type to search..." 
                   style="
                       flex: 1;
                       padding: 8px 12px;
                       border: 2px solid #7aa2f7;
                       border-radius: 6px;
                       font-size: 13px;
                       outline: none;
                       background: white;
                       color: #0b0d11;
                   "
                   readonly
            />
        </div>
        <div style="color: #666; font-size: 12px; padding: 6px; background: rgba(122,162,247,0.1); border-radius: 6px;">
            <div style="padding: 5px 0; display: flex; align-items: center; gap: 8px;">
                <span style="background: #7aa2f7; color: white; padding: 2px 5px; border-radius: 3px; font-size: 10px;">JW</span>
                <span>Webstation</span>
            </div>
            <div style="padding: 5px 0; display: flex; align-items: center; gap: 8px;">
                <span style="background: #e6b547; color: white; padding: 2px 5px; border-radius: 3px; font-size: 10px;">APP</span>
                <span>Calculator</span>
            </div>
            <div style="padding: 5px 0; display: flex; align-items: center; gap: 8px;">
                <span style="background: #4ecdc4; color: white; padding: 2px 5px; border-radius: 3px; font-size: 10px;">URL</span>
                <span>YouTube</span>
            </div>
        </div>
        <div style="margin-top: 10px; color: #999; font-size: 10px; text-align: center;">
            Press <kbd style="background: #ddd; padding: 2px 5px; border-radius: 3px; color: #333; font-size: 10px;">CapsLock+Space</kbd> to open
        </div>
    `;
    
    demoContainer.appendChild(demoWindow);
    contentArea.appendChild(demoContainer);
}

/**
 * Render scene-specific elements (benefits, screenshots, etc.)
 * @param {object} scene - Scene definition
 * @param {HTMLElement} contentArea - Content container
 */
function renderSceneElements(scene, contentArea) {
    // Quick benefits overview (Scene 1)
    if (scene.quickBenefits) {
        const benefitsRow = document.createElement('div');
        benefitsRow.style.cssText = `
            display: flex;
            justify-content: center;
            gap: 20px;
            margin-top: 30px;
            flex-wrap: wrap;
        `;
        
        scene.quickBenefits.forEach(benefit => {
            const item = document.createElement('div');
            item.style.cssText = `
                display: flex;
                flex-direction: column;
                align-items: center;
                gap: 6px;
                min-width: 100px;
            `;
            item.innerHTML = `
                <div style="font-size: 32px;">${benefit.icon}</div>
                <div style="font-size: 12px; color: #9aa5ce; text-align: center;">${benefit.text}</div>
            `;
            benefitsRow.appendChild(item);
        });
        
        contentArea.appendChild(benefitsRow);
    }
    
    // Screenshot display (Scenes 3-11)
    if (scene.screenshot) {
        const screenshotContainer = document.createElement('div');
        screenshotContainer.className = 'screenshot-container';
        screenshotContainer.style.cssText = `
            margin-top: 15px;
            border-radius: 8px;
            overflow: hidden;
            box-shadow: 0 6px 24px rgba(0,0,0,0.4);
            max-width: min(650px, 55vw);
            max-height: 400px;
            margin-left: auto;
            margin-right: auto;
        `;
        
        const img = document.createElement('img');
        img.src = `scenes/screenshots/${scene.screenshot}`;
        img.alt = `${scene.name} screenshot`;
        img.style.cssText = `
            width: 100%;
            height: auto;
            display: block;
        `;
        
        // Handle missing images gracefully
        img.onerror = () => {
            screenshotContainer.innerHTML = `
                <div style="
                    padding: 60px;
                    text-align: center;
                    background: rgba(255,255,255,0.05);
                    color: #9aa5ce;
                ">
                    <div style="font-size: 48px; margin-bottom: 15px;">📸</div>
                    <div style="font-size: 16px;">Screenshot: ${scene.screenshot}</div>
                    <div style="font-size: 12px; margin-top: 10px; opacity: 0.6;">
                        (Screenshot placeholder - see screenshots/README.md)
                    </div>
                </div>
            `;
        };
        
        screenshotContainer.appendChild(img);
        contentArea.appendChild(screenshotContainer);
    }
    
    // Dual screenshots (Scene 9 - Tools & Help)
    if (scene.screenshots && scene.screenshots.length > 0) {
        const screenshotsContainer = document.createElement('div');
        screenshotsContainer.style.cssText = `
            display: grid;
            grid-template-columns: repeat(2, 1fr);
            gap: 15px;
            margin-top: 15px;
        `;
        
        scene.screenshots.forEach(screenshot => {
            const imgContainer = document.createElement('div');
            imgContainer.style.cssText = `
                border-radius: 8px;
                overflow: hidden;
                box-shadow: 0 6px 24px rgba(0,0,0,0.4);
                max-height: 350px;
            `;
            
            const img = document.createElement('img');
            img.src = `scenes/screenshots/${screenshot}`;
            img.alt = screenshot;
            img.style.cssText = `
                width: 100%;
                height: 100%;
                display: block;
                object-fit: contain;
            `;
            
            // Handle missing images
            img.onerror = () => {
                imgContainer.innerHTML = `
                    <div style="
                        padding: 40px;
                        text-align: center;
                        background: rgba(255,255,255,0.05);
                        color: #9aa5ce;
                    ">
                        <div style="font-size: 32px; margin-bottom: 10px;">📸</div>
                        <div style="font-size: 14px;">${screenshot}</div>
                    </div>
                `;
            };
            
            imgContainer.appendChild(img);
            screenshotsContainer.appendChild(imgContainer);
        });
        
        contentArea.appendChild(screenshotsContainer);
    }
    
    // Benefits cards (Scene 2)
    if (scene.benefits) {
        const benefitsGrid = document.createElement('div');
        benefitsGrid.style.cssText = `
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
            gap: 12px;
            margin-top: 15px;
            max-width: 100%;
        `;
        
        scene.benefits.forEach(benefit => {
            const card = document.createElement('div');
            card.className = 'benefit-card';
            card.style.cssText = `
                background: rgba(255,255,255,0.1);
                padding: 12px;
                border-radius: 8px;
                text-align: center;
            `;
            card.innerHTML = `
                <div style="font-size: 32px; margin-bottom: 6px;">${benefit.icon}</div>
                <h3 style="color: #7aa2f7; margin-bottom: 6px; font-size: 14px; font-weight: 600;">${benefit.title}</h3>
                <p style="color: #9aa5ce; font-size: 12px; line-height: 1.3;">${benefit.description}</p>
            `;
            benefitsGrid.appendChild(card);
        });
        
        contentArea.appendChild(benefitsGrid);
    }
    
    // Shortcuts cards (Scene 11)
    if (scene.shortcuts) {
        const shortcutsGrid = document.createElement('div');
        shortcutsGrid.style.cssText = `
            display: grid;
            grid-template-columns: 1fr;
            gap: 8px;
            margin-top: 15px;
            max-width: 600px;
            margin-left: auto;
            margin-right: auto;
        `;
        
        scene.shortcuts.forEach(shortcut => {
            const card = document.createElement('div');
            card.className = 'shortcut-card';
            card.style.cssText = `
                background: rgba(255,255,255,0.1);
                padding: 10px 14px;
                border-radius: 6px;
                display: flex;
                align-items: center;
                gap: 12px;
            `;
            card.innerHTML = `
                <kbd style="
                    background: #7aa2f7;
                    padding: 5px 8px;
                    border-radius: 4px;
                    font-weight: 600;
                    white-space: nowrap;
                    font-size: 12px;
                    min-width: 135px;
                    text-align: center;
                ">${shortcut.keys}</kbd>
                <span style="color: #e6e9ef; font-size: 13px;">${shortcut.description}</span>
            `;
            shortcutsGrid.appendChild(card);
        });
        
        contentArea.appendChild(shortcutsGrid);
    }
    
    // Checklist (Scene 13)
    if (scene.checklist) {
        const checklist = document.createElement('div');
        checklist.style.cssText = `
            margin-top: 20px;
            background: rgba(255,255,255,0.1);
            padding: 18px;
            border-radius: 10px;
            max-width: 500px;
            margin-left: auto;
            margin-right: auto;
        `;
        checklist.innerHTML = '<h3 style="color: #7aa2f7; margin-bottom: 12px; font-size: 18px;">You\'ve learned:</h3>';
        
        scene.checklist.forEach(item => {
            const checkItem = document.createElement('div');
            checkItem.style.cssText = 'padding: 6px 0; color: #e6e9ef; font-size: 14px;';
            checkItem.innerHTML = `✓ ${item}`;
            checklist.appendChild(checkItem);
        });
        
        contentArea.appendChild(checklist);
    }
}

/**
 * Create navigation buttons for a scene
 * @param {object} scene - Scene definition
 * @returns {HTMLElement} Nav container
 */
function createNavButtons(scene) {
    const nav = document.createElement('div');
    
    // Add back button if not on first scene
    if (WelcomeState.currentSceneIndex > 0 && WelcomeState.canNavigate) {
        const backBtn = document.createElement('button');
        backBtn.textContent = '← Back';
        backBtn.className = 'nav-btn secondary';
        backBtn.onclick = () => handleButtonAction('back');
        nav.appendChild(backBtn);
    }
    
    // Use replay buttons if available and in replay mode
    const buttons = (WelcomeState.isReplay && scene.replayButtons) 
        ? scene.replayButtons 
        : scene.buttons;
    
    // Add scene-specific buttons
    if (buttons) {
        buttons.forEach(button => {
            const btn = document.createElement('button');
            btn.textContent = button.text;
            btn.className = 'nav-btn';
            btn.onclick = () => handleButtonAction(button.action);
            nav.appendChild(btn);
        });
    }
    
    // Add skip button if allowed
    if (WelcomeState.canSkip) {
        const skipBtn = document.createElement('button');
        skipBtn.textContent = WelcomeState.isReplay ? 'Exit Tour' : 'Skip Tutorial';
        skipBtn.className = 'nav-btn secondary';
        skipBtn.style.marginLeft = '10px';
        skipBtn.onclick = () => handleButtonAction('skip');
        nav.appendChild(skipBtn);
    }
    
    return nav;
}

/**
 * Handle button actions
 * @param {string} action - Action type
 */
async function handleButtonAction(action) {
    console.log('Button action:', action);
    
    switch(action) {
        case 'next':
            await nextScene();
            break;
        case 'back':
            await previousScene();
            break;
        case 'skip':
            skipTutorial();
            break;
        case 'import':
            await handleImportFlow();
            break;
        case 'complete':
            completeWelcome();
            break;
        default:
            console.log('Unknown action:', action);
    }
}

/**
 * Advance to next scene with transition
 */
async function nextScene() {
    palController.hideSpeech();
    
    const nextIndex = WelcomeState.currentSceneIndex + 1;
    if (nextIndex < WELCOME_SCENES.length) {
        // Play transition sound
        await palController.playSound('whoosh-transition');
        
        // loadScene handles fade-out/fade-in automatically
        await loadScene(nextIndex);
    } else {
        completeWelcome();
    }
}

/**
 * Go back to previous scene with transition
 */
async function previousScene() {
    palController.hideSpeech();
    
    const prevIndex = WelcomeState.currentSceneIndex - 1;
    if (prevIndex >= 0) {
        // Play transition sound
        await palController.playSound('whoosh-transition');
        
        // loadScene handles fade-out/fade-in automatically
        await loadScene(prevIndex);
    }
}

/**
 * Skip current content block (click-to-complete)
 */
function skipCurrentContent() {
    if (palController && palController.typingEffect) {
        palController.typingEffect.skip();
    }
}

/**
 * Cleanup old scenes to prevent memory bloat
 * Performance optimization: remove scenes that are more than 2 steps away
 * @param {number} currentIndex - Current scene index
 */
function cleanupOldScenes(currentIndex) {
    // Remove any orphaned scene elements that weren't properly cleaned up
    const allScenes = document.querySelectorAll('.scene-container');
    const allProgress = document.querySelectorAll('.scene-progress');
    const allNavs = document.querySelectorAll('.scene-nav');
    const allHints = document.querySelectorAll('.click-hint');
    
    // Keep only the most recent scene (which will be faded out)
    // Remove everything else
    if (allScenes.length > 1) {
        for (let i = 0; i < allScenes.length - 1; i++) {
            allScenes[i].remove();
        }
    }
    
    // Clean up duplicate UI elements
    if (allProgress.length > 1) {
        for (let i = 0; i < allProgress.length - 1; i++) {
            allProgress[i].remove();
        }
    }
    
    if (allNavs.length > 1) {
        for (let i = 0; i < allNavs.length - 1; i++) {
            allNavs[i].remove();
        }
    }
    
    if (allHints.length > 1) {
        for (let i = 0; i < allHints.length - 1; i++) {
            allHints[i].remove();
        }
    }
    
    // Log memory cleanup
    if (allScenes.length > 1 || allProgress.length > 1 || allNavs.length > 1) {
        console.log('Memory cleanup: removed', 
                    allScenes.length - 1, 'old scene(s),',
                    allProgress.length - 1, 'old progress indicator(s),',
                    allNavs.length - 1, 'old navigation(s)');
    }
}

/**
 * Skip entire tutorial
 */
function skipTutorial() {
    const confirmMsg = WelcomeState.isReplay 
        ? 'Exit the welcome tour and return to PENPal?' 
        : 'Are you sure you want to skip the tutorial? You can replay it later from Settings.';
    
    if (confirm(confirmMsg)) {
        console.log('Tutorial skipped');
        
        // If replay, just navigate back
        if (WelcomeState.isReplay) {
            window.location.href = 'https://app/index.html';
            return;
        }
        
        // First-run skip - mark as completed
        callRPC('welcome.skipTutorial', {}).catch(err => {
            console.error('Skip RPC failed:', err);
            window.location.href = 'https://app/index.html';
        });
    }
}

/**
 * Handle complete import flow (Scene 12B)
 * Steps: File picker → Import → Standardize prompt → Duplicate check prompt
 */
async function handleImportFlow() {
    WelcomeState.importChosen = true;
    
    try {
        // Hide navigation temporarily
        const nav = document.querySelector('.scene-nav');
        if (nav) nav.style.opacity = '0';
        
        // Step 1: Show file selection message
        await palController.setImage('Happy PAL - Edited.png');
        palController.moveTo('center');
        await palController.speak("Click 'Select File' to choose your KBA export file (.ahk format)...");
        
        // Show select button
        const selectBtn = createCenteredButton('Select File', async () => {
            selectBtn.disabled = true;
            selectBtn.textContent = 'Opening file picker...';
            
            // Step 2: Call import RPC
            await palController.setImage('Silly PAL - Edited.png');
            await palController.speak("Processing your KBAs... *beep boop beep* ...analyzing syntax...");
            
            const importResult = await callRPC('welcome.importFile', {});
            
            if (importResult.ok && !importResult.data.cancelled) {
                const imported = importResult.data.imported || 0;
                const skipped = importResult.data.skipped || 0;
                
                WelcomeState.tutorialProgress.kbasImported = imported;
                
                // Step 3: Show success
                await palController.setImage('Very Happy PAL.png');
                await palController.speak(`Import complete! Found ${imported} KBAs! ${skipped > 0 ? `(${skipped} skipped)` : ''} 🎉`);
                
                selectBtn.remove();
                
                // Step 4: Ask about standardization
                await new Promise(resolve => setTimeout(resolve, 1000));
                await askStandardize(imported);
                
            } else if (importResult.data && importResult.data.cancelled) {
                await palController.speak("Import cancelled. No problem! You can import KBAs anytime from the Tools menu.");
                selectBtn.remove();
                setTimeout(() => nextScene(), 2000);
            } else {
                await palController.setImage('Sheepish PAL - Edited.png');
                await palController.speak("Hmm, I encountered an issue importing that file. You can try again from the Tools menu later!");
                selectBtn.remove();
                setTimeout(() => nextScene(), 2000);
            }
        });
        
    } catch (err) {
        console.error('Import flow error:', err);
        await palController.speak("Oops! Something went wrong. You can import KBAs from the Tools menu later!");
        setTimeout(() => nextScene(), 2000);
    }
}

/**
 * Ask user if they want to standardize KBAs
 * @param {number} kbaCount - Number of imported KBAs
 */
async function askStandardize(kbaCount) {
    if (kbaCount === 0) {
        await nextScene();
        return;
    }
    
    await palController.setImage('Content PAL - Edited.png');
    await palController.speak("Would you like me to STANDARDIZE them? I recommend it! This ensures consistent formatting and fixes trailing spaces. Think of it as digital housekeeping! 🧹");
    
    const yesBtn = createCenteredButton('Yes, Standardize', async () => {
        yesBtn.disabled = true;
        noBtn.disabled = true;
        
        await palController.setImage('Teasing PAL - Edited.png');
        await palController.speak("Standardizing... *adjusts digital settings* ...much better!");
        
        const result = await callRPC('welcome.standardizeKBAs', { addSpace: false });
        
        if (result.ok) {
            const count = result.data?.count || 0;
            WelcomeState.tutorialProgress.standardized = true;
            await palController.speak(`Standardization complete! ${count} KBAs are now pristine! ✨`);
        }
        
        yesBtn.remove();
        noBtn.remove();
        
        await new Promise(resolve => setTimeout(resolve, 1000));
        await askDuplicates();
    });
    
    const noBtn = createCenteredButton('No Thanks', async () => {
        yesBtn.remove();
        noBtn.remove();
        await palController.speak("No problem! Moving on...");
        await new Promise(resolve => setTimeout(resolve, 1000));
        await askDuplicates();
    }, true);
}

/**
 * Ask user if they want to check for duplicates
 */
async function askDuplicates() {
    await palController.setImage('Sheepish PAL - Edited.png');
    await palController.speak("Should I scan for DUPLICATES? Highly recommended! Duplicate triggers can cause conflicts. My circuits shudder at the thought! 😰");
    
    const yesBtn = createCenteredButton('Yes, Check Duplicates', async () => {
        yesBtn.disabled = true;
        noBtn.disabled = true;
        
        await palController.setImage('Incredulous PAL - Edited.png');
        await palController.speak("Scanning for duplicates... *detective mode engaged* 🔍");
        
        const result = await callRPC('welcome.findDuplicates', {});
        
        if (result.ok) {
            const duplicates = result.data?.duplicates || [];
            WelcomeState.tutorialProgress.duplicatesChecked = true;
            
            if (duplicates.length > 0) {
                await palController.speak(`Found ${duplicates.length} duplicate trigger(s)! You can resolve these from the Tools menu.`);
            } else {
                await palController.setImage('Very Happy PAL.png');
                await palController.speak("No duplicates detected! Your library is clean!");
            }
        }
        
        yesBtn.remove();
        noBtn.remove();
        
        await new Promise(resolve => setTimeout(resolve, 1500));
        await nextScene();
    });
    
    const noBtn = createCenteredButton('Skip', async () => {
        yesBtn.remove();
        noBtn.remove();
        await palController.speak("Alright! You can check for duplicates anytime from the Tools menu.");
        await new Promise(resolve => setTimeout(resolve, 1500));
        await nextScene();
    }, true);
}

/**
 * Create a centered button
 * @param {string} text - Button text
 * @param {function} onClick - Click handler
 * @param {boolean} secondary - Secondary style
 * @returns {HTMLElement} Button element
 */
function createCenteredButton(text, onClick, secondary = false) {
    const container = document.querySelector('.scene-content') || container;
    
    const btn = document.createElement('button');
    btn.textContent = text;
    btn.className = secondary ? 'nav-btn secondary' : 'nav-btn';
    btn.style.cssText = `
        display: block;
        margin: 30px auto 10px;
        padding: 12px 32px;
    `;
    btn.onclick = onClick;
    
    container.appendChild(btn);
    return btn;
}

/**
 * Complete welcome sequence
 */
async function completeWelcome() {
    console.log('Welcome sequence complete!');
    
    // Log performance summary
    logPerformanceSummary();
    
    try {
        // If this is a replay, just navigate back without setting completion flag
        if (WelcomeState.isReplay) {
            console.log('Replay complete, returning to main UI...');
            window.location.href = 'https://app/index.html';
            return;
        }
        
        // Call RPC to mark tutorial complete and navigate to main UI (first-run only)
        const result = await callRPC('welcome.complete', {
            stats: {
                scenesViewed: WelcomeState.currentSceneIndex + 1,
                importChosen: WelcomeState.importChosen,
                standardized: WelcomeState.tutorialProgress.standardized,
                duplicatesChecked: WelcomeState.tutorialProgress.duplicatesChecked
            }
        });
        
        if (result && result.ok) {
            console.log('Tutorial marked as complete, navigating to main UI...');
        } else {
            console.warn('Failed to complete tutorial:', result);
            alert('Tutorial complete! Navigating to main UI...');
        }
    } catch (err) {
        console.error('Error completing tutorial:', err);
        alert('Tutorial complete! Navigating to main UI...');
    }
}

/**
 * Log performance summary for development/optimization
 */
function logPerformanceSummary() {
    console.group('🚀 Welcome Sequence Performance Summary');
    
    // Scene load times
    if (PERF.sceneLoadTimes.length > 0) {
        console.log('Scene Load Times:');
        PERF.sceneLoadTimes.forEach(entry => {
            console.log(`  Scene ${entry.scene} (${entry.name}): ${entry.time.toFixed(1)}ms`);
        });
        
        const avgLoadTime = PERF.sceneLoadTimes.reduce((sum, e) => sum + e.time, 0) / PERF.sceneLoadTimes.length;
        console.log(`  Average: ${avgLoadTime.toFixed(1)}ms`);
    }
    
    // Asset load times
    if (PERF.assetLoadTimes.length > 0) {
        const avgAssetTime = PERF.assetLoadTimes.reduce((sum, e) => sum + e.time, 0) / PERF.assetLoadTimes.length;
        console.log(`Asset Preloading Average: ${avgAssetTime.toFixed(1)}ms`);
    }
    
    // Memory usage
    if (PERF.memoryChecks.length > 0) {
        console.log('Memory Usage:');
        PERF.memoryChecks.forEach(entry => {
            console.log(`  Scene ${entry.scene}: ${entry.memoryMB}MB`);
        });
        
        const maxMemory = Math.max(...PERF.memoryChecks.map(e => parseFloat(e.memoryMB)));
        console.log(`  Peak: ${maxMemory}MB`);
    }
    
    // Cache stats
    if (palController) {
        console.log(`Images Cached: ${palController.imageCache.size}`);
        console.log(`Sounds Cached: ${palController.soundCache.size}`);
    }
    
    console.groupEnd();
}

/**
 * Call RPC method (compatible with PENPal RPC system)
 * @param {string} method - RPC method name (namespace.method format)
 * @param {object} args - Arguments object
 * @returns {Promise} Resolves with RPC result
 */
async function callRPC(method, args = {}) {
    return new Promise((resolve, reject) => {
        try {
            // Check if chrome.webview is available
            if (typeof chrome !== 'undefined' && chrome.webview) {
                const id = Date.now() + '_' + Math.random().toString(36).substr(2, 9);
                
                // Parse namespace and method
                const parts = method.split('.');
                const namespace = parts[0] || 'welcome';
                const methodName = parts[1] || method;
                
                const envelope = {
                    type: 'request',
                    id: id,
                    namespace: namespace,
                    method: methodName,
                    args: args,
                    version: 1
                };
                
                // Set up response listener
                const handler = (event) => {
                    try {
                        const msg = JSON.parse(event.data);
                        
                        // Check if this is the response to our request
                        if (msg.type === 'response' && msg.id === id) {
                            window.chrome.webview.removeEventListener('message', handler);
                            
                            if (msg.result) {
                                resolve(msg.result);
                            } else if (msg.error) {
                                reject(new Error(msg.error.message || 'RPC error'));
                            } else {
                                resolve({ ok: true });
                            }
                        }
                    } catch (err) {
                        console.warn('RPC response parse error:', err);
                    }
                };
                
                window.chrome.webview.addEventListener('message', handler);
                window.chrome.webview.postMessage(JSON.stringify(envelope));
                
                // Timeout after 5 seconds
                setTimeout(() => {
                    window.chrome.webview.removeEventListener('message', handler);
                    reject(new Error('RPC timeout'));
                }, 5000);
                
            } else {
                // Not in WebView2 - mock response for browser testing
                console.warn('WebView2 not available, mocking RPC call:', method, args);
                setTimeout(() => {
                    resolve({ ok: true, data: {} });
                }, 100);
            }
        } catch (err) {
            reject(err);
        }
    });
}

// Initialize on page load
if (typeof WELCOME_SCENES !== 'undefined') {
    // Remove demo if present
    document.addEventListener('DOMContentLoaded', () => {
        const demo = document.getElementById('pal-demo');
        if (demo) demo.remove();
        initWelcome();
    });
}

console.log('Welcome sequence controller loaded');
