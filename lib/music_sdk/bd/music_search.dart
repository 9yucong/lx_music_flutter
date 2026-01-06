import 'package:dio/dio.dart';
import 'util.dart';

class MusicSearch {
  static const int _limit = 30;
  int _total = 0;
  int _page = 0;
  int _allPage = 1;

  Future<Map<String, dynamic>> musicSearch(
      String str, int page, int limit) async {
    try {
      final response = await Dio().get(
        'http://tingapi.ting.baidu.com/v1/restserver/ting?from=android&version=5.6.5.6&method=baidu.ting.search.merge&format=json&query=${Uri.encodeComponent(str)}&page_no=$page&page_size=$limit&type=0&data_source=0&use_cluster=1',
      );
      return response.data;
    } catch (e) {
      throw e;
    }
  }

  List<Map<String, dynamic>> handleResult(List<dynamic> rawData) {
    final ids = <String>{};
    final list = <Map<String, dynamic>>[];

    if (rawData == null) return list;

    for (final item in rawData) {
      if (ids.contains(item['song_id'])) continue;
      ids.add(item['song_id']);

      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};
      dynamic size = null;
      final itemTypes = item['all_rate'].split(',');

      if (itemTypes.contains('128')) {
        types.add({'type': '128k', 'size': size});
        _types['128k'] = {'size': size};
      }
      if (itemTypes.contains('320')) {
        types.add({'type': '320k', 'size': size});
        _types['320k'] = {'size': size};
      }
      if (itemTypes.contains('flac')) {
        types.add({'type': 'flac', 'size': size});
        _types['flac'] = {'size': size};
      }
      // types.reverse()

      list.add({
        'singer': formatSinger(item['author']),
        'name': item['title'],
        'albumName': item['album_title'],
        'albumId': item['album_id'],
        'source': 'bd',
        'interval': formatPlayTime(int.parse(item['file_duration'])),
        'songmid': item['song_id'],
        'img': null,
        'lrc': null,
        'types': types,
        '_types': _types,
        'typeUrl': <String, dynamic>{},
      });
    }

    return list;
  }

  Future<Map<String, dynamic>> search(String str, int page, int limit,
      {int retryNum = 0}) async {
    if (retryNum > 3) {
      throw Exception('try max num');
    }

    if (limit == null) {
      limit = _limit;
    }

    try {
      final result = await musicSearch(str, page, limit);

      if (result == null || result['error_code'] != 22000) {
        return search(str, page, limit, retryNum: retryNum + 1);
      }

      final listData = result['result']['song_info']['song_list'];
      final list = handleResult(listData);

      if (list == null) {
        return search(str, page, limit, retryNum: retryNum + 1);
      }

      _total = result['result']['song_info']['total'];
      _page = page;
      _allPage = (_total / limit).ceil();

      return {
        'list': list,
        'allPage': _allPage,
        'limit': limit,
        'total': _total,
        'source': 'bd',
      };
    } catch (e) {
      if (retryNum > 3) rethrow;
      return search(str, page, limit, retryNum: retryNum + 1);
    }
  }
}
