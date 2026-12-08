# Source catalog generators

The bundled generic sources (Madara + MangaThemesia + ZeistManga + GigaViewer +
Keyoapp + MangaCatalog + Yiimanga + Mangahub + PizzaReader + GalleryAdults +
FoolSlide) are generated from local, gitignored `.data/` JSON. The generated
`.g.dart` files are **committed** — a commit ships the Dart, not the JSON.

> Every `lib/data/sources/catalog/*.g.dart` file says "do not edit by hand".
> Change the inputs or the generator, then regenerate.

## Commands

From the repo root:

```bash
# Regenerate all catalogs from current .data/ inputs.
python3 tool/catalog/gen_madara_catalog.py
python3 tool/catalog/gen_manga_themesia_catalog.py
python3 tool/catalog/gen_zeistmanga_catalog.py
python3 tool/catalog/gen_gigaviewer_catalog.py
python3 tool/catalog/gen_keyoapp_catalog.py
python3 tool/catalog/gen_mangacatalog_catalog.py
python3 tool/catalog/gen_yiimanga_catalog.py
python3 tool/catalog/gen_mangahub_catalog.py
python3 tool/catalog/gen_pizzareader_catalog.py
python3 tool/catalog/gen_galleryadults_catalog.py
python3 tool/catalog/gen_foolslide_catalog.py
python3 tool/catalog/gen_iken_catalog.py
python3 tool/catalog/gen_initmanga_catalog.py

# Refresh MangaCatalog's baked grid covers from the live detail pages, then
# regenerate (the cover file is committed, unlike the .data/ inputs).
python3 tool/catalog/fetch_mangacatalog_covers.py
python3 tool/catalog/gen_mangacatalog_catalog.py

# Verify the committed output matches the inputs (safe in CI / pre-commit).
python3 tool/catalog/gen_madara_catalog.py --check
python3 tool/catalog/gen_manga_themesia_catalog.py --check
python3 tool/catalog/gen_zeistmanga_catalog.py --check
python3 tool/catalog/gen_gigaviewer_catalog.py --check
python3 tool/catalog/gen_keyoapp_catalog.py --check
python3 tool/catalog/gen_mangacatalog_catalog.py --check
python3 tool/catalog/gen_yiimanga_catalog.py --check
python3 tool/catalog/gen_mangahub_catalog.py --check
python3 tool/catalog/gen_pizzareader_catalog.py --check
python3 tool/catalog/gen_galleryadults_catalog.py --check
python3 tool/catalog/gen_foolslide_catalog.py --check
python3 tool/catalog/gen_iken_catalog.py --check
python3 tool/catalog/gen_initmanga_catalog.py --check
```

Then, because the payload feeds the runtime source registry:

```bash
flutter test test/catalog_integrity_test.dart test/keyoapp_source_test.dart \
  test/mangacatalog_source_test.dart test/yiimanga_source_test.dart \
  test/mangahub_source_test.dart test/pizzareader_source_test.dart \
  test/foolslide_source_test.dart test/iken_source_test.dart test/initmanga_source_test.dart
flutter analyze
```

`catalog_common.py` holds the language-code table and host normalisation shared
by all of the generators. Teach a new language code there once.

## Inputs

All under `.data/` (local only, not in git), plus one committed cover file:

| File | Used by | Contents |
|---|---|---|
| `engines.json` | all generators | extension engines: `theme`, and `sources[]` with `id`, `language`, `homeUrl` |
| `sources_catalog.json` | all generators | keyed by bare host: `name`, `langs`, `icon`, `nsfw` |
| `madara_validation.json` | Madara only | per-host sweep result: `verdict`, `listingPath`, … |
| `mangacatalog_sources.json` | MangaCatalog only | per engine slug: `baseUrl` and the fixed `entries` (`title`, `path`) list |
| `tool/catalog/mangacatalog_covers.json` | MangaCatalog only | committed: per slug and path, the cover found on each detail page |

The `.data/` host key is the bare host (`example.com`), while `engines.json`
keeps the URL the extension actually talks to (which may include `www.` or a
path). `bare_host()` in `catalog_common.py` bridges the two.

## Adding a site

### MangaThemesia (one generic driver already exists)

1. Add a row to `sources_catalog.json` for the bare host: correct `name`,
   `langs`, `icon`, `nsfw`.
2. Add an engine to `engines.json` with `"theme": "mangathemesia"` and a source
   with the real `id`, `language` and `homeUrl`. **Only the engine's first source
   is emitted** — a multi-language engine with several sources still yields one
   row, so add a separate engine per language you want shipped.
3. Run `python3 tool/catalog/gen_manga_themesia_catalog.py`.
4. Confirm the new name resolves (the integrity test covers this), then rebuild.

