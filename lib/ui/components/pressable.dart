import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.semanticLabel,
    this.pressedScale = 0.96,
    this.pressedAlpha = 1,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final double pressedScale;
  final double pressedAlpha;
  final bool enabled;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  bool _showFocus = false;
  bool _showHover = false;

  bool get _active => widget.enabled && widget.onTap != null;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _active ? (_) => setState(() => _pressed = true) : null,
      onTapCancel: _active ? () => setState(() => _pressed = false) : null,
      onTapUp: _active ? (_) => setState(() => _pressed = false) : null,
      onTap: _active ? widget.onTap : null,
      child: FocusableActionDetector(
        enabled: _active,
        mouseCursor: _active
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        onShowFocusHighlight: (show) {
          if (_showFocus != show) setState(() => _showFocus = show);
        },
        onShowHoverHighlight: (show) {
          if (_showHover != show) setState(() => _showHover = show);
        },
        child: Semantics(
          button: true,
          enabled: _active,
          label: widget.semanticLabel,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              color: _showHover && _active
                  ? Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.06)
                  : Colors.transparent,
              border: _showFocus
                  ? Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    )
                  : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: AnimatedScale(
              scale: _pressed && _active ? widget.pressedScale : 1,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: _pressed && _active ? widget.pressedAlpha : 1,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
