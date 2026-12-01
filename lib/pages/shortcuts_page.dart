import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../state/shortcuts.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';

/// Lists every keyboard action and lets the user change its keys.
class ShortcutsPage extends StatelessWidget {
  const ShortcutsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kb = context.settings.keyBindings;
    return HeritageScaffold(
      title: l.shortcutsTitle,
      body: ListenableBuilder(
        listenable: kb,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Row(children: [
              Expanded(
                child: Text(l.shortcutsIntro,
                    style: TextStyle(
                        fontSize: 13.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ),
              const SizedBox(width: 12),
              OutlinedButton(onPressed: kb.resetAll, child: Text(l.shortcutsResetAll)),
            ]),
            const SizedBox(height: 12),
            for (final g in ActionGroup.values) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
                child: Text(groupLabel(g, l),
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary)),
              ),
              Card(
                child: Column(children: [
                  for (final a in ReaderAction.values.where((a) => a.group == g))
                    _ActionRow(action: a, bindings: kb),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.action, required this.bindings});
  final ReaderAction action;
  final KeyBindings bindings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final keys = bindings.of(action);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        HIcon(action.icon, size: 20, color: cs.tertiary),
        const SizedBox(width: 14),
        Expanded(child: Text(action.label(l), style: const TextStyle(fontSize: 14.5))),
        Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.end, children: [
          for (final k in keys)
            KeyChip(
              combo: k,
              onTap: () => _record(context, old: k),
              onRemove: () => bindings.remove(action, k),
            ),
          if (keys.length < KeyBindings.maxPerAction)
            ActionChip(
              avatar: const HIcon(HIcons.keyboard, size: 16),
              label: Text(l.shortcutsAdd),
              onPressed: () => _record(context),
            ),
        ]),
        SizedBox(
          width: 40,
          child: bindings.isCustom(action)
              ? IconButton(
                  tooltip: l.shortcutsReset,
                  icon: HIcon(HIcons.back, size: 18, color: cs.onSurfaceVariant),
                  onPressed: () => bindings.resetAction(action),
                )
              : null,
        ),
      ]),
    );
  }

  Future<void> _record(BuildContext context, {KeyCombo? old}) async {
    final l = AppLocalizations.of(context);
    final combo = await showDialog<KeyCombo>(
      context: context,
      builder: (_) => _RecordDialog(action: action),
    );
    if (combo == null || !context.mounted) return;
    final owner = bindings.ownerOf(combo);
    if (owner != null && owner != action) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(combo.label()),
          content: Text(l.shortcutsConflict(owner.label(l), action.label(l))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true), child: Text(l.shortcutsReplace)),
          ],
        ),
      );
      if (ok != true) return;
    }
    bindings.assign(action, combo, old: old);
  }
}

/// A keycap-style chip showing a key combination.
class KeyChip extends StatelessWidget {
  const KeyChip({super.key, required this.combo, this.onTap, this.onRemove});
  final KeyCombo combo;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, 5, onRemove == null ? 10 : 4, 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(combo.label(),
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, fontFamily: 'monospace')),
            if (onRemove != null)
              InkResponse(
                radius: 14,
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: HIcon(HIcons.close, size: 14, color: cs.onSurfaceVariant),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Captures the next key combination. Esc cancels; pure modifier presses
/// are ignored.
class _RecordDialog extends StatefulWidget {
  const _RecordDialog({required this.action});
  final ReaderAction action;
  @override
  State<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<_RecordDialog> {
  final _focus = FocusNode();

  static final _modifiers = {
    LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.controlRight,
    LogicalKeyboardKey.shiftLeft, LogicalKeyboardKey.shiftRight,
    LogicalKeyboardKey.altLeft, LogicalKeyboardKey.altRight,
    LogicalKeyboardKey.metaLeft, LogicalKeyboardKey.metaRight,
    LogicalKeyboardKey.control, LogicalKeyboardKey.shift,
    LogicalKeyboardKey.alt, LogicalKeyboardKey.meta,
    LogicalKeyboardKey.capsLock, LogicalKeyboardKey.fn,
  };

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.handled;
    final k = e.logicalKey;
    if (_modifiers.contains(k)) return KeyEventResult.handled;
    final hw = HardwareKeyboard.instance;
    if (k == LogicalKeyboardKey.escape && !hw.isControlPressed && !hw.isMetaPressed) {
      Navigator.pop(context);
      return KeyEventResult.handled;
    }
    Navigator.pop(
      context,
      KeyCombo(k,
          ctrl: hw.isControlPressed,
          shift: hw.isShiftPressed,
          alt: hw.isAltPressed,
          meta: hw.isMetaPressed),
    );
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: AlertDialog(
        icon: HIcon(HIcons.keyboard, size: 32, color: cs.tertiary),
        title: Text(widget.action.label(l)),
        content: Text(l.shortcutsPressKeys, textAlign: TextAlign.center),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        ],
      ),
    );
  }
}

/// "?" / F1: read-only cheat sheet with a link to the editor.
Future<void> showShortcutsHelp(BuildContext context) {
  final l = AppLocalizations.of(context);
  final kb = context.settings.keyBindings;
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      return Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                HIcon(HIcons.keyboard, size: 24, color: cs.tertiary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(l.shortcutsHelpTitle,
                      style: Theme.of(ctx).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 10),
              const ZigzagDivider(),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  final cols = c.maxWidth > 560 ? 2 : 1;
                  final groups = ActionGroup.values;
                  final perCol = (groups.length / cols).ceil();
                  Widget column(Iterable<ActionGroup> gs) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final g in gs) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 10, bottom: 4),
                              child: Text(groupLabel(g, l),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w700, color: cs.primary)),
                            ),
                            for (final a in ReaderAction.values.where(
                                (a) => a.group == g && kb.of(a).isNotEmpty))
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 3),
                                child: Row(children: [
                                  Expanded(child: Text(a.label(l), style: const TextStyle(fontSize: 13.5))),
                                  KeyChip(combo: kb.of(a).first),
                                ]),
                              ),
                          ],
                        ],
                      );
                  return SingleChildScrollView(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (var i = 0; i < cols; i++) ...[
                        if (i > 0) const SizedBox(width: 24),
                        Expanded(child: column(groups.skip(i * perCol).take(perCol))),
                      ],
                    ]),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).pushNamed('/shortcuts_page');
                  },
                  child: Text(l.shortcutsCustomize),
                ),
                const SizedBox(width: 8),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(MaterialLocalizations.of(ctx).closeButtonLabel)),
              ]),
            ]),
          ),
        ),
      );
    },
  );
}
