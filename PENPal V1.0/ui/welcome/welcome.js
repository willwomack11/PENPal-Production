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
    totalScenes: 8,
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
    console.log('========================================');
    console.log('Initializing welcome sequence...');
    console.log('========================================');
    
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
    
    console.log('Container found:', container);
    
    // Clear demo content
    container.innerHTML = '';
    console.log('Demo content cleared');
    
    // Initialize PAL controller and confetti
    console.log('Creating PAL Controller...');
    palController = new PALController();
    console.log('PAL Controller created:', palController);
    
    console.log('Creating Confetti...');
    confetti = new ConfettiCelebration();
    console.log('Confetti created');
    
    // Start preloading first image (non-blocking)
    if (WELCOME_SCENES[0] && WELCOME_SCENES[0].content && WELCOME_SCENES[0].content[0]) {
        const firstImage = WELCOME_SCENES[0].content[0].palImage;
        if (firstImage) {
            console.log('Starting preload of first PAL image:', firstImage);
            // Don't await - let it load in parallel
            palController.preloadImages([firstImage]).catch(err => {
                console.warn('First image preload failed (will load on demand):', err);
            });
        }
    }
    
    console.log('PAL Controller ready, starting scene 1');
    console.log('Total scenes available:', WELCOME_SCENES.length);
    
    // Test RPC connection (non-blocking)
    console.log('🧪 Testing RPC connection...');
    callRPC('welcome.getScene', { scene: 1 }).then(result => {
        console.log('✅ RPC CONNECTION WORKING:', result);
    }).catch(err => {
        console.error('❌ RPC CONNECTION FAILED:', err);
        console.error('   Import/Standardize/Duplicates buttons will not work');
    });
    
    // Load first scene immediately (don't wait for RPC test)
    await loadScene(0);
    
    // Add keyboard listener for skipping
    document.addEventListener('click', (e) => {
        if (e.target.closest('.scene-container')) {
            skipCurrentContent();
        }
    });
    
    console.log('Welcome sequence initialized!');
    console.log('========================================');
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
    
    // Scene 9 (Celebration) can scroll, others should fit
    const allowScroll = scene.id === 9;
    
    sceneContainer.style.cssText = `
        width: 100%;
        height: 100vh;
        display: flex;
        align-items: center;
        justify-content: center;
        padding: 140px 40px 100px 40px;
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
        max-height: calc(100vh - 240px);
        overflow-y: ${allowScroll ? 'auto' : 'hidden'};
    `;
    
    // Add progress indicator
    const progress = document.createElement('div');
    progress.className = 'scene-progress';
    progress.textContent = `${sceneIndex + 1} / ${WELCOME_SCENES.length}`;
    
    // Add navigation buttons
    const nav = createNavButtons(scene);
    nav.className = 'scene-nav';
    
    sceneContainer.appendChild(contentArea);
    document.body.appendChild(progress);
    document.body.appendChild(nav);
    container.appendChild(sceneContainer);
    
    // Render scene content elements FIRST (before dialogue)
    await renderSceneElements(scene, contentArea);
    
    // Fade in new scene
    requestAnimationFrame(() => {
        sceneContainer.classList.add('fade-in');
        progress.classList.add('visible');
        
        // Show nav after a brief delay
        setTimeout(() => {
            nav.classList.add('visible');
        }, 300);
    });
    
    // Small delay to let elements render
    await new Promise(resolve => setTimeout(resolve, 200));
    
    // Trigger confetti IMMEDIATELY for celebration scene (Scene 9) - snow-like effect
    if (scene.id === 9) {
        if (confetti) {
            console.log('🎊 Starting celebration confetti (snow-like effect)!');
            confetti.start();  // Single gentle snowfall effect
        } else {
            console.error('Confetti not initialized! Creating new instance...');
            confetti = new ConfettiCelebration();
            confetti.start();
        }
    }
    
    // Play through PAL dialogue
    await playSceneContent(scene, contentArea);
    
    console.log(`Scene ${scene.id} (${scene.name}) complete`);
    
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
    
    console.log(`Playing scene content for Scene ${scene.id}:`, contentBlocks.length, 'blocks');
    
    for (let i = 0; i < contentBlocks.length; i++) {
        WelcomeState.currentContentIndex = i;
        const content = contentBlocks[i];
        
        console.log(`Content block ${i + 1}/${contentBlocks.length}:`, content);
        
        // Set PAL image with smoother transition (no position changes)
        if (content.palImage) {
            console.log('Setting PAL image:', content.palImage);
            await palController.setImage(content.palImage, 'fade');
            console.log('PAL image set complete');
        }
        
        // Play sounds
        if (content.sounds && content.sounds.length > 0) {
            console.log('Playing sounds:', content.sounds);
            for (const sound of content.sounds) {
                await palController.playSound(sound);
            }
        }
        
        // Make PAL speak (append if specified)
        if (content.text) {
            const shouldAppend = content.append === true;
            console.log('PAL speaking:', content.text.substring(0, 50) + '...', 'append:', shouldAppend);
            await palController.speak(content.text, true, shouldAppend);
        }
        
        // Update demo visuals if this scene has demo steps
        if (scene.demo === 'dashboard' && content.demoStep) {
            updateDashboardDemo(content.demoStep);
        } else if (scene.demo === 'kba' && content.demoStep) {
            updateKBADemo(content.demoStep);
        } else if (scene.demo === 'remap' && content.demoStep) {
            updateRemapDemo(content.demoStep);
        } else if (scene.demo === 'pal' && content.demoStep) {
            updatePALDemo(content.demoStep);
        } else if (scene.demo === 'palsearch' && content.demoStep) {
            updatePALSearchDemo(content.demoStep);
        }
        
        // Wait for benefits to finish animating if specified (Scene 2)
        if (content.waitForBenefits) {
            await new Promise(resolve => setTimeout(resolve, 2500)); // Wait for all 5 benefits (0.5s each + time)
        }
        
        // Animate benefit cards for Scene 1 during the counting dialogue
        if (scene.id === 1 && i >= 3 && i <= 5) {
            // Content blocks 3, 4, 5 are the "..." counting parts
            // Animate cards in groups during the counting
            const cardsPerDot = 2; // 2 cards per dot (except last which is 1)
            const cardIndex = (i - 3) * cardsPerDot;
            
            setTimeout(() => {
                const cards = document.querySelectorAll('#benefits-grid .benefit-card');
                for (let j = cardIndex; j < Math.min(cardIndex + cardsPerDot, cards.length); j++) {
                    if (cards[j]) {
                        cards[j].style.transition = 'all 0.5s ease-out';
                        cards[j].style.opacity = '1';
                        cards[j].style.transform = 'scale(1)';
                    }
                }
            }, 200);
        }
        
        // Custom delay if specified
        if (content.delay) {
            await new Promise(resolve => setTimeout(resolve, content.delay));
        }
        
        // Wait a bit between content blocks (longer for smoother flow)
        if (i < scene.content.length - 1 && !content.delay) {
            await new Promise(resolve => setTimeout(resolve, 800));
        }
    }
}

/**
 * Render import checklist (Scene 12)
 * @param {object} scene - Scene definition
 * @param {HTMLElement} contentArea - Content container
 */
