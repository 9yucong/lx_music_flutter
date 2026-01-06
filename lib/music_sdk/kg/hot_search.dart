import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class HotSearch {
  HotSearch(this._dio);
  final Dio _dio;
  CancelToken? _cancelToken;

  Future<Map<String, dynamic>> getList() async {
    _cancelToken?.cancel();
    try {
      _cancelToken = CancelToken();
      final response = await _dio.get(
        'http://gateway.kugou.com/api/v3/search/hot_tab?signature=ee44edb9d7155821412d220bcaf509dd&appid=1005&clientver=10026&plat=0',
        cancelToken: _cancelToken,
        options: Options(
          method: 'GET',
          headers: {
            'dfid': '1ssiv93oVqMp27cirf2CvoF1',
            'mid': '156798703528610303473757548878786007104',
            'clienttime': '1584257267',
            'x-router': 'msearch.kugou.com',
            'user-agent':
                'Android9-AndroidPhone-10020-130-0-searchrecommendprotocol-wifi',
            'kg-rc': '1',
          },
        ),
      );
      final body = response.data;
      if (response.statusCode != 200 || body['errcode'] != 0) {
        throw Exception('获取热搜词失败');
      }
      return {
        'source': 'kg',
        'list': filterList(body['data']['list']),
      };
    } catch (e) {
      throw Exception('获取热搜词失败: $e');
    }
  }

  List<String> filterList(List<dynamic> rawList) {
    final list = <String>[];
    for (var item in rawList) {
      if (item is Map && item['keywords'] is List) {
        for (var keywordObj in item['keywords']) {
          if (keywordObj is Map && keywordObj['keyword'] != null) {
            list.add(Utils.decodeName(keywordObj['keyword']));
          }
        }
      }
    }
    return list;
  }
}
