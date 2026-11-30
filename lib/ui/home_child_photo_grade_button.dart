import 'package:flutter/material.dart';

import '../app/theme.dart';
import 'platform_prompt.dart';
import '../l10n/copy.dart';

/// Photo grading stays on the home card. This version only explains that it
/// is not available yet.
class HomeChildPhotoGradeButton extends StatelessWidget {
  const HomeChildPhotoGradeButton({
    super.key,
    required this.learnerId,
    this.compact = false,
  });

  final String learnerId;
  final bool compact;

  void _unavailable(BuildContext context) {
    showPlatformMessage(
      context,
      Copy.of(context).pick(
        '拍下题目即可批改。当前版本暂不支持。',
        'Take a photo of a problem to check the answer. Not available in this version yet.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (!compact) {
      return OutlinedButton.icon(
        onPressed: () => _unavailable(context),
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: const Text('Check work'),
      );
    }
    return InkWell(
      onTap: () => _unavailable(context),
      borderRadius: BorderRadius.circular(AppSpace.rMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_camera_rounded, size: 16, color: colors.accentInk),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                'Check work',
                maxLines: 2,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: colors.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
