import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../domain/core.dart';
import '../l10n/copy.dart';
import 'handwriting.dart';

class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    required this.body,
    this.leading,
    this.actions,
    this.bottom,
    this.banner,
    this.scroll = true,
    this.showTitle = false,
    this.padding = const EdgeInsets.all(AppSpace.s16),
  });

  final String title;
  final Widget body;
  final Widget? leading;
  final List<Widget>? actions;
  final Widget? bottom;
  final String? banner;
  final bool scroll;
  final bool showTitle;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final padded = Padding(padding: padding, child: body);
    final content = width >= AppSpace.wide
        ? Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpace.column),
              child: padded,
            ),
          )
        : padded;
    final tools = leading != null || (actions?.isNotEmpty ?? false);
    return Scaffold(
      backgroundColor: colors.bg,
      body: SafeArea(
        child: Semantics(
          namesRoute: true,
          label: title,
          explicitChildNodes: true,
          child: Column(
            children: [
              if (tools)
                SizedBox(
                  height: AppSpace.minTarget,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (showTitle)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 56),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      Row(children: [?leading, const Spacer(), ...?actions]),
                    ],
                  ),
                ),
              if (banner != null)
                Material(
                  color: colors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s12),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: colors.danger),
                        const SizedBox(width: AppSpace.s8),
                        Expanded(
                          child: Text(
                            banner!,
                            style: TextStyle(color: colors.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: scroll ? SingleChildScrollView(child: content) : content,
              ),
              ?bottom,
            ],
          ),
        ),
      ),
    );
  }
}

class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({super.key, this.height = 72});

  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.border,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
      ),
    );
  }
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.destructive = false,
    this.secondary = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;
  final bool secondary;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final text = busy ? Copy.of(context).working : label;
    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(AppSpace.minTarget),
      backgroundColor: secondary
          ? colors.surface
          : (destructive ? colors.surface : colors.accent),
      foregroundColor: destructive
          ? colors.danger
          : (secondary ? colors.text : colors.onAccent),
      disabledBackgroundColor: colors.sunken,
      disabledForegroundColor: colors.textMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        side: secondary || destructive
            ? BorderSide(color: destructive ? colors.danger : colors.border)
            : BorderSide.none,
      ),
      textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: secondary ? colors.text : colors.onAccent,
      ),
    );
    return Focus(
      child: FilledButton(
        style: style,
        onPressed: busy ? null : onPressed,
        child: Text(text),
      ),
    );
  }
}

class TrickCard extends StatelessWidget {
  const TrickCard({
    super.key,
    required this.title,
    required this.caption,
    required this.onPressed,
    this.leading,
    this.captionStyle,
    this.mastered = false,
    this.saved = false,
    this.embedded = false,
  });

  final String title;
  final String caption;
  final TextStyle? captionStyle;
  final VoidCallback? onPressed;
  final Widget? leading;
  final bool mastered;
  final bool saved;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onPressed != null;
    final name = mastered
        ? '$title, ${caption.isEmpty ? '' : '$caption, '}Mastered'
        : '$title, $caption';
    final radius = BorderRadius.circular(AppSpace.rMd);
    final row = Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: embedded ? null : radius,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Semantics(
            button: enabled,
            enabled: enabled,
            label: name,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s16),
              child: Row(
                children: [
                  if (leading != null) ...[
                    leading!,
                    const SizedBox(width: AppSpace.s12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                color: enabled ? colors.text : colors.textMuted,
                              ),
                        ),
                        if (caption.isNotEmpty) ...[
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            caption,
                            style:
                                captionStyle ??
                                Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (mastered) ...[
                          const SizedBox(height: AppSpace.s4),
                          Text(
                            Copy.of(context).mastered,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: colors.success,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (saved)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpace.s8),
                      child: Icon(Icons.bookmark, color: colors.accent),
                    ),
                  if (enabled)
                    Icon(
                      embedded
                          ? Icons.chevron_right_rounded
                          : Icons.chevron_right,
                      color: colors.textMuted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (embedded) return row;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: radius,
          border: Border.all(color: colors.border),
          boxShadow: colors.cardShadow,
        ),
        child: row,
      ),
    );
  }
}

class Keypad extends StatelessWidget {
  const Keypad({
    super.key,
    required this.onKey,
    required this.onSubmit,
    this.enabled = true,
    this.fraction = false,
    this.keyExtent,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onSubmit;
  final bool enabled;
  final bool fraction;
  final double? keyExtent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final keyHeight =
        keyExtent ?? math.max(AppSpace.minTarget, AppSpace.minTarget * scale);
    Widget key(String label, String value) {
      return _PressKey(
        height: keyHeight,
        color: colors.surface,
        borderColor: colors.border,
        enabled: enabled,
        label: label,
        onTap: () {
          if (int.tryParse(value) != null) {
            HapticFeedback.selectionClick();
          }
          onKey(value);
        },
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: colors.text),
          ),
        ),
      );
    }

    Widget confirm() {
      final green = colors.success;
      final onGreen =
          ThemeData.estimateBrightnessForColor(green) == Brightness.dark
          ? Colors.white
          : colors.text;
      return _PressKey(
        height: keyHeight,
        color: enabled ? green : colors.surface,
        borderColor: enabled ? green : colors.border,
        enabled: enabled,
        label: Copy.of(context).submit,
        onTap: onSubmit,
        child: Icon(Icons.check, color: enabled ? onGreen : colors.textMuted),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpace.keypadMax),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              children: [
                for (final digit in row) Expanded(child: key(digit, digit)),
              ],
            ),
          Row(
            children: [
              Expanded(child: fraction ? key('—', '/') : key('.', '.')),
              Expanded(child: key('0', '0')),
              Expanded(child: confirm()),
            ],
          ),
        ],
      ),
    );
  }
}

class _PressKey extends StatefulWidget {
  const _PressKey({
    required this.height,
    required this.color,
    required this.borderColor,
    required this.onTap,
    required this.child,
    this.enabled = true,
    this.label,
  });

  final double height;
  final Color color;
  final Color borderColor;
  final VoidCallback onTap;
  final Widget child;
  final bool enabled;
  final String? label;

  @override
  State<_PressKey> createState() => _PressKeyState();
}

class _PressKeyState extends State<_PressKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpace.rSm);
    final fill = _pressed
        ? Color.alphaBlend(colors.text.withValues(alpha: 0.16), widget.color)
        : widget.color;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: widget.borderColor),
        ),
        child: InkWell(
          borderRadius: radius,
          splashFactory: InkRipple.splashFactory,
          highlightColor: colors.text.withValues(alpha: 0.08),
          splashColor: colors.text.withValues(alpha: 0.12),
          onHighlightChanged: widget.enabled
              ? (pressed) {
                  if (_pressed == pressed) return;
                  setState(() => _pressed = pressed);
                }
              : null,
          onTap: widget.enabled ? widget.onTap : null,
          child: Semantics(
            button: true,
            enabled: widget.enabled,
            label: widget.label,
            child: SizedBox(
              height: widget.height,
              width: double.infinity,
              child: Center(child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

class DrillBoard extends StatelessWidget {
  const DrillBoard({
    super.key,
    required this.title,
    required this.onBack,
    required this.prompt,
    required this.value,
    required this.onKey,
    required this.onSubmit,
    this.status,
    this.tally,
    this.clock,
    this.action,
    this.previousPrompt,
    this.previousAnswer,
    this.previousCorrect,
    this.mark,
    this.detail,
    this.entry,
    this.nextPrompt,
    this.keysEnabled = true,
    this.showAnswer = true,
    this.onReplace = _ignoreReplace,
  });

  static void _ignoreReplace(String _) {}

  final String title;
  final VoidCallback onBack;
  final Widget? status;

  /// Done/total, shown at the lower left above the keypad.
  /// Done starts at 0 and counts problems already answered.
  final String? tally;

  /// Elapsed time, shown at the lower right above the keypad.
  final String? clock;
  final Widget? action;
  final String? previousPrompt;
  final String? previousAnswer;
  final bool? previousCorrect;
  final String prompt;
  final String value;
  final String? mark;
  final Widget? detail;
  final Widget? entry;
  final String? nextPrompt;
  final bool keysEnabled;
  final bool showAnswer;
  final ValueChanged<String> onKey;
  final ValueChanged<String> onReplace;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final previous =
        previousPrompt != null &&
        previousAnswer != null &&
        previousCorrect != null;
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final naturalKey = math.max(AppSpace.minTarget, AppSpace.minTarget * scale);
    final previousHeight = _previousHeight(scale);
    final equationHeight = _equationHeight(scale);
    final nextHeight = _nextHeight(scale);
    return LayoutBuilder(
      builder: (context, constraints) {
        final keyExtent = _keyExtent(
          height: constraints.maxHeight,
          natural: naturalKey,
          scale: scale,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.s16,
                  AppSpace.s8,
                  AppSpace.s16,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 56,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: t.back,
                            onPressed: onBack,
                            icon: const Icon(Icons.arrow_back),
                          ),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (status != null)
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: status!,
                              ),
                            ),
                          ?action,
                          if (status == null && action == null)
                            const SizedBox(width: AppSpace.minTarget),
                        ],
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, space) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: previousHeight,
                                child: previous
                                    ? Row(
                                        children: [
                                          Expanded(
                                            child: MathText(
                                              text: _answeredLine(
                                                previousPrompt!,
                                                previousAnswer!,
                                              ),
                                              style: Theme.of(
                                                context,
                                              ).textTheme.titleMedium,
                                            ),
                                          ),
                                          Icon(
                                            previousCorrect!
                                                ? Icons.check
                                                : Icons.close,
                                            color: previousCorrect!
                                                ? colors.success
                                                : colors.danger,
                                          ),
                                        ],
                                      )
                                    : null,
                              ),
                              const SizedBox(height: AppSpace.s12),
                              SizedBox(
                                height: equationHeight,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: EquationLine(
                                    prompt: prompt,
                                    value: value,
                                    mark: mark,
                                    showAnswer: showAnswer,
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpace.s8),
                              SizedBox(
                                height: nextHeight,
                                child: nextPrompt == null
                                    ? null
                                    : Align(
                                        alignment: Alignment.centerLeft,
                                        child: MathText(
                                          text: _settledLine(
                                            nextPrompt!,
                                            '( )',
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.copyWith(
                                                color: colors.textMuted,
                                              ),
                                        ),
                                      ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (detail != null)
                                      Flexible(
                                        child: SingleChildScrollView(
                                          child: detail,
                                        ),
                                      ),
                                    ?entry,
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    if (tally != null || clock != null)
                      SizedBox(
                        height: 24,
                        child: Row(
                          children: [
                            Text(tally ?? '', style: _meterStyle(context)),
                            const Spacer(),
                            Text(clock ?? '', style: _meterStyle(context)),
                          ],
                        ),
                      ),
                    const Divider(height: AppSpace.s16),
                    AnswerEntry(
                      prompt: prompt,
                      enabled: keysEnabled,
                      keyExtent: keyExtent,
                      onKey: onKey,
                      onReplace: onReplace,
                      onSubmit: onSubmit,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  double _previousHeight(double scale) => 64 * scale;

  double _equationHeight(double scale) => 78 * scale;

  double _nextHeight(double scale) => 56 * scale;

  /// Same size and color as the next-question line.
  TextStyle? _meterStyle(BuildContext context) {
    final colors = AppColors.of(context);
    return Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: colors.textMuted);
  }

  double _keyExtent({
    required double height,
    required double natural,
    required double scale,
  }) {
    if (!height.isFinite) return natural;
    final used =
        AppSpace.s8 +
        56 +
        _previousHeight(scale) +
        AppSpace.s12 +
        _equationHeight(scale) +
        AppSpace.s8 +
        _nextHeight(scale) +
        (entry == null ? 0 : 56) +
        (tally == null && clock == null ? 0 : 24) +
        AppSpace.s16 +
        _modeSwitchExtent +
        AppSpace.s8;
    final fitted = (height - used - 48) / 4;
    if (!fitted.isFinite) return natural;
    return fitted.clamp(32.0, natural);
  }

  static String _settledLine(String prompt, String blank) {
    final equals = prompt.contains('=') ? '' : ' = ';
    return '$prompt$equals$blank';
  }

  /// Puts the typed result in the blank. A `?` is the blank; otherwise the
  /// result follows a new equals sign. An answer is never glued onto a
  /// number that is already on the right of `=`.
  static String _answeredLine(String prompt, String answer) {
    if (prompt.contains('?')) return prompt.replaceFirst('?', answer);
    if (prompt.contains('=')) return prompt;
    return '$prompt = $answer';
  }
}

/// Drawn size of one input-mode switch. A narrow row scales the pair down,
/// but not below [AppSpace.minTarget], so the hit target stays easy to tap.
const _modeSwitchExtent = 72.0;

({double extent, double gap}) _modeSwitchSlot(double width) {
  const gap = AppSpace.s16;
  if (!width.isFinite || width >= _modeSwitchExtent * 2 + gap) {
    return (extent: _modeSwitchExtent, gap: gap);
  }
  final withGap = (width - gap) / 2;
  if (withGap >= AppSpace.minTarget) {
    return (extent: withGap, gap: gap);
  }
  final tight = width / 2;
  if (tight >= AppSpace.minTarget) return (extent: tight, gap: 0);
  return (extent: AppSpace.minTarget, gap: 0);
}

class _ModeSwitch extends StatefulWidget {
  const _ModeSwitch({
    required this.selected,
    required this.label,
    required this.onTap,
    required this.extent,
    required this.child,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;
  final double extent;
  final Widget child;

  @override
  State<_ModeSwitch> createState() => _ModeSwitchState();
}

class _ModeSwitchState extends State<_ModeSwitch> {
  bool _pressed = false;

  static const _restFill = Color(0xFFF7F1E8);
  static const _restBorder = Color(0xFFE9E1D7);
  static const _restInk = Color(0xFF8A7F73);
  static const _activeFill = Color(0xFF7FD8C0);

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final ink = selected ? Colors.white : _restInk;
    final radius = BorderRadius.circular(AppSpace.rMd);
    final textStyle =
        (Theme.of(context).textTheme.titleMedium ?? const TextStyle()).copyWith(
          color: ink,
          fontSize: 22,
          fontWeight: FontWeight.w600,
          height: 1,
        );
    return Tooltip(
      message: widget.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: widget.label,
        onTap: widget.onTap,
        excludeSemantics: true,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: Material(
            color: selected ? _activeFill : _restFill,
            elevation: 0,
            shadowColor: Colors.transparent,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: selected
                  ? BorderSide.none
                  : const BorderSide(color: _restBorder, width: 1.5),
            ),
            child: InkWell(
              customBorder: RoundedRectangleBorder(borderRadius: radius),
              excludeFromSemantics: true,
              splashFactory: NoSplash.splashFactory,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              onHighlightChanged: _setPressed,
              onTap: widget.onTap,
              child: SizedBox(
                width: widget.extent,
                height: widget.extent,
                child: IconTheme(
                  data: IconThemeData(color: ink, size: 32),
                  child: DefaultTextStyle(
                    style: textStyle,
                    textAlign: TextAlign.center,
                    child: Center(child: widget.child),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AnswerEntry extends StatefulWidget {
  const AnswerEntry({
    super.key,
    required this.prompt,
    required this.enabled,
    required this.onKey,
    required this.onReplace,
    required this.onSubmit,
    this.keyExtent,
  });

  final String prompt;
  final bool enabled;
  final double? keyExtent;
  final ValueChanged<String> onKey;
  final ValueChanged<String> onReplace;
  final VoidCallback onSubmit;

  @override
  State<AnswerEntry> createState() => _AnswerEntryState();
}

class _AnswerEntryState extends State<AnswerEntry> {
  int _clearTick = 0;

  @override
  void initState() {
    super.initState();
    unawaited(warmHandwriting().then((_) {}, onError: (Object _) {}));
  }

  void _clear() {
    widget.onReplace('');
    if (!answerByHandwriting) return;
    setState(() => _clearTick++);
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final keyExtent = widget.keyExtent ?? AppSpace.minTarget;
    final handwriting = answerByHandwriting;
    ButtonStyle pressStyle(Color ink) {
      return ButtonStyle(
        splashFactory: InkRipple.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return ink.withValues(alpha: 0.18);
          }
          return Colors.transparent;
        }),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpace.rSm),
          ),
        ),
      );
    }

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpace.keypadMax),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final slot = _modeSwitchSlot(constraints.maxWidth);
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ModeSwitch(
                              extent: slot.extent,
                              selected: !handwriting,
                              label: 'Switch to number keyboard',
                              onTap: () =>
                                  setState(() => answerByHandwriting = false),
                              child: const Text(
                                '123',
                                maxLines: 1,
                                softWrap: false,
                              ),
                            ),
                            SizedBox(width: slot.gap),
                            _ModeSwitch(
                              extent: slot.extent,
                              selected: handwriting,
                              label: 'Switch to handwriting input',
                              onTap: () {
                                setState(() => answerByHandwriting = true);
                                unawaited(
                                  warmHandwriting().then(
                                    (_) {},
                                    onError: (Object _) {},
                                  ),
                                );
                              },
                              child: const Icon(Icons.draw, size: 32),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                IconButton(
                  tooltip: t.clearWriting,
                  style: pressStyle(colors.danger),
                  onPressed: widget.enabled ? _clear : null,
                  icon: Icon(
                    Icons.backspace_outlined,
                    color: widget.enabled ? colors.danger : colors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s8),
            if (handwriting)
              HandwritingPad(
                prompt: widget.prompt,
                enabled: widget.enabled,
                height: keyExtent * 4 + AppSpace.s8 * 4,
                clearTick: _clearTick,
                onReplace: widget.onReplace,
                onSubmit: widget.onSubmit,
              )
            else
              Keypad(
                enabled: widget.enabled,
                fraction: fractionResult(widget.prompt),
                onKey: widget.onKey,
                onSubmit: widget.onSubmit,
                keyExtent: keyExtent,
              ),
          ],
        ),
      ),
    );
  }
}

final _fractionToken = RegExp(r'(\d+)/(\d+)');

/// `3 + 2`  =  （  5  ）. An equation prompt such as `10+？=12` keeps both
/// sides and still leaves a gap on each side of `=` and of the result.
class FilledProblemText extends StatelessWidget {
  const FilledProblemText({
    super.key,
    required this.question,
    required this.result,
    this.style,
  });

  final String question;
  final String result;
  final TextStyle? style;

  static const _gap = SizedBox(width: 8);

  @override
  Widget build(BuildContext context) {
    final prompt = question.trim().replaceAll('＝', '=');
    final value = result.trim();
    if (value.isEmpty) return MathText(text: prompt, style: style);
    final children = <Widget>[];
    void piece(String raw) {
      final text = raw.trim();
      if (text.isEmpty) return;
      if (children.isNotEmpty) children.add(_gap);
      children.add(MathText(text: text, style: style));
    }

    if (prompt.contains('=')) {
      final at = prompt.indexOf('=');
      piece(prompt.substring(0, at));
      piece('=');
      piece(prompt.substring(at + 1));
    } else {
      piece(prompt);
      piece('=');
    }
    piece('（');
    piece(value);
    piece('）');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: children,
    );
  }
}

/// Renders `1/2` as a numerator, a bar, and a denominator.
class MathText extends StatelessWidget {
  const MathText({super.key, required this.text, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final matches = _fractionToken.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text, maxLines: 1, softWrap: false, style: style);
    }
    final children = <Widget>[];
    var start = 0;
    for (final match in matches) {
      if (match.start > start) {
        children.add(
          Text(
            text.substring(start, match.start),
            maxLines: 1,
            softWrap: false,
            style: style,
          ),
        );
      }
      children.add(
        _StackedFraction(
          numerator: match.group(1)!,
          denominator: match.group(2)!,
          style: style,
        ),
      );
      start = match.end;
    }
    if (start < text.length) {
      children.add(
        Text(text.substring(start), maxLines: 1, softWrap: false, style: style),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: children,
    );
  }
}

class _StackedFraction extends StatelessWidget {
  const _StackedFraction({
    required this.numerator,
    required this.denominator,
    required this.style,
  });

  final String numerator;
  final String denominator;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final size = (base.fontSize ?? 16) * 0.62;
    final number = base.copyWith(fontSize: size, height: 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(numerator, style: number),
        const SizedBox(height: 1),
        Container(
          height: math.max(2, size * 0.08),
          width: math.max(
            size,
            size * 0.62 * math.max(numerator.length, denominator.length),
          ),
          color: number.color,
        ),
        const SizedBox(height: 1),
        Text(denominator, style: number),
      ],
    );
  }
}

class EquationLine extends StatelessWidget {
  const EquationLine({
    super.key,
    required this.prompt,
    required this.value,
    this.mark,
    this.showAnswer = true,
  });

  final String prompt;
  final String value;
  final String? mark;
  final bool showAnswer;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall;
    if (!showAnswer) {
      return MathText(text: prompt, style: style);
    }
    final showEquals = prompt.isNotEmpty && !prompt.contains('=');
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.maxWidth,
          child: _fittedEquation(
            maxWidth: constraints.maxWidth,
            style: style,
            showEquals: showEquals,
          ),
        );
      },
    );
  }

  Widget _fittedEquation({
    required double maxWidth,
    required TextStyle? style,
    required bool showEquals,
  }) {
    final base = style ?? const TextStyle(fontSize: 40);
    var low = 0.45;
    var high = 1.0;
    var scale = low;
    for (var i = 0; i < 12; i++) {
      final mid = (low + high) / 2;
      if (_equationFits(base, mid, maxWidth, showEquals)) {
        scale = mid;
        low = mid;
      } else {
        high = mid;
      }
    }
    final fitted = base.copyWith(fontSize: (base.fontSize ?? 40) * scale);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        MathText(text: prompt, style: fitted),
        if (showEquals) ...[
          const SizedBox(width: AppSpace.s8),
          Text('=', style: fitted),
        ],
        const SizedBox(width: AppSpace.s8),
        Expanded(
          child: AnswerReadout(value: value, mark: mark, style: fitted),
        ),
      ],
    );
  }

  bool _equationFits(
    TextStyle base,
    double scale,
    double maxWidth,
    bool showEquals,
  ) {
    final fitted = base.copyWith(fontSize: (base.fontSize ?? 40) * scale);
    final promptWidth = _textWidth(prompt, fitted);
    final equalsWidth = showEquals ? _textWidth('=', fitted) + AppSpace.s8 : 0;
    final parenWidth = _textWidth('()', fitted);
    final middle = _textWidth(value.isEmpty ? '0' : value, fitted);
    final needed =
        promptWidth + equalsWidth + AppSpace.s8 + parenWidth + middle;
    return needed + 4 <= maxWidth;
  }
}