async function renderImportChecklist(scene, contentArea) {
    const checklistContainer = document.createElement('div');
    checklistContainer.id = 'import-checklist';
    checklistContainer.style.cssText = `
        margin-top: 30px;
        max-width: 950px;
        margin-left: auto;
        margin-right: auto;
    `;
    
    // Create horizontal layout for steps
    const stepsRow = document.createElement('div');
    stepsRow.style.cssText = `
        display: grid;
        grid-template-columns: repeat(3, 1fr);
        gap: 20px;
        margin-bottom: 30px;
    `;
    
    scene.importSteps.forEach((step, index) => {
        const stepCard = document.createElement('div');
        stepCard.className = 'import-step-card';
        stepCard.id = `step-${step.id}`;
        stepCard.style.cssText = `
            background: rgba(255,255,255,0.1);
            padding: 20px;
            border-radius: 8px;
            border: 2px solid rgba(122,162,247,0.3);
            opacity: 0;
            display: flex;
            flex-direction: column;
            min-height: 200px;
        `;
        
        stepCard.innerHTML = `
            <div style="display: flex; align-items: center; gap: 12px; margin-bottom: 12px;">
                <div class="step-checkbox" id="checkbox-${step.id}" style="
                    width: 32px;
                    height: 32px;
                    border-radius: 50%;
                    border: 3px solid #7aa2f7;
                    display: flex;
                    align-items: center;
                    justify-content: center;
                    flex-shrink: 0;
                    font-size: 20px;
                    color: #7aa2f7;
                    background: transparent;
                ">${index + 1}</div>
                <h3 style="color: #7aa2f7; font-size: 15px; margin: 0; font-weight: 600;">${step.title}</h3>
            </div>
            <p style="color: #9aa5ce; font-size: 13px; margin-bottom: 16px; flex: 1;">${step.description}</p>
            <button class="step-button" id="btn-${step.id}" style="
                width: 100%;
                padding: 12px;
                background: #7aa2f7;
                color: white;
                border: none;
                border-radius: 6px;
                font-size: 14px;
                font-weight: 600;
                cursor: pointer;
                transition: all 0.2s;
            " onmouseenter="this.style.background='#5a82d7'" onmouseleave="this.style.background='#7aa2f7'">${step.title}</button>
        `;
        
        stepsRow.appendChild(stepCard);
    });
    
    checklistContainer.appendChild(stepsRow);
    
    // Add "Skip Import" button
    const skipBtn = document.createElement('button');
    skipBtn.className = 'nav-btn secondary';
    skipBtn.textContent = 'Skip Import';
    skipBtn.style.cssText = `
        display: block;
        margin: 0 auto;
        padding: 10px 24px;
    `;
    skipBtn.onclick = () => handleButtonAction('next');
    checklistContainer.appendChild(skipBtn);
    
    contentArea.appendChild(checklistContainer);
    
    // Wire up button clicks after DOM is ready
    setTimeout(() => {
        scene.importSteps.forEach((step, index) => {
            const btn = document.getElementById(`btn-${step.id}`);
            const card = document.getElementById(`step-${step.id}`);
            
            if (btn && card) {
                btn.onclick = () => {
                    console.log('🔴 BUTTON CLICKED:', step.id);
                    handleImportStep(step.id);
                };
                console.log(`✅ Button wired up for step: ${step.id}`);
                
                // Animate card in
                setTimeout(() => {
                    card.style.opacity = '1';
                    card.style.transition = 'opacity 0.4s ease-out';
                }, index * 150);
            } else {
                console.error(`❌ Button or card not found for step: ${step.id}`, 'btn:', btn, 'card:', card);
            }
        });
    }, 100);
}

/**
 * Handle import step button click
 * @param {string} stepId - Step ID (import, standardize, duplicates)
 */
async function handleImportStep(stepId) {
    const btn = document.getElementById(`btn-${stepId}`);
    const checkbox = document.getElementById(`checkbox-${stepId}`);
    
    if (!btn || !checkbox) return;
    
    btn.disabled = true;
    btn.style.opacity = '0.5';
    
    switch(stepId) {
        case 'import':
            await runImportStep(btn, checkbox);
            break;
        case 'standardize':
            await runStandardizeStep(btn, checkbox);
            break;
        case 'duplicates':
            await runDuplicatesStep(btn, checkbox);
            break;
    }
    
    // Check if all steps complete
    checkImportCompletion();
}

/**
 * Run import step - uses JavaScript file picker like main app
 */
async function runImportStep(btn, checkbox) {
    console.log('============================================');
    console.log('runImportStep called - using JavaScript file picker');
    
    palController.hideSpeech();
    await palController.setImage('Happy PAL - Edited.png');
    await palController.speak("Select your .ahk file to import...");
    
    try {
        // Create file input (same as main app KBA import)
        const input = document.createElement('input');
        input.type = 'file';
        input.accept = '.ahk,.txt';
        input.style.display = 'none';
        document.body.appendChild(input);
        
        const readFile = (file) => new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => resolve(reader.result || '');
            reader.onerror = () => reject(reader.error || new Error('Failed to read file'));
            reader.readAsText(file);
        });
        
        input.onchange = async () => {
            try {
                const file = input.files && input.files[0];
                if (!file) {
                    btn.disabled = false;
                    palController.hideSpeech();
                    await palController.speak("No file selected!");
                    return;
                }
                
                palController.hideSpeech();
                await palController.setImage('Silly PAL - Edited.png');
                await palController.speak("Analyzing file and importing KBAs...");
                
                const text = await readFile(file);
                const items = parseAHKHotstrings(text);
                
                if (!items.length) {
                    btn.disabled = false;
                    palController.hideSpeech();
                    await palController.speak("No KBAs found in that file. Try another!");
                    return;
                }
                
                console.log('Found', items.length, 'KBAs in file, starting import via RPC...');
                
                // Use the backend import directly via welcome.importFileContent
                try {
                    const importResult = await callRPC('welcome.importFileContent', { 
                        content: text,
                        filename: file.name 
                    });
                    
                    console.log('Backend import result:', importResult);
                    
                    if (importResult && importResult.ok && importResult.data) {
                        const imported = importResult.data.imported || 0;
                        const skipped = importResult.data.skipped || 0;
                        
                        console.log('✅ Import complete via backend:', imported, 'imported,', skipped, 'skipped');
                        
                        if (imported > 0) {
                            checkbox.innerHTML = '✓';
                            checkbox.style.background = '#7aa2f7';
                            btn.textContent = `✓ Imported ${imported} KBAs`;
                            btn.style.background = '#4ecdc4';
                            btn.disabled = true;
                            
                            palController.hideSpeech();
                            await palController.setImage('Big Happy PAL.png');
                            await palController.speak(`Perfect! Imported ${imported} KBAs successfully! ✨`);
                            
                            WelcomeState.tutorialProgress.kbasImported = imported;
                        } else {
                            btn.disabled = false;
                            palController.hideSpeech();
                            await palController.speak("No valid KBAs found. Try another file!");
                        }
                    } else {
                        console.error('Import RPC failed or returned unexpected result');
                        btn.disabled = false;
                        palController.hideSpeech();
                        await palController.speak("Had an issue importing. Try from Tools later!");
                    }
                } catch (rpcErr) {
                    console.error('Import RPC error:', rpcErr);
                    btn.disabled = false;
                    palController.hideSpeech();
                    await palController.speak("Import call failed. Try from Tools later!");
                }
                
            } catch (e) {
                console.error('Import error:', e);
                btn.disabled = false;
                checkbox.innerHTML = '✕';
                checkbox.style.borderColor = '#f7768e';
                checkbox.style.color = '#f7768e';
                palController.hideSpeech();
                await palController.speak("Had an issue reading the file!");
            } finally {
                document.body.removeChild(input);
            }
        };
        
        input.click();
        
    } catch (error) {
        console.error('Import ERROR:', error);
        btn.disabled = false;
        palController.hideSpeech();
        await palController.speak("Oops! Try from Tools later!");
    }
    console.log('============================================');
}

// Parser for AHK hotstrings (same as main app)
function parseAHKHotstrings(text) {
    const list = [];
    const lines = text.split('\n');
    let i = 0;
    
    while (i < lines.length) {
        const line = lines[i].trim();
        
        // Match hotstring: :options:trigger::
        const match = line.match(/^:([^:]*):([^:]+)::/);
        if (match) {
            const trigger = match[2];
            let replacement = '';
            i++;
            
            // Check for multiline ( ... )
            if (i < lines.length && lines[i].trim() === '(') {
                i++;
                while (i < lines.length && lines[i].trim() !== ')') {
                    replacement += lines[i] + '\n';
                    i++;
                }
                i++; // Skip closing )
            } else if (i < lines.length) {
                replacement = lines[i];
                i++;
            }
            
            replacement = replacement.trim();
            if (trigger && replacement) {
                list.push({ trigger, replacement });
            }
        } else {
            i++;
        }
    }
    
    return list;
}

/**
 * Run standardize step - uses tools.standardizeKBAs
 */
