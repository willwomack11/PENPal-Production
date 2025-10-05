# PENPal Host-Object RPC System

This document describes the RPC (Remote Procedure Call) system for communication between the PENPal UI (JavaScript) and backend (AutoHotkey). The system uses WebView2 web messages for bidirectional communication, with a schema-driven envelope format.

## Envelope Format

All messages are JSON objects sent via `window.chrome.webview.postMessage()` (JS→AHK) and `PostWebMessageAsJson()` (AHK→JS).

### Request (JS → AHK)
```json
{
  "type": "request",
  "id": "unique-string-id",
  "namespace": "kbas",
  "method": "list",
  "args": [],
  "version": 1
}
```

### Response Success (AHK → JS)
```json
{
  "type": "response",
  "id": "matching-request-id",
  "result": {
    "ok": true,
    "data": [...]
  }
}
```

### Response Error (AHK → JS)
```json
{
  "type": "response",
  "id": "matching-request-id",
  "error": {
    "code": "E_DB",
    "message": "Database not available",
    "details": "optional additional info"
  }
}
```

### Event (AHK → JS)
```json
{
  "type": "event",
  "topic": "kbas.changed",
  "data": {}
}
```

## Events

Events are one-way messages from AHK to JS, typically used for UI updates and notifications.

### Emitting Events from AHK

Use `RpcDispatcher._Emit(topic, data)` to send events:

```ahk
; After database changes
RpcDispatcher._Emit("kbas.changed", Map())

; With data payload
RpcDispatcher._Emit("stats.updated", Map("total", 42))

; UI notifications
RpcDispatcher._Emit("ui.showAddKBA", Map("trigger", "test"))
```

### Subscribing to Events in JS

Use `rpc.on(topic, handler)` to listen for events:

```javascript
// Subscribe to data changes
rpc.on('kbas.changed', () => {
  console.log('KBAs were modified, refreshing list...');
  loadKBAs();
});

// Subscribe to UI events
rpc.on('ui.showAddKBA', (data) => {
  showAddKBADialog(data);
});

// Multiple handlers per topic are supported
rpc.on('stats.updated', updateStatsDisplay);
rpc.on('stats.updated', logStatsChange);
```

### Removing Event Listeners

```javascript
// Remove specific handler
rpc.off('kbas.changed', myHandler);

// Remove all handlers for a topic (not currently supported)
```

## Timeouts

- Default request timeout: 5 seconds (configurable via `rpc.init({ timeoutMs: 10000 })`)
- Timeouts apply to individual requests, not the entire session
- Timed-out requests are automatically rejected with `Error('RPC timeout: namespace.method')`
- The JS client logs timeout warnings to console with request details
- AHK side logs request duration and status for observability
- No automatic retries - applications should implement their own retry logic if needed

## Versioning Rules

- Schema version starts at 1 and increments with breaking changes
- Backward-compatible changes (new optional args, new methods) increment minor version
- Breaking changes (removed methods, changed arg types) increment major version
- Clients must specify the schema version they expect in requests
- Servers validate version compatibility and respond with error if incompatible

## Adding New Methods

1. Add method to `rpc/schema.json` under `methods` with args and result shapes
2. Implement handler in AHK (e.g., in UIHost class)
3. Add routing in AHK message dispatcher
4. Update JS client if needed
5. Test with both success and error cases
6. Update documentation

## Error Codes

Standard error codes are defined in `schema.json`:

- `E_DB`: Database unavailable
- `E_ARGS`: Invalid arguments
- `E_NO_METHOD`: Method not found
- `E_PARSE`: JSON parsing failed
- `E_HOST`: Host execution error
- `E_DIAG`: Diagnostics failure

Custom error codes should follow the pattern `NAMESPACE_CODE` (e.g., `KBAS_DUPLICATE_TRIGGER`).

## Implementation Notes

- All responses follow the `{ok, data?, error?}` envelope for consistency
- Events are fire-and-forget, no responses expected
- Message IDs should be unique (e.g., UUID or incrementing counter)
- Schema validation is recommended in development mode
- Logging all envelopes aids debugging
