import 'dart:io';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../domain/core.dart';
import '../l10n/copy.dart';

/// Home card and the mistake book use this same portrait size.
const double childPortraitSize = 72;

/// Grade in a small peach chip. Fully rounded, 12px unless a size is passed.
class ChildGradeChip extends StatelessWidget {
  const ChildGradeChip({super.key, required this.label, this.fontSize});

  final String label;

  /// Defaults to 12 on every page.
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final nameStyle = Theme.of(context).textTheme.titleMedium;
    final size = fontSize ?? 12;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.peach,
        borderRadius: BorderRadius.circular(AppSpace.rPill),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: fontSize == null ? 8 : 10,
          vertical: fontSize == null ? 2 : 4,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: nameStyle?.copyWith(
            fontSize: size,
            fontWeight: fontSize == null ? null : FontWeight.w600,
            color: colors.text,
          ),
        ),
      ),
    );
  }
}

/// Compact identity row: portrait, name, and grade, vertically centered.
/// [streakLabel] sits on the right, used by the folded home card.
class ChildIdentityBar extends StatelessWidget {
  const ChildIdentityBar({
    super.key,
    required this.avatarId,
    required this.name,
    required this.gradeLabel,
    this.streakLabel,
  });

  final String avatarId;
  final String name;
  final String gradeLabel;
  final String? streakLabel;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final nameStyle = Theme.of(context).textTheme.titleMedium;
    final streak = streakLabel;
    final showStreak = streak != null && streak.isNotEmpty;
    final identity = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: nameStyle,
          ),
        ),
        if (gradeLabel.isNotEmpty) ...[
          const SizedBox(width: AppSpace.s8),
          ChildGradeChip(label: gradeLabel),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ChildAvatar(id: avatarId, size: 40),
          const SizedBox(width: AppSpace.s12),
          if (showStreak) Expanded(child: identity) else identity,
          if (showStreak) ...[
            const SizedBox(width: AppSpace.s8),
            Icon(
              Icons.local_fire_department_rounded,
              size: 14,
              color: colors.warning,
            ),
            const SizedBox(width: 2),
            Text(
              streak,
              maxLines: 1,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.text),
            ),
          ],
        ],
      ),
    );
  }
}

/// Name, then the grade chip. Shared by the home card and the mistake book.
class ChildNameGrade extends StatelessWidget {
  const ChildNameGrade({
    super.key,
    required this.name,
    required this.gradeLabel,
  });

  final String name;
  final String gradeLabel;

  @override
  Widget build(BuildContext context) {
    final nameStyle = Theme.of(context).textTheme.titleMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: nameStyle,
          ),
        ),
        if (gradeLabel.isNotEmpty) ...[
          const SizedBox(width: AppSpace.s8),
          Flexible(child: ChildGradeChip(label: gradeLabel)),
        ],
      ],
    );
  }
}

/// Illustrated kid + animal portraits for child profiles.
/// Asset files live at `assets/avatars/<id>.jpg`.
String avatarAssetPath(String id) => 'assets/avatars/$id.jpg';

/// Warm fallback so a missing asset never leaves a blank chip.
const _fallbackFills = <String, Color>{
  'sprout': Color(0xFFB7D7B8),
  'petal': Color(0xFFF0C0D0),
  'acorn': Color(0xFFA9D0E0),
  'daisy': Color(0xFFE4C48A),
  'sunny': Color(0xFFFFE08A),
  'maple': Color(0xFFFFA07A),
  'river': Color(0xFF64B5F6),
  'cedar': Color(0xFFFFB74D),
  'wren': Color(0xFFFF6B9D),
  'noah': Color(0xFF5C7CFA),
  'piper': Color(0xFFB388FF),
  'leo': Color(0xFF38B2A8),
  'lion': Color(0xFFFFC94A),
  'seal': Color(0xFFA9D0E0),
  'squirrel': Color(0xFFD4A574),
  'zebra': Color(0xFFE8E4DC),
  'owl': Color(0xFFC4A574),
  'whale': Color(0xFF7EB6D9),
  'giraffe': Color(0xFFE8B86D),
  'peacock': Color(0xFF5BA88A),
  'fox': Color(0xFFE8913A),
  'panda': Color(0xFFD0D0D0),
  'penguin': Color(0xFF9BB5C9),
  'bunny': Color(0xFFE8D4E0),
};

Color _surfaceOf(BuildContext context) {
  return Theme.of(context).extension<AppColors>()?.surface ??
      Theme.of(context).colorScheme.surface;
}

Color _borderOf(BuildContext context) {
  return Theme.of(context).extension<AppColors>()?.border ??
      Theme.of(context).colorScheme.outlineVariant;
}

List<BoxShadow> _shadowOf(BuildContext context) {
  return Theme.of(context).extension<AppColors>()?.cardShadow ?? const [];
}

