import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kazumi_web/bangumi_service.dart';
import 'package:kazumi_web/core/library_store.dart';
import 'package:kazumi_web/core/plugin_registry.dart';
import 'package:kazumi_web/server.dart';
import 'package:kazumi_web/services/storage/storage.dart';
import 'package:kazumi_web/core/source_resolver.dart';

void main() {
  test('/api/network: list, validate, persist; binds only chosen address',
      () async {
    final dir = await Directory.systemTemp.createTemp('kw');
    addTearDown(() => dir.delete(recursive: true));
    await GStorage.init(dir.path);
    final reg = PluginRegistry();
    await reg.init(dir.path);
    final lib = LibraryStore();
    await lib.init(dir.path);
    final server = KazumiWebServer(
        registry: reg,
        resolver: SourceResolver(),
        library: lib,
        bangumi: BangumiService(),
        webDir: dir);
    await server.start(port: 0, addresses: [InternetAddress('127.0.0.1')]);
    addTearDown(server.stop);
    final base = 'http://127.0.0.1:${server.port}';
    final c = HttpClient();

    Future<(int, Map)> call(String method, String body) async {
      final r = await c.openUrl(method, Uri.parse('$base/api/network'));
      if (body.isNotEmpty) {
        r.headers.contentType = ContentType.json;
        r.write(body);
      }
      final res = await r.close();
      return (res.statusCode, jsonDecode(await utf8.decoder.bind(res).join()) as Map);
    }

    var (code, j) = await call('GET', '');
    expect(code, 200);
    expect(j['current'], ['127.0.0.1']);
    expect((j['interfaces'] as List).isNotEmpty, isTrue);

    (code, j) = await call('PUT', '{"bind":"nope0"}');
    expect(code, 400);
    expect(GStorage.getSetting(SettingsKeys.serverBind), '');

    (code, j) = await call('PUT', '{"bind":"127.0.0.1"}');
    expect(code, 200);
    expect(GStorage.getSetting(SettingsKeys.serverBind), '127.0.0.1');
  });
}
