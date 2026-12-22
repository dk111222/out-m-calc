import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../l10n/copy.dart';
import 'membership.dart';

/// Opens photo grading for the current learner, including a local guest.
class HomeChildPhotoGradeButton extends StatelessWidget {
  const HomeChildPhotoGradeButton({
    super.key,
    required this.learnerId,
    this.compact = false,
  });

  final String learnerId;
  final bool compact;

  void _open(BuildContext context) {
    if (!membershipOpen(context)) {
      promptMembershipUpgrade(
        context,
        Copy.of(context).photoGradeNeedsMembership,
      );
      return;
    }
    context.push('/photo-grade/$learnerId');
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (!compact) {
      return OutlinedButton.icon(
        onPressed: () => _open(context),
        icon: const Icon(Icons.photo_camera_outlined, size: 18),
        label: Text(Copy.of(context).homeCheckWork),
      );
    }
    return InkWell(
      onTap: () => _open(context),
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