class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    super.key,
    required this.id,
    this.size = 48,
    this.circle = false,
  });

  final String id;
  final double size;

  /// Fully round portrait with a thin border.
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final photo = photoAvatarPath(id);
    final resolved = photo != null
        ? id
        : (learnerAvatarIds.contains(id) ? id : learnerAvatarIds.first);
    final borderWidth = circle ? 2.0 : 1.0;
    final radius = circle ? size / 2 : size * 0.22;
    final file = photo == null ? null : File(photo);
    final hasPhoto = file != null && file.existsSync();
    return Align(
      alignment: Alignment.center,
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _surfaceOf(context),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: _borderOf(context), width: borderWidth),
            boxShadow: circle ? const [] : _shadowOf(context),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              radius > borderWidth ? radius - borderWidth : 0,
            ),
            child: hasPhoto
                ? Image.file(
                    file,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                  )
                : Image.asset(
                    avatarAssetPath(
                      photo == null ? resolved : learnerAvatarIds.first,
                    ),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                    errorBuilder: (context, error, stack) {
                      debugPrint('Avatar asset failed ($resolved): $error');
                      return _AvatarFallback(
                        id: photo == null ? resolved : '',
                        size: size,
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

/// Returned when the sheet's camera button is chosen.
const childAvatarCamera = '+camera';

/// Returned when the sheet's album button is chosen.
const childAvatarGallery = '+gallery';

/// Every picture, with camera and album buttons along the bottom.
Future<String?> showChildAvatarChoices(
  BuildContext context, {
  required String selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final t = Copy.of(context);
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: Column(
            children: [
              Text(
                t.chooseAvatar,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpace.s16),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _AvatarGrid(ids: learnerAvatarIds, selected: selected),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.pop(context, childAvatarCamera),
                        icon: const Icon(Icons.photo_camera_outlined),
                        label: Text(t.takePhoto),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.pop(context, childAvatarGallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(t.photoAlbum),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AvatarGrid extends StatelessWidget {
  const _AvatarGrid({required this.ids, required this.selected});

  final List<String> ids;
  final String selected;

  @override
  Widget build(BuildContext context) {
    final accent =
        Theme.of(context).extension<AppColors>()?.accent ??
        Theme.of(context).colorScheme.primary;
    final border = _borderOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 4;
        const gap = AppSpace.s12;
        final chip = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final id in ids)
              Semantics(
                button: true,
                selected: id == selected,
                label: id,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.pop(context, id),
                  child: AnimatedContainer(
                    duration: motionFast,
                    width: chip,
                    height: chip,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: id == selected ? accent : border,
                        width: id == selected ? 3 : 1.5,
                      ),
                    ),
                    child: ChildAvatar(id: id, size: chip - 8),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _AvatarFallback extends StatelessWidget {
  const _AvatarFallback({required this.id, required this.size});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fill = _fallbackFills[id] ?? const Color(0xFFE4C48A);
    return ColoredBox(
      color: fill,
      child: Center(
        child: Text(
          id.isEmpty ? '?' : id[0].toUpperCase(),
          style: TextStyle(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C2330),
          ),
        ),
      ),
    );
  }
}

class AvatarPicker extends StatelessWidget {
  const AvatarPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final border = _borderOf(context);
    final surface = _surfaceOf(context);
    // Two short horizontal rows keep kids + animals on the first screen.
    return Material(
      color: surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        side: BorderSide(color: border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionLabel(t.kidAvatars),
            const SizedBox(height: AppSpace.s8),
            _AvatarRow(
              ids: kidAvatarIds,
              selected: selected,
              onSelected: onSelected,
            ),
            const SizedBox(height: AppSpace.s16),
            _SectionLabel(t.animalAvatars),
            const SizedBox(height: AppSpace.s8),
            _AvatarRow(
              ids: animalAvatarIds,
              selected: selected,
              onSelected: onSelected,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AvatarRow extends StatelessWidget {
  const _AvatarRow({
    required this.ids,
    required this.selected,
    required this.onSelected,
  });

  final List<String> ids;
  final String selected;
  final ValueChanged<String> onSelected;

  static const _chip = 56.0;

  @override
  Widget build(BuildContext context) {
    final accent =
        Theme.of(context).extension<AppColors>()?.accent ??
        Theme.of(context).colorScheme.primary;
    final border = _borderOf(context);
    // Eager Row (not ListView.builder) so all 12 chips exist for tests and
    // semantics; the parent page scrolls vertically if needed.
    return SizedBox(
      height: _chip + 8,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
        child: Row(
          children: [
            for (var i = 0; i < ids.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.s8),
              Semantics(
                button: true,
                selected: ids[i] == selected,
                label: ids[i],
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onSelected(ids[i]),
                  child: AnimatedContainer(
                    duration: motionFast,
                    width: _chip,
                    height: _chip,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: ids[i] == selected ? accent : border,
                        width: ids[i] == selected ? 3 : 1.5,
                      ),
                    ),
                    child: ChildAvatar(id: ids[i], size: _chip - 8),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Warm the decoder so the add-learner picker does not flash empty chips.
Future<void> precacheLearnerAvatars(BuildContext context) async {
  await Future.wait([
    for (final id in learnerAvatarIds)
      precacheImage(AssetImage(avatarAssetPath(id)), context),
  ]);
}
