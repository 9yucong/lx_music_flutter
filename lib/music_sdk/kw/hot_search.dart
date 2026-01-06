import 'package:dio/dio.dart';

import 'util.dart';

class HotSearch {
  CancelToken? _requestToken;

  Future<Map<String, dynamic>> getList({int retryNum = 0}) async {
    _requestToken?.cancel();
    _requestToken = CancelToken();

    if (retryNum > 2) {
      throw Exception('尝试次数超过最大限制');
    }

    try {
      final url = 'http://hotword.kuwo.cn/hotword.s?prod=kwplayer_ar_9.3.0.1&corp=kuwo&newver=2&vipver=9.3.0.1&source=kwplayer_ar_9.3.0.1_40.apk&p2p=1&notrace=0&uid=0&plat=kwplayer_ar&rformat=json&encoding=utf8&tabid=1';

      final response = await Dio().get(
        url,
        cancelToken: _requestToken,
        options: Options(
          headers: {
            'User-Agent': 'Dalvik/2.1.0 (Linux; U; Android 9;)',
          },
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode != 200) {
        return getList(retryNum: retryNum + 1);
      }

      final body = response.data;
      if (body['status'] != 'ok') {
        throw Exception('获取热搜词失败');
      }

      return {
        'source': 'kw',
        'list': filterList(body['tagvalue'] as List<dynamic>? ?? []),
      };
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('请求被取消');
      }
      if (retryNum < 2) {
        return getList(retryNum: retryNum + 1);
      }
      rethrow;
    }
  }

  List<String> filterList(List<dynamic> rawList) {
    return rawList.map((item) {
      final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
      return itemMap['key'] as String;
    }).toList();
  }
}