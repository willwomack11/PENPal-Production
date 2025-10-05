# PENPal Cursor Rules (must follow)
- Visuals come ONLY from /src/styles/tokens.css and [data-theme] overrides in /src/styles/theme-packs.css.
- No hard-coded colors, px, shadows, radii, or timings in components.
- Themes are skins. They CANNOT change layout (box sizes, spacing, typography scale).
- UI never calls the host directly; use ask("domain.action", payload) only.
- UI state is ephemeral; persistence lives in domain stores. (UI may persist column widths under the approved key.)
- Use the primitives from "@/ui/primitives". Do not add ad-hoc CSS islands.
- Add/modify UI only if pixel-diff snapshots pass (±1 px tolerance).
- Bundle ≤2 MB; cold start ≤400 ms; Palette open ≤50 ms; no network requests at boot.
- If a change violates these, stop and request a decision instead of proceeding.
