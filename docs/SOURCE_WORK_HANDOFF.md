# Yomou Desktop Session Handoff

This file is for a desktop session picking up Yomou source/catalog work. It summarizes **where things are** and **how recent source families were implemented**. It is intentionally factual; verify against code before changing behavior.

## Repo / environment

- **Repo**: `/home/hlomatsimaxwell/Documents/Yomou`
- **Branch**: `main`
- **Package / launcher**: `com.hlomatsi.yomou` / `com.stunna.manga_reader.MainActivity`
- **Verification devices (Waydroid/Huawei)**: `192.168.240.112:5555`, `9WV7N18724005038` (check `adb devices -l`)
- **Build**: `JAVA_HOME="$HOME/development/jdk-17" $HOME/development/flutter/bin/flutter build apk --release`
- **Install**: `adb install -r <apk>` (never uninstall before install)
- **Temp verification builds**: may bump `pubspec.yaml` build number temporarily; **restore `pubspec.yaml` to `1.3.0+325` before finishing** unless explicitly making a release.
- **Keystore**: `/home/hlomatsimaxwell/Documents/Yomou-keys/yomou-release.jks` must never change. Do not commit `android/key.properties`, `android/key.properties.backup`, or keystores.
- **Read-only reference**: `/home/hlomatsimaxwell/Documents/Yomou-Desktop` (never edit).

## Guardrails

- Only cut a release when explicitly requested. No version bump/changelog release section/tag/GitHub Release/F-Droid publish unless explicitly asked.
- Ask before committing or pushing; no push unless explicitly requested.
- Generated catalogs are do-not-hand-edit; use committed generators + `--check`; do not commit `.data/` artifacts unless asked.
- Do not run blanket `dart format` on `lib/features/reader/screens/reader_screen.dart`.
- WebDAV + encrypted backup stay "Coming soon"; Comici/comiciviewer "leave it" (403s); skip-scan toggle stays toggle/default off/honored.
- Investigate/measure before changing.

## Recent committed source-family work (already on main history)

| Commit | Family | Notes |
|---|---|---|
| `a165aa8` | notification hang fix | Pre-source-family stability fix. |
| `57e90aa` | ANR/UI-isolate saturation fix | Pre-source-family stability fix. |
| `24e5d16` | Keyoapp | Generic config-driven family, 16 sites. |
| `cef95eb` | MangaCatalog | Generic family, 13 sites. |
| `e627038` | MangaCatalog covers | Baked covers into fixed-list grids. |
| `236b389` | Yiimanga | Generic config-driven family. |
| `64004e1` | Mangahub | Generic config-driven family, 11 sites. |

## PizzaReader (implemented in this session, to be committed)

**Pattern**: one config-driven generic JSON API source, similar to other catalog families.

### Files

- `lib/data/models/pizzareader_site_config.dart` - site config; `PizzareaderSiteConfig.apiFor` is idempotent for stored API-shaped ids to avoid double `/api/api/...` when resolving detail/chapter/page URLs.
- `lib/data/sources/pizzareader_source.dart` - `PizzareaderSource` implementation.
- `lib/data/sources/catalog/pizzareader_catalog.g.dart` - generated catalog (10 sites). **Do not hand-edit.**
- `tool/catalog/gen_pizzareader_catalog.py` - generator; supports `--check`.
- `lib/data/providers/sources_provider.dart` - PizzaReader catalog wiring/registration.
- `test/pizzareader_source_test.dart` - fixtures/fallback tests.
- `test/catalog_integrity_test.dart` - includes PizzaReader catalog checks.

### Behavior / endpoints

- `/api/comics` - page 1 only (full catalog, no real pagination).
- Latest = comics with `last_chapter.published_on` desc, take 10.
- Search = `/api/search/{query}`.
- Details = `/api/comics/{slug}`.
- Pages = `/api/read/...`.
- Plain HTTP 403/Cloudflare: falls back to WebView and surfaces `CaptchaRequiredException` if unresolved.

### Verification done

- Focused PizzaReader tests passed.
- Full `flutter test` passed (633 passed at time of implementation).
- `flutter analyze` had 42 pre-existing issues; no new PizzaReader issues reported.
- All catalog generators passed `--check`.
- Waydroid smoke (`adb install -r`, temp APK): **Blue Solo** loads catalog/detail/84 chapters/tags/status. **DDT Team** shows expected Cloudflare captcha gate ("Solve"/"Open in web browser"). Other PizzaReader sites not fully device-smoked.

### Known PizzaReader caveat

- DDT/Hasta PizzaReader sites can be Cloudflare-blocked to plain HTTP; browser solve may be required. This is expected behavior, not a code blocker.

