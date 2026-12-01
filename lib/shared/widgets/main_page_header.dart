import 'package:flutter/material.dart';

class MainPageHeader extends StatelessWidget {
  const MainPageHeader({
    super.key,
    required this.title,
    this.actions = const [],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final progress = (constraints.scrollOffset / 64).clamp(0.0, 1.0);
        final titleOffset = Offset(0, -8 * progress);

        return SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          actionsPadding: const EdgeInsets.only(right: 12),
          title: Transform.translate(
            offset: titleOffset,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 26 - 6 * progress,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          actions: [
            for (final action in actions)
              Transform.translate(
                offset: titleOffset,
                transformHitTests: false,
                child: Transform.scale(
                  scale: 1 - 0.08 * progress,
                  transformHitTests: false,
                  child: action,
                ),
              ),
          ],
        );
      },
    );
  }
}