async function runStandardizeStep(btn, checkbox) {
    console.log('============================================');
    console.log('runStandardizeStep called');
    
    palController.hideSpeech();
    await palController.setImage('Teasing PAL - Edited.png');
    await palController.speak("Standardizing... *adjusts settings*...");
    
    try {
        console.log('Calling RPC: tools.standardizeKBAs');
        const result = await callRPC('tools.standardizeKBAs', { addSpace: false });
        console.log('Standardize RPC result:', result);
        
        if (result && result.ok && result.data) {
            const count = result.data.count || 0;
            console.log('Standardize SUCCESS:', count, 'KBAs');
            
            checkbox.innerHTML = '✓';
            checkbox.style.background = '#7aa2f7';
            btn.textContent = `✓ Standardized ${count} KBAs`;
            btn.style.background = '#4ecdc4';
            btn.disabled = true;
            
            palController.hideSpeech();
            await palController.speak(`Done! ${count} KBAs standardized! 🎯`);
            
            WelcomeState.tutorialProgress.standardized = true;
        } else {
            console.log('Standardize completed with no changes');
            checkbox.innerHTML = '✓';
            checkbox.style.background = '#7aa2f7';
            btn.textContent = '✓ Standardize Complete';
            btn.style.background = '#4ecdc4';
            btn.disabled = true;
            palController.hideSpeech();
            await palController.speak("Standardize complete!");
            WelcomeState.tutorialProgress.standardized = true;
        }
    } catch (error) {
        console.error('Standardize ERROR:', error);
        btn.disabled = false;
        btn.style.opacity = '1';
        palController.hideSpeech();
        await palController.speak("Had an issue, try from Tools later!");
    }
    console.log('============================================');
}

/**
 * Run duplicates step - uses tools.findDuplicates
 */
async function runDuplicatesStep(btn, checkbox) {
    console.log('============================================');
    console.log('runDuplicatesStep called');
    
    palController.hideSpeech();
    await palController.setImage('Incredulous PAL - Edited.png');
    await palController.speak("Scanning for duplicates... *detective mode*...");
    
    try {
        console.log('Calling RPC: tools.findDuplicates');
        const result = await callRPC('tools.findDuplicates', {});
        console.log('Find Duplicates RPC result:', result);
        
        if (result && result.ok && result.data) {
            const duplicates = result.data.duplicates || [];
            console.log('Find Duplicates SUCCESS:', duplicates.length, 'found');
            
            checkbox.innerHTML = '✓';
            checkbox.style.background = '#7aa2f7';
            btn.textContent = duplicates.length > 0 ? `Found ${duplicates.length} Duplicates` : '✓ No Duplicates';
            btn.style.background = '#4ecdc4';
            btn.disabled = true;
            
            palController.hideSpeech();
            await palController.setImage(duplicates.length > 0 ? 'Content PAL - Edited.png' : 'Big Happy PAL.png');
            await palController.speak(duplicates.length > 0 
                ? `Found ${duplicates.length} duplicate(s). You can fix these in Tools!` 
                : "Perfect! No duplicates! Your library is clean! ✨");
            
            WelcomeState.tutorialProgress.duplicatesChecked = true;
        } else {
            console.log('Duplicate check completed (no data returned)');
            checkbox.innerHTML = '✓';
            checkbox.style.background = '#7aa2f7';
            btn.textContent = '✓ Check Complete';
            btn.style.background = '#4ecdc4';
            btn.disabled = true;
            palController.hideSpeech();
            await palController.speak("Duplicate check complete!");
            WelcomeState.tutorialProgress.duplicatesChecked = true;
        }
    } catch (error) {
        console.error('Find Duplicates ERROR:', error);
        btn.disabled = false;
        btn.style.opacity = '1';
        palController.hideSpeech();
        await palController.speak("Had an issue, check from Tools later!");
    }
    console.log('============================================');
}

/**
 * Check if all import steps complete and enable Continue button
 */
function checkImportCompletion() {
    const allComplete = WelcomeState.tutorialProgress.kbasImported > 0;
    
    if (allComplete) {
        // Show continue button
        const nav = document.querySelector('.scene-nav');
        if (nav) {
            const centerNav = nav.querySelector('div:nth-child(2)');
            if (centerNav && !centerNav.querySelector('.continue-btn')) {
                const continueBtn = document.createElement('button');
                continueBtn.className = 'nav-btn continue-btn';
                continueBtn.textContent = 'Continue →';
                continueBtn.onclick = () => handleButtonAction('next');
                centerNav.appendChild(continueBtn);
                
                palController.hideSpeech();
                palController.setImage('Big Happy PAL.png');
                palController.speak("All set! Click Continue when you're ready!");
            }
        }
    }
}

/**
 * Update PALSearch demo visual based on step
 * @param {string} step - Demo step (intro, open, search, launch, done)
 */
function updatePALSearchDemo(step) {
    const input = document.getElementById('palsearch-input');
    const results = document.getElementById('palsearch-results');
    const header = document.querySelector('.palsearch-demo-window > div:first-child');
    
    if (!input || !results || !header) return;
    
    switch(step) {
        case 'intro':
        case 'open':
            header.textContent = 'Step 1: Press CapsLock+Space';
            input.value = '';
            results.innerHTML = `
                <div style="text-align: center; color: #999; padding: 20px;">
                    <div style="font-size: 24px; margin-bottom: 8px;">⌨️</div>
                    <div>Start typing to search...</div>
                </div>
            `;
            break;
            
        case 'search':
            header.textContent = 'Step 2: Type to search';
            input.value = 'calc';
            results.innerHTML = `
                <div style="padding: 8px; display: flex; align-items: center; gap: 10px; background: rgba(122,162,247,0.1); border-radius: 4px; margin-bottom: 6px;">
                    <span style="background: #e6b547; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">APP</span>
                    <span style="flex: 1;">Calculator</span>
                </div>
                <div style="padding: 8px; display: flex; align-items: center; gap: 10px; opacity: 0.5;">
                    <span style="background: #7aa2f7; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">JW</span>
                    <span>Webstation Calc</span>
                </div>
            `;
            break;
            
        case 'launch':
            header.textContent = 'Step 3: Hit Enter to launch!';
            input.value = 'calc';
            results.innerHTML = `
                <div style="padding: 12px; display: flex; align-items: center; gap: 10px; background: rgba(122,162,247,0.3); border-radius: 4px; border: 2px solid #7aa2f7;">
                    <span style="background: #e6b547; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">APP</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">Calculator</span>
                    <span style="font-size: 14px; color: #7aa2f7; font-weight: 600;">↵ Enter</span>
                </div>
                <div style="margin-top: 15px; text-align: center; color: #7aa2f7; font-weight: 600;">
                    ⚡ Instant Launch! ⚡
                </div>
            `;
            break;
            
        case 'done':
            header.textContent = '✨ That\'s PALSearch!';
            break;
    }
}

/**
 * Render PALSearch demo visual (Scene 10) - multi-step with image updates
 * @param {HTMLElement} contentArea - Content container
 */
async function renderPALSearchDemo(contentArea) {
    const demoContainer = document.createElement('div');
    demoContainer.className = 'palsearch-demo';
    demoContainer.id = 'palsearch-demo-container';
    demoContainer.style.cssText = `
        margin-top: 10px;
        max-width: 650px;
        margin-left: auto;
        margin-right: auto;
    `;
    
    // Initial state - empty search
    const demoWindow = document.createElement('div');
    demoWindow.className = 'palsearch-demo-window';
    demoWindow.id = 'palsearch-demo-window';
    demoWindow.innerHTML = `
        <div style="margin-bottom: 15px; text-align: center; color: #7aa2f7; font-weight: 600; font-size: 14px;">
            Step 1: Press CapsLock+Space
        </div>
        <div style="display: flex; align-items: center; gap: 12px; margin-bottom: 12px; background: rgba(122,162,247,0.05); padding: 10px; border-radius: 6px;">
            <div style="font-size: 28px;">🔍</div>
            <input type="text" 
                   value=""
                   placeholder="Type to search..."
                   style="
                       flex: 1;
                       padding: 10px 14px;
                       border: 2px solid #7aa2f7;
                       border-radius: 6px;
                       font-size: 14px;
                       outline: none;
                       background: white;
                       color: #0b0d11;
                   "
                   readonly
                   id="palsearch-input"
            />
        </div>
        <div style="color: #666; font-size: 13px; padding: 12px; background: rgba(122,162,247,0.1); border-radius: 6px; min-height: 120px;" id="palsearch-results">
            <div style="text-align: center; color: #999; padding: 20px;">
                <div style="font-size: 24px; margin-bottom: 8px;">⌨️</div>
                <div>Start typing to search...</div>
            </div>
        </div>
    `;
    
    demoContainer.appendChild(demoWindow);
    contentArea.appendChild(demoContainer);
}

