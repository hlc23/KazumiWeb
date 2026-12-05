import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazumi_web/plugins/anti_crawler_config.dart';
import 'package:kazumi_web/plugins/api_rule_config.dart';
import 'package:kazumi_web/request/core/network_exception.dart';
import 'package:kazumi_web/services/plugin/plugin_cookie_manager.dart';
import 'package:kazumi_web/services/plugin/rule_engine.dart';
import 'package:kazumi_web/services/plugin/rule_engine_models.dart';

class _Fake implements RuleRequestExecutor {
  _Fake(this.status, this.body, [this.headers = const {}]);
  final int status;
  final String body;
  final Map<String, List<String>> headers;
  @override
  Future<String> execute(PreparedRuleRequest r, RuleExecutionConfig c,
      {CancelToken? cancelToken}) async {
    final ro = RequestOptions(path: r.url);
    final res = Response<String>(
        requestOptions: ro,
        statusCode: status,
        data: body,
        headers: Headers.fromMap(headers));
    throw NetworkException(
      type: NetworkExceptionType.badResponse,
      message: '$status',
      statusCode: status,
      rawError: DioException.badResponse(
          statusCode: status, requestOptions: ro, response: res),
    );
  }
}

RuleExecutionConfig _cfg() => RuleExecutionConfig(
      pluginName: 't',
      baseUrl: 'https://x.test',
      usePost: false,
      searchMode: RuleMode.xpath,
      chapterMode: RuleMode.xpath,
      searchUrl: 'https://x.test/s?q=@keyword',
      searchList: '//li',
      searchName: './a',
      searchResult: './a',
      chapterRoads: '//ul',
      chapterResult: './a',
      searchApiConfig: ApiSearchConfig(),
      chapterApiConfig: ApiChapterConfig(),
      antiCrawlerConfig: AntiCrawlerConfig(
        enabled: true,
        captchaType: CaptchaType.autoClickButton,
        captchaImage: '',
        captchaInput: '',
        captchaButton: '//button',
        captchaDetectType: CaptchaDetectType.text,
        captchaDetectValue: 'Just a moment',
      ),
    );

void main() {
  test('403 challenge body -> CaptchaRequiredException', () {
    final e = RuleEngine(
        requestExecutor: _Fake(403, '<title>Just a moment...</title>'),
        logFailures: false);
    expect(e.search(_cfg(), 'k'), throwsA(isA<CaptchaRequiredException>()));
  });
  test('cf-mitigated header with empty body -> CaptchaRequiredException', () {
    final e = RuleEngine(
        requestExecutor: _Fake(403, '', {'cf-mitigated': ['challenge']}),
        logFailures: false);
    expect(e.search(_cfg(), 'k'), throwsA(isA<CaptchaRequiredException>()));
  });
  test('plain 403 stays SearchErrorException', () {
    final e = RuleEngine(
        requestExecutor: _Fake(403, 'nope'), logFailures: false);
    expect(e.search(_cfg(), 'k'), throwsA(isA<SearchErrorException>()));
  });
  test('verified UA stored per plugin', () async {
    await PluginCookieManager.instance
        .saveFromWebView('p', 'https://x.test/', 'a=b', userAgent: 'UA/1');
    expect(PluginCookieManager.instance.userAgentFor('p'), 'UA/1');
    expect(PluginCookieManager.instance.userAgentFor('q'), isNull);
  });
}
