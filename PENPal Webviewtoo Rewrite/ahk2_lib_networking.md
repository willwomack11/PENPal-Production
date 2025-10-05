# ahk2_lib – Networking-related Modules (with links & explanations)

This doc lists the AutoHotkey v2 libraries in **thqby/ahk2_lib** that are related to networking (including HTTP/WebSocket clients & servers), low-level sockets, utilities like **ping**, URL helpers, and the requested **file/directory watcher**. Each entry links directly to the file in the GitHub repo and includes a short explanation.

---

## Servers

- **HttpServer.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/HttpServer.ahk>  
  Lightweight HTTP server you can embed in AHK scripts. Define routes/handlers, set headers, and serve dynamic or static content. Often used as a base for WebSocket upgrades.

- **HttpServer.WebSocket.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/HttpServer.WebSocket.ahk>  
  Adds WebSocket upgrade and session handling on top of `HttpServer`, so the same script can accept real-time connections.

- **WebSockets.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/WebSockets.ahk>  
  Server-side utilities/helpers for WebSockets that pair well with `HttpServer` (or can be used standalone for simple WS handling).

## Clients

- **Socket.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/Socket.ahk>  
  TCP socket classes with async-style events (connect/read/write/error). Good for building custom binary or text protocols.

- **WebSocket.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/WebSocket.ahk>  
  WebSocket **client**: handles the handshake, send/receive frames, ping/pong, etc., so you can talk to WS servers from AHK.

- **ws-min.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/ws-min.ahk>  
  Minimalist WebSocket client with a smaller surface area when you only need the basics.

- **WinHttpRequest.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/WinHttpRequest.ahk>  
  HTTP(S) client wrapper around `WinHttp.WinHttpRequest.*`. Supports methods, headers, cookies, proxies, and SSL options.

- **DownloadAsync.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/DownloadAsync.ahk>  
  Asynchronous HTTP downloader (progress callbacks/events) built on WinHTTP—useful for fetching large files or doing non-blocking downloads.

- **SMTPClient.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/SMTPClient.ahk>  
  Simple SMTP client: connect to a mail server, authenticate, and send emails directly from AHK.

## Networking utilities

- **ping.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/ping.ahk>  
  ICMP echo request/reply (reachability and latency) implementation to test hosts.

- **GetIPAddresses.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/GetIPAddresses.ahk>  
  Enumerate local network adapters and IP addresses using Windows IP Helper APIs.

- **TLSAuth.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/TLSAuth.ahk>  
  TLS/SSL client‑auth helpers (certificate selection & flags). Combine with HTTPS/WebSockets over TLS when mutual auth is needed.

- **UrlEncode.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/UrlEncode.ahk>  
  Percent‑encode/decode utilities for URLs and query strings (handy for building HTTP requests).

## File & directory watching (included per request)

- **DirectoryWatcher.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/DirectoryWatcher.ahk>  
  Watches folders using `ReadDirectoryChangesW`, raising events for create/modify/rename/delete. Useful for sync pipelines or reacting to file drops.

## Network‑adjacent (uses DevTools protocol/WebSockets)

- **Chrome.ahk** — <https://github.com/thqby/ahk2_lib/blob/master/Chrome.ahk>  
  Automates Chromium/Chrome via the DevTools Protocol (connects over a WebSocket). Good for web testing or driving browser tasks.

---

## How these pieces fit together (one mental model)

- **Clients**: Use `WinHttpRequest.ahk` for straightforward HTTP(S) calls (REST APIs, downloads). If you need real‑time, use `WebSocket.ahk` / `ws-min.ahk` to connect to WS endpoints. For custom protocols, start from `Socket.ahk` and design your own framing.
- **Servers**: Spin up `HttpServer.ahk` to serve HTTP endpoints; add `HttpServer.WebSocket.ahk` when you need bi‑directional real‑time channels to the same script. `WebSockets.ahk` provides server‑side helpers for WS handling.
- **Utilities**: `ping.ahk` helps preflight connectivity; `GetIPAddresses.ahk` is useful for binding/diagnostics; `TLSAuth.ahk` covers mutual‑TLS scenarios; `UrlEncode.ahk` helps construct safe query strings.
- **File events**: `DirectoryWatcher.ahk` lets you react to local file system changes—e.g., watch a folder, then upload new files via `WinHttpRequest.ahk` or broadcast events over WebSocket to connected clients.
- **Browser automation**: `Chrome.ahk` can serve as a headless/controlled browser for scraping or testing; you can coordinate it with your local server (HttpServer + WS) for two‑way messaging.

> Typical stack example: **DirectoryWatcher** detects a new file → your script parses it → **WinHttpRequest** uploads metadata to a REST API → your **HttpServer** broadcasts a status update to the dashboard over **WebSockets** → clients connected with **WebSocket.ahk** update instantly; **ping** is used periodically to verify remote host availability.

---

*Repo root:* <https://github.com/thqby/ahk2_lib>
