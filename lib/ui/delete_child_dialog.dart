import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../domain/core.dart';
import '../l10n/copy.dart';
import 'platform_prompt.dart';

/// Asks a parent to confirm, then checks the parent code, before a child is removed.
///
/// Android shows a Material 3 dialog. iOS shows a Cupertino alert.
/// [onConfirm] receives the code the parent typed once. Return null after the
/// child is actually removed. Any other string stays in this dialog as the reason.
Future<void> showDeleteChildConfirmDialog({
  required BuildContext context,
  required String childName,
  required Future<String?> Function(String pin) onConfirm,
}) async {
  final removed = await showAdaptiveDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _DeleteChildDialog(
      childName: childName,
      onConfirm: onConfirm,
    ),
  );
  if (removed != true || !context.mounted) return;
  showPlatformMessage(context, Copy.of(context).removeChildDone);
}

class _DeleteChildDialog extends StatefulWidget {
  const _DeleteChildDialog({
    required this.childName,
    required this.onConfirm,
  });

  final String childName;
  final Future<String?> Function(String pin) onConfirm;

  @override
  State<_DeleteChildDialog> createState() => _DeleteChildDialogState();
}

class _DeleteChildDialogState extends State<_DeleteChildDialog> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;

  bool _cupertino(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  }

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final t = Copy.of(context);
    final pin = _pin.text;
    if (!looksLikePin(pin)) {
      setState(() => _error = t.parentCodeDigits);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final failure = await widget.onConfirm(pin);
    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _busy = false;
        _error = failure;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final cupertino = _cupertino(context);
    final titleStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
      color: colors.text,
      fontWeight: FontWeight.w600,
      height: 1.35,
    );
    final questionStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: colors.text, height: 1.5);
    final detailStyle = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(color: colors.textMuted, height: 1.55);
    return AlertDialog.adaptive(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shadowColor: colors.text.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      alignment: Alignment.center,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
      constraints: const BoxConstraints(maxWidth: 340),
      scrollable: true,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '⚠️',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, height: 1.2),
          ),
          const SizedBox(height: 10),
          Text(
            t.deleteLearnerAsk,
            textAlign: TextAlign.center,
            style: titleStyle,
          ),
        ],
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      content: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.removeChildQuestion(widget.childName), style: questionStyle),
            const SizedBox(height: 10),
            Text(t.deleteLearnerBody, style: detailStyle),
            const SizedBox(height: 16),
            _CodeField(controller: _pin, hint: t.parentCode, enabled: !_busy),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.danger,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        if (cupertino) ...[
          CupertinoDialogAction(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: _busy ? null : _submit,
            child: Text(t.removeChildAction),
          ),
        ] else ...[
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: _busy ? null : _submit,
            style: TextButton.styleFrom(foregroundColor: colors.danger),
            child: Text(t.removeChildAction),
          ),
        ],
      ],
    );
  }
}

class _CodeField extends StatelessWidget {
  const _CodeField({
    required this.controller,
    required this.hint,
    required this.enabled,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      obscureText: true,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 4,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        isDense: true,
      ),
    );
  }
}