/**
 * Render Dashboard demo visual
 */
async function renderDashboardDemo(contentArea) {
    const demoContainer = document.createElement('div');
    demoContainer.className = 'demo-visual';
    demoContainer.id = 'dashboard-demo-container';
    demoContainer.style.cssText = `
        margin-top: 20px;
        max-width: 700px;
        margin-left: auto;
        margin-right: auto;
        padding: 20px;
        background: rgba(255, 255, 255, 0.05);
        border-radius: 10px;
        border: 2px solid rgba(122, 162, 247, 0.3);
    `;
    
    demoContainer.innerHTML = `
        <div style="text-align: center;">
            <div style="font-size: 48px; margin-bottom: 15px;">🖥️</div>
            <div style="font-size: 16px; color: #e6e9ef; font-weight: 600; margin-bottom: 10px;" id="dashboard-demo-title">Your PENPal Dashboard</div>
            <div style="font-size: 14px; color: #a7b0bf;" id="dashboard-demo-description">Navigate with the sidebar, manage everything from one place</div>
        </div>
    `;
    
    contentArea.appendChild(demoContainer);
}

function updateDashboardDemo(step) {
    const title = document.getElementById('dashboard-demo-title');
    const description = document.getElementById('dashboard-demo-description');
    if (!title || !description) return;
    
    switch (step) {
        case 'intro':
            title.textContent = 'Your PENPal Dashboard';
            description.textContent = 'Navigate with the sidebar, manage everything from one place';
            break;
    }
}

/**
 * Render KBA demo visual
 */
async function renderKBADemo(contentArea) {
    const demoContainer = document.createElement('div');
    demoContainer.className = 'demo-visual';
    demoContainer.id = 'kba-demo-container';
    demoContainer.style.cssText = `
        margin-top: 20px;
        max-width: 650px;
        margin-left: auto;
        margin-right: auto;
    `;
    
    demoContainer.innerHTML = `
        <div style="background: rgba(255, 255, 255, 0.95); padding: 20px; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.3);">
            <div style="margin-bottom: 15px; text-align: center; color: #7aa2f7; font-weight: 600; font-size: 14px;" id="kba-demo-header">
                Text Shortcuts in Action
            </div>
            <div style="background: white; border: 2px solid #7aa2f7; border-radius: 6px; padding: 15px; min-height: 100px; font-family: 'Consolas', monospace; font-size: 14px; color: #0b0d11;" id="kba-demo-text">
                <span style="color: #999;">Type here...</span>
            </div>
            <div style="margin-top: 12px; text-align: center; color: #7aa2f7; font-size: 13px;" id="kba-demo-status">
                Ready to type
            </div>
        </div>
    `;
    
    contentArea.appendChild(demoContainer);
}

function updateKBADemo(step) {
    const header = document.getElementById('kba-demo-header');
    const textArea = document.getElementById('kba-demo-text');
    const status = document.getElementById('kba-demo-status');
    if (!header || !textArea || !status) return;
    
    switch (step) {
        case 'intro':
            header.textContent = 'Text Shortcuts in Action';
            textArea.innerHTML = '<span style="color: #999;">Type here...</span>';
            status.textContent = 'Ready to type';
            break;
        case 'setup':
            header.textContent = 'Step 1: Type the trigger';
            textArea.innerHTML = ';email<span style="animation: blink 1s infinite;">|</span>';
            status.textContent = 'Typing...';
            break;
        case 'add':
            header.textContent = 'Step 2: Add to KBA table';
            textArea.innerHTML = '<span style="color: #7aa2f7;">✓ KBA Created</span><br><span style="font-size: 12px; color: #666;">Trigger: ;email → john.doe@example.com</span>';
            status.textContent = 'KBA registered!';
            break;
        case 'expand':
            header.textContent = 'Step 3: Watch it expand!';
            textArea.innerHTML = '<span style="text-decoration: line-through; color: #999;">;email</span> → <span style="color: #10b981; font-weight: bold;">john.doe@example.com</span>';
            status.textContent = '✨ Instant expansion!';
            break;
        case 'done':
            header.textContent = '⚡ KBAs Save You Time!';
            textArea.innerHTML = '<span style="color: #7aa2f7;">Works everywhere:</span><br>📧 Emails<br>📝 Documents<br>🌐 Browsers<br>💬 Chat apps';
            status.textContent = 'System-wide shortcuts!';
            break;
    }
}

/**
 * Render Remap demo visual
 */
async function renderRemapDemo(contentArea) {
    const demoContainer = document.createElement('div');
    demoContainer.className = 'demo-visual';
    demoContainer.id = 'remap-demo-container';
    demoContainer.style.cssText = `
        margin-top: 20px;
        max-width: 650px;
        margin-left: auto;
        margin-right: auto;
    `;
    
    demoContainer.innerHTML = `
        <div style="background: rgba(255, 255, 255, 0.95); padding: 20px; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.3);">
            <div style="margin-bottom: 15px; text-align: center; color: #7aa2f7; font-weight: 600; font-size: 14px;" id="remap-demo-header">
                Keyboard Remapping
            </div>
            <div style="display: flex; align-items: center; justify-content: center; gap: 20px; padding: 20px;" id="remap-demo-visual">
                <div style="padding: 15px 20px; background: rgba(122,162,247,0.1); border-radius: 6px; border: 2px solid #7aa2f7; font-weight: 600; color: #0b0d11;">
                    Press This
                </div>
                <div style="font-size: 24px; color: #7aa2f7;">→</div>
                <div style="padding: 15px 20px; background: rgba(16,185,129,0.1); border-radius: 6px; border: 2px solid #10b981; font-weight: 600; color: #0b0d11;">
                    Does This
                </div>
            </div>
            <div style="margin-top: 12px; text-align: center; color: #7aa2f7; font-size: 13px;" id="remap-demo-status">
                Custom keyboard shortcuts
            </div>
        </div>
    `;
    
    contentArea.appendChild(demoContainer);
}

