import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';
import '../l10n/copy.dart';
import '../pages/extra_pages.dart';
import '../pages/home_pages.dart';
import '../pages/learn_pages.dart';
import '../pages/report_page.dart';

const tabsPageKey = ValueKey<String>('main-tabs');

class MainTabs extends StatefulWidget {
  const MainTabs({
    super.key,
    required this.index,
    this.trickId,
    this.learnerId,
    this.reportLearnerId,
  });

  final int index;
  final String? trickId;
  final String? learnerId;
  final String? reportLearnerId;

  @override
  State<MainTabs> createState() => _MainTabsState();
}

class _MainTabsState extends State<MainTabs> {
  final _visited = <int>{};

  @override
  void initState() {
    super.initState();
    _visited.add(widget.index);
  }

  @override
  void didUpdateWidget(MainTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(
        index: widget.index,
        sizing: StackFit.expand,
        children: [
          _visited.contains(0)
              ? const ChildHomePage()
              : const SizedBox.shrink(),
          _visited.contains(1) ? _practice() : const SizedBox.shrink(),
          _visited.contains(2) ? _report() : const SizedBox.shrink(),
          _visited.contains(3)
              ? const SettingsPage(child: true)
              : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: ChildNavBar(index: widget.index),
    );
  }

  Widget _practice() {
    return Stack(
      fit: StackFit.expand,
      children: [
        TricksPage(learnerId: widget.learnerId),
        if (widget.trickId != null)
          TrickDetailPage(
            key: ValueKey(widget.trickId),
            id: widget.trickId!,
            learnerId: widget.learnerId,
          ),
      ],
    );
  }

  Widget _report() => ChildrenReportPage(learnerId: widget.reportLearnerId);
}

class ChildNavBar extends StatelessWidget {
  const ChildNavBar({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    return NavigationBar(
      selectedIndex: index,
      height: 72,
      backgroundColor: colors.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      indicatorColor: colors.accent,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (value) {
        switch (value) {
          case 0:
            context.go('/child');
          case 1:
            context.go('/tricks');
          case 2:
            context.go('/report');
          case 3:
            context.go('/prefs');
        }
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_rounded),
          selectedIcon: const Icon(Icons.home_rounded),
          label: t.home,
        ),
        NavigationDestination(
          icon: const Icon(Icons.grid_view_rounded),
          selectedIcon: const Icon(Icons.grid_view_rounded),
          label: t.allTricks,
        ),
        NavigationDestination(
          icon: const Icon(Icons.bar_chart_rounded),
          selectedIcon: const Icon(Icons.bar_chart_rounded),
          label: t.report,
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_rounded),
          selectedIcon: const Icon(Icons.person_rounded),
          label: t.me,
        ),
      ],
    );
  }
}
