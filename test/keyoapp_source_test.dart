import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yomou/data/models/keyoapp_site_config.dart';
import 'package:yomou/data/sources/keyoapp_source.dart';

/// The generic Keyoapp driver spans two markup generations and several
/// per-site overrides. These fixtures pin the parser shapes without touching
/// the network, using trimmed snippets from the live pages.
void main() {
  const modernConfig = KeyoappSiteConfig(
    id: 'artlapsa-test',
    name: 'Art Lapsa',
    baseUrl: 'https://artlapsa.com',
    layout: 'modern',
    detailStyle: 'modern',
    popularMode: 'search',
  );
  const legacyConfig = KeyoappSiteConfig(
    id: 'eris-test',
    name: 'Eris Scans',
    baseUrl: 'https://erisscans.com',
    detailStyle: 'eris',
  );
  const timelessConfig = KeyoappSiteConfig(
    id: 'timeless-test',
    name: 'TimelessToons',
    baseUrl: 'https://timelesstoons.org',
    popularStrategy: 'headingNext',
    popularHeading: 'Trending',
    popularHeadingTag: 'h2',
    popularSelector: '.group',
    latestSelector: 'div.grid > div.group.latest-poster',
  );
  const writersConfig = KeyoappSiteConfig(
    id: 'writers-test',
    name: 'Writer Scans',
    baseUrl: 'https://writerscans.com',
    popularStrategy: 'headingNext',
    popularHeading: 'Trending',
  );
  const v2Config = KeyoappSiteConfig(
    id: 'asmo-test',
    name: 'Asmodeus Scans',
    baseUrl: 'https://asmotoon.com',
    variant: 'v2',
  );

  group('v1 listings', () {
    test('modern search reads wire:key cards and skips novels', () {
      final source = KeyoappSource(modernConfig);
      final html = '''
        <main id="main-content">
          <div wire:key="serie-1">
            <a href="https://artlapsa.com/series/one" title="One">
              <img alt="One cover" src="https://cdn.artlapsa.com/one.jpg">
            </a>
          </div>
          <div wire:key="serie-2" data-type="novel">
            <a href="/series/two" title="Novel Two">
              <img alt="Novel Two cover" src="/two.jpg">
            </a>
          </div>
        </main>
      ''';

      final rows = source.parseV1Search(html, query: 'One');

      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://artlapsa.com/series/one');
      expect(rows.single.title, 'One');
      expect(rows.single.coverUrl, 'https://cdn.artlapsa.com/one.jpg');
      expect(rows.single.sourceId, modernConfig.id);
    });

    test('legacy search filters the single response locally', () {
      final source = KeyoappSource(legacyConfig);
      final html = '''
        <div id="searched_series_page">
          <button title="Alpha" tags='["Action","Romance"]'
                  data-type="manhwa" data-status="ongoing">
            <a href="/series/alpha" title="Alpha"></a>
            <div style="background-image:url(https://cdn.meowing.org/alpha.avif?w=250)"></div>
          </button>
          <button title="Beta" tags='["Action"]'
                  data-type="manhua" data-status="completed">
            <a href="/series/beta" title="Beta"></a>
          </button>
        </div>
      ''';

      final rows = source.parseV1Search(
        html,
        query: 'Alpha',
        genres: const ['Action'],
        status: 'ongoing',
        type: 'manhwa',
      );

      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://erisscans.com/series/alpha');
      expect(rows.single.coverUrl, 'https://cdn.meowing.org/alpha.avif?w=250');
    });

    test('heading-based popular selector reads the Trending carousel', () {
      final source = KeyoappSource(timelessConfig);
      final html = '''
        <div><h2>Trending</h2></div>
        <div>
          <a class="group" href="/series/a" title="A">
            <img alt="A cover" src="/a.jpg">
          </a>
        </div>
      ''';

      final rows = source.parsePopular(html);

      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://timelesstoons.org/series/a');
      expect(rows.single.coverUrl, 'https://timelesstoons.org/a.jpg');
    });

    test('modern sites trust server-side search filtering', () {
      final html = '''
        <div wire:key="serie-1">
          <a href="/series/a" title="A"><img alt="A cover" src="/a.jpg"></a>
        </div>
      ''';
      final legacyHtml = '''
        <div id="searched_series_page">
          <button title="A"><a href="/series/a" title="A"></a></button>
        </div>
      ''';
      expect(KeyoappSource(modernConfig).parseV1Search(html, query: 'zzz'),
          hasLength(1));
      expect(KeyoappSource(legacyConfig).parseV1Search(legacyHtml, query: 'zzz'),
          isEmpty);
    });

    test('latest updates honour the configured card selector', () {
      final source = KeyoappSource(timelessConfig);
      final html = '''
        <div class="grid">
          <div class="group latest-poster">
            <a href="/series/a" title="A"></a>
          </div>
          <div class="group unrelated"><a href="/series/b" title="B"></a></div>
        </div>
      ''';

      final rows = source.parseLatest(html);

      expect(rows, hasLength(1));
      expect(rows.single.title, 'A');
    });

    test('current h2 heading with button cards is a popular section too', () {
      final source = KeyoappSource(writersConfig);
      final html = '''
        <div class="grid">
          <div class="flex justify-between"><h2>Trending</h2><div></div></div>
          <div class="overflow-x-scroll">
            <div class="grid">
              <button class="group" title="Classmate">
                <a href="/series/classmate/" title="Classmate"></a>
              </button>
            </div>
          </div>
        </div>
      ''';

      final rows = source.parsePopular(html);

      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://writerscans.com/series/classmate/');
    });
  });

  group('v2 listings and chapters', () {
    test('AJAX search parses the HTML fragment from JSON', () {
      final source = KeyoappSource(v2Config);
      final body = jsonEncode({
        'html': '<a class="group" href="/the-title"><h2>The Title</h2>'
            '<img data-src="https://cdn.meowing.org/x.avif"></a>',
        'has_more': false,
      });

      final rows = source.parseV2Search(body);

      expect(rows, hasLength(1));
      expect(rows.single.id, 'https://asmotoon.com/the-title');
      expect(rows.single.title, 'The Title');
      expect(rows.single.coverUrl, 'https://cdn.meowing.org/x.avif');
    });

    test('latest fragment parses ru-card rows', () {
      final source = KeyoappSource(v2Config);
      final html = '''
        <article class="ru-card">
          <h2 class="ru-title"><a href="/the-title">The Title</a></h2>
          <img class="ru-cover-img" data-src="/cover.jpg">
        </article>
      ''';

      final rows = source.parseLatest(html);

      expect(rows, hasLength(1));
      expect(rows.single.title, 'The Title');
      expect(rows.single.coverUrl, 'https://asmotoon.com/cover.jpg');
    });

    test('cards take their title from h2, not badges in the anchor', () {
      final source = KeyoappSource(v2Config);
      final body = jsonEncode({
        'html': '<a class="group" href="/tasty-tester" data-type="manhwa">'
            '<img data-src="https://cdn.meowing.org/x.avif">'
            '<span>Completed</span>'
            '<h2>Tasty Tester</h2></a>',
      });

      final rows = source.parseV2Search(body);

      expect(rows, hasLength(1));
      expect(rows.single.title, 'Tasty Tester');
    });
  });

  group('metadata and dates', () {
    test('V2 status comes from the labelled sibling', () {
      final source = KeyoappSource(v2Config);
      final html = '''
        <h1>The Title</h1>
        <div class="flex-1">
          <div class="text-xs">Status</div>
          <div><span class="text-sm">Ongoing</span></div>
        </div>
      ''';

      expect(source.parseDetails(html, '/the-title').status, 'ongoing');
    });

    test('span labels are not confused with their wrapper divs', () {
      final source = KeyoappSource(legacyConfig);
      final html = '''
        <h1>The Title</h1>
        <div class="grid gap-2">
          <div class="font-medium"><span>Author</span></div>
          <div>Chapa / Geumdan</div>
        </div>
        <div class="grid gap-2">
          <div class="font-medium"><span>Artist</span></div>
          <div>Demon Lord</div>
        </div>
        <div class="grid gap-2">
          <div class="font-medium"><span>Status</span></div>
          <div>ongoing</div>
        </div>
        <div class="grid gap-2">
          <div class="font-medium"><span>Series Type</span></div>
          <div>manhwa</div>
        </div>
      ''';

      final details = source.parseDetails(html, '/series/a');

      expect(details.author, 'Chapa / Geumdan');
      expect(details.status, 'ongoing');
      expect(details.tags, contains('Manhwa'));
    });

    test('chapter dates skip coin prices and use the relative date', () {
      final source = KeyoappSource(legacyConfig);
      final html = '''
        <div id="chapters">
          <a href="/chapter/1" d="19 hours ago" title="Chapter 1">
            <div class="text-xs uppercase"><span>100</span></div>
            <span class="text-sm">Chapter 1</span>
            <div class="text-xs text-white/50 w-fit">19 hours ago</div>
          </a>
        </div>
      ''';

      final chapters = source.parseV1Chapters(html);

      expect(chapters, hasLength(1));
      expect(chapters.single.releaseDate, isNotNull);
      expect(chapters.single.releaseDate, isNot(startsWith('1970')));
    });
  });

  group('v2 chapters fixture', () {
    test('chapter rows keep locked labels and parse their dates', () {
      final source = KeyoappSource(v2Config);
      final body = jsonEncode({
        'rows_html': '''
          <a class="chapter-row" href="/the-title-chapter-2"
             data-ch-locked="0" data-ch-label="Chapter 2"
             data-ch-date="1795464609">
            <span class="ch-date-row"><span></span><span>Aug 23, 2026</span></span>
          </a>
          <a class="chapter-row" href="/the-title-chapter-1"
             data-ch-locked="1" data-ch-label="Chapter 1"
             data-ch-date="1795464609"></a>
        ''',
      });

      final chapters = source.parseV2Chapters(body);

      expect(chapters, hasLength(2));
      expect(chapters.first.title, 'Chapter 2');
      expect(chapters.first.chapterNumber, '2');
      expect(chapters.first.releaseDate, isNotNull);
      expect(chapters.last.title, startsWith('🔒'));
    });
  });

  group('details and reader', () {
    test('modern details read labels, status link and genre links', () {
      final source = KeyoappSource(modernConfig);
      final html = '''
        <meta property="og:image" content="https://cdn.artlapsa.com/cover.jpg">
        <h1>Apparently a Military Lady</h1>
        <div>
          <a aria-label="Status" href="/search?status=completed">Completed</a>
          <a aria-label="Type" href="/search?type=manga">Manga</a>
          <a href="/genres/action">Action,</a>
          <a href="/genres/isekai">Isekai</a>
        </div>
        <dt>Author</dt><dd>Umi Mizu</dd>
        <div id="expand_content"><p>A synopsis.</p></div>
      ''';

      final details = source.parseDetails(html, '/series/one');

      expect(details.title, 'Apparently a Military Lady');
      expect(details.coverUrl, 'https://cdn.artlapsa.com/cover.jpg');
      expect(details.author, 'Umi Mizu');
      expect(details.status, 'completed');
      expect(details.tags, contains('Action'));
      expect(details.tags, contains('Isekai'));
      expect(details.description, contains('A synopsis.'));
    });

    test('v2 details fall back to the by-line and status kicker', () {
      final source = KeyoappSource(v2Config);
      final html = '''
        <meta property="og:image" content="/cover.jpg">
        <h1>The Title</h1>
        <div id="series-desc">A description.</div>
        <a href="/?browse&tag=Action">Action</a>
        <p class="l2-by">By Nana Mikoshiba, Meguru Kyou</p>
        <p class="l2-kicker">Completed series</p>
      ''';

      final details = source.parseDetails(html, '/the-title');

      expect(details.author, 'Nana Mikoshiba');
      expect(details.status, 'completed');
      expect(details.tags, contains('Action'));
      expect(details.coverUrl, 'https://asmotoon.com/cover.jpg');
    });

    test('immersiveReader JSON yields modern page URLs', () {
      final source = KeyoappSource(modernConfig);
      final pages = jsonEncode([
        {'path': 'https://cdn.artlapsa.com/chapter/001.jpg'},
        {'path': 'https://cdn.artlapsa.com/chapter/002.jpg'},
      ]);
      // Live pages keep the JS payload inside single quotes with \u0022 in
      // place of quotation marks, so the HTML attribute never contains a raw
      // double quote. The parser decodes those escapes before jsonDecode.
      final js = pages.replaceAll('"', r'\u0022');
      final html =
          '<div x-data="immersiveReader({ pages: JSON.parse(\'$js\') })"></div>';

      expect(
        source.parsePageImages(html),
        [
          'https://cdn.artlapsa.com/chapter/001.jpg',
          'https://cdn.artlapsa.com/chapter/002.jpg',
        ],
      );
    });

    test('legacy reader builds image URLs from the CDN host and uid', () {
      final source = KeyoappSource(legacyConfig);
      final html = r'''
        <script>let realUrl = `https://cdn.meowing.org/uploads/${uid}`;</script>
        <div id="pages">
          <img count="0" uid="abc123" src="/assets/images/placeholder.svg">
          <img count="1" uid="def456" src="/assets/images/placeholder.svg">
        </div>
      ''';

      expect(
        source.parsePageImages(html),
        [
          'https://cdn.meowing.org/uploads/abc123',
          'https://cdn.meowing.org/uploads/def456',
        ],
      );
    });
  });
}