## IconKitchen launcher icons (implemented in this session)

**Source assets**: `/home/hlomatsimaxwell/Downloads/new icons/` (IconKitchen exports). Variants: `aurora, cyan, deep_orange, deep_red, dreamy, lime, mint, purple_glass, sunset, violet, yellow`. Each export had `android/res/mipmap-*` variant-named files and `android/play_store_512.png`.

### Integration approach

- Copied exports into `icons/<variant>/`.
- Normalized Android resource names from `<variant>*` to `ic_launcher*` so `tool/sync_app_icons.sh` works.
- Copied `android/play_store_512.png` to `assets/app_icons/variant_<variant>.png` for the in-app picker.
- Ran `tool/sync_app_icons.sh` for new variants to generate Android mipmap resources.
- Added Dart enum ids/labels in `lib/core/app_icon/app_icon_service.dart`.
- Added Android alias mappings in `android/app/src/main/kotlin/com/stunna/manga_reader/MainActivity.kt` (`setAlias/getAlias`, component lists).
- Added `<activity-alias>` entries in `android/app/src/main/AndroidManifest.xml`.
- Updated `tool/sync_app_icons.sh` variant list.

### Files

- `icons/<variant>/...` - IconKitchen source exports (normalized).
- `assets/app_icons/variant_<variant>.png` - picker previews.
- `android/app/src/main/res/mipmap-*/ic_launcher_<variant>*` and `mipmap-anydpi-v26/ic_launcher_<variant>.xml` - generated/synced Android resources.
- `lib/core/app_icon/app_icon_service.dart`
- `android/app/src/main/kotlin/com/stunna/manga_reader/MainActivity.kt`
- `android/app/src/main/AndroidManifest.xml`
- `tool/sync_app_icons.sh`
- `lib/features/settings/screens/appearance_settings_screen.dart` uses `AppIconVariant.values` (no hardcoded list change needed beyond enum).

### Verification

- Built temp release APK `1.3.0+344` with JDK 17.
- `adb install -r` succeeded on Waydroid and Huawei.
- `pubspec.yaml` restored to `1.3.0+325`.

## Remaining sources checklist / where to look

- **Checklist**: `/home/hlomatsimaxwell/Documents/Obsidian Vault/Yomou/Remaining Sources Checklist.md`
- **Engine data**: `.data/engines.json` (local artifact; do not commit unless asked).
- **Catalog generators**: `tool/catalog/gen_*_catalog.py`; generated catalogs under `lib/data/sources/catalog/*.g.dart`.

As of checklist state before this session: 965 todo engines across 60 themes; 119 already covered. Best return first: **pizzareader 10** (now implemented), **galleryadults 9 engines / 53 sources**, **foolslide 8**, **iken 8**, **initmanga 8**. **comiciviewer 27** parked (HTTP 403 / no live response to develop against).

After PizzaReader lands, update the Obsidian checklist accordingly (mark pizzareader covered, adjust counts/generated date) if that is part of the requested workflow.

## How to work on a new source family

1. **Inspect before changing**: identify engine/theme, sample live responses, confirm URL patterns and blockers (Cloudflare/403). Use Waydroid for realistic verification when needed.
2. **Prefer generic config-driven family** when multiple sites share API/HTML shape. Add:
   - site config model under `lib/data/models/*_site_config.dart` if needed;
   - source implementation under `lib/data/sources/*_source.dart`;
   - generator under `tool/catalog/gen_*_catalog.py` with `--check`;
   - generated catalog under `lib/data/sources/catalog/*_catalog.g.dart`;
   - provider/registry wiring in `lib/data/providers/sources_provider.dart` and any source registry/index files used by the project;
   - tests in `test/*_source_test.dart` and update `test/catalog_integrity_test.dart`.
3. **Run checks**: focused tests, `flutter test`, `flutter analyze`, generator `--check` for affected catalogs/all catalogs as appropriate.
4. **Device smoke**: build temp APK, `adb install -r` on Waydroid/Huawei as available, smoke catalog/detail/chapters/pages; capture screenshots via `adb shell screencap -p /sdcard/...` + `adb pull`.
5. **Restore version**: set `pubspec.yaml` back to `1.3.0+325` unless explicitly releasing.
6. **Commit carefully**: stage only intended files; ask before commit/push. Never commit secrets/keystores.

## Pending / not done

- Actual backup import missing-title scan reproduction remains pending (no `.tachibk` backup file found on Waydroid).
- DDT/Hasta PizzaReader Cloudflare captcha gate is expected; not fully device-smoked beyond gate.
- Full device smoke for all new icon variants can be done in Appearance settings after install.
