// PENPal Webviewtoo Rewrite/ui/js/rpc.js
// RPC client for WebView2 web message communication

// Boot timing baseline for startup diagnostics
if (!window.BOOT_T0) {
  try { window.BOOT_T0 = performance.now(); } catch { window.BOOT_T0 = 0; }
}
const bootNow = () => {
  try { return performance.now(); } catch { return 0; }
};
const bootMark = (label) => {
  const dt = (bootNow() - (window.BOOT_T0 || 0)).toFixed(1);
  console.log(`[BOOT] +${dt}ms ${label}`);
};
bootMark('rpc.js evaluated');

export const rpc = {
  pending: new Map(),
  handlers: new Map(),
  ready: false,
  queue: [],
  timeoutMs: 5000,
  nextId: 1,

  async init({ timeoutMs = 5000 } = {}) {
    bootMark('rpc.init start');
    this.timeoutMs = timeoutMs;
    this.queue = [];
    this.pending.clear();
    this.handlers.clear();

    window.chrome.webview.addEventListener('message', this.handleMessage.bind(this));
    bootMark('rpc message listener attached');

    // Start handshake and return its promise
    return this.handshake();
  },

  async handshake() {
    this.ready = false;
    const id = this.nextId++;
    const envelope = {
      type: 'request',
      id,
      namespace: 'system',
      method: 'handshake',
      args: { clientVersion: '1.0' },
      version: 1
    };

    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        this.pending.delete(id);
        reject(new Error('Handshake timeout'));
      }, this.timeoutMs);

      this.pending.set(id, { resolve, reject, timer });

      bootMark(`handshake send id=${id}`);
      console.time('handshake');
      window.chrome.webview.postMessage(envelope);
    });
  },

  call(namespace, method, args = {}) {
    const id = this.nextId++;
    const envelope = {
      type: 'request',
      id,
      namespace,
      method,
      args,
      version: 1
    };

    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        if (this.pending.has(id)) {
          this.pending.delete(id);
          console.warn(`RPC timeout: ${namespace}.${method} (id: ${id})`);
          reject(new Error(`RPC timeout: ${namespace}.${method}`));
        }
      }, this.timeoutMs);

      this.pending.set(id, { resolve, reject, timer });

      if (this.ready) {
        console.debug(`RPC call: ${namespace}.${method} (id: ${id})`);
        window.chrome.webview.postMessage(envelope);
      } else {
        console.debug(`RPC queued: ${namespace}.${method} (id: ${id})`);
        this.queue.push(envelope);
      }
    });
  },

  handleMessage(event) {
    const msg = event.data;

    if (msg.type === 'response') {
      const pending = this.pending.get(msg.id);
      if (pending) {
        this.pending.delete(msg.id);
        clearTimeout(pending.timer);

        if (msg.error) {
          console.warn(`RPC error response: ${msg.error.code}: ${msg.error.message} (id: ${msg.id})`);
          pending.reject(new Error(`${msg.error.code}: ${msg.error.message}`));
        } else {
          console.debug(`RPC response: success (id: ${msg.id})`);
          pending.resolve(msg.result);
        }
      } else {
        console.warn(`RPC unexpected response: no pending request for id ${msg.id}`);
      }
    } else if (msg.type === 'event') {
      console.debug(`RPC event: ${msg.topic}`);
      const topicHandlers = this.handlers.get(msg.topic) || [];
      topicHandlers.forEach(handler => {
        try {
          handler(msg.data);
        } catch (e) {
          console.error('Event handler error:', e);
        }
      });
    } else if (msg.type === 'handshake-response') {
      console.timeEnd('handshake');
      bootMark(`handshake ok id=${msg.id}`);
      const pending = this.pending.get(msg.id);
      if (pending) {
        this.pending.delete(msg.id);
        clearTimeout(pending.timer);
        this.ready = true;

        // Send queued messages
        this.queue.forEach(envelope => {
          console.debug(`RPC sending queued: ${envelope.namespace}.${envelope.method} (id: ${envelope.id})`);
          window.chrome.webview.postMessage(envelope);
        });
        this.queue = [];

        pending.resolve(msg.result);
      }
    } else {
      console.warn(`RPC unexpected message type: ${msg.type}`, msg);
    }
  },

  on(topic, handler) {
    if (!this.handlers.has(topic)) {
      this.handlers.set(topic, []);
    }
    this.handlers.get(topic).push(handler);
  },

  off(topic, handler) {
    const topicHandlers = this.handlers.get(topic);
    if (topicHandlers) {
      const index = topicHandlers.indexOf(handler);
      if (index > -1) {
        topicHandlers.splice(index, 1);
      }
    }
  },

  emitLocal(topic, data) {
    const topicHandlers = this.handlers.get(topic) || [];
    topicHandlers.forEach(handler => {
      try {
        handler(data);
      } catch (e) {
        console.error('Local event handler error:', e);
      }
    });
  }
};