double _textWidth(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

Widget _answerBody(String value, TextStyle? style) {
  final slash = value.indexOf('/');
  if (slash <= 0) {
    return Text(
      value,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.clip,
      textAlign: TextAlign.center,
      style: style,
    );
  }
  return Center(
    child: _StackedFraction(
      numerator: value.substring(0, slash),
      denominator: value.substring(slash + 1),
      style: style,
    ),
  );
}

class AnswerReadout extends StatelessWidget {
  const AnswerReadout({super.key, required this.value, this.mark, this.style});

  final String value;
  final String? mark;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = mark == 'wrong'
        ? colors.danger
        : (mark == 'correct' ? colors.success : colors.text);
    final textStyle = (style ?? Theme.of(context).textTheme.displaySmall)
        ?.copyWith(color: color);
    final t = Copy.of(context);
    return Semantics(
      textField: true,
      label: t.yourAnswer,
      value: value.isEmpty ? t.pick('空', 'Empty') : value,
      liveRegion: true,
      child: Row(
        children: [
          Text('(', style: textStyle),
          Expanded(child: _answerBody(value, textStyle)),
          Text(')', style: textStyle),
        ],
      ),
    );
  }
}

class MarkLine extends StatelessWidget {
  const MarkLine({super.key, required this.mark});

