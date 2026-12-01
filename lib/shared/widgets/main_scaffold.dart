import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/navigation/tab_navigation_controller.dart';
import '../../features/recognition/recognition_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/guide/guide_screen.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  int _notificationRefresh = 0;

  @override
  void initState() {
    super.initState();
    TabNavigationController.requestedTabIndex.addListener(_onTabRequested);
  }

  @override
  void dispose() {
    TabNavigationController.requestedTabIndex.removeListener(_onTabRequested);
    super.dispose();
  }

  // Nguồn duy nhất cập nhật _currentIndex — cả bấm tay lẫn điều hướng
  // từ overlay đều đi qua notifier này, không set _currentIndex trực
  // tiếp ở đâu khác nữa.
  void _onTabRequested() {
    final requested = TabNavigationController.requestedTabIndex.value;
    if (requested != _currentIndex) {
      setState(() => _currentIndex = requested);
    }
  }

  void _onNavTap(int index) {
    if (index == 2) setState(() => _notificationRefresh++);
    TabNavigationController.requestedTabIndex.value = index;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const RecognitionScreen(),
          const HistoryScreen(),
          NotificationsScreen(refreshRevision: _notificationRefresh),
          const GuideScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onNavTap,
        destinations: [
          NavigationDestination(
            label: 'Nhận diện',
            icon: _navIcon('home_outline', colors.onSurfaceVariant),
            selectedIcon: _navIcon('home', colors.primary),
          ),
          NavigationDestination(
            label: 'Lịch sử',
            icon: _navIcon('history', colors.onSurfaceVariant),
            selectedIcon: Icon(
              Icons.watch_later,
              color: colors.primary,
            ),
          ),
          NavigationDestination(
            label: 'Thông báo',
            icon: _navIcon('notifications_outline', colors.onSurfaceVariant),
            selectedIcon: _navIcon('notifications', colors.primary),
          ),
          NavigationDestination(
            label: 'Hướng dẫn',
            icon: _navIcon('guide_outline', colors.onSurfaceVariant),
            selectedIcon: _navIcon('guide', colors.primary),
          ),
        ],
      ),
    );
  }

  Widget _navIcon(String asset, Color color) {
    return SvgPicture.asset(
      'assets/icons/$asset.svg',
      width: 24,
      height: 24,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
