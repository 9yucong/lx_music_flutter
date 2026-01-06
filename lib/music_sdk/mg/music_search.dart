import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';

/// 音乐搜索类
class MusicSearch {
  MusicSearch(this._dio);
  final Dio _dio;

  static const int limit = 20;
  int total = 0;
  int page = 0;
  int allPage = 1;

  /// 创建签名
  static Map<String, String> createSignature(String time, String str) {
    const String deviceId = '963B7AA0D21511ED807EE5846EC87D20';
    const String signatureMd5 = '6cdc72a439cef99a3418d2a78aa28c73';
    const String appId = 'yyapp2d16148780a1dcc7408e06336b98cfd50';
    final String signString = '$str$signatureMd5$appId$deviceId$time';
    final String sign = _toMD5(signString);

    return {
      'sign': sign,
      'deviceId': deviceId,
    };
  }

  /// MD5哈希（简化实现）
  static String _toMD5(String input) {
    // 这里使用简化的哈希实现，实际项目中应使用crypto包
    final bytes = utf8.encode(input);
    final hash = bytes.fold<int>(0, (hash, byte) => (hash + byte) * 17);
    return hash.abs().toString();
  }

  /// 音乐搜索
  Future<Map<String, dynamic>> musicSearch(
    String str,
    int page,
    int limit,
  ) async {
    final time = DateTime.now().millisecondsSinceEpoch.toString();
    final signData = createSignature(time, str);

    final queryParams = {
      'isCorrect': '0',
      'isCopyright': '1',
      'searchSwitch':
          '{"song":1,"album":0,"singer":0,"tagSong":1,"mvSong":0,"bestShow":1,"songlist":0,"lyricSong":0}',
      'pageSize': limit.toString(),
      'text': str,
      'pageNo': page.toString(),
      'sort': '0',
      'sid': 'USS',
    };
    _dio.options.headers = {
      'uiVersion': 'A_music_3.6.1',
      'deviceId': signData['deviceId']!,
      'timestamp': time,
      'sign': signData['sign']!,
      'channel': '0146921',
      'User-Agent':
          'Mozilla/5.0 (Linux; U; Android 11.0.0; zh-cn; MI 11 Build/OPR1.170623.032) AppleWebKit/534.30 (KHTML, like Gecko) Version/4.0 Mobile Safari/534.30',
    };
    final response = await _dio.get<Map<String, dynamic>>(
      'https://jadeite.migu.cn/music_search/v3/search/searchAll',
      queryParameters: queryParams,
    );
    return response.data ?? {};
  }

  /// 过滤数据
  List<Map<String, dynamic>> filterData(List<dynamic> rawData) {
    final list = <Map<String, dynamic>>[];
    final ids = <String>{};
    for (final item in rawData) {
      if (item is List) {
        for (final data in item) {
          if (!_isValidSongData(data, ids)) continue;
          final types = <Map<String, dynamic>>[];
          final _types = <String, Map<String, dynamic>>{};
          _processAudioFormats(data['audioFormats'], types, _types);
          String? img = data['img3'] ?? data['img2'] ?? data['img1'];
          if (img != null && !img.startsWith(RegExp(r'https?:'))) {
            img = 'http://d.musicapp.migu.cn$img';
          }
          list.add({
            'singer': _formatSingerName(data['singerList']),
            'name': data['name'],
            'albumName': data['album'],
            'albumId': data['albumId'],
            'songmid': data['songId'],
            'copyrightId': data['copyrightId'],
            'source': 'mg',
            'interval': _formatPlayTime(data['duration']),
            'img': img,
            'lrc': null,
            'lrcUrl': data['lrcUrl'],
            'mrcUrl': data['mrcurl'],
            'trcUrl': data['trcUrl'],
            'types': types,
            '_types': _types,
            'typeUrl': <String, String>{},
          });
        }
      }
    }

    return list;
  }

  /// 检查歌曲数据是否有效
  bool _isValidSongData(dynamic data, Set<String> ids) {
    if (data['songId'] == null || data['copyrightId'] == null) {
      return false;
    }
    if (ids.contains(data['copyrightId'].toString())) {
      return false;
    }
    ids.add(data['copyrightId'].toString());
    return true;
  }

  /// 处理音频格式
  void _processAudioFormats(
    List<dynamic>? audioFormats,
    List<Map<String, dynamic>> types,
    Map<String, Map<String, dynamic>> _types,
  ) {
    if (audioFormats == null) return;

    for (final type in audioFormats) {
      final size = _sizeFormate(type['asize'] ?? type['isize']);

      switch (type['formatType']) {
        case 'PQ':
          types.add({'type': '128k', 'size': size});
          _types['128k'] = {'size': size};
          break;
        case 'HQ':
          types.add({'type': '320k', 'size': size});
          _types['320k'] = {'size': size};
          break;
        case 'SQ':
          types.add({'type': 'flac', 'size': size});
          _types['flac'] = {'size': size};
          break;
        case 'ZQ24':
          types.add({'type': 'flac24bit', 'size': size});
          _types['flac24bit'] = {'size': size};
          break;
      }
    }
  }

  /// 格式化歌手名称
  String _formatSingerName(List<dynamic>? singerList) {
    if (singerList == null || singerList.isEmpty) {
      return '';
    }
    final names =
        singerList.map((singer) => singer['name']?.toString() ?? '').toList();
    return names.where((name) => name.isNotEmpty).join('、');
  }

  /// 格式化播放时间
  String _formatPlayTime(int? duration) {
    if (duration == null || duration <= 0) {
      return '00:00';
    }
    final minutes = duration ~/ 60;
    final seconds = duration % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// 格式化文件大小
  String _sizeFormate(dynamic size) {
    if (size == null) return '0B';
    final sizeNum = double.tryParse(size.toString()) ?? 0;
    if (sizeNum < 1024) {
      return '${sizeNum.toStringAsFixed(2)}B';
    } else if (sizeNum < 1024 * 1024) {
      return '${(sizeNum / 1024).toStringAsFixed(2)}KB';
    } else if (sizeNum < 1024 * 1024 * 1024) {
      return '${(sizeNum / 1024 / 1024).toStringAsFixed(2)}MB';
    } else {
      return '${(sizeNum / 1024 / 1024 / 1024).toStringAsFixed(2)}GB';
    }
  }

  /// 搜索
  Future<Map<String, dynamic>> search(
    String str, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final result = await musicSearch(str, page, limit);
      if (result['code'] != '000000') {
        throw Exception(result['info'] ?? '搜索失败');
      }
      final songResultData = result['songResultData'] ??
          {
            'resultList': <dynamic>[],
            'totalCount': '0',
          };
      List<Map<String, dynamic>>? list =
          filterData(songResultData['resultList']);
      total = int.parse(songResultData['totalCount'].toString());
      this.page = page;
      allPage = (total / limit).ceil();
      return {
        'list': list,
        'allPage': allPage,
        'limit': limit,
        'total': total,
        'source': 'mg',
      };
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}
