/**
 * confetti.js
 * 
 * Purpose: Lightweight confetti animation for celebration scene
 * - Canvas-based particle system
 * - ~200 particles max for performance
 * - ~4 second animation duration
 * - requestAnimationFrame for smooth 60fps
 * - Cleanup method to prevent memory leaks
 */

class ConfettiCelebration {
    constructor() {
        this.canvas = null;
        this.ctx = null;
        this.particles = [];
        this.animationId = null;
        this.isRunning = false;
        this.startTime = 0;
        
        this.config = {
            particleCount: 120,  // Fewer particles like gentle snow
            duration: 6000, // Longer duration for snow effect
            colors: ['#ff6b6b', '#4ecdc4', '#45b7d1', '#f9ca24', '#6c5ce7', '#a29bfe', '#7aa2f7', '#e6b547']
        };
        
        // Performance monitoring
        this.frameCount = 0;
        this.lastFpsCheck = 0;
    }

    /**
     * Start the confetti animation
     * @param {HTMLElement} container - Container element for canvas (optional, defaults to body)
     */
    start(container = document.body) {
        // Stop any existing animation
        this.stop();
        
        // Create canvas
        this.canvas = document.createElement('canvas');
        this.canvas.style.cssText = `
            position: fixed;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            pointer-events: none;
            z-index: 9999;
        `;
        
        this.canvas.width = window.innerWidth;
        this.canvas.height = window.innerHeight;
        this.ctx = this.canvas.getContext('2d');
        
        container.appendChild(this.canvas);
        
        // Generate particles
        this.particles = [];
        for (let i = 0; i < this.config.particleCount; i++) {
            this.particles.push(this.createParticle());
        }
        
        // Start animation
        this.isRunning = true;
        this.startTime = Date.now();
        this.animate();
        
        // Auto-cleanup after duration
        setTimeout(() => {
            this.stop();
        }, this.config.duration);
        
        console.log('Confetti started with', this.config.particleCount, 'particles');
    }

    /**
     * Animation loop using requestAnimationFrame
     * Performance optimized: 60fps target with particle capping
     */
    animate() {
        if (!this.isRunning || !this.ctx) {
            return;
        }
        
        // Performance monitoring (log FPS every second in dev mode)
        this.frameCount++;
        const now = Date.now();
        if (now - this.lastFpsCheck > 1000) {
            const fps = this.frameCount;
            if (fps < 50) {
                console.warn('Confetti FPS low:', fps, '- consider reducing particle count');
            }
            this.frameCount = 0;
            this.lastFpsCheck = now;
        }
        
        // Clear canvas
        this.ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);
        
        // Update and draw particles
        const elapsedTime = now - this.startTime;
        const particleCount = Math.min(this.particles.length, this.config.particleCount);
        
        for (let i = 0; i < particleCount; i++) {
            const p = this.particles[i];
            
            // Skip particles that haven't started yet (delay)
            if (p.delay && elapsedTime < p.delay) {
                continue;
            }
            
            // Skip particles that are far off screen (optimization)
            if (p.y > this.canvas.height + 50) {
                continue;
            }
            
            // Update physics
            this.updateParticle(p);
            
            // Draw particle
            this.ctx.save();
            this.ctx.translate(p.x, p.y);
            this.ctx.rotate(p.rotation);
            
            // Draw as rectangle
            this.ctx.fillStyle = p.color;
            this.ctx.fillRect(-p.size / 2, -p.size / 2, p.size, p.size);
            
            this.ctx.restore();
        }
        
        // Continue animation loop
        this.animationId = requestAnimationFrame(() => this.animate());
    }

    /**
     * Stop animation and cleanup
     */
    stop() {
        this.isRunning = false;
        
        // Cancel animation frame
        if (this.animationId) {
            cancelAnimationFrame(this.animationId);
            this.animationId = null;
        }
        
        // Remove canvas
        if (this.canvas && this.canvas.parentNode) {
            this.canvas.parentNode.removeChild(this.canvas);
        }
        
        // Clear data
        this.canvas = null;
        this.ctx = null;
        this.particles = [];
        
        console.log('Confetti stopped and cleaned up');
    }

    /**
     * Create a single particle
     * @returns {object} Particle with position, velocity, color, size, rotation
     */
    createParticle() {
        const colors = this.config.colors;
        
        return {
            x: Math.random() * window.innerWidth,
            y: Math.random() * -400 - 50, // Start well above screen with staggered timing
            vx: (Math.random() - 0.5) * 2, // Gentle horizontal drift (-1 to 1) like snow
            vy: Math.random() * 1.5 + 0.8, // Slower vertical velocity (0.8 to 2.3) - gentle fall
            size: Math.random() * 8 + 4, // Medium size (4 to 12)
            color: colors[Math.floor(Math.random() * colors.length)],
            rotation: Math.random() * Math.PI * 2, // Initial rotation
            rotationSpeed: (Math.random() - 0.5) * 0.15, // Gentle rotation like snowflakes
            gravity: 0.06, // Very gentle gravity for snow-like fall
            drag: 0.995, // Very little drag for smooth continuous fall
            delay: Math.random() * 2000 // Stagger appearance over 2 seconds
        };
    }

    /**
     * Update particle physics
     * @param {object} particle - Particle to update
     */
    updateParticle(particle) {
        // Apply velocity
        particle.x += particle.vx;
        particle.y += particle.vy;
        
        // Apply gravity
        particle.vy += particle.gravity;
        
        // Apply drag (air resistance)
        particle.vx *= particle.drag;
        particle.vy *= particle.drag;
        
        // Update rotation
        particle.rotation += particle.rotationSpeed;
        
        // Wrap horizontally if needed
        if (particle.x < -20) {
            particle.x = window.innerWidth + 20;
        } else if (particle.x > window.innerWidth + 20) {
            particle.x = -20;
        }
        
        // Reset if off bottom (for continuous effect if needed)
        // For celebration, particles just fall off screen naturally
    }
}

console.log('Confetti loaded and ready');