  final String? mark;

  @override
  Widget build(BuildContext context) {
    if (mark == null) return const SizedBox(height: AppSpace.s24);
    final colors = AppColors.of(context);
    final correct = mark == 'correct';
    final color = correct ? colors.success : colors.danger;
    final label = correct
        ? Copy.of(context).correct
        : Copy.of(context).notQuite;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Row(
        children: [
          Icon(correct ? Icons.check : Icons.close, color: color),
          const SizedBox(width: AppSpace.s8),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class TimerPanel extends StatelessWidget {
  const TimerPanel({
    super.key,
    required this.caption,
    required this.value,
    this.warning = false,
  });

  final String caption;
  final String value;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      label: '$caption $value',
      child: Container(
        height: AppSpace.minTarget,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(AppSpace.rPill),
          border: Border.all(
            color: warning ? colors.warning : colors.border,
            width: warning ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(caption, style: Theme.of(context).textTheme.bodySmall),
            const Spacer(),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class ProgressChart extends StatelessWidget {
  const ProgressChart({
    super.key,
    required this.correct,
    required this.answered,
    this.mastered = false,
    this.loading = false,
  });

  final int correct;
  final int answered;
  final bool mastered;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final t = Copy.of(context);
    final shown = answered == 0 ? 0 : correct;
    final count = t.pick('$shown / 20 题正确', '$shown of 20 correct');
    final label = mastered ? '${t.mastered}. $count' : count;
    final fraction = loading ? 0.0 : (shown / 20).clamp(0.0, 1.0);
    return Semantics(
      label: answered == 0 && !mastered ? t.pick('0 / 20', '0 of 20') : label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mastered
                ? t.mastered
                : (answered == 0 ? t.pick('0 / 20', '0 of 20') : count),
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: AppSpace.s8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpace.rSm),
            child: SizedBox(
              height: 12,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Container(color: colors.sunken),
                      AnimatedContainer(
                        duration: motionBase,
                        curve: Curves.easeOut,
                        width: constraints.maxWidth * fraction,
                        color: loading ? colors.border : colors.accent,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.steps,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final List<int> steps;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final index = steps.indexOf(value);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s12),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          _stepButton(
            context,
            icon: Icons.remove,
            label: 'Decrease $label',
            onPressed: index <= 0 ? null : () => onChanged(steps[index - 1]),
          ),
          SizedBox(
            width: 72,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          _stepButton(
            context,
            icon: Icons.add,
            label: 'Increase $label',
            onPressed: index < 0 || index >= steps.length - 1
                ? null
                : () => onChanged(steps[index + 1]),
            colors: colors,
          ),
        ],
      ),
    );
  }

  Widget _stepButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    AppColors? colors,
  }) {
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        minimumSize: const Size(AppSpace.minTarget, AppSpace.minTarget),
      ),
    );
  }
}

Future<bool> showTrainingReport(
  BuildContext context, {
  required int correct,
  required int wrong,
  required String elapsed,
  Future<void> Function()? onSaveWrongs,
  bool bookWrongs = true,
  Future<void> Function(bool value)? onBookWrongs,
}) async {
  final again = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => TrainingReportDialog(
      correct: correct,
      wrong: wrong,
      elapsed: elapsed,
      onSaveWrongs: onSaveWrongs,
      bookWrongs: bookWrongs,
      onBookWrongs: onBookWrongs,
    ),
  );
  return again ?? false;
}

/// Whole-number percent, or null when the round had no answers.
int? accuracyPercent(int correct, int wrong) {
  final total = correct + wrong;
  if (total <= 0) return null;
  return ((correct * 100) / total).round();
}

/// Another round is offered only when accuracy is under 80 percent.
bool offerAnotherRound(int correct, int wrong) {
  final total = correct + wrong;
  if (total <= 0) return false;
  return correct / total < 0.8;
}

class TrainingReportDialog extends StatefulWidget {
  const TrainingReportDialog({
    super.key,
    required this.correct,
    required this.wrong,
    required this.elapsed,
    this.onSaveWrongs,
    this.bookWrongs = true,
    this.onBookWrongs,
  });

  final int correct;
  final int wrong;
  final String elapsed;
  final Future<void> Function()? onSaveWrongs;
  final bool bookWrongs;
  final Future<void> Function(bool value)? onBookWrongs;

  @override
  State<TrainingReportDialog> createState() => _TrainingReportDialogState();
}

class _TrainingReportDialogState extends State<TrainingReportDialog> {
  late bool _book;
  bool _leaving = false;

  bool get _offerBook => widget.wrong > 0 && widget.onSaveWrongs != null;

  @override
  void initState() {
    super.initState();
    _book = widget.bookWrongs;
  }

