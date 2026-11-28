import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microart/core/navigation/tab_navigation_controller.dart';
import 'package:microart/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  testWidgets(
      'Notification taps reload SQLite and the shield opens recognition',
      (tester) async {
    databaseFactory = databaseFactorySqflitePlugin;
    SharedPreferences.setMockInitialValues({});
    TabNavigationController.requestedTabIndex.value = 0;
    addTearDown(() => TabNavigationController.requestedTabIndex.value = 0);

    final messenger = tester.binding.defaultBinaryMessenger;
    const db = MethodChannel('com.tekartik.sqflite');
    const overlay = MethodChannel('x-slayer/overlay_channel');
    final notifications = <Map<String, Object?>>[];

    messenger.setMockMethodCallHandler(overlay, (call) async => false);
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

    void addNotification(String title) {
      notifications.insert(0, {
        'id': notifications.length + 1,
        'title': title,
        'body': 'Test',
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });
    }

    await tester.pumpWidget(const MicroArtApp());
    await tester.pumpAndSettle();
    final notificationTab = find.descendant(
        of: find.byType(BottomAppBar), matching: find.text('Thông báo'));

    addNotification('First result');
    await tester.tap(notificationTab);
    await tester.pumpAndSettle();
    expect(find.text('First result'), findsOneWidget);

    addNotification('Second result');
    await tester.tap(notificationTab);
    await tester.pumpAndSettle();
    expect(find.text('Second result'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(TabNavigationController.requestedTabIndex.value, 0);
    expect(find.text('Lưu ý khi nhận diện'), findsOneWidget);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
