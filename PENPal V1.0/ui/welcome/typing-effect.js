/**
 * typing-effect.js
 * 
 * Purpose: Typing animation system for PAL dialogue
 * - Medium speed typing (15ms per character)
 * - Punctuation pauses (periods, commas, etc.)
 * - Click-to-complete functionality
 * - Typing sound hooks (start/stop)
 */

class TypingEffect {
    constructor() {
        this.speed = 15; // ms per character (medium)
        this.isTyping = false;
        this.currentText = '';
        this.currentElement = null;
        this.onCompleteCallback = null;
        this.skipRequested = false;
        this.timeoutId = null;
        this.currentIndex = 0;
        
        // Punctuation pause durations (ms)
        this.punctuationPauses = {
            '.': 200,
            '!': 200,
            '?': 200,
            ',': 100,
            ';': 100,
            ':': 100
        };
    }

    /**
     * Type text into an element
     * @param {string} text - Text to type
     * @param {HTMLElement} element - Target element
     * @param {function} onComplete - Callback when typing completes
     */
    type(text, element, onComplete) {
        // Stop any existing typing
        this.stop();
        
        // Initialize
        this.currentText = text;
        this.currentElement = element;
        this.onCompleteCallback = onComplete;
        this.currentIndex = 0;
        this.skipRequested = false;
        this.isTyping = true;
        
        // Clear element
        if (element) {
            element.textContent = '';
        }
        
        // Call sound hook - start typing sound
        this.onTypingStart();
        
        // Start typing animation
        this._typeNextChar();
    }

    /**
     * Internal method to type the next character
     * @private
     */
    _typeNextChar() {
        // Check if we should stop
        if (!this.isTyping || !this.currentElement) {
            return;
        }
        
        // Check if skip was requested
        if (this.skipRequested) {
            this._completeImmediately();
            return;
        }
        
        // Check if we've finished
        if (this.currentIndex >= this.currentText.length) {
            this._finish();
            return;
        }
        
        // Get next character
        const char = this.currentText[this.currentIndex];
        
        // Add character to element
        this.currentElement.textContent += char;
        
        // Move to next index
        this.currentIndex++;
        
        // Determine delay for next character
        let delay = this.speed;
        
        // Add pause for punctuation
        if (this.punctuationPauses[char]) {
            delay += this.punctuationPauses[char];
        }
        
        // Schedule next character
        this.timeoutId = setTimeout(() => this._typeNextChar(), delay);
    }

    /**
     * Complete typing immediately (skip animation)
     * @private
     */
    _completeImmediately() {
        if (this.currentElement && this.currentText) {
            this.currentElement.textContent = this.currentText;
        }
        this._finish();
    }

    /**
     * Finish typing and cleanup
     * @private
     */
    _finish() {
        // Stop typing sound
        this.onTypingStop();
        
        // Clear state
        this.isTyping = false;
        if (this.timeoutId) {
            clearTimeout(this.timeoutId);
            this.timeoutId = null;
        }
        
        // Call completion callback
        if (this.onCompleteCallback) {
            this.onCompleteCallback();
        }
        
        // Reset
        this.currentText = '';
        this.currentElement = null;
        this.onCompleteCallback = null;
        this.currentIndex = 0;
        this.skipRequested = false;
    }

    /**
     * Skip to the end of current typing
     */
    skip() {
        if (this.isTyping) {
            this.skipRequested = true;
        }
    }

    /**
     * Stop typing immediately without completing
     */
    stop() {
        if (this.timeoutId) {
            clearTimeout(this.timeoutId);
            this.timeoutId = null;
        }
        
        if (this.isTyping) {
            this.onTypingStop();
        }
        
        this.isTyping = false;
        this.currentText = '';
        this.currentElement = null;
        this.onCompleteCallback = null;
        this.currentIndex = 0;
        this.skipRequested = false;
    }

    /**
     * Hook for typing sound start (override in PALController)
     */
    onTypingStart() {
        // Sound hook - to be overridden by PAL controller
        console.log('Typing started (sound hook)');
    }

    /**
     * Hook for typing sound stop (override in PALController)
     */
    onTypingStop() {
        // Sound hook - to be overridden by PAL controller
        console.log('Typing stopped (sound hook)');
    }
}

console.log('Typing Effect loaded and ready');
