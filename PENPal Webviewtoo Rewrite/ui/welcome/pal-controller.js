/**
 * pal-controller.js
 * 
 * Purpose: Controls PAL avatar display, positioning, and behavior
 * - Image loading and preloading
 * - Position management (move between presets)
 * - Sound effect playback
 * - Speaking with typing effect integration
 * - Simple animations (bounce, nod, etc.)
 */

class PALController {
    constructor(typingEffect) {
        this.currentImage = null;
        this.currentPosition = { x: '50%', y: '50%', size: 'medium' };
        this.currentAnimation = null;
        this.imageCache = new Map();
        this.soundCache = new Map();
        this.soundManifest = null;
        
        // DOM elements (created on init)
        this.palContainer = null;
        this.palImage = null;
        this.speechBubble = null;
        this.speechText = null;
        
        // Typing effect instance
        this.typingEffect = typingEffect || new TypingEffect();
        
        // Wire typing sound hooks
        this.typingSound = null;
        this.typingEffect.onTypingStart = () => this._startTypingSound();
        this.typingEffect.onTypingStop = () => this._stopTypingSound();
        
        // Base paths
        this.imagePath = '../images/pal/';
        this.soundPath = 'sounds/';
        
        // Initialize
        this._init();
    }

    /**
     * Initialize PAL DOM elements
     * @private
     */
    _init() {
        // Create PAL container - fixed at top left
        this.palContainer = document.createElement('div');
        this.palContainer.id = 'pal-container';
        this.palContainer.style.cssText = `
            position: fixed;
            top: 20px;
            left: 20px;
            z-index: 1000;
            pointer-events: none;
            display: flex;
            align-items: flex-start;
            gap: 20px;
        `;
        
        // Create PAL image
        this.palImage = document.createElement('img');
        this.palImage.id = 'pal-image';
        this.palImage.style.cssText = `
            display: block;
            transition: width 0.4s ease-out, opacity 0.3s ease;
            opacity: 1;
            width: 120px;
            height: auto;
            flex-shrink: 0;
        `;
        
        // Create speech bubble (horizontal to the right of PAL)
        this.speechBubble = document.createElement('div');
        this.speechBubble.id = 'pal-speech';
        this.speechBubble.style.cssText = `
            position: relative;
            background: rgba(255, 255, 255, 0.95);
            color: #0b0d11;
            padding: 12px 16px;
            border-radius: 10px;
            max-width: min(650px, calc(100vw - 240px));
            min-width: 250px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.3);
            opacity: 0;
            transition: opacity 0.3s ease;
            pointer-events: auto;
            font-size: 15px;
            line-height: 1.4;
            margin-top: 5px;
        `;
        
        this.speechText = document.createElement('div');
        this.speechText.id = 'pal-speech-text';
        this.speechBubble.appendChild(this.speechText);
        
        // Add speech bubble tail (points to PAL on the left)
        const tail = document.createElement('div');
        tail.style.cssText = `
            position: absolute;
            left: -10px;
            top: 20px;
            width: 0;
            height: 0;
            border-top: 10px solid transparent;
            border-bottom: 10px solid transparent;
            border-right: 10px solid rgba(255, 255, 255, 0.95);
        `;
        this.speechBubble.appendChild(tail);
        
        // Assemble
        this.palContainer.appendChild(this.palImage);
        this.palContainer.appendChild(this.speechBubble);
        document.body.appendChild(this.palContainer);
        
        // Load sound manifest
        this._loadSoundManifest();
        
        console.log('PAL Controller initialized');
    }

    /**
     * Load sound manifest
     * @private
     */
    async _loadSoundManifest() {
        try {
            const response = await fetch(this.soundPath + 'pal-sounds.json');
            this.soundManifest = await response.json();
            console.log('Sound manifest loaded:', Object.keys(this.soundManifest.sounds).length, 'sounds');
        } catch (err) {
            console.warn('Failed to load sound manifest:', err);
            this.soundManifest = { sounds: {} };
        }
    }

    /**
     * Set PAL's current image
     * @param {string} imageName - Name of the PAL image (e.g., 'Happy PAL - Edited.png')
     * @param {string} transition - Transition type ('fade', 'instant')
     */
    async setImage(imageName, transition = 'fade') {
        if (!imageName) return;
        
        // Check cache first
        if (!this.imageCache.has(imageName)) {
            await this._loadImage(imageName);
        }
        
        if (transition === 'fade') {
            // Fade out
            this.palImage.style.opacity = '0';
            
            await new Promise(resolve => setTimeout(resolve, 300));
            
            // Change image
            this.palImage.src = this.imageCache.get(imageName);
            this.currentImage = imageName;
            
            // Fade in
            this.palImage.style.opacity = '1';
        } else {
            // Instant
            this.palImage.src = this.imageCache.get(imageName);
            this.palImage.style.opacity = '1';
            this.currentImage = imageName;
        }
    }

    /**
     * Load and cache an image
     * @private
     */
    _loadImage(imageName) {
        return new Promise((resolve, reject) => {
            const img = new Image();
            const path = this.imagePath + imageName;
            
            img.onload = () => {
                this.imageCache.set(imageName, path);
                resolve();
            };
            
            img.onerror = () => {
                console.warn('Failed to load image:', imageName);
                reject(new Error('Image load failed'));
            };
            
            img.src = path;
        });
    }

    /**
     * Move PAL to a new position
     * PAL now stays in top-left; this method changes size only
     * @param {string|object} position - Position preset name or {x, y, size} object
     * @param {number} duration - Animation duration in ms
     */
    moveTo(position, duration = 400) {
        // PAL stays in top-left position; only size changes
        let targetSize = 'medium';
        
        if (typeof position === 'string') {
            const preset = PAL_POSITIONS[position];
            if (preset) {
                targetSize = preset.size;
            }
        } else if (position && position.size) {
            targetSize = position.size;
        }
        
        // Apply size (compact for no-scroll requirement)
        const sizeMap = {
            small: '100px',
            medium: '120px',
            large: '140px'
        };
        
        this.palImage.style.transition = `width ${duration}ms ease-out`;
        this.palImage.style.width = sizeMap[targetSize] || sizeMap.medium;
        this.palImage.style.height = 'auto';
    }

    /**
     * Make PAL speak text using typing effect
     * @param {string} text - Text for PAL to speak
     * @param {boolean} useTyping - Use typing animation
     * @returns {Promise} Resolves when speaking is complete
     */
    speak(text, useTyping = true) {
        return new Promise((resolve) => {
            // Show speech bubble
            this.speechBubble.style.opacity = '1';
            
            if (useTyping) {
                // Use typing effect
                this.typingEffect.type(text, this.speechText, () => {
                    resolve();
                });
            } else {
                // Instant text
                this.speechText.textContent = text;
                resolve();
            }
        });
    }

    /**
     * Hide speech bubble
     */
    hideSpeech() {
        this.speechBubble.style.opacity = '0';
        this.typingEffect.stop();
    }

    /**
     * Play a sound effect
     * @param {string} soundName - Name from pal-sounds.json (e.g., 'beep-happy')
     */
    async playSound(soundName) {
        if (!this.soundManifest || !this.soundManifest.sounds[soundName]) {
            console.warn('Sound not found in manifest:', soundName);
            return;
        }
        
        const soundInfo = this.soundManifest.sounds[soundName];
        
        // Check cache
        if (!this.soundCache.has(soundName)) {
            await this._loadSound(soundName, soundInfo.file);
        }
        
        try {
            const audio = this.soundCache.get(soundName);
            audio.volume = soundInfo.volume || 0.5;
            audio.currentTime = 0; // Reset if already playing
            await audio.play();
        } catch (err) {
            console.warn('Failed to play sound:', soundName, err);
        }
    }

    /**
     * Load and cache a sound
     * @private
     */
    async _loadSound(soundName, fileName) {
        try {
            const audio = new Audio(this.soundPath + fileName);
            await audio.load();
            this.soundCache.set(soundName, audio);
        } catch (err) {
            console.warn('Failed to load sound:', soundName, err);
        }
    }

    /**
     * Start typing sound (looped)
     * @private
     */
    _startTypingSound() {
        if (!this.soundManifest) return;
        
        const typingInfo = this.soundManifest.sounds['typing-soft'];
        if (!typingInfo) return;
        
        // Load and play typing sound (looped)
        if (!this.soundCache.has('typing-soft')) {
            this._loadSound('typing-soft', typingInfo.file).then(() => {
                if (this.typingEffect.isTyping) {
                    const audio = this.soundCache.get('typing-soft');
                    if (audio) {
                        audio.loop = true;
                        audio.volume = typingInfo.volume || 0.3;
                        audio.play().catch(err => console.warn('Typing sound play failed:', err));
                        this.typingSound = audio;
                    }
                }
            });
        } else {
            const audio = this.soundCache.get('typing-soft');
            audio.loop = true;
            audio.volume = typingInfo.volume || 0.3;
            audio.play().catch(err => console.warn('Typing sound play failed:', err));
            this.typingSound = audio;
        }
    }

    /**
     * Stop typing sound
     * @private
     */
    _stopTypingSound() {
        if (this.typingSound) {
            this.typingSound.pause();
            this.typingSound.currentTime = 0;
            this.typingSound = null;
        }
    }

    /**
     * Preload images for smoother transitions
     * @param {array} imageNames - Array of image names to preload
     */
    async preloadImages(imageNames) {
        const promises = imageNames.map(name => {
            if (!this.imageCache.has(name)) {
                return this._loadImage(name).catch(() => {
                    // Silently fail - will try again when needed
                });
            }
            return Promise.resolve();
        });
        
        await Promise.all(promises);
        console.log('Preloaded', imageNames.length, 'images');
    }

    /**
     * Preload sounds
     * @param {array} soundNames - Array of sound names to preload
     */
    async preloadSounds(soundNames) {
        if (!this.soundManifest) {
            console.warn('Sound manifest not loaded yet');
            return;
        }
        
        const promises = soundNames.map(name => {
            const soundInfo = this.soundManifest.sounds[name];
            if (soundInfo && !this.soundCache.has(name)) {
                return this._loadSound(name, soundInfo.file).catch(() => {
                    // Silently fail
                });
            }
            return Promise.resolve();
        });
        
        await Promise.all(promises);
        console.log('Preloaded', soundNames.length, 'sounds');
    }

    /**
     * Hide PAL completely
     */
    hide() {
        this.palContainer.style.opacity = '0';
        this.palContainer.style.pointerEvents = 'none';
    }

    /**
     * Show PAL
     */
    show() {
        this.palContainer.style.opacity = '1';
        this.palContainer.style.pointerEvents = 'auto';
    }
}

// Position presets (PAL stays in top-left; these control size only)
const PAL_POSITIONS = {
    topLeft: { size: 'medium' },        // Default position
    center: { size: 'large' },          // Important moments
    centerLeft: { size: 'large' },      // Emphasis
    centerRight: { size: 'medium' },    // Standard
    leftSidebar: { size: 'medium' },    // Standard
    rightSidebar: { size: 'medium' },   // Standard
    topRight: { size: 'small' },        // Subtle
    bottomRight: { size: 'small' },     // Subtle
    bottomLeft: { size: 'small' }       // Subtle
};

console.log('PAL Controller loaded and ready');
