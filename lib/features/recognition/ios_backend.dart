import 'dart:convert';
import 'dart:io';

import 'firebase_endpoint.dart';

typedef AnalysisReply = ({int statusCode, String body});
typedef AnalysisSender = Future<AnalysisReply> Function(
  Uri endpoint,
  List<int> body, {
  required String code,
  required Duration timeout,
});

class IosLaptopEndpoint {
  const IosLaptopEndpoint(this.uri, this.code);

  final Uri uri;
  final String code;
}

Future<AnalysisReply> sendAnalysisRequest(
  Uri endpoint,
  List<int> body, {
  required String code,
  required Duration timeout,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  Future<AnalysisReply> send() async {
    final request = await client.postUrl(endpoint);
    request.followRedirects = false;
    if (code.isNotEmpty) request.headers.set('X-MicroAct-Code', code);
    request.headers.contentType = ContentType.json;
    request.contentLength = body.length;
    request.add(body);
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    return (statusCode: response.statusCode, body: text);
  }

  try {
    return await send().timeout(timeout);
  } finally {
    client.close(force: true);
  }
}

Future<IosLaptopEndpoint?> findIosLaptop(
  String databaseUrl,
  String code, {
  Future<Uri> Function(String) lookup = readCloudflareEndpoint,
  AnalysisSender send = sendAnalysisRequest,
}) async {
  if (databaseUrl.isEmpty || code.isEmpty) return null;

  Future<IosLaptopEndpoint?> probe() async {
    final origin = await lookup(databaseUrl);
    final endpoint = origin.resolve('/automatic');
    final reply = await send(
      endpoint,
      utf8.encode('{}'),
      code: code,
      timeout: const Duration(seconds: 4),
    );
    if (reply.statusCode != HttpStatus.ok) return null;
    final body = jsonDecode(reply.body);
    return body is Map && body['ready'] == true
        ? IosLaptopEndpoint(endpoint, code)
        : null;
  }

  try {
    return await probe().timeout(const Duration(seconds: 7));
  } catch (_) {
    return null;
  }
}

Future<AnalysisReply> sendIosAnalysis(
  Uri modalEndpoint,
  IosLaptopEndpoint? laptop,
  List<int> body, {
  AnalysisSender send = sendAnalysisRequest,
}) async {
  if (laptop != null) {
    try {
      final reply = await send(
        laptop.uri,
        body,
        code: laptop.code,
        timeout: const Duration(seconds: 50),
      );
      if (reply.statusCode == HttpStatus.ok) {
        // Both conclusions and insufficient evidence are valid responses.
        // A content/decode error should also reach the user without a retry.
        final data = jsonDecode(reply.body);
        if (data is Map && (data['final'] is Map || data['error'] != null)) {
          return reply;
        }
      } else if (reply.statusCode == HttpStatus.badRequest ||
          reply.statusCode == HttpStatus.requestEntityTooLarge ||
          reply.statusCode == HttpStatus.unprocessableEntity) {
        return reply;
      }
    } catch (_) {
      // Connection or protocol failure: retry once via Modal.
    }
  }
  return send(
    modalEndpoint,
    body,
    code: '',
    timeout: const Duration(seconds: 200),
  );
}