  Future<void> _close(bool again) async {
    if (_leaving) return;
    setState(() => _leaving = true);
    try {
      if (_offerBook && _book) await widget.onSaveWrongs?.call();
      if (_offerBook) await widget.onBookWrongs?.call(_book);
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context, again);
  }

  _ReportCheer _cheer(Copy t, AppColors colors, int? percent) {
    if (widget.wrong == 0 && widget.correct > 0) {
      return _ReportCheer(
        t.pick('全部做对了', 'All correct'),
        Icons.emoji_events_rounded,
        colors.success,
      );
    }
    if (percent != null && percent >= 80) {
      return _ReportCheer(
        t.pick('做得很好', 'Well done'),
        Icons.star_rounded,
        colors.success,
      );
    }
    if (percent != null && percent > 0) {
      return _ReportCheer(null, Icons.favorite_rounded, colors.warning);
    }
    return _ReportCheer(
      t.pick('训练结束', 'Round finished'),
      Icons.flag_rounded,
      colors.accent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final percent = accuracyPercent(widget.correct, widget.wrong);
    final again = offerAnotherRound(widget.correct, widget.wrong);
    final cheer = _cheer(t, colors, percent);
    final width = math.min(400, MediaQuery.sizeOf(context).width - 32);
    return Dialog(
      backgroundColor: colors.surface,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppSpace.s16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        side: BorderSide(color: colors.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width.toDouble(),
          maxHeight: MediaQuery.sizeOf(context).height - 48,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppSpace.rLg),
            boxShadow: colors.popShadow,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.pick('训练报告', 'Training report'),
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpace.s16),
                Center(
                  child: _ReportMark(color: cheer.tone, icon: cheer.icon),
                ),
                if (cheer.title != null) ...[
                  const SizedBox(height: AppSpace.s12),
                  Text(
                    cheer.title!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
                if (percent != null) ...[
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    t.pick('正确率 $percent%', '$percent% correct'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
                const SizedBox(height: AppSpace.s16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ReportStat(
                      label: t.pick(
                        '正确 ${widget.correct} 题',
                        '${widget.correct} correct',
                      ),
                      color: colors.success,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    _ReportStat(
                      label: t.pick(
                        '错误 ${widget.wrong} 题',
                        '${widget.wrong} wrong',
                      ),
                      color: widget.wrong == 0
                          ? colors.success
                          : colors.warning,
                    ),
                    const SizedBox(width: AppSpace.s8),
                    _ReportStat(
                      label: t.pick(
                        '用时 ${widget.elapsed}',
                        'Time ${widget.elapsed}',
                      ),
                      color: colors.accent,
                    ),
                  ],
                ),
                if (_offerBook) ...[
                  const SizedBox(height: AppSpace.s16),
                  Material(
                    color: colors.sunken,
                    borderRadius: BorderRadius.circular(AppSpace.rMd),
                    clipBehavior: Clip.antiAlias,
                    child: CheckboxListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s8,
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _book,
                      onChanged: _leaving
                          ? null
                          : (value) => setState(() => _book = value ?? false),
                      title: Text(
                        t.pick('加入错题本', 'Add to the wrong-problem book'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s24),
                if (again) ...[
                  AppButton(
                    label: t.pick('再练一次', 'Practice again'),
                    busy: _leaving,
                    onPressed: _leaving ? null : () => _close(true),
                  ),
                  const SizedBox(height: AppSpace.s8),
                ],
                AppButton(
                  label: t.backToToday,
                  secondary: again,
                  busy: _leaving,
                  onPressed: _leaving ? null : () => _close(false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportCheer {
  const _ReportCheer(this.title, this.icon, this.tone);

  final String? title;
  final IconData icon;
  final Color tone;
}

class _ReportMark extends StatelessWidget {
  const _ReportMark({required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.86, end: 1),
      duration: motionBase,
      curve: Curves.easeOut,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s12),
          child: Icon(icon, size: 36, color: color),
        ),
      ),
    );
  }
}

class _ReportStat extends StatelessWidget {
  const _ReportStat({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppSpace.rMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s8,
            vertical: AppSpace.s12,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class LeaveRoundChoice {
  const LeaveRoundChoice({required this.leave, required this.saveWrongs});

  final bool leave;
  final bool saveWrongs;
}

/// Asks whether to leave a round, with saving misses checked by default.
Future<LeaveRoundChoice> showLeaveRound(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  required String cancel,
  required String saveLabel,
}) async {
  final result = await showDialog<LeaveRoundChoice>(
    context: context,
    builder: (context) => _LeaveRoundDialog(
      title: title,
      body: body,
      confirm: confirm,
      cancel: cancel,
      saveLabel: saveLabel,
    ),
  );
  return result ?? const LeaveRoundChoice(leave: false, saveWrongs: false);
}

class _LeaveRoundDialog extends StatefulWidget {
  const _LeaveRoundDialog({
    required this.title,
    required this.body,
    required this.confirm,
    required this.cancel,
    required this.saveLabel,
  });

  final String title;
  final String body;
  final String confirm;
  final String cancel;
  final String saveLabel;

  @override
  State<_LeaveRoundDialog> createState() => _LeaveRoundDialogState();
}

class _LeaveRoundDialogState extends State<_LeaveRoundDialog> {
  bool _save = true;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return _DialogShell(
      title: widget.title,
      body: widget.body,
      extra: Material(
        color: colors.sunken,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          controlAffinity: ListTileControlAffinity.leading,
          value: _save,
          onChanged: (value) => setState(() => _save = value ?? false),
          title: Text(widget.saveLabel),
        ),
      ),
      actions: [
        AppButton(
          label: widget.cancel,
          secondary: true,
          onPressed: () => Navigator.pop(
            context,
            const LeaveRoundChoice(leave: false, saveWrongs: false),
          ),
        ),
        const SizedBox(height: AppSpace.s8),
        AppButton(
          label: widget.confirm,
          onPressed: () => Navigator.pop(
            context,
            LeaveRoundChoice(leave: true, saveWrongs: _save),
          ),
        ),
      ],
    );
  }
}

Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  String cancel = 'Cancel',
  bool destructive = false,
  bool compact = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: !destructive,
    builder: (context) {
      final cancelButton = AppButton(
        label: cancel,
        secondary: true,
        onPressed: () => Navigator.pop(context, false),
      );
      final confirmButton = AppButton(
        label: confirm,
        destructive: destructive,
        onPressed: () => Navigator.pop(context, true),
      );
      return _DialogShell(
        title: title,
        body: body,
        destructive: destructive,
        barrierLocked: destructive,
        compact: compact,
        actions: [
          if (!compact) ...[
            cancelButton,
            const SizedBox(height: AppSpace.s8),
            confirmButton,
          ],
          if (compact)
            Row(
              children: [
                Expanded(child: cancelButton),
                const SizedBox(width: AppSpace.s12),
                Expanded(child: confirmButton),
              ],
            ),
        ],
      );
    },
  );
  return result ?? false;
}

class PinResult {
  const PinResult(this.pin, this.again);
  final String pin;
  final String? again;
}

Future<PinResult?> showPinDialog(
  BuildContext context, {
  required String title,
  required String body,
  required bool create,
  String? error,
  int? waitSeconds,
}) {
  return showDialog<PinResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _PinDialog(
      title: title,
      body: body,
      create: create,
      error: error,
      waitSeconds: waitSeconds,
    ),
  );
}

class _DialogShell extends StatelessWidget {
  const _DialogShell({
    required this.title,
    required this.body,
    required this.actions,
    this.extra,
    this.destructive = false,
    this.barrierLocked = false,
    this.compact = false,
  });

  final String title;
  final String body;
  final List<Widget> actions;
  final Widget? extra;
  final bool destructive;
  final bool barrierLocked;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final width = math.min(400, MediaQuery.sizeOf(context).width - 32);
    return Dialog(
      backgroundColor: colors.surface,
      insetPadding: const EdgeInsets.all(AppSpace.s16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        side: BorderSide(color: colors.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width.toDouble()),
        child: Padding(
          padding: EdgeInsets.all(compact ? AppSpace.s16 : AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: compact
                    ? Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        height: 1.3,
                      )
                    : Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: compact ? AppSpace.s8 : AppSpace.s12),
              Text(
                body,
                style: compact
                    ? Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        height: 1.4,
                      )
                    : Theme.of(context).textTheme.bodyMedium,
              ),
              if (extra != null) ...[
                const SizedBox(height: AppSpace.s16),
                extra!,
              ],
              SizedBox(height: compact ? AppSpace.s12 : AppSpace.s24),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({
    required this.title,
    required this.body,
    required this.create,
    this.error,
    this.waitSeconds,
  });

  final String title;
  final String body;
  final bool create;
  final String? error;
  final int? waitSeconds;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.error;
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final locked = (widget.waitSeconds ?? 0) > 0;
    return _DialogShell(
      title: widget.title,
      body: widget.body,
      barrierLocked: true,
      actions: [
        TextField(
          controller: _first,
          autofocus: true,
          enabled: !locked,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: Copy.of(context).parentCode,
            counterText: '',
          ),
        ),
        if (widget.create) ...[
          const SizedBox(height: AppSpace.s12),
          TextField(
            controller: _second,
            enabled: !locked,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: Copy.of(
                context,
              ).pick('再输入一次密码', 'Enter the code again'),
              counterText: '',
            ),
          ),
        ],
        if (locked)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Text(
              Copy.of(context).pick(
                '${widget.waitSeconds} 秒后再试。',
                'Try again in ${widget.waitSeconds} seconds.',
              ),
              style: TextStyle(color: colors.danger),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s8),
            child: Text(_error!, style: TextStyle(color: colors.danger)),
          ),
        const SizedBox(height: AppSpace.s16),
        AppButton(
          label: Copy.of(context).cancel,
          secondary: true,
          onPressed: () => Navigator.pop(context),
        ),
        const SizedBox(height: AppSpace.s8),
        AppButton(
          label: Copy.of(context).continueLabel,
          onPressed: locked
              ? null
              : () {
                  final pin = _first.text;
                  final again = widget.create ? _second.text : null;
                  if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
                    setState(
                      () => _error = Copy.of(
                        context,
                      ).pick('请输入四位数字。', 'Enter four digits.'),
                    );
                    return;
                  }
                  if (widget.create && pin != again) {
                    setState(
                      () => _error = Copy.of(
                        context,
                      ).pick('两次密码不一致。', 'Those codes do not match.'),
                    );
                    return;
                  }
                  Navigator.pop(context, PinResult(pin, again));
                },
        ),
      ],
    );
  }
}

class HardwareKeys extends StatelessWidget {
  const HardwareKeys({
    super.key,
    required this.enabled,
    required this.onKey,
    required this.onSubmit,
    required this.child,
  });

  final bool enabled;
  final ValueChanged<String> onKey;
  final VoidCallback onSubmit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (!enabled || event is! KeyDownEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.backspace) {
          onKey('delete');
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.numpadEnter) {
          onSubmit();
          return KeyEventResult.handled;
        }
        final character = event.character;
        if (character == '.') {
          onKey('.');
          return KeyEventResult.handled;
        }
        if (character != null && RegExp(r'^\d$').hasMatch(character)) {
          onKey(character);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: child,
    );
  }
}

String clockLabel(int elapsedMs) {
  final seconds = (elapsedMs / 1000).floor().clamp(0, 24 * 3600);
  final minutes = seconds ~/ 60;
  final rest = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${rest.toString().padLeft(2, '0')}';
}
