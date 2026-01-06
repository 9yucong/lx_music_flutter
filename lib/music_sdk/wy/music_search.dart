import 'dart:convert';
import 'package:dio/dio.dart';
import 'utils/crypto.dart';
import 'utils/index.dart';

/// 格式化播放时间
String formatPlayTime(int seconds) {
  int m = (seconds / 60).floor();
  int s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

/// 格式化文件大小
String sizeFormate(int size) {
  if (size < 1024) {
    return '$size B';
  } else if (size < 1024 * 1024) {
    return '${(size / 1024).toStringAsFixed(2)} KB';
  } else if (size < 1024 * 1024 * 1024) {
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  } else {
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

/// 音乐搜索API
class MusicSearch {
  static const int limit = 30;
  static int total = 0;
  static int page = 0;
  static int allPage = 1;

  /// 执行音乐搜索请求
  static Future<Map<String, dynamic>> musicSearch(String str, int page, int limit) async {
    final response = await EapiRequest.eapiRequest('/api/cloudsearch/pc', {
      's': str,
      'type': 1, // 1: 单曲, 10: 专辑, 100: 歌手, 1000: 歌单, 1002: 用户, 1004: MV, 1006: 歌词, 1009: 电台, 1014: 视频
      'limit': limit,
      'total': page == 1,
      'offset': limit * (page - 1),
    });

    return response;
  }

  /// 获取歌手名称
  static String getSinger(List<dynamic> singers) {
    List<String> arr = [];
    for (var singer in singers) {
      if (singer['name'] != null) {
        arr.add(singer['name']);
      }
    }
    return arr.join('、');
  }

  /// 处理搜索结果
  static List<Map<String, dynamic>> handleResult(List<dynamic>? rawList) {
    if (rawList == null) return [];

    return rawList.map((item) {
      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};
      String? size;

      // 处理高分辨率音质
      if (item['privilege']['maxBrLevel'] == 'hires') {
        size = item['hr'] != null ? sizeFormate(item['hr']['size']) : null;
        types.add({'type': 'flac24bit', 'size': size});
        _types['flac24bit'] = {'size': size};
      }

      // 根据最大码率处理不同音质
      switch (item['privilege']['maxbr']) {
        case 999000:
          size = item['sq'] != null ? sizeFormate(item['sq']['size']) : null;
          types.add({'type': 'flac', 'size': size});
          _types['flac'] = {'size': size};
        case 320000:
          size = item['h'] != null ? sizeFormate(item['h']['size']) : null;
          types.add({'type': '320k', 'size': size});
          _types['320k'] = {'size': size};
        case 192000:
        case 128000:
          size = item['l'] != null ? sizeFormate(item['l']['size']) : null;
          types.add({'type': '128k', 'size': size});
          _types['128k'] = {'size': size};
      }

      types.reversed.toList();

      return {
        'singer': getSinger(item['ar'] ?? []),
        'name': item['name'] ?? '',
        'albumName': item['al']?['name'] ?? '',
        'albumId': item['al']?['id'],
        'source': 'wy',
        'interval': formatPlayTime((item['dt'] ?? 0) ~/ 1000),
        'songmid': item['id'],
        'img': item['al']?['picUrl'],
        'lrc': null,
        'types': types,
        '_types': _types,
        'typeUrl': <String, dynamic>{},
      };
    }).toList();
  }

  /// 执行搜索
  static Future<Map<String, dynamic>> search(String str, {int page = 1, int? limit, int retryNum = 0}) async {
    if (retryNum > 3) {
      throw Exception('尝试次数超过限制');
    }
    
    if (limit == null) limit = MusicSearch.limit;

    try {
      final result = await musicSearch(str, page, limit);
      
      if (result['code'] != 200) {
        return search(str, page: page, limit: limit, retryNum: retryNum + 1);
      }

      final List<dynamic>? songs = result['result']?['songs'];
      if (songs == null) {
        return search(str, page: page, limit: limit, retryNum: retryNum + 1);
      }

      final list = handleResult(songs);

      MusicSearch.total = result['result']?['songCount'] ?? 0;
      MusicSearch.page = page;
      MusicSearch.allPage = (MusicSearch.total / MusicSearch.limit).ceil();

      return {
        'list': list,
        'allPage': MusicSearch.allPage,
        'limit': MusicSearch.limit,
        'total': MusicSearch.total,
        'source': 'wy',
      };
    } catch (e) {
      if (retryNum > 3) {
        rethrow;
      }
      return search(str, page: page, limit: limit, retryNum: retryNum + 1);
    }
  }
}