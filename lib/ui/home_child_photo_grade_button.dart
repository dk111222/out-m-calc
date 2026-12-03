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
        label: Text(Copy.of(context).homeCheckWork),
      );
    }
    return InkWell(
      onTap: () => _unavailable(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_camera_outlined, size: 20, color: colors.text),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Copy.of(context).homeCheckWork,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 14,
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
