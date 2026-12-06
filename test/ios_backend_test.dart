import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:microart/features/recognition/ios_backend.dart';

void main() {
  final origin = Uri.parse('https://example.trycloudflare.com');
  final laptop = IosLaptopEndpoint(origin.resolve('/automatic'), 'test-code');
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
        return (statusCode: 200, body: '{"ready":true}');
      },
    );

    expect(result?.uri, laptop.uri);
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
          (statusCode: 401, body: '{}'),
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
        return (statusCode: 200, body: '{"final":{"status":"inconclusive"}}');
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
          return (statusCode: 503, body: '{}');
        }
        expect(code, isEmpty);
        return (statusCode: 200, body: '{"final":{"status":"real"}}');
      },
    );
    expect(requests, [laptop.uri, modal]);
    expect(response.body, contains('real'));
  });
}