No registry edit is needed: `sources_provider.dart` already spreads
`catalogMangaThemesiaSourceRows` into the defaults and resolves every generated
id/name. On a fresh install the row is enabled; existing installs keep their
saved order/flags and pick up new rows as enabled.

### ZeistManga (Blogger feeds, one generic driver)

1. Add the usual `sources_catalog.json` row and a `theme: zeistmanga` engine.
2. If the site publishes catalogue posts under a label other than `Series`, or
   needs a special reader-image selector, add an entry to `OVERRIDES` keyed by
   the lower-cased site name in `gen_zeistmanga_catalog.py`.
3. Run `python3 tool/catalog/gen_zeistmanga_catalog.py`. Dat-Gar Scan is
   intentionally skipped: it keeps its older hand-written source, which owns
   the source id used by existing favorites.

### GigaViewer (Japanese GraphQL viewer, one generic driver)

1. Add the usual `sources_catalog.json` row and a `theme: gigaviewer` engine.
2. Add a row to the committed `gigaviewer_sites.json`, keyed by bare host, with
   its `seriesListIds` and `filterOptions` from the upstream
   `keiyoushi/extensions-source` multisrc subclass. Sites that render their
   catalogue in HTML (Comic Border, Shonen Jump+) use `catalogMode` /
   `latestMode` instead of GraphQL ids; Zenon sets
   `unavailableWhenStatusNull`.
3. Run `python3 tool/catalog/gen_gigaviewer_catalog.py`.

### Keyoapp (two markup generations, one generic driver)

1. Add the usual `sources_catalog.json` row and a `theme: keyoapp` engine. Copy
   the engine's numeric source id verbatim — stored manga rows use it as their
   `sourceId`.
2. Add an entry to `OVERRIDES` in `gen_keyoapp_catalog.py`, keyed by bare host,
   for any markup difference: `variant: v2` for the HTMX "ru" theme,
   `layout: modern` for sites whose catalogue moved to `/search` and whose
   reader uses the Alpine `immersiveReader` JSON, `detailStyle` for detail-page
   selector variants, and `popularMode` / `popularStrategy` / `popularHeading` /
   `popularSelector` for home-page carousels that differ from the base theme.
3. Run `python3 tool/catalog/gen_keyoapp_catalog.py`. The parser has no host
   checks: every difference must be expressed in these config fields.
4. Add a small HTML/JSON fixture to `test/keyoapp_source_test.dart` when a new
   markup shape needs its own selector verification.

### MangaCatalog (single-franchise sites, one generic driver)

1. Add the usual `sources_catalog.json` row and a `theme: mangacatalog` engine,
   copying the numeric source id verbatim.
2. Add a row to `.data/mangacatalog_sources.json`, keyed by the engine slug
   (e.g. `readonepiecemangaonline`), with the site's `baseUrl` and every
   `(title, path)` pair from the upstream extension's `sourceList`. Paths are
   relative to the site root, e.g. `/manga/one-piece/`.
3. Add an entry to `OVERRIDES` in `gen_mangacatalog_catalog.py`, keyed by bare
   host, for markup differences: `detailStyle: card` / `tower`, `chapterStyle:
   column` / `table` / `tower`, `pageStyle: pages` / `lazy`, `titlePrefix` and
   `chapterLinkSelector`. The parser has no host checks.
4. If the new site's scans live on a hotlink-protected CDN, add that host to
   `lib/core/image_referer.dart` (the driver already sends its own site root as
   `Referer` to the reader).
5. Run `python3 tool/catalog/fetch_mangacatalog_covers.py` so the new titles get
   baked covers, then `python3 tool/catalog/gen_mangacatalog_catalog.py`.
6. Add a fixture to `test/mangacatalog_source_test.dart` for any new markup
   shape, including a new `detailStyle` if the cover selector changed. There is
   no latest feed: upstream's source list is the whole catalogue.

### Yiimanga (one multisrc driver, three detail generations)

1. Add the usual `sources_catalog.json` row and a `theme: yiimanga` engine,
   copying the numeric source id verbatim.
2. Add an entry to `OVERRIDES` in `gen_yiimanga_catalog.py`, keyed by bare host,
   for any upstream subclass override: `mangaPath`, `searchParam`,
   `popularPath`, `popularStyle: home` for a home-page carousel, `detailStyle`
   (`main-info` / `post-title` / `manga-detail`), `genrePath`, `genrePageStyle`
   and `genreMode`. The parser has no host checks.
3. Run `python3 tool/catalog/gen_yiimanga_catalog.py`. Genre labels are read
   from the site's own genre links at runtime; the Spanish sites instead use
   the fixed `spanishGenres` table from upstream.
4. Add a fixture to `test/yiimanga_source_test.dart` for any new markup shape,
   including a new detail or chapter generation.

### Mangahub (one multisrc driver, eleven English sites)

