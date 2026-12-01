# Release Notes — Yomou 1.4.0

More source families, more launcher icon choices, and a fix for contradictory NSFW/source toggles.

## What's New

- **PizzaReader source family (10 sites)** — one config-driven JSON API parser now covers PizzaReader-backed catalogs, including catalog/detail/chapters/pages wiring, catalog generation, and integrity tests.
- **11 new launcher icon variants** — Aurora, Cyan, Deep Orange, Deep Red, Dreamy, Lime, Mint, Purple Glass, Sunset, Violet, and Yellow are available from the in-app icon picker.
- **Desktop handoff notes** — `docs/SOURCE_WORK_HANDOFF.md` documents where source work lives, guardrails, and how recent source families were implemented.

## Fixed

- **NSFW/source toggle coupling** — "Enable all manga sources" now turns off "Disable NSFW", and "Disable NSFW" turns off "Enable all manga sources", so the settings no longer contradict each other.
- **PizzaReader Cloudflare fallback** — plain HTTP 403/Cloudflare responses fall back to WebView and surface a captcha-required error when unresolved.

## Install

**Android**
Grab the APK from the GitHub Release assets, or build locally:
```bash
flutter build apk --release
```

**iOS (personal sideload only)**
1. From the repo's **Actions** tab, run the *Build iOS* workflow (or push to `main`).
2. Download `manga_reader_unsigned.ipa` from the run's artifacts.
3. Import it into **LiveContainer** (or sign & install with SideStore).

> The app pulls content from third-party sources — keep builds personal/dev-only.
