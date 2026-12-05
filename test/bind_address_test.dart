import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kazumi_web/server.dart';

void main() {
  test('resolveBindAddresses', () async {
    expect((await KazumiWebServer.resolveBindAddresses(null)).single.address,
        '0.0.0.0');
    expect(
        (await KazumiWebServer.resolveBindAddresses('127.0.0.1, 127.0.0.2'))
            .map((a) => a.address),
        ['127.0.0.1', '127.0.0.2']);
    final lo = (await NetworkInterface.list(
            includeLoopback: true, type: InternetAddressType.IPv4))
        .firstWhere((i) => i.addresses.any((a) => a.isLoopback));
    expect((await KazumiWebServer.resolveBindAddresses(lo.name)).first.isLoopback,
        isTrue);
    expect(KazumiWebServer.resolveBindAddresses('nope0'), throwsArgumentError);
  });
}
