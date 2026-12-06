import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:microart/features/recognition/ios_backend.dart';

void main() {
  final origin = Uri.parse('https://example.trycloudflare.com');
  final laptop = IosLaptopEndpoint(origin, 'test-code');
  final modal = Uri.parse('https://example.modal.run');
  final payload = utf8.encode('{"video_base64":"test"}');

  test('authenticated probe returns the automatic endpoint', () async {
    final result = await findIosLaptop(
      'database',
      laptop.code,
      lookup: (_) async => origin,
      send: (uri, body, {required code, required timeout}) async {
        expect(uri, laptop.uri);
        expect(code, laptop.code);
        expect(utf8.decode(body), '{}');
        return const AnalysisReply(200, '{"final":null}');
      },
    );

    expect(result?.uri, laptop.uri);
    expect(result?.previewFrameCount, 0);
  });

  test('Preview uses the advertised frame count and waits for manual review',
      () async {
    final preview = await findIosLaptop(
      'database',
      laptop.code,
      lookup: (_) async => origin,
      send: (uri, _, {required code, required timeout}) async {
        expect(uri, origin);
        return const AnalysisReply(200, '{"final":null}',
            previewFrameCount: 10);
      },
    );
    expect(preview?.previewFrameCount, 10);
    final frames =
        utf8.encode(jsonEncode({'frames_base64': List.filled(10, 'test')}));
    final response = await sendIosAnalysis(
      modal,
      preview,
      frames,
      send: (uri, body, {required code, required timeout}) async {
        expect(uri, origin);
        expect(code, laptop.code);
        expect(body, frames);
        expect(timeout.inSeconds, greaterThan(90));
        return const AnalysisReply(
            200, '{"final":null,"notes":"Chế độ đã đổi."}');
      },
    );
    expect(response.body, contains('Chế độ đã đổi.'));
  });

  test('a Preview submission that loses connection never goes to Modal',
      () async {
    final preview =
        IosLaptopEndpoint(origin, laptop.code, previewFrameCount: 3);
    final requests = <Uri>[];
    await expectLater(
      sendIosAnalysis(
        modal,
        preview,
        utf8.encode('{"frames_base64":["a","b","c"]}'),
        send: (uri, _, {required code, required timeout}) async {
          requests.add(uri);
          throw StateError('connection lost');
        },
      ),
      throwsStateError,
    );
    expect(requests, [origin]);
  });

  test('absent code or rejected laptop authorization skips laptop upload',
      () async {
    final unconfigured = await findIosLaptop(
      'database',
      '',
      lookup: (_) async => throw StateError('unexpected lookup'),
    );
    expect(unconfigured, isNull);
    final unauthorized = await findIosLaptop(
      'database',
      laptop.code,
      lookup: (_) async => origin,
      send: (_, __, {required code, required timeout}) async =>
          const AnalysisReply(401, '{}'),
    );
    expect(unauthorized, isNull);
  });

  test('inconclusive laptop verdict is returned without a Modal retry',
      () async {
    final response = await sendIosAnalysis(
      modal,
      laptop,
      payload,
      send: (uri, body, {required code, required timeout}) async {
        expect(uri, laptop.uri);
        expect(code, laptop.code);
        expect(body, payload);
        return const AnalysisReply(200, '{"final":{"status":"inconclusive"}}');
      },
    );
    expect(response.body, contains('inconclusive'));
  });

  test('a failed laptop upload retries on Modal without the laptop code',
      () async {
    final requests = <Uri>[];
    final response = await sendIosAnalysis(
      modal,
      laptop,
      payload,
      send: (uri, body, {required code, required timeout}) async {
        requests.add(uri);
        expect(body, payload);
        if (uri == laptop.uri) {
          expect(code, laptop.code);
          return const AnalysisReply(503, '{}');
        }
        expect(code, isEmpty);
        return const AnalysisReply(200, '{"final":{"status":"real"}}');
      },
    );
    expect(requests, [laptop.uri, modal]);
    expect(response.body, contains('real'));
  });
}
