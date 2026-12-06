import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:microart/features/recognition/recognition_screen.dart';
import 'package:microart/features/recognition/video_exclusion_screen.dart';

void main() {
  testWidgets(
      'iPhone recognition asks first, then opens Photos without the overlay plugin',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    const overlay = MethodChannel('x-slayer/overlay_channel');
    const picker = MethodChannel('plugins.flutter.io/image_picker');
    final messenger = tester.binding.defaultBinaryMessenger;
    final overlayCalls = <String>[];
    final pickerCalls = <String>[];
    messenger.setMockMethodCallHandler(overlay, (call) async {
      overlayCalls.add(call.method);
      return false;
    });
    messenger.setMockMethodCallHandler(picker, (call) async {
      pickerCalls.add(call.method);
      return null;
    });
    try {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: RecognitionScreen()),
      ));
      final start = find.byType(ElevatedButton);
      await tester.ensureVisible(start);
      expect(tester.widget<ElevatedButton>(start).onPressed, isNotNull);
      expect(find.byType(OutlinedButton), findsNothing);
      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Lưu ý khi nhận diện'), findsOneWidget);
      expect(pickerCalls, isEmpty);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(pickerCalls, isEmpty);

      await tester.tap(start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Đã hiểu, tiếp tục'));
      await tester.pumpAndSettle();
      expect(overlayCalls, isEmpty);
      expect(pickerCalls, ['pickVideo']);
      expect(tester.widget<ElevatedButton>(start).onPressed, isNotNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(overlay, null);
      messenger.setMockMethodCallHandler(picker, null);
    }
  });

  testWidgets('exclusion uses coordinates of the displayed video frame',
      (tester) async {
    final thumbnail = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk'
      '+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    );
    VideoExclusion? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await Navigator.of(context).push<VideoExclusion>(
              MaterialPageRoute(
                builder: (_) => VideoExclusionScreen(
                  thumbnail: thumbnail,
                  videoSize: const Size(720, 1280),
                ),
              ),
            );
          },
          child: const Text('Open'),
        ),
      ),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final frame =
        tester.getRect(find.byKey(const ValueKey('videoExclusionFrame')));
    final start =
        Offset(frame.left + frame.width * .6, frame.top + frame.height * .1);
    final end =
        Offset(frame.left + frame.width * .9, frame.top + frame.height * .3);
    final gesture = await tester.startGesture(start);
    await gesture.moveTo(Offset.lerp(start, end, .5)!);
    await gesture.moveTo(end);
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    final bounds = result!.bounds!;
    expect(bounds.left, closeTo(.6, .01));
    expect(bounds.top, closeTo(.1, .01));
    expect(bounds.width, closeTo(.3, .01));
    expect(bounds.height, closeTo(.2, .01));
  });
}
