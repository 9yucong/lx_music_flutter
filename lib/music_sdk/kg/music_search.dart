import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class MusicSearch {
  MusicSearch(this._dio);
  final Dio _dio;

  Future<Map<String, dynamic>> musicSearch(
      String str, int page, int limit) async {
    final url =
        'https://songsearch.kugou.com/song_search_v2?keyword=${Uri.encodeComponent(str)}&page=$page&pagesize=$limit&userid=0&clientver=&platform=WebFilter&filter=2&iscorrection=1&privilege_filter=0&area_code=1';
    final response = await _dio.get(url);
    return response.data;
  }

  Map<String, dynamic> filterData(dynamic rawData) {
    if (rawData is! Map) return <String, dynamic>{};
    final types = <Map<String, dynamic>>[];
    final _types = <String, Map<String, dynamic>>{};
    if ((rawData['FileSize'] ?? 0) != 0) {
      final size = Utils.sizeFormate(rawData['FileSize']);
      types.add({'type': '128k', 'size': size, 'hash': rawData['FileHash']});
      _types['128k'] = {
        'size': size,
        'hash': rawData['FileHash'],
      };
    }
    if ((rawData['HQFileSize'] ?? 0) != 0) {
      final size = Utils.sizeFormate(rawData['HQFileSize']);
      types.add({'type': '320k', 'size': size, 'hash': rawData['HQFileHash']});
      _types['320k'] = {
        'size': size,
        'hash': rawData['HQFileHash'],
      };
    }
    if ((rawData['SQFileSize'] ?? 0) != 0) {
      final size = Utils.sizeFormate(rawData['SQFileSize']);
      types.add({'type': 'flac', 'size': size, 'hash': rawData['SQFileHash']});
      _types['flac'] = {
        'size': size,
        'hash': rawData['SQFileHash'],
      };
    }
    if ((rawData['ResFileSize'] ?? 0) != 0) {
      final size = Utils.sizeFormate(rawData['ResFileSize']);
      types.add(
          {'type': 'flac24bit', 'size': size, 'hash': rawData['ResFileHash']});
      _types['flac24bit'] = {
        'size': size,
        'hash': rawData['ResFileHash'],
      };
    }
    return {
      'singer': Utils.decodeName(
          Utils.formatSingerName(rawData['Singers'], nameKey: 'name')),
      'name': Utils.decodeName(rawData['SongName']),
      'albumName': Utils.decodeName(rawData['AlbumName']),
      'albumId': rawData['AlbumID'],
      'songmid': rawData['Audioid'],
      'source': 'kg',
      'interval': Utils.formatPlayTime(rawData['Duration']),
      '_interval': rawData['Duration'],
      'img': null,
      'lrc': null,
      'otherSource': null,
      'hash': rawData['FileHash'],
      'types': types,
      '_types': _types,
      'typeUrl': {},
    };
  }

  List<Map<String, dynamic>> handleResult(List<dynamic> rawData) {
    final ids = <String>{};
    final list = <Map<String, dynamic>>[];
    for (var item in rawData) {
      if (item is! Map) continue;
      final key = '${item['Audioid']}${item['FileHash']}';
      if (ids.contains(key)) continue;
      ids.add(key);
      list.add(filterData(item));
      if (item['Grp'] is List) {
        for (var childItem in item['Grp']) {
          if (childItem is! Map) continue;

          final childKey = '${childItem['Audioid']}${childItem['FileHash']}';
          if (ids.contains(childKey)) continue;

          ids.add(childKey);
          list.add(filterData(childItem));
        }
      }
    }
    return list;
  }

  Future<Map<String, dynamic>> search(String str,
      [int page = 1, int limit = 30]) async {
    try {
      final result = await musicSearch(str, page, limit);
      if (result['error_code'] != 0) {
        return search(str, page, limit);
      }
      final listData = result['data']['lists'];
      if (listData == null) {
        return search(str, page, limit);
      }
      final list = handleResult(listData);
      final total = result['data']['total'];
      final allPage = (total / limit).ceil();
      return {
        'list': list,
        'allPage': allPage,
        'limit': limit,
        'total': total,
        'source': 'kg',
      };
    } catch (e) {
      throw Exception('搜索失败: $e');
    }
  }
}
