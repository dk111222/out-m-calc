import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../l10n/copy.dart';

/// Where the empty-child bar goes.
///
/// [me] opens the Me tab. [add] opens the add-child form.
enum AddChildGuideDestination { me, add }

const addChildGuideDestination = AddChildGuideDestination.me;

String addChildGuideLocation([
  AddChildGuideDestination destination = addChildGuideDestination,
]) {
  return switch (destination) {
    AddChildGuideDestination.me => '/prefs',
    AddChildGuideDestination.add => '/learner/new',
  };
}

/// Home, the tricks list, and the report tab. Nowhere else.
bool showAddChildGuide({
  required bool ready,
  required bool signedIn,
  required bool hasLearner,
  required String path,
}) {
  if (!ready || !signedIn || hasLearner) return false;
  return path == '/child' || path == '/tricks' || path == '/report';
}

/// Floating prompt shown until a child exists, centered on the screen.
class AddChildGuideOverlay extends ConsumerStatefulWidget {
  const AddChildGuideOverlay({
    super.key,
    required this.onOpen,
    required this.router,
  });

  final VoidCallback onOpen;
  final GoRouter router;

  @override
  ConsumerState<AddChildGuideOverlay> createState() =>
      _AddChildGuideOverlayState();
}

class _AddChildGuideOverlayState extends ConsumerState<AddChildGuideOverlay> {
  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_onRoute);
  }

  @override
  void didUpdateWidget(AddChildGuideOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.router != widget.router) {
      oldWidget.router.routerDelegate.removeListener(_onRoute);
      widget.router.routerDelegate.addListener(_onRoute);
    }
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  void _onRoute() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final path = widget.router.routeInformationProvider.value.uri.path;
    if (!showAddChildGuide(
      ready: app.ready,
      signedIn: app.settings.signedIn,
      hasLearner: app.learners.isNotEmpty,
      path: path,
    )) {
      return const SizedBox.shrink();
    }
    return SafeArea(
      child: Center(child: AddChildGuideBar(onTap: widget.onOpen)),
    );
  }
}

class AddChildGuideBar extends StatelessWidget {
  const AddChildGuideBar({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final t = Copy.of(context);
    return Material(
      color: colors.butter,
      elevation: 0,
      shadowColor: Colors.transparent,
      borderRadius: BorderRadius.circular(AppSpace.rPill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpace.rPill),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpace.rPill),
            boxShadow: colors.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Text(
              t.addChildGuide,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
