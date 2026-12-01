import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../ui/icons/heritage_icons.dart';

/// Desktop-like = native Linux/Windows/macOS, or the web on a desktop OS
/// (defaultTargetPlatform reflects the browser's OS on web).
bool get isDesktopLike => switch (defaultTargetPlatform) {
      TargetPlatform.linux || TargetPlatform.windows || TargetPlatform.macOS => true,
      _ => false,
    };

bool get _isMac => defaultTargetPlatform == TargetPlatform.macOS;

enum ActionGroup { navigate, zoom, open, view }

/// Everything the reader can do from the keyboard.
enum ReaderAction {
  nextPage(ActionGroup.navigate, HIcons.chevronLeft),
  prevPage(ActionGroup.navigate, HIcons.chevronRight),
  firstPage(ActionGroup.navigate, HIcons.book),
  lastPage(ActionGroup.navigate, HIcons.book),
  nextSurah(ActionGroup.navigate, HIcons.surahs),
  prevSurah(ActionGroup.navigate, HIcons.surahs),
  nextJuz(ActionGroup.navigate, HIcons.juz),
  prevJuz(ActionGroup.navigate, HIcons.juz),
  goToPage(ActionGroup.navigate, HIcons.goTo),

  zoomIn(ActionGroup.zoom, HIcons.zoomIn),
  zoomOut(ActionGroup.zoom, HIcons.zoomOut),
  zoomReset(ActionGroup.zoom, HIcons.zoomOut),
  toggleZoom(ActionGroup.zoom, HIcons.zoomIn),

  search(ActionGroup.open, HIcons.search),
  surahIndex(ActionGroup.open, HIcons.surahs),
  juzIndex(ActionGroup.open, HIcons.juz),
  pageIndex(ActionGroup.open, HIcons.pages),
  verseIndex(ActionGroup.open, HIcons.verses),
  toggleBookmark(ActionGroup.open, HIcons.bookmark),
  bookmarks(ActionGroup.open, HIcons.bookmarkFilled),
  pageLayout(ActionGroup.open, HIcons.pageLayout),
  cycleTheme(ActionGroup.open, HIcons.moon),
  menu(ActionGroup.open, HIcons.knot),
  help(ActionGroup.open, HIcons.keyboard),

  dualPage(ActionGroup.view, HIcons.dualPage),
  direction(ActionGroup.view, HIcons.vertical),
  scrollMode(ActionGroup.view, HIcons.scrollMode),
  toggleBorders(ActionGroup.view, HIcons.knot),
  toggleMargins(ActionGroup.view, HIcons.pages),
  toggleHeader(ActionGroup.view, HIcons.surahs),
  toggleFooter(ActionGroup.view, HIcons.verses);

  const ReaderAction(this.group, this.icon);
  final ActionGroup group;
  final HIcons icon;

  String label(AppLocalizations l) => switch (this) {
        nextPage => l.actNextPage,
        prevPage => l.actPrevPage,
        firstPage => l.actFirstPage,
        lastPage => l.actLastPage,
        nextSurah => l.actNextSurah,
        prevSurah => l.actPrevSurah,
        nextJuz => l.actNextJuz,
        prevJuz => l.actPrevJuz,
        goToPage => l.actGoToPage,
        zoomIn => l.actZoomIn,
        zoomOut => l.actZoomOut,
        zoomReset => l.actZoomReset,
        toggleZoom => l.actToggleZoom,
        search => l.navSearch,
        surahIndex => l.surahIndexTitle,
        juzIndex => l.juzIndexTitle,
        pageIndex => l.pageIndexTitle,
        verseIndex => l.verseIndexTitle,
        toggleBookmark => l.actToggleBookmark,
        bookmarks => l.bookmarksTitle,
        pageLayout => l.pageLayoutTitle,
        cycleTheme => l.actCycleTheme,
        menu => l.actMenu,
        help => l.shortcutsHelpTitle,
        dualPage => l.navDualPage.replaceAll('\n', ' '),
        direction => l.actDirection,
        scrollMode => l.actScrollMode,
        toggleBorders => l.layoutBorders,
        toggleMargins => l.layoutMargins,
        toggleHeader => l.layoutHeader,
        toggleFooter => l.layoutFooter,
      };
}

String groupLabel(ActionGroup g, AppLocalizations l) => switch (g) {
      ActionGroup.navigate => l.groupNavigate,
      ActionGroup.zoom => l.groupZoom,
      ActionGroup.open => l.groupOpen,
      ActionGroup.view => l.groupView,
    };

/// A key plus modifiers, or a typed character (for keys like "?" whose
/// physical key differs between keyboard layouts).
@immutable
class KeyCombo {
  const KeyCombo(this.key, {this.ctrl = false, this.shift = false, this.alt = false, this.meta = false})
      : char = null;
  const KeyCombo.char(String this.char)
      : key = null,
        ctrl = false,
        shift = false,
        alt = false,
        meta = false;