function updateRemapDemo(step) {
    const header = document.getElementById('remap-demo-header');
    const visual = document.getElementById('remap-demo-visual');
    const status = document.getElementById('remap-demo-status');
    if (!header || !visual || !status) return;
    
    switch (step) {
        case 'intro':
            header.textContent = 'Keyboard Remapping';
            visual.innerHTML = `
                <div style="padding: 15px 20px; background: rgba(122,162,247,0.1); border-radius: 6px; border: 2px solid #7aa2f7; font-weight: 600; color: #0b0d11;">
                    Press This
                </div>
                <div style="font-size: 24px; color: #7aa2f7;">→</div>
                <div style="padding: 15px 20px; background: rgba(16,185,129,0.1); border-radius: 6px; border: 2px solid #10b981; font-weight: 600; color: #0b0d11;">
                    Does This
                </div>
            `;
            status.textContent = 'Custom keyboard shortcuts';
            break;
        case 'example1':
            header.textContent = 'Example: Paste Without Formatting';
            visual.innerHTML = `
                <div style="padding: 12px 18px; background: rgba(122,162,247,0.1); border-radius: 6px; border: 2px solid #7aa2f7; font-weight: 600; color: #0b0d11; font-family: monospace;">
                    Ctrl+Shift+V
                </div>
                <div style="font-size: 24px; color: #7aa2f7;">→</div>
                <div style="padding: 12px 18px; background: rgba(16,185,129,0.1); border-radius: 6px; border: 2px solid #10b981; font-weight: 600; color: #0b0d11;">
                    📋 Plain Text Paste
                </div>
            `;
            status.textContent = 'Paste without formatting!';
            break;
        case 'example2':
            header.textContent = 'Example: Launch Calculator';
            visual.innerHTML = `
                <div style="padding: 12px 18px; background: rgba(122,162,247,0.1); border-radius: 6px; border: 2px solid #7aa2f7; font-weight: 600; color: #0b0d11; font-family: monospace;">
                    Ctrl+Alt+C
                </div>
                <div style="font-size: 24px; color: #7aa2f7;">→</div>
                <div style="padding: 12px 18px; background: rgba(16,185,129,0.1); border-radius: 6px; border: 2px solid #10b981; font-weight: 600; color: #0b0d11;">
                    🔢 Calculator Opens
                </div>
            `;
            status.textContent = 'Launch apps instantly!';
            break;
        case 'example3':
            header.textContent = 'Example: Open Website';
            visual.innerHTML = `
                <div style="padding: 12px 18px; background: rgba(122,162,247,0.1); border-radius: 6px; border: 2px solid #7aa2f7; font-weight: 600; color: #0b0d11; font-family: monospace;">
                    Ctrl+Alt+G
                </div>
                <div style="font-size: 24px; color: #7aa2f7;">→</div>
                <div style="padding: 12px 18px; background: rgba(16,185,129,0.1); border-radius: 6px; border: 2px solid #10b981; font-weight: 600; color: #0b0d11;">
                    🌐 Google Opens
                </div>
            `;
            status.textContent = 'Browse faster!';
            break;
        case 'done':
            header.textContent = '🎮 Total Keyboard Control!';
            visual.innerHTML = `
                <div style="text-align: center; padding: 20px;">
                    <div style="font-size: 16px; color: #0b0d11; margin-bottom: 10px;">Remap to:</div>
                    <div style="display: flex; gap: 15px; justify-content: center; flex-wrap: wrap;">
                        <span style="padding: 8px 12px; background: rgba(122,162,247,0.2); border-radius: 4px; font-size: 13px; color: #0b0d11;">⌨️ Send Keys</span>
                        <span style="padding: 8px 12px; background: rgba(122,162,247,0.2); border-radius: 4px; font-size: 13px; color: #0b0d11;">🚀 Launch Apps</span>
                        <span style="padding: 8px 12px; background: rgba(122,162,247,0.2); border-radius: 4px; font-size: 13px; color: #0b0d11;">🌐 Open URLs</span>
                    </div>
                </div>
            `;
            status.textContent = 'Endless possibilities!';
            break;
    }
}

/**
 * Render PAL demo visual
 */
async function renderPALDemo(contentArea) {
    const demoContainer = document.createElement('div');
    demoContainer.className = 'demo-visual';
    demoContainer.id = 'pal-demo-container';
    demoContainer.style.cssText = `
        margin-top: 20px;
        max-width: 650px;
        margin-left: auto;
        margin-right: auto;
    `;
    
    demoContainer.innerHTML = `
        <div style="background: rgba(255, 255, 255, 0.95); padding: 20px; border-radius: 8px; box-shadow: 0 4px 12px rgba(0,0,0,0.3);">
            <div style="margin-bottom: 15px; text-align: center; color: #7aa2f7; font-weight: 600; font-size: 14px;" id="pal-demo-header">
                PAL Items Library
            </div>
            <div style="display: grid; gap: 10px; padding: 15px; background: rgba(122,162,247,0.05); border-radius: 6px; min-height: 150px;" id="pal-demo-grid">
                <div style="text-align: center; color: #999; padding: 30px;">
                    <div style="font-size: 32px; margin-bottom: 10px;">📚</div>
                    <div style="font-size: 14px;">Add your resources here</div>
                </div>
            </div>
        </div>
    `;
    
    contentArea.appendChild(demoContainer);
}

function updatePALDemo(step) {
    const header = document.getElementById('pal-demo-header');
    const grid = document.getElementById('pal-demo-grid');
    if (!header || !grid) return;
    
    switch (step) {
        case 'intro':
            header.textContent = 'PAL Items Library';
            grid.innerHTML = `
                <div style="text-align: center; color: #999; padding: 30px;">
                    <div style="font-size: 32px; margin-bottom: 10px;">📚</div>
                    <div style="font-size: 14px;">Add your resources here</div>
                </div>
            `;
            break;
        case 'explain':
            header.textContent = 'Organize Everything You Need';
            break;
        case 'apps':
            header.textContent = 'Add Applications';
            grid.innerHTML = `
                <div style="display: flex; align-items: center; gap: 10px; padding: 12px; background: white; border-radius: 6px; border: 2px solid #7aa2f7;">
                    <span style="background: #e6b547; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">APP</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">Calculator</span>
                    <span style="font-size: 18px;">🔢</span>
                </div>
                <div style="display: flex; align-items: center; gap: 10px; padding: 12px; background: white; border-radius: 6px; border: 2px solid #7aa2f7;">
                    <span style="background: #e6b547; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">APP</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">Excel</span>
                    <span style="font-size: 18px;">📊</span>
                </div>
            `;
            break;
        case 'urls':
            header.textContent = 'Add Websites';
            grid.innerHTML = `
                <div style="display: flex; align-items: center; gap: 10px; padding: 12px; background: white; border-radius: 6px; border: 2px solid #7aa2f7;">
                    <span style="background: #7aa2f7; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">URL</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">Google</span>
                    <span style="font-size: 18px;">🌐</span>
                </div>
                <div style="display: flex; align-items: center; gap: 10px; padding: 12px; background: white; border-radius: 6px; border: 2px solid #7aa2f7;">
                    <span style="background: #7aa2f7; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">URL</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">Schwab.com</span>
                    <span style="font-size: 18px;">💼</span>
                </div>
            `;
            break;
        case 'jumpwords':
            header.textContent = 'Add Jumpwords';
            grid.innerHTML = `
                <div style="display: flex; align-items: center; gap: 10px; padding: 12px; background: white; border-radius: 6px; border: 2px solid #7aa2f7;">
                    <span style="background: #10b981; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">JW</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">CLAIMS</span>
                    <span style="font-size: 18px;">📋</span>
                </div>
                <div style="display: flex; align-items: center; gap: 10px; padding: 12px; background: white; border-radius: 6px; border: 2px solid #7aa2f7;">
                    <span style="background: #10b981; color: white; padding: 3px 8px; border-radius: 3px; font-size: 11px; font-weight: 600;">JW</span>
                    <span style="flex: 1; font-weight: 600; color: #0b0d11;">DEPOSIT</span>
                    <span style="font-size: 18px;">💰</span>
                </div>
            `;
            break;
        case 'done':
            header.textContent = '🚀 Quick Access to Everything!';
            grid.innerHTML = `
                <div style="text-align: center; padding: 20px; color: #0b0d11;">
                    <div style="font-size: 16px; margin-bottom: 15px;">Access via PALSearch:</div>
                    <div style="display: inline-block; padding: 12px 20px; background: #7aa2f7; color: white; border-radius: 6px; font-weight: 600;">
                        CapsLock + Space
                    </div>
                </div>
            `;
            break;
    }
}

/**
 * Render scene-specific elements (benefits, screenshots, etc.)
 * @param {object} scene - Scene definition
 * @param {HTMLElement} contentArea - Content container
 */
