import 'package:material_ui/material_ui.dart';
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
      title: l.shortcuts,
      body: ListenableBuilder(
        listenable: kb,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Row(children: [
              Expanded(
                child: Text(l.shortcutsHint,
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
        Flexible(
          child: Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.end, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final k in keys)
            KeyChip(
              combo: k,
              onTap: () => _record(context, old: k),
              onRemove: () => bindings.remove(action, k),
            ),
          if (keys.length < KeyBindings.maxPerAction)
            IconButton(
              tooltip: l.shortcutsAdd,
              visualDensity: VisualDensity.compact,
              icon: HIcon(HIcons.plus, size: 16, color: cs.onSurfaceVariant),
              onPressed: () => _record(context),
            ),
          ]),
        ),
        SizedBox(
          width: 40,
          child: bindings.isCustom(action)
              ? IconButton(
                  tooltip: l.shortcutsReset,
                  icon: HIcon(HIcons.undo, size: 18, color: cs.onSurfaceVariant),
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
          content: Text(l.shortcutsTaken(combo.label(), owner.label(l))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.cancel)),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true), child: Text(l.replace)),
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
        content: Text(l.shortcutsPress, textAlign: TextAlign.center),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.cancel)),
        ],
      ),
    );
  }
}