  /// Ctrl on Linux/Windows, ⌘ on macOS.
  factory KeyCombo.primary(LogicalKeyboardKey key, {bool shift = false}) =>
      KeyCombo(key, ctrl: !_isMac, meta: _isMac, shift: shift);

  final LogicalKeyboardKey? key;
  final String? char;
  final bool ctrl, shift, alt, meta;

  ShortcutActivator get activator => char != null
      ? CharacterActivator(char!)
      : SingleActivator(key!, control: ctrl, shift: shift, alt: alt, meta: meta);

  /// e.g. `c+s:0x66` or `ch:?`.
  String encode() {
    if (char != null) return 'ch:$char';
    final mods = [if (ctrl) 'c', if (shift) 's', if (alt) 'a', if (meta) 'm'].join('+');
    return '$mods:0x${key!.keyId.toRadixString(16)}';
  }

  static KeyCombo? decode(String s) {
    if (s.startsWith('ch:')) return s.length > 3 ? KeyCombo.char(s.substring(3)) : null;
    final i = s.lastIndexOf(':');
    if (i < 0) return null;
    final id = int.tryParse(s.substring(i + 1).replaceFirst('0x', ''), radix: 16);
    if (id == null) return null;
    final mods = s.substring(0, i).split('+');
    return KeyCombo(
      LogicalKeyboardKey.findKeyByKeyId(id) ?? LogicalKeyboardKey(id),
      ctrl: mods.contains('c'),
      shift: mods.contains('s'),
      alt: mods.contains('a'),
      meta: mods.contains('m'),
    );
  }

  /// Human-readable, e.g. "Ctrl+Shift+F" or "⌘⇧F" on macOS.
  String label() {
    if (char != null) return char!;
    final name = _keyName(key!);
    if (_isMac) {
      return '${ctrl ? '⌃' : ''}${alt ? '⌥' : ''}${shift ? '⇧' : ''}${meta ? '⌘' : ''}$name';
    }
    return [if (ctrl) 'Ctrl', if (alt) 'Alt', if (shift) 'Shift', if (meta) 'Super', name].join('+');
  }

  static String _keyName(LogicalKeyboardKey k) {
    const names = {
      0x00100000301: '↓', 0x00100000302: '←', 0x00100000303: '→', 0x00100000304: '↑',
      0x00000000020: 'Space',
    };
    final n = names[k.keyId];
    if (n != null) return n;
    final label = k.keyLabel;
    if (label.isEmpty) return k.debugName ?? '?';
    return label.length == 1 ? label.toUpperCase() : label;
  }

  @override
  bool operator ==(Object other) =>
      other is KeyCombo &&
      other.key == key &&
      other.char == char &&
      other.ctrl == ctrl &&
      other.shift == shift &&
      other.alt == alt &&
      other.meta == meta;

  @override
  int get hashCode => Object.hash(key, char, ctrl, shift, alt, meta);
}

typedef Bindings = Map<ReaderAction, List<KeyCombo>>;

/// Built-in bindings. Arrow keys always navigate; in a right-to-left mushaf
/// ← is the next page.
Bindings defaultBindings() {
  KeyCombo p(LogicalKeyboardKey key) => KeyCombo.primary(key);
  return {
    ReaderAction.nextPage: const [
      KeyCombo(LogicalKeyboardKey.arrowLeft),
      KeyCombo(LogicalKeyboardKey.arrowDown),
      KeyCombo(LogicalKeyboardKey.pageDown),
      KeyCombo(LogicalKeyboardKey.space),
    ],
    ReaderAction.prevPage: const [
      KeyCombo(LogicalKeyboardKey.arrowRight),
      KeyCombo(LogicalKeyboardKey.arrowUp),
      KeyCombo(LogicalKeyboardKey.pageUp),
      KeyCombo(LogicalKeyboardKey.space, shift: true),
    ],
    ReaderAction.firstPage: const [KeyCombo(LogicalKeyboardKey.home)],
    ReaderAction.lastPage: const [KeyCombo(LogicalKeyboardKey.end)],
    ReaderAction.nextSurah: const [KeyCombo(LogicalKeyboardKey.bracketRight)],
    ReaderAction.prevSurah: const [KeyCombo(LogicalKeyboardKey.bracketLeft)],
    ReaderAction.nextJuz: const [KeyCombo(LogicalKeyboardKey.pageDown, shift: true)],
    ReaderAction.prevJuz: const [KeyCombo(LogicalKeyboardKey.pageUp, shift: true)],
    ReaderAction.goToPage: [p(LogicalKeyboardKey.keyG)],
    ReaderAction.zoomIn: [p(LogicalKeyboardKey.equal), p(LogicalKeyboardKey.numpadAdd)],
    ReaderAction.zoomOut: [p(LogicalKeyboardKey.minus), p(LogicalKeyboardKey.numpadSubtract)],
    ReaderAction.zoomReset: [p(LogicalKeyboardKey.digit0), p(LogicalKeyboardKey.numpad0)],
    ReaderAction.toggleZoom: const [KeyCombo(LogicalKeyboardKey.keyZ)],
    ReaderAction.search: [p(LogicalKeyboardKey.keyF), const KeyCombo(LogicalKeyboardKey.slash)],
    ReaderAction.surahIndex: const [KeyCombo(LogicalKeyboardKey.keyS)],
    ReaderAction.juzIndex: const [KeyCombo(LogicalKeyboardKey.keyJ)],
    ReaderAction.pageIndex: const [KeyCombo(LogicalKeyboardKey.keyP)],
    ReaderAction.verseIndex: const [KeyCombo(LogicalKeyboardKey.keyV)],
    ReaderAction.toggleBookmark: const [KeyCombo(LogicalKeyboardKey.keyB)],
    ReaderAction.bookmarks: const [KeyCombo(LogicalKeyboardKey.keyB, shift: true)],
    ReaderAction.pageLayout: const [KeyCombo(LogicalKeyboardKey.keyL)],
    ReaderAction.cycleTheme: const [KeyCombo(LogicalKeyboardKey.keyT)],
    ReaderAction.menu: const [KeyCombo(LogicalKeyboardKey.keyM)],
    ReaderAction.help: const [KeyCombo.char('?'), KeyCombo(LogicalKeyboardKey.f1)],
    ReaderAction.dualPage: const [KeyCombo(LogicalKeyboardKey.keyD)],
    ReaderAction.direction: const [KeyCombo(LogicalKeyboardKey.keyH)],
    ReaderAction.scrollMode: const [KeyCombo(LogicalKeyboardKey.keyC)],
    for (final a in [
      ReaderAction.toggleBorders,
      ReaderAction.toggleMargins,
      ReaderAction.toggleHeader,
      ReaderAction.toggleFooter,
    ])
      a: const <KeyCombo>[],
  };
}

/// User overrides on top of [defaultBindings]. Only changed actions are
/// stored, so new defaults in later versions still reach the user.
class KeyBindings extends ChangeNotifier {
  KeyBindings({String? saved, required void Function(String) save}) : _save = save {
    if (saved != null) _load(saved);
  }

  static const maxPerAction = 4;

  final void Function(String) _save;
  final Bindings _defaults = defaultBindings();
  final Bindings _overrides = {};

  List<KeyCombo> of(ReaderAction a) => _overrides[a] ?? _defaults[a] ?? const [];
  bool isCustom(ReaderAction a) => _overrides.containsKey(a);

  /// First label for tooltips, e.g. "Ctrl+F".
  String? primaryLabel(ReaderAction a) {
    final b = of(a);
    return b.isEmpty ? null : b.first.label();
  }

  /// The action that already uses [combo], if any.
  ReaderAction? ownerOf(KeyCombo combo) {
    for (final a in ReaderAction.values) {
      if (of(a).contains(combo)) return a;
    }
    return null;
  }

  Map<ShortcutActivator, Intent> shortcuts(Intent Function(ReaderAction) intent) => {
        for (final a in ReaderAction.values)
          for (final c in of(a)) c.activator: intent(a),
      };

  /// Replaces [old] (or appends when null) with [combo] on [action], taking
  /// it away from any other action that used it.
  void assign(ReaderAction action, KeyCombo combo, {KeyCombo? old}) {
    final owner = ownerOf(combo);
    if (owner != null && owner != action) {
      _overrides[owner] = [...of(owner)]..remove(combo);
    }
    final list = [...of(action)];
    final i = old == null ? -1 : list.indexOf(old);
    if (list.contains(combo)) {
      if (i >= 0) list.removeAt(i);
    } else if (i >= 0) {
      list[i] = combo;
    } else {
      list.add(combo);
    }
    _overrides[action] = list.take(maxPerAction).toList();
    _commit();
  }

  void remove(ReaderAction action, KeyCombo combo) {
    _overrides[action] = [...of(action)]..remove(combo);
    _commit();
  }

  void resetAction(ReaderAction action) {
    _overrides.remove(action);
    _commit();
  }

  void resetAll() {
    _overrides.clear();
    _commit();
  }

  void _commit() {
    // Drop overrides that ended up equal to the default.
    _overrides.removeWhere((a, v) => listEquals(v, _defaults[a] ?? const []));
    _save(jsonEncode({
      for (final e in _overrides.entries) e.key.name: [for (final c in e.value) c.encode()],
    }));
    notifyListeners();
  }

  void _load(String saved) {
    try {
      final m = jsonDecode(saved) as Map<String, dynamic>;
      for (final e in m.entries) {
        final a = ReaderAction.values.asNameMap()[e.key];
        if (a == null) continue;
        _overrides[a] = [
          for (final s in (e.value as List).cast<String>()) ?KeyCombo.decode(s),
        ];
      }
    } catch (_) {
      _overrides.clear();
    }
  }
}

class ReaderIntent extends Intent {
  const ReaderIntent(this.action);
  final ReaderAction action;
}
