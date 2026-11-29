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
    this.fill,
  });

  final String learnerId;
  final bool compact;
  final Color? fill;

  void _unavailable(BuildContext context) {
    showPlatformMessage(
      context,
      Copy.of(
        context,
      ).pick('当前版本暂不支持', 'This version does not support this yet.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (!compact) {
      return OutlinedButton.icon(
        onPressed: () => _unavailable(context),
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: const Text('Photo grade'),
      );
    }
    final radius = BorderRadius.circular(AppSpace.rPill);
    return Material(
      color: fill ?? colors.butter,
      borderRadius: radius,
      child: InkWell(
        onTap: () => _unavailable(context),
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: AppSpace.s12,
            horizontal: AppSpace.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.photo_camera_rounded,
                size: 22,
                color: colors.accentInk,
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                'Photo grade',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: colors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