async function renderSceneElements(scene, contentArea) {
    // Quick benefits overview (Scene 1)
    if (scene.quickBenefits) {
        const benefitsRow = document.createElement('div');
        benefitsRow.style.cssText = `
            display: flex;
            justify-content: center;
            gap: 25px;
            margin-top: 20px;
            flex-wrap: nowrap;
            align-items: flex-start;
        `;
        
        scene.quickBenefits.forEach((benefit, index) => {
            const item = document.createElement('div');
            item.style.cssText = `
                display: flex;
                flex-direction: column;
                align-items: center;
                gap: 8px;
                min-width: 90px;
                max-width: 120px;
                padding: 15px;
                background: rgba(255,255,255,0.08);
                border-radius: 10px;
                border: 2px solid rgba(122, 162, 247, 0.3);
                opacity: 0;
                animation: benefitFadeIn 0.6s ease-out forwards;
                animation-delay: ${index * 0.5}s;
            `;
            item.innerHTML = `
                <div style="font-size: 42px;">${benefit.icon}</div>
                <div style="font-size: 13px; color: #9aa5ce; text-align: center; line-height: 1.3; font-weight: 500;">${benefit.text}</div>
            `;
            benefitsRow.appendChild(item);
        });
        
        contentArea.appendChild(benefitsRow);
    }
    
    // Demo renderers for different feature types
    if (scene.demo === 'dashboard') {
        await renderDashboardDemo(contentArea);
    } else if (scene.demo === 'kba') {
        await renderKBADemo(contentArea);
    } else if (scene.demo === 'remap') {
        await renderRemapDemo(contentArea);
    } else if (scene.demo === 'pal') {
        await renderPALDemo(contentArea);
    } else if (scene.demo === 'palsearch') {
        await renderPALSearchDemo(contentArea);
    }
    
    // Import steps checklist (Scene 12) - Only show in first-run mode, not replay
    if (scene.importSteps && !WelcomeState.isReplay) {
        await renderImportChecklist(scene, contentArea);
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
    
    // Benefits cards (Scene 1) - Initially hidden, will animate in during dialogue
    if (scene.benefits) {
        const benefitsGrid = document.createElement('div');
        benefitsGrid.id = 'benefits-grid';
        benefitsGrid.style.cssText = `
            display: grid;
            grid-template-columns: repeat(5, 1fr);
            gap: 15px;
            margin-top: 0;
            max-width: 950px;
            margin-left: auto;
            margin-right: auto;
        `;
        
        scene.benefits.forEach((benefit, index) => {
            const card = document.createElement('div');
            card.className = 'benefit-card';
            card.dataset.index = index;
            card.style.cssText = `
                background: rgba(255,255,255,0.1);
                padding: 12px;
                border-radius: 8px;
                text-align: center;
                border: 2px solid rgba(122, 162, 247, 0.4);
                box-shadow: 0 4px 12px rgba(122, 162, 247, 0.2);
                transition: all 0.3s ease;
                opacity: 0;
                transform: scale(0.8);
            `;
            // Add hover effect
            card.onmouseenter = () => {
                card.style.borderColor = 'rgba(122, 162, 247, 0.8)';
                card.style.boxShadow = '0 6px 20px rgba(122, 162, 247, 0.4)';
                card.style.transform = 'translateY(-4px) scale(1)';
            };
            card.onmouseleave = () => {
                card.style.borderColor = 'rgba(122, 162, 247, 0.4)';
                card.style.boxShadow = '0 4px 12px rgba(122, 162, 247, 0.2)';
                card.style.transform = 'translateY(0) scale(1)';
            };
            card.innerHTML = `
                <div style="font-size: 32px; margin-bottom: 6px;">${benefit.icon}</div>
                <h3 style="color: #7aa2f7; margin-bottom: 6px; font-size: 14px; font-weight: 600;">${benefit.title}</h3>
                <p style="color: #9aa5ce; font-size: 12px; line-height: 1.3;">${benefit.description}</p>
            `;
            benefitsGrid.appendChild(card);
        });
        
        contentArea.appendChild(benefitsGrid);
    }
    
    // Shortcuts cards (Scene 11) - Card layout like Scene 1
    if (scene.shortcuts) {
        const shortcutsGrid = document.createElement('div');
        shortcutsGrid.style.cssText = `
            display: grid;
            grid-template-columns: repeat(5, 1fr);
            gap: 15px;
            margin-top: 15px;
            max-width: 950px;
            margin-left: auto;
            margin-right: auto;
        `;
        
        scene.shortcuts.forEach((shortcut, index) => {
            const card = document.createElement('div');
            card.className = 'shortcut-card';
            card.style.cssText = `
                background: rgba(255,255,255,0.1);
                padding: 16px 12px;
                border-radius: 8px;
                text-align: center;
                border: 2px solid rgba(122, 162, 247, 0.4);
                box-shadow: 0 4px 12px rgba(122, 162, 247, 0.2);
                transition: all 0.3s ease;
                opacity: 0;
                animation: fadeInScale 0.4s ease-out forwards;
                animation-delay: ${index * 0.5}s;
            `;
            
            // Add hover effect
            card.onmouseenter = () => {
                card.style.borderColor = 'rgba(122, 162, 247, 0.8)';
                card.style.boxShadow = '0 6px 20px rgba(122, 162, 247, 0.4)';
                card.style.transform = 'translateY(-4px)';
            };
            card.onmouseleave = () => {
                card.style.borderColor = 'rgba(122, 162, 247, 0.4)';
                card.style.boxShadow = '0 4px 12px rgba(122, 162, 247, 0.2)';
                card.style.transform = 'translateY(0)';
            };
            
            card.innerHTML = `
                <div style="font-size: 14px; font-weight: 600; color: #7aa2f7; margin-bottom: 4px;">${shortcut.key1}</div>
                <div style="font-size: 20px; font-weight: 700; color: #7aa2f7; margin-bottom: 4px;">${shortcut.key2}</div>
                <div style="font-size: 26px; font-weight: 700; color: #7aa2f7; margin-bottom: 12px;">${shortcut.key3}</div>
                <p style="color: #9aa5ce; font-size: 14px; line-height: 1.4; font-weight: 500;">${shortcut.description}</p>
            `;
            shortcutsGrid.appendChild(card);
        });
        
        contentArea.appendChild(shortcutsGrid);
    }
    
    // Checklist (Scene 13)
    if (scene.checklist) {
        const checklist = document.createElement('div');
        checklist.style.cssText = `
            margin-top: 30px;
            background: rgba(255,255,255,0.1);
            padding: 20px;
            border-radius: 10px;
            max-width: 600px;
            margin-left: auto;
            margin-right: auto;
        `;
        checklist.innerHTML = '<h3 style="color: #7aa2f7; margin-bottom: 15px; font-size: 20px; text-align: center;">What You\'ve Learned:</h3>';
        
        scene.checklist.forEach((item, index) => {
            const checkItem = document.createElement('div');
            checkItem.style.cssText = `
                padding: 10px;
                color: #e6e9ef;
                font-size: 15px;
                opacity: 0;
                animation: fadeInSlide 0.4s ease-out forwards;
                animation-delay: ${index * 0.2}s;
                display: flex;
                align-items: flex-start;
                gap: 10px;
            `;
            checkItem.innerHTML = `
                <span style="color: #7aa2f7; font-size: 18px;">✓</span>
                <span>${item}</span>
            `;
            checklist.appendChild(checkItem);
        });
        
        contentArea.appendChild(checklist);
    }
    
    // Help resources (Scene 13)
    if (scene.helpResources) {
        const resourcesContainer = document.createElement('div');
        resourcesContainer.style.cssText = `
            margin-top: 30px;
            background: rgba(122,162,247,0.1);
            padding: 20px;
            border-radius: 10px;
            max-width: 600px;
            margin-left: auto;
            margin-right: auto;
        `;
        resourcesContainer.innerHTML = '<h3 style="color: #7aa2f7; margin-bottom: 15px; font-size: 18px; text-align: center;">Need Help?</h3>';
        
        const resourcesGrid = document.createElement('div');
        resourcesGrid.style.cssText = `
            display: grid;
            grid-template-columns: repeat(2, 1fr);
            gap: 12px;
        `;
        
        scene.helpResources.forEach(resource => {
            const resourceCard = document.createElement('div');
            resourceCard.style.cssText = `
                padding: 12px;
                background: rgba(255,255,255,0.1);
                border-radius: 6px;
                text-align: center;
                cursor: pointer;
                transition: all 0.2s;
            `;
            resourceCard.onmouseenter = () => {
                resourceCard.style.background = 'rgba(255,255,255,0.15)';
                resourceCard.style.transform = 'translateY(-2px)';
            };
            resourceCard.onmouseleave = () => {
                resourceCard.style.background = 'rgba(255,255,255,0.1)';
                resourceCard.style.transform = 'translateY(0)';
            };
            resourceCard.innerHTML = `
                <div style="font-size: 24px; margin-bottom: 6px;">${resource.icon}</div>
                <div style="font-size: 13px; color: #e6e9ef;">${resource.text}</div>
            `;
            resourcesGrid.appendChild(resourceCard);
        });
        
        resourcesContainer.appendChild(resourcesGrid);
        contentArea.appendChild(resourcesContainer);
    }
}

/**
 * Create navigation buttons for a scene
 * Layout: [Replay (left)] [Back | Forward (center)] [Exit (right)]
 * @param {object} scene - Scene definition
 * @returns {HTMLElement} Nav container
 */
function createNavButtons(scene) {
    const navWrapper = document.createElement('div');
    navWrapper.style.cssText = `
        position: fixed;
        bottom: 40px;
        left: 0;
        right: 0;
        display: flex;
        justify-content: space-between;
        align-items: center;
        padding: 0 40px;
        pointer-events: none;
    `;
    
    // LEFT: Replay button
    const leftNav = document.createElement('div');
    leftNav.style.cssText = 'pointer-events: auto;';
    const replayBtn = document.createElement('button');
    replayBtn.innerHTML = '🔄 Replay Page';
    replayBtn.className = 'nav-btn secondary';
    replayBtn.onclick = () => {
        // Reload current scene
        const currentIdx = WelcomeState.currentSceneIndex;
            const oldProgress = document.querySelector('.scene-progress');
            const oldNav = navWrapper;
            if (oldProgress) oldProgress.remove();
            if (oldNav) oldNav.remove();
            loadScene(currentIdx);
    };
    leftNav.appendChild(replayBtn);
    
    // CENTER: Back/Forward buttons
    const centerNav = document.createElement('div');
    centerNav.style.cssText = 'display: flex; gap: 10px; pointer-events: auto;';
    
    // Back button (if not first scene)
    if (WelcomeState.currentSceneIndex > 0 && WelcomeState.canNavigate) {
        const backBtn = document.createElement('button');
        backBtn.innerHTML = '← Back';
        backBtn.className = 'nav-btn secondary';
        backBtn.onclick = () => handleButtonAction('back');
        centerNav.appendChild(backBtn);
    }
    
    // Scene-specific buttons
    const buttons = (WelcomeState.isReplay && scene.replayButtons) ? scene.replayButtons : scene.buttons;
    
    if (buttons) {
        buttons.forEach(button => {
            const btn = document.createElement('button');
            const buttonText = (button.action === 'next' || button.action === 'complete') 
                ? button.text + ' →'
                : (button.action === 'back' ? '← ' + button.text : button.text);
            btn.textContent = buttonText;
            btn.className = (button.action === 'complete' || button.action === 'next') ? 'nav-btn' : 'nav-btn secondary';
            btn.onclick = () => handleButtonAction(button.action);
            centerNav.appendChild(btn);
        });
    }
    
    // RIGHT: Exit/Skip button (not shown on Scene 9 - Celebration)
    const rightNav = document.createElement('div');
    rightNav.style.cssText = 'pointer-events: auto;';
    if (WelcomeState.canSkip && scene.id !== 9) {
        const skipBtn = document.createElement('button');
        skipBtn.textContent = WelcomeState.isReplay ? 'Exit Tour' : 'Exit Tutorial';
        skipBtn.className = 'nav-btn secondary';
        skipBtn.onclick = () => handleButtonAction('skip');
        rightNav.appendChild(skipBtn);
    }
    
    navWrapper.appendChild(leftNav);
    navWrapper.appendChild(centerNav);
    navWrapper.appendChild(rightNav);
    
    return navWrapper;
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
        case 'restart':
            // Restart tutorial from beginning
            const oldProgress = document.querySelector('.scene-progress');
            const oldNav = document.querySelector('.scene-nav');
            if (oldProgress) oldProgress.remove();
            if (oldNav) oldNav.remove();
            WelcomeState.currentSceneIndex = -1;
            await loadScene(0);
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
 * Skip entire tutorial - ALWAYS marks as completed
 */
function skipTutorial() {
    const confirmMsg = WelcomeState.isReplay 
        ? 'Exit the welcome tour and return to PENPal?' 
        : 'Are you sure you want to skip the tutorial?';
    
    if (window.confirm(confirmMsg)) {
        console.log('============================================');
        console.log('Tutorial skipped/exited');
        console.log('============================================');
        
        // ALWAYS set the tutorial_completed flag (even in replay mode)
        console.log('Setting tutorial_completed flag...');
        callRPC('settings.set', { key: 'tutorial_completed', value: 'true' }).then(result => {
            console.log('✅ Tutorial completed flag set:', result);
        }).catch(err => {
            console.error('⚠️ Failed to set flag (non-fatal):', err);
        });
        
        // Call skipTutorial RPC (includes navigation) - no need to navigate manually
        console.log('Calling skipTutorial RPC...');
        callRPC('welcome.skipTutorial', {}).then(() => {
            console.log('✅ Skip RPC completed successfully');
        }).catch(err => {
            console.error('⚠️ Skip RPC failed, trying manual navigation:', err);
            // Fallback navigation if RPC fails
            setTimeout(() => {
                console.log('🚀 Fallback navigation to main UI');
                window.location.href = 'https://app/index.html';
            }, 300);
        });
    }
}

/**
 * Show custom alert/confirm dialogs with PENPal branding
 */
function showPENPalConfirm(message, title = 'PENPal') {
    // Use native confirm but it will show browser default
    // For WebView2, this will show with proper styling
    return window.confirm(`${title}\n\n${message}`);
}

/**
 * Handle complete import flow (Scene 12B)
 * Steps: File picker → Import → Results → Standardize → Duplicate check
 */
async function handleImportFlow() {
    WelcomeState.importChosen = true;
    
    try {
        // Clear scene content and hide navigation
        const contentArea = document.querySelector('.scene-content');
        if (contentArea) contentArea.innerHTML = '';
        
        const nav = document.querySelector('.scene-nav');
        if (nav) nav.style.opacity = '0';
        
        // Step 1: Show file selection message
        await palController.setImage('Happy PAL - Edited.png');
        palController.hideSpeech();  // Clear previous speech
        await palController.speak("Let's import your existing KBAs! Click 'Select File' to choose your .ahk export file.");
        
        // Show select button
        const selectBtn = createCenteredButton('Select File', async () => {
            selectBtn.disabled = true;
            selectBtn.textContent = 'Opening file picker...';
            
            // Step 2: Call import RPC
            selectBtn.remove();
            await palController.setImage('Silly PAL - Edited.png');
            palController.hideSpeech();
            await palController.speak("Analyzing your file... *beep boop beep* ...importing KBAs...");
            
            const importResult = await callRPC('welcome.importFile', {});
            
            if (importResult.ok && !importResult.data.cancelled) {
                const imported = importResult.data.imported || 0;
                const skipped = importResult.data.skipped || 0;
                
                WelcomeState.tutorialProgress.kbasImported = imported;
                
                // Step 3: Show detailed success message
                await palController.setImage('Big Happy PAL.png');
                palController.hideSpeech();
                await palController.speak(`Success! I imported ${imported} KBA${imported !== 1 ? 's' : ''} into your library!${skipped > 0 ? ` (${skipped} skipped due to errors)` : ''} 🎉`);
                
                if (imported > 0) {
                    // Step 4: Ask about standardization with explanation
                    await new Promise(resolve => setTimeout(resolve, 1500));
                    await askStandardize(imported);
                } else {
                    // No KBAs imported, continue
                    palController.hideSpeech();
                    await palController.speak("Let's move on!");
                    await new Promise(resolve => setTimeout(resolve, 1500));
                    
                    // Show nav and continue
                    if (nav) nav.style.opacity = '1';
                    await nextScene();
                }
                
            } else if (importResult.data && importResult.data.cancelled) {
                palController.hideSpeech();
                await palController.speak("Import cancelled. No worries! You can import KBAs anytime from the Tools menu.");
                if (nav) nav.style.opacity = '1';
                setTimeout(() => nextScene(), 2000);
            } else {
                await palController.setImage('Sheepish PAL - Edited.png');
                palController.hideSpeech();
                await palController.speak("Hmm, I encountered an issue with that file. You can try again from the Tools menu!");
                if (nav) nav.style.opacity = '1';
                setTimeout(() => nextScene(), 2000);
            }
        });
        
    } catch (err) {
        console.error('Import flow error:', err);
        await palController.speak("Oops! Something went wrong. Import is available in the Tools menu!");
        setTimeout(() => nextScene(), 2000);
    }
}

/**
 * Ask user if they want to standardize KBAs
 * @param {number} kbaCount - Number of imported KBAs
 */
async function askStandardize(kbaCount) {
    if (kbaCount === 0) {
        const nav = document.querySelector('.scene-nav');
        if (nav) nav.style.opacity = '1';
        await nextScene();
        return;
    }
    
    await palController.setImage('Content PAL - Edited.png');
    palController.hideSpeech();
    await palController.speak("Would you like me to STANDARDIZE your KBAs? This is HIGHLY RECOMMENDED! It ensures consistent formatting, fixes trailing spaces, and prevents common issues. Think of it as quality control for your shortcuts! 🧹");
    
    const yesBtn = createCenteredButton('Yes, Standardize (Recommended)', async () => {
        yesBtn.disabled = true;
        noBtn.disabled = true;
        yesBtn.remove();
        noBtn.remove();
        
        await palController.setImage('Teasing PAL - Edited.png');
        palController.hideSpeech();
        await palController.speak("Standardizing your KBAs... *adjusts digital settings* ...optimizing format...");
        
        const result = await callRPC('welcome.standardizeKBAs', { addSpace: false });
        
        if (result.ok) {
            const count = result.data?.count || 0;
            WelcomeState.tutorialProgress.standardized = true;
            await palController.setImage('Big Happy PAL.png');
            palController.hideSpeech();
            await palController.speak(`Perfect! Standardized ${count} KBA${count !== 1 ? 's' : ''}! Your shortcuts are now optimized and consistent! ✨`);
        }
        
        await new Promise(resolve => setTimeout(resolve, 1500));
        await askDuplicates();
    });
    
    const noBtn = createCenteredButton('Skip', async () => {
        yesBtn.remove();
        noBtn.remove();
        palController.hideSpeech();
        await palController.speak("Alright, skipping standardization. Moving on!");
        await new Promise(resolve => setTimeout(resolve, 1000));
        await askDuplicates();
    }, true);
}

/**
 * Ask user if they want to check for duplicates
 */
async function askDuplicates() {
    await palController.setImage('Sheepish PAL - Edited.png');
    palController.hideSpeech();
    await palController.speak("One more thing: Should I scan for DUPLICATES? This is HIGHLY RECOMMENDED! Duplicate triggers cause conflicts and errors. Let me check for you — it only takes a moment! 🔍");
    
    const yesBtn = createCenteredButton('Yes, Find Duplicates (Recommended)', async () => {
        yesBtn.disabled = true;
        noBtn.disabled = true;
        yesBtn.remove();
        noBtn.remove();
        
        await palController.setImage('Incredulous PAL - Edited.png');
        palController.hideSpeech();
        await palController.speak("Scanning your KBAs for duplicates... *detective mode engaged* ...cross-referencing triggers...");
        
        const result = await callRPC('welcome.findDuplicates', {});
        
        if (result.ok) {
            const duplicates = result.data?.duplicates || [];
            WelcomeState.tutorialProgress.duplicatesChecked = true;
            
            if (duplicates.length > 0) {
                await palController.setImage('Content PAL - Edited.png');
                palController.hideSpeech();
                await palController.speak(`Found ${duplicates.length} duplicate trigger${duplicates.length !== 1 ? 's' : ''}! You can resolve these anytime from the Tools menu. For now, let's continue!`);
            } else {
                await palController.setImage('Big Happy PAL.png');
                palController.hideSpeech();
                await palController.speak("Excellent! No duplicates found! Your library is clean and ready to use! ✨");
            }
        }
        
        await new Promise(resolve => setTimeout(resolve, 1500));
        
        // Restore nav and continue
        const nav = document.querySelector('.scene-nav');
        if (nav) nav.style.opacity = '1';
        await nextScene();
    });
    
    const noBtn = createCenteredButton('Skip', async () => {
        yesBtn.remove();
        noBtn.remove();
        palController.hideSpeech();
        await palController.speak("Understood! You can run duplicate check anytime from Tools. Let's continue!");
        await new Promise(resolve => setTimeout(resolve, 1000));
        
        // Restore nav and continue
        const nav = document.querySelector('.scene-nav');
        if (nav) nav.style.opacity = '1';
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
    console.log('============================================');
    console.log('Welcome sequence complete!');
    console.log('============================================');
    
    // Log performance summary
    logPerformanceSummary();
    
    try {
        // If this is a replay, just navigate back without setting completion flag
        if (WelcomeState.isReplay) {
            console.log('Replay complete, returning to main UI...');
            window.location.href = 'https://app/index.html';
            return;
        }
        
        // Mark tutorial complete via settings (fallback method)
        console.log('Setting tutorial_completed flag via settings.set...');
        callRPC('settings.set', { key: 'tutorial_completed', value: 'true' }).then(result => {
            console.log('✅ Tutorial completed flag set via settings:', result);
            
            // Call welcome.complete method (includes navigation) - no need to navigate manually
            return callRPC('welcome.complete', {
                stats: {
                    scenesViewed: WelcomeState.currentSceneIndex + 1,
                    importChosen: WelcomeState.importChosen,
                    standardized: WelcomeState.tutorialProgress.standardized,
                    duplicatesChecked: WelcomeState.tutorialProgress.duplicatesChecked
                }
            });
        }).then(result => {
            console.log('✅ Welcome complete RPC succeeded:', result);
        }).catch(err => {
            console.error('⚠️ RPC calls failed, trying manual navigation:', err);
            // Fallback navigation if RPC fails
            setTimeout(() => {
                console.log('🚀 Fallback navigation to main UI');
                window.location.href = 'https://app/index.html';
            }, 500);
        });
        
    } catch (err) {
        console.error('Error completing tutorial:', err);
        // Navigate anyway
        window.location.href = 'https://app/index.html';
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
                
                console.log('📤 Preparing RPC call:', method);
                console.log('   ID:', id);
                console.log('   Namespace:', namespace, 'Method:', methodName);
                console.log('   Args:', args);
                
                // Set up response listener
                const handler = (event) => {
                    try {
                        console.log('📨 Received message:', event.data);
                        const msg = JSON.parse(event.data);
                        
                        // Check if this is the response to our request
                        if (msg.type === 'response' && msg.id === id) {
                            console.log('✅ Response matched our request ID:', id);
                            window.chrome.webview.removeEventListener('message', handler);
                            
                            if (msg.result) {
                                console.log('📥 Result:', msg.result);
                                resolve(msg.result);
                            } else if (msg.error) {
                                console.error('❌ Error response:', msg.error);
                                reject(new Error(msg.error.message || 'RPC error'));
                            } else {
                                console.log('✅ Success (no data)');
                                resolve({ ok: true });
                            }
                        } else {
                            console.log('⚠️ Message with different ID or type:', msg.type, msg.id);
                        }
                    } catch (err) {
                        console.warn('RPC response parse error:', err);
                    }
                };
                
                window.chrome.webview.addEventListener('message', handler);
                
                console.log('📤 Sending RPC envelope via postMessage...');
                const envelopeStr = JSON.stringify(envelope);
                console.log('📤 Envelope JSON length:', envelopeStr.length, 'chars');
                
                // IMPORTANT: postMessage for WebView2 expects JSON object, not string!
                window.chrome.webview.postMessage(envelope);  // Send object directly
                console.log('📤 Message sent successfully');
                
                // Timeout after 30 seconds (file operations can take longer)
                setTimeout(() => {
                    console.error('⏱️ RPC TIMEOUT (30s) - No response received for:', method, 'ID:', id);
                    window.chrome.webview.removeEventListener('message', handler);
                    reject(new Error('RPC timeout'));
                }, 30000);
                
            } else {
                // Not in WebView2 - mock response for browser testing
                console.warn('WebView2 not available, mocking RPC call:', method, args);
                setTimeout(() => {
                    resolve({ ok: true, data: {} });
                }, 100);
            }
        } catch (err) {
            console.error('RPC call exception:', err);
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
