; PENPal Webviewtoo Rewrite\ui\rpc_dispatcher.ahk
; RPC Dispatcher for WebView2 web message communication

#Include ..\libs\JSON.ahk
#Include ..\libs\WebView2.ahk

class RpcDispatcher {
    static Context := {}

    ; Initialize the dispatcher with WebView2 instance and handlers map
    static Init(coreWebView2, handlers) {
        RpcDispatcher.coreWebView2 := coreWebView2
        RpcDispatcher.handlers := handlers
        return handlers
    }

    ; Handle incoming WebMessageReceived events
    static HandleMessage(wv, args) {
        try {
            startTime := A_TickCount
            ; args is a COM pointer, wrap it as WebMessageReceivedEventArgs
            eventArgs := WebView2.WebMessageReceivedEventArgs(args)
            jsonStr := eventArgs.WebMessageAsJson
            payload := JSON.parse(jsonStr)

            ; Ensure args exists
            if (!payload.Has("args"))
                payload["args"] := Map()

            argsObj := payload["args"]

            if !RpcDispatcher._ValidateRequest(payload)
                return RpcDispatcher._RespondError(payload.Has("id") ? payload["id"] : "", "E_ARGS", "Invalid request envelope")

            if (payload["type"] == "request") {
                id := payload["id"]
                namespace := payload["namespace"]
                method := payload["method"]
                version := payload["version"]

                ; Build full method key
                methodKey := namespace "." method

                if (!RpcDispatcher.handlers.Has(methodKey)) {
                    duration := A_TickCount - startTime
                    RpcDispatcher._LogRequest(id, namespace, method, duration, "E_NO_METHOD")
                    return RpcDispatcher._RespondError(id, "E_NO_METHOD", "Unknown method: " methodKey)
                }

                ; Call the handler with single args object
                handler := RpcDispatcher.handlers[methodKey]
                result := handler(argsObj)

                ; Log the request
                duration := A_TickCount - startTime
                status := (result.Has("ok") && result["ok"]) ? "success" : "error"
                RpcDispatcher._LogRequest(id, namespace, method, duration, status)

                ; Send response based on result
                if (result.Has("ok") && result["ok"]) {
                    if (method == "handshake") {
                        ; Special handshake response
                        RpcDispatcher._SendJson(Map("type", "handshake-response", "id", id, "result", result))
                    } else {
                        RpcDispatcher._RespondSuccess(id, result)
                    }
                } else {
                    ; Assume error structure in result
                    code := result.Has("error") && result["error"].Has("code") ? result["error"]["code"] : "E_UNKNOWN"
                    message := result.Has("error") && result["error"].Has("message") ? result["error"]["message"] : "Unknown error"
                    details := result.Has("error") && result["error"].Has("details") ? result["error"]["details"] : ""
                    RpcDispatcher._RespondError(id, code, message, details)
                }
            } else if (payload["type"] == "handshake-response") {
                ; Log handshake completion
                RpcDispatcher._LogEvent("handshake", "completed", A_TickCount - startTime)
            } else {
                ; Log unexpected message type
                RpcDispatcher._LogEvent("unknown", payload["type"], A_TickCount - startTime)
            }
        } catch as e {
            duration := A_TickCount - startTime
            ; Log error and send generic error response if possible
            RpcDispatcher._LogEvent("error", "HandleMessage: " e.Message, duration)
            try {
                if (IsSet(payload) && IsObject(payload) && payload.Has && payload.Has("id"))
                    RpcDispatcher._RespondError(payload["id"], "E_HOST", "Internal error: " e.Message)
            } catch {
            }
        }
    }

    ; Send JSON payload to WebView
    static _SendJson(payload) {
        try {
            jsonStr := JSON.stringify(payload)
            RpcDispatcher.coreWebView2.PostWebMessageAsJson(jsonStr)
        } catch as e {
            RpcDispatcher.Log("RPC _SendJson error: " e.Message)
        }
    }

    ; Send success response
    static _RespondSuccess(id, result) {
        RpcDispatcher._SendJson(Map("type", "response", "id", id, "result", result))
    }

    ; Send error response
    static _RespondError(id, code, message, details := "") {
        errorObj := Map("code", code, "message", message)
        if (details != "")
            errorObj["details"] := details
        RpcDispatcher._SendJson(Map("type", "response", "id", id, "error", errorObj))
    }

    ; Emit event to WebView (for AHK-initiated events)
    static _Emit(topic, data) {
        RpcDispatcher._SendJson(Map("type", "event", "topic", topic, "data", data))
    }

    ; Validate request envelope
    static _ValidateRequest(payload) {
        required := ["type", "id", "namespace", "method", "args", "version"]
        for key in required {
            if (!payload.Has(key))
                return false
        }
        if (payload["type"] != "request")
            return false
        return true
    }

    ; Logging helpers
    static _LogRequest(id, namespace, method, durationMs, status) {
        msg := Format("RPC REQUEST: id={}, ns={}, method={}, duration={}ms, status={}",
                     id, namespace, method, durationMs, status)
        RpcDispatcher._LogToHost(msg)
    }

    static _LogEvent(type, details, durationMs := 0) {
        msg := Format("RPC EVENT: type={}, details={}, duration={}ms",
                     type, details, durationMs)
        RpcDispatcher._LogToHost(msg)
    }

    static _LogToHost(msg) {
        ; Use the host's logging if available
        try {
            host := ""
            if (IsObject(RpcDispatcher.Context)) {
                ; Prefer dot-property access for plain objects
                try host := RpcDispatcher.Context.host
                catch {
                    ; Fallback: if map-like, try bracket indexing
                    try host := (RpcDispatcher.Context.Has && RpcDispatcher.Context.Has("host")) ? RpcDispatcher.Context["host"] : ""
                    catch {
                        host := ""
                    }
                }
            }
            if (IsSet(host) && IsObject(host) && HasMethod(host, "Log")) {
                host.Log("RPC: " msg)
                return
            }
        } catch {
        }
        ; Fallback to OutputDebug
        OutputDebug("RPC: " msg)
    }

    ; Legacy logging helper
    static Log(msg) {
        RpcDispatcher._LogToHost(msg)
    }
}
