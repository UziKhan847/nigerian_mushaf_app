# Nigerian Mushaf

All 604 pages of the Nigerian mushaf, in the reading of Warsh and the Maghribi hand, for
Android, iOS, Linux, Windows and macOS. Built with Flutter. The website is a project of its
own, `nigerian_mushaf_web` (React), and shares this one's mushaf data and translations.

## What it does

- **Pages** drawn from one sprite atlas, sharp at any size, in two designs: *classic* (page
  number at the foot) and *top line* (sūrah, page and juz in one line above the text).
  Borders, margins, sūrah name and page number can each be hidden.
- **Reading** sideways or up and down, page by page or continuous, one page or two.
- **Zoom** with two fingers, a trackpad's pinch, or Ctrl and the wheel. There is no zoom mode.
- **Themes**: light with any page colour, dark, and black. Coloured marks keep their colour.
- **Search** in the mushaf's own Warsh text, typed with or without vowels and in everyday
  spelling; also `2:255`, a page number or a sūrah's name.
- **Index** of sūrahs, juz, pages and bookmarks. Reopens where you stopped.
- **Languages**: English, Arabic, French, Hausa, Igbo, Yoruba.
- **Keyboard shortcuts** on a computer, all changeable.

## Building

The fonts and mushaf data aren't in git: see [docs/building.md](docs/building.md). Then:

```bash
flutter pub get
flutter test
flutter run
```

## How it's laid out

| | |
|---|---|
| `lib/mushaf/render/` | the atlas and page data, and the painter: one `drawRawAtlas` a page |
| `lib/mushaf/reader.dart`, `zoom.dart` | layouts, turning, pinch and wheel |
| `lib/nav/` | the two bars and what they open |
| `lib/search/verse_search.dart` | finding verses however they're spelled |
| `lib/state/` | settings (`ValueNotifier`s that save themselves) and shortcuts |
| `lib/l10n/*.arb` | every word, in every language; `flutter gen-l10n` after a change |
| `tool/` | makes the mushaf data, the verses, the AppImage |
