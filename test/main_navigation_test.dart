import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microart/core/navigation/tab_navigation_controller.dart';
import 'package:microart/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  testWidgets(
      'Material navigation fills the selected icon and keeps recognition available',
      (tester) async {
    databaseFactory = databaseFactorySqflitePlugin;
    SharedPreferences.setMockInitialValues({});
    TabNavigationController.requestedTabIndex.value = 0;
    addTearDown(() => TabNavigationController.requestedTabIndex.value = 0);

    final messenger = tester.binding.defaultBinaryMessenger;
    const db = MethodChannel('com.tekartik.sqflite');
    const overlay = MethodChannel('x-slayer/overlay_channel');
    final notifications = <Map<String, Object?>>[];

    var overlayGranted = true;
    messenger.setMockMethodCallHandler(overlay, (call) async => overlayGranted);
    messenger.setMockMethodCallHandler(db, (call) async {
      switch (call.method) {
        case 'getDatabasesPath':
          return '/test';
        case 'openDatabase':
          return 1;
        case 'execute':
          return null;
        case 'query':
          final sql = (call.arguments as Map)['sql'] as String;
          if (sql == 'PRAGMA user_version') {
            return [
              {'user_version': 5}
            ];
          }
          if (sql.contains('FROM notifications')) return notifications;
          return [];
        default:
          throw MissingPluginException(call.method);
      }
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(db, null);
      messenger.setMockMethodCallHandler(overlay, null);
    });

    void addNotification(String title, String body) {
      notifications.insert(0, {
        'id': notifications.length + 1,
        'title': title,
        'body': body,
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });
    }

    final platform = tester.binding.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.light;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const MicroArtApp());
    await tester.pumpAndSettle();
    final appBar = find.byType(AppBar);
    Finder titleInHeader(String title) =>
        find.descendant(of: appBar, matching: find.text(title));
    final theme = Theme.of(tester.element(appBar));
    expect(theme.brightness, Brightness.light);
    expect(theme.useMaterial3, isTrue);
    expect(find.byIcon(Icons.info_outline), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    final nav = find.byType(NavigationBar);
    final destinations = tester
        .widget<NavigationBar>(nav)
        .destinations
        .cast<NavigationDestination>();
    expect(find.byWidget(destinations[0].selectedIcon!), findsOneWidget);
    expect(
      (destinations[0].selectedIcon! as SvgPicture).colorFilter,
      ColorFilter.mode(theme.colorScheme.primary, BlendMode.srcIn),
    );

    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(appBar)).brightness, Brightness.dark);
    final notificationTab =
        find.descendant(of: nav, matching: find.text('Thông báo'));

    addNotification('First result', 'Kết quả: NGƯỜI THẬT — 84.6%');
    await tester.tap(notificationTab);
    await tester.pumpAndSettle();
    final markRead =
        find.descendant(of: appBar, matching: find.byType(TextButton));
    expect(find.text('Đọc tất cả'), findsOneWidget);
    expect(tester.getCenter(titleInHeader('Thông báo')).dy,
        closeTo(tester.getCenter(markRead).dy, 1));
    final activeDestinations = tester
        .widget<NavigationBar>(nav)
        .destinations
        .cast<NavigationDestination>();
    expect(find.byWidget(activeDestinations[2].selectedIcon!), findsOneWidget);
    expect(
      (activeDestinations[2].selectedIcon! as SvgPicture).colorFilter,
      ColorFilter.mode(
        Theme.of(tester.element(nav)).colorScheme.primary,
        BlendMode.srcIn,
      ),
    );
    expect(find.byWidget(activeDestinations[0].icon), findsOneWidget);
    expect(find.text('First result'), findsOneWidget);
    expect(
        find.text('Chưa phát hiện dấu hiệu giả mạo — 84.6%'), findsOneWidget);
    expect(find.textContaining('NGƯỜI THẬT'), findsNothing);

    addNotification('Second result', 'Phát hiện dấu hiệu giả mạo — 79.5%');
    await tester.tap(notificationTab);
    await tester.pumpAndSettle();
    expect(find.text('Second result'), findsOneWidget);
    expect(find.text('Phát hiện dấu hiệu giả mạo — 79.5%'), findsOneWidget);

    await tester.tap(find.descendant(of: nav, matching: find.text('Lịch sử')));
    await tester.pumpAndSettle();
    expect(tester.getCenter(titleInHeader('Lịch sử')).dy,
        closeTo(tester.getCenter(find.byIcon(Icons.delete_outline)).dy, 1));

    await tester
        .tap(find.descendant(of: nav, matching: find.text('Hướng dẫn')));
    await tester.pumpAndSettle();
    final guideTitle = titleInHeader('Hướng dẫn');
    final headerHeight = tester.getSize(appBar).height;
    final titleTop = tester.getTopLeft(guideTitle).dy;
    double guideTitleSize() => tester.widget<Text>(guideTitle).style!.fontSize!;
    final initialSize = guideTitleSize();
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    scroll.jumpTo(28);
    await tester.pumpAndSettle();
    final intermediateSize = guideTitleSize();
    final intermediateTop = tester.getTopLeft(guideTitle).dy;
    expect(intermediateSize, lessThan(initialSize));
    expect(intermediateTop, lessThan(titleTop));
    scroll.jumpTo(96);
    await tester.pumpAndSettle();
    expect(guideTitleSize(), lessThan(intermediateSize));
    expect(tester.getTopLeft(guideTitle).dy, lessThan(intermediateTop));
    expect(tester.getSize(appBar).height, headerHeight);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(guideTitleSize(), initialSize);
    expect(tester.getTopLeft(guideTitle).dy, titleTop);

    await tester
        .tap(find.descendant(of: nav, matching: find.text('Nhận diện')));
    await tester.pumpAndSettle();
    final startButton =
        find.byWidgetPredicate((widget) => widget is ElevatedButton);
    final lastStep = find.text(
      'KHÔNG chạm vào màn hình, chờ lấy dữ liệu và chạy phân tích để nhận kết quả',
    );
    expect(tester.getTopLeft(startButton).dy,
        greaterThan(tester.getBottomLeft(lastStep).dy));
    await tester.ensureVisible(startButton);
    await tester.pumpAndSettle();
    await tester.tap(startButton);
    await tester.pumpAndSettle();
    expect(TabNavigationController.requestedTabIndex.value, 0);
    expect(find.text('Lưu ý khi nhận diện'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();

    overlayGranted = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    final permissionButton = find.text('Cấp quyền để ứng dụng hoạt động');
    expect(tester.getTopLeft(permissionButton).dy,
        greaterThan(tester.getBottomLeft(startButton).dy));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
