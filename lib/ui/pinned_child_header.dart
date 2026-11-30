import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Keeps a child card pinned while the page below it scrolls.
///
/// When [fold] is set, the card folds after the list leaves the top, and
/// opens again only when the list is back at the very top.
class PinnedChildHeader extends StatefulWidget {
  const PinnedChildHeader({
    super.key,
    required this.header,
    required this.child,
    this.onCollapsed,
    this.fold = true,
    this.gap = AppSpace.s16,
  });

  final Widget Function(bool collapsed) header;
  final Widget child;
  final ValueChanged<bool>? onCollapsed;
  final bool fold;
  final double gap;

  @override
  State<PinnedChildHeader> createState() => _PinnedChildHeaderState();
}

class _PinnedChildHeaderState extends State<PinnedChildHeader> {
  final _scroll = ScrollController();
  var _collapsed = false;

  static const _foldAfter = 120.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!widget.fold || !_scroll.hasClients) return;
    final pixels = _scroll.position.pixels;
    final next = _collapsed ? pixels > 0 : pixels > _foldAfter;
    if (next == _collapsed) return;
    setState(() => _collapsed = next);
    widget.onCollapsed?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.header(_collapsed),
        SizedBox(height: widget.gap),
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