1. Add the usual `sources_catalog.json` row and a `theme: mangahub` engine,
   copying the numeric source id verbatim. Only the first 11 engines with that
   theme are bundled; the Madara and standalone Russian sites named "MangaHub"
   have different themes and ride their own drivers.
2. Add an entry to `OVERRIDES` in `gen_mangahub_catalog.py`, keyed by bare host,
   only if an upstream subclass overrides a path. The current subclasses only
   set `baseUrl`, `mangaSource` and a display name. `OVERRIDES` keeps
   `mangahub.io` under the unique display name `MangaHub.io`, because the app
   already has hand-written sources named MangaHub and Mangahub. The config
   still carries `mangaPath`, `chapterPath`, `popularPath`, `latestPath`,
   `searchPath`, `genrePath` and `searchParam` so the parser has no host checks.
3. Run `python3 tool/catalog/gen_mangahub_catalog.py`. The driver reads the
   live Bootstrap catalogue/detail/chapter HTML. Upstream later moved its own
   page-list fetch to a site GraphQL endpoint with AES page decryption; Yomou
   keeps the DOM path because the bundled sites still serve the scans as
   `<img>` tags in `#mangareader` and no crypto is needed today.
4. Add a fixture to `test/mangahub_source_test.dart` when a listing, detail,
   chapter or reader markup shape changes. Chapter rows may link to a sibling
   white-label domain; those absolute manga/chapter ids are preserved.

### FoolSlide (one multisrc driver, path-prefixed readers)

1. Add the usual `sources_catalog.json` row and a `theme: foolslide` engine,
   copying the numeric source id verbatim. The `FoolSlide Customizable`
   engine (a user-entered-URL source pointing at `127.0.0.1`) is skipped by
   the generator: there is no real site to bundle.
2. Add an entry to `OVERRIDES` in `gen_foolslide_catalog.py`, keyed by bare
   host, for any upstream subclass override: `urlModifier: /slide` for
   readers mounted under a sub-path, `adultGate: true` when the series and
   reader pages answer an "adult content notice" until they are POSTed
   `adult=true`, and the `popularSelector` / `searchSelector` /
   `chapterListSelector` / `detailTitleSelector` / `detailInfoSelector` /
   `detailThumbnailSelector` / `stripNumericChapterTitles` fields for markup
   differences (Juin Jutsu). The parser has no host checks.
3. Run `python3 tool/catalog/gen_foolslide_catalog.py`. Manga and chapter ids
   are absolute URLs; the adult gate is a form POST to the same URL, and
   search is a POST to `/search/` (page 1 only).
4. Add a fixture to `test/foolslide_source_test.dart` when a listing, detail,
   chapter or reader markup shape changes. If the site hotlink-protects its
   covers, add the host to `lib/core/image_referer.dart`.

### Iken (one Next.js JSON API driver)

1. Add the usual `sources_catalog.json` row and a `theme: iken` engine, copying
   the numeric source id verbatim.
2. Run `python3 tool/catalog/gen_iken_catalog.py`. No per-site overrides are
   needed: the API shape is shared (`/api/posts`, `/api/chapters`, reader HTML
   at `/series/{slug}/{chapterSlug}`).
3. Manga ids are stored as `slug|postId` so chapter lookups can hit
   `/api/chapters?postId=...` directly; full series URLs are also accepted.
4. Ken Scans and Renascans currently answer the API with a Cloudflare 403 to
   plain HTTP, so the source falls back to the hidden WebView when the direct
   fetch is challenged/empty. Add a fixture to `test/iken_source_test.dart`
   when the post/chapter/reader payload shape changes.

### Madara

1. Ensure the host has a `sources_catalog.json` row and a `theme: madara` engine
   whose source `homeUrl` matches the host.
2. In `madara_validation.json`, set the host's `verdict` to `ok` and give it the
   right `listingPath`. Only `ok` hosts are emitted; hosts in `SKIP_HOSTS` in
   `gen_madara_catalog.py` (already shipped as hand-written sources, or known
   broken on-device) are excluded.
3. Run `python3 tool/catalog/gen_madara_catalog.py`.

### Other engines

Sites with any other theme (`comiciviewer`, …) or no theme cannot ride these
drivers. They need a hand-written `MangaSource` class in `lib/data/sources/`,
plus cases in both `getSourceByName` and `getSourceBySourceId` and a row in
`SourcesNotifier.defaultSources` in `sources_provider.dart`.

## Gotchas

- `nsfw` in the JSON is a content-filter flag, **not** an enable switch. Runtime
  enable/disable is a preference keyed by source name.
- `getSourceByName` falls back to MangaDex for an unknown name, so a name
  mismatch in a generated row would silently show the wrong source. The
  integrity test asserts every generated name resolves to its own id.
- The generators are deterministic: regenerating with unchanged inputs produces
  a byte-identical file, so `--check` is a reliable guard.
