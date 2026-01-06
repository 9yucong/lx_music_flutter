import 'package:dio/dio.dart';

class HotSearch {
  CancelToken? _cancelToken;

  Future<Map<String, dynamic>> getList({int retryNum = 0}) async {
    if (_cancelToken != null) {
      _cancelToken!.cancel();
    }
    if (retryNum > 2) {
      throw Exception('try max num');
    }
    _cancelToken = CancelToken();
    try {
      final response = await Dio().get(
        'http://musicapi.qianqian.com/v1/restserver/ting?from=android&version=7.0.2.0&channel=ppzs&operator=0&method=baidu.ting.search.hot',
        options: Options(
          headers: {
            'User-Agent': 'android_7.0.2.0;baiduyinyue',
          },
        ),
        cancelToken: _cancelToken,
      );

      final body = response.data;
      final statusCode = response.statusCode;
      if (statusCode != 200 || body['error_code'] != 22000) {
        throw Exception('获取热搜词失败');
      }
      return {'source': 'bd', 'list': filterList(body['result'])};
    } catch (e) {
      rethrow;
    }
  }

  List<String> filterList(List<dynamic> rawList) {
    return rawList.map((item) => item['word'] as String).toList();
  }

  void cancelRequest() {
    _cancelToken?.cancel();
  }
}
