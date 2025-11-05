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
        
        // Base paths - use absolute app:// protocol for consistency
        this.imagePath = 'https://app/images/pal/';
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
        this.palImage.alt = '';  // Empty alt to prevent text showing
        this.palImage.style.cssText = `
            display: block;
            transition: opacity 0.6s ease-in-out;
            opacity: 0;
            width: 100px;
            height: 100px;
            flex-shrink: 0;
            visibility: hidden;
        `;
        
        // Add error handler for debugging
        this.palImage.onerror = () => {
            console.error('PAL image failed to load:', this.palImage.src);
            this.palImage.style.visibility = 'visible';
            this.palImage.style.opacity = '1';
        };
        
        this.palImage.onload = () => {
            console.log('PAL image loaded successfully:', this.palImage.src);
            this.palImage.style.visibility = 'visible';
        };
        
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
        
        // Make PAL container visible
        this.palContainer.style.opacity = '1';
        
        // Load sound manifest
        this._loadSoundManifest();
        
        console.log('PAL Controller initialized and added to DOM');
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
        if (!imageName) {
            console.warn('setImage called with no imageName');
            return;
        }
        
        console.log('setImage called:', imageName, 'transition:', transition);
        
        // Don't transition if it's the same image
        if (imageName === this.currentImage) {
            console.log('Same image already displayed, skipping');
            return;
        }
        
        // Check cache first
        if (!this.imageCache.has(imageName)) {
            console.log('Image not in cache, loading:', imageName);
            try {
                await this._loadImage(imageName);
            } catch (err) {
                console.error('Failed to load image:', imageName, err);
                // Still try to show it
            }
        }
        
        const imageSrc = this.imageCache.get(imageName);
        if (!imageSrc) {
            console.error('Image not found in cache after load attempt:', imageName);
            return;
        }
        
        if (transition === 'fade') {
            // Smooth crossfade - slower fade in for polished look
            this.palImage.style.transition = 'opacity 0.6s ease-in-out';
            this.palImage.style.opacity = '0.2';
            
            await new Promise(resolve => setTimeout(resolve, 300));
            
            // Change image
            this.palImage.src = imageSrc;
            this.palImage.style.visibility = 'visible';
            this.currentImage = imageName;
            
            // Slow fade in (not instant/popping)
            await new Promise(resolve => setTimeout(resolve, 50));
            this.palImage.style.transition = 'opacity 0.8s ease-out';
            this.palImage.style.opacity = '1';
            
            await new Promise(resolve => setTimeout(resolve, 100));
        } else {
            // Instant - make sure it's visible
            this.palImage.src = imageSrc;
            this.palImage.style.visibility = 'visible';
            this.palImage.style.transition = 'opacity 0.3s ease-out';
            this.palImage.style.opacity = '1';
            this.currentImage = imageName;
        }
        
        console.log('PAL image set to:', imageName, 'opacity:', this.palImage.style.opacity);
    }

    /**
     * Load and cache an image
     * @private
     */
    _loadImage(imageName) {
        return new Promise((resolve, reject) => {
            const img = new Image();
            const path = this.imagePath + imageName;
            
            console.log('Loading image from path:', path);
            
            img.onload = () => {
                console.log('Image loaded successfully:', imageName);
                this.imageCache.set(imageName, path);
                resolve();
            };
            
            img.onerror = (err) => {
                console.error('Failed to load image:', imageName, 'from path:', path, err);
                reject(new Error('Image load failed: ' + imageName));
            };
            
            img.src = path;
        });
    }

    /**
     * Move PAL to a new position
     * PAL now stays in same spot and size - this is a no-op for consistency
     * @param {string|object} position - Position preset name (ignored)
     * @param {number} duration - Animation duration in ms (ignored)
     */
    moveTo(position, duration = 400) {
        // PAL stays in top-left position at fixed size
        // This method is now a no-op but kept for API compatibility
        return;
    }

    /**
     * Make PAL speak text using typing effect
     * @param {string} text - Text for PAL to speak
     * @param {boolean} useTyping - Use typing animation
     * @param {boolean} append - Append to existing text instead of replacing
     * @returns {Promise} Resolves when speaking is complete
     */
    speak(text, useTyping = true, append = false) {
        return new Promise((resolve) => {
            // Show speech bubble
            this.speechBubble.style.opacity = '1';
            
            if (useTyping) {
                if (append) {
                    // For append, just type the NEW text and add it to existing
                    // Create a temporary span for the new text
                    const newSpan = document.createElement('span');
                    this.speechText.appendChild(newSpan);
                    
                    this.typingEffect.type(text, newSpan, () => {
                        // After typing, merge the span content back into main text
                        this.speechText.textContent = this.speechText.textContent;
                        resolve();
                    });
                } else {
                    // Replace text
                    this.typingEffect.type(text, this.speechText, () => {
                        resolve();
                    });
                }
            } else {
                // Instant text
                if (append) {
                    this.speechText.textContent += text;
                } else {
                    this.speechText.textContent = text;
                }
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
