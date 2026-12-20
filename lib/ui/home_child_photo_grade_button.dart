import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../l10n/copy.dart';
import 'membership.dart';

/// Photo grading is a membership feature. A non-member is asked to upgrade.
class HomeChildPhotoGradeButton extends ConsumerWidget {
  const HomeChildPhotoGradeButton({
    super.key,
    required this.learnerId,
    this.compact = false,
  });

  final String learnerId;
  final bool compact;

  void _open(BuildContext context, WidgetRef ref) {
    final app = ref.read(appProvider);
    if (!app.vipOpen) {
      promptMembershipUpgrade(
        context,
        Copy.of(context).photoNeedsMembership,
      );
      return;
    }
    context.push('/photo-grade/$learnerId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    if (!compact) {
      return OutlinedButton.icon(
        onPressed: () => _open(context, ref),
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: Text(Copy.of(context).homeCheckWork),
      );
    }
    return InkWell(
      onTap: () => _open(context, ref),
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
