import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microart/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final isReal in [true, false]) {
    testWidgets('Full recognition label fits in both overlay sizes ($isReal)',
        (tester) async {
      final label = isReal
          ? 'Chưa phát hiện dấu hiệu giả mạo'
          : 'Phát hiện dấu hiệu giả mạo';
      final compactLabel = isReal
          ? 'Chưa phát hiện\ndấu hiệu giả mạo'
          : 'Phát hiện\ndấu hiệu giả mạo';
      const note =
          'Khó quan sát chuyển động trong đoạn video này. Bạn có thể kiểm tra lại khi thấy rõ mặt hơn.';
      SharedPreferences.setMockInitialValues({
        'pending_result': jsonEncode({
          'isReal': isReal,
          'confidence': 100.0,
          'description': note,
          'shortDescription': note,
        }),
        'screen_w_dp': 320.0,
        'screen_h_dp': 640.0,
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(180, 180);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      const window = MethodChannel('x-slayer/overlay_channel');
      const overlay = MethodChannel('x-slayer/overlay');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(window, (call) async {
        return call.method == 'getOverlayPosition'
            ? {'x': 0.0, 'y': 0.0}
            : true;
      });
      messenger.setMockMethodCallHandler(overlay, (call) async {
        final args = call.arguments as Map;
        tester.view.physicalSize = Size(
          (args['width'] as int).toDouble(),
          (args['height'] as int).toDouble(),
        );
        return true;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(window, null);
        messenger.setMockMethodCallHandler(overlay, null);
      });

      overlayMain();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.check));
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(tester.view.physicalSize, const Size(196, 80));
      expect(tester.takeException(), isNull);
      final title = tester.widget<Text>(find.text(compactLabel));
      final score = tester.widget<Text>(find.text('100.0%'));
      expect(title.maxLines, 2);
      expect(title.softWrap, isFalse);
      expect(title.style?.fontSize, 15);
      expect(score.style?.fontSize, 14);
      expect(score.style?.color, isReal ? Colors.white : title.style?.color);

      await tester.tap(find.text(compactLabel));
      await tester.pumpAndSettle();
      expect(tester.view.physicalSize, const Size(280, 220));
      expect(tester.takeException(), isNull);
      expect(find.text(label), findsOneWidget);
      expect(find.text('100.0%'), findsOneWidget);
      final expandedTitle = tester.widget<Text>(find.text(label));
      final expandedScore = tester.widget<Text>(find.text('100.0%'));
      final description = tester.widget<Text>(find.text(note));
      expect(expandedTitle.style?.color, title.style?.color);
      expect(expandedScore.style?.color, expandedTitle.style?.color);
      expect(description.style?.color, Colors.white70);
    });
  }
}
