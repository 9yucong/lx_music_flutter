import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class MusicSearchNew {
  MusicSearchNew(this.dio);
  final Dio dio;

  /// 音乐搜索API调用
  Future<dynamic> musicSearch(String str, int page, int limit) async {
    // 签名参数
    final timestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final params =
        'userid=0&area_code=1&appid=1005&dopicfull=1&page=$page&token=0&privilegefilter=0&requestid=0&pagesize=$limit&user_labels=&clienttime=$timestamp&sec_aggre=1&iscorrection=1&uuid=0&mid=0&keyword=$str&dfid=-&clientver=11409&platform=AndroidFilter&tag=';
    final sign = Utils.signatureParams(params, platform: 'android');
    final url =
        'https://gateway.kugou.com/complexsearch/v3/search/song?userid=0&area_code=1&appid=1005&dopicfull=1&page=$page&token=0&privilegefilter=0&requestid=0&pagesize=$limit&user_labels=&clienttime=$timestamp&sec_aggre=1&iscorrection=1&uuid=0&mid=0&dfid=-&clientver=11409&platform=AndroidFilter&tag=&keyword=${Uri.encodeComponent(str)}&signature=$sign';
    final response = await dio.get(
      url,
      options: Options(
        headers: {
          'User-Agent':
              'Mozilla/5.0 (iPhone; CPU iPhone OS 9_1 like Mac OS X) AppleWebKit/601.1.46 (KHTML, like Gecko) Version/9.0 Mobile/13B143 Safari/601.1',
          'referer': 'https://kugou.com',
        },
      ),
    );
    return response.data;
  }

  /// 过滤音乐列表
  static List<Map<String, dynamic>> filterList(List<dynamic> raw) {
    final ids = <String>{};
    final list = <Map<String, dynamic>>[];
    for (final item in raw) {
      // 处理空值情况
      final audioId = (item['Audioid'] ?? '').toString();
      if (audioId.isEmpty || ids.contains(audioId)) continue;
      ids.add(audioId);
      final types = <Map<String, dynamic>>[];
      final typesMap = <String, Map<String, dynamic>>{};
      if (item['FileSize'] != 0) {
        final size = Utils.sizeFormate(item['FileSize'] as int);
        types.add({
          'type': '128k',
          'size': size,
          'hash': item['FileHash'],
        });
        typesMap['128k'] = {
          'size': size,
          'hash': item['FileHash'],
        };
      }
      if (item['HQ'] != null) {
        final hq = item['HQ'];
        final size = Utils.sizeFormate(hq['FileSize'] as int);
        types.add({
          'type': '320k',
          'size': size,
          'hash': hq['Hash'],
        });
        typesMap['320k'] = {
          'size': size,
          'hash': hq['Hash'],
        };
      }
      if (item['SQ'] != null) {
        final sq = item['SQ'];
        final size = Utils.sizeFormate(sq['FileSize'] as int);
        types.add({
          'type': 'flac',
          'size': size,
          'hash': sq['Hash'],
        });
        typesMap['flac'] = {
          'size': size,
          'hash': sq['Hash'],
        };
      }
      if (item['Res'] != null) {
        final res = item['Res'];
        final size = Utils.sizeFormate(res['FileSize'] as int);
        types.add({
          'type': 'flac24bit',
          'size': size,
          'hash': res['Hash'],
        });
        typesMap['flac24bit'] = {
          'size': size,
          'hash': res['Hash'],
        };
      }
      list.add({
        'singer':
            Utils.formatSingerName(item['Singers'] ?? [], nameKey: 'name'),
        'name': Utils.decodeName(item['SongName']),
        'albumName': Utils.decodeName(item['AlbumName']),
        'albumId': item['AlbumID'],
        'songmid': item['Audioid'],
        'source': 'kg',
        'interval': Utils.formatPlayTime((item['Duration'] ?? 0) as int),
        '_interval': item['Duration'],
        'img': null,
        'lrc': null,
        'otherSource': null,
        'hash': item['FileHash'],
        'types': types,
        '_types': typesMap,
        'typeUrl': {},
      });
    }

    return list;
  }

  /// 处理搜索结果
  static List<Map<String, dynamic>> handleResult(List<dynamic> rawData) {
    final rawList = <dynamic>[];
    for (final item in rawData) {
      rawList.add(item);
      // 检查Grp是否存在并处理
      final grp = item['Grp'];
      if (grp != null && grp is List && grp.isNotEmpty) {
        for (final e in grp) {
          rawList.add(e);
        }
      }
    }
    return filterList(rawList);
  }

  /// 搜索音乐
  Future<Map<String, dynamic>> search(
    String str, {
    int page = 1,
    int limit = 30,
  }) async {
    try {
      final data = await musicSearch(str, page, limit);
      final list = handleResult(data['lists'] ?? []);
      if (data == null || list.isEmpty) {
        throw Exception('search kg music failed');
      }
      final total = data['total'] ?? 0;
      final allPage = (total / limit).ceil();
      return {
        'list': list,
        'allPage': allPage,
        'limit': limit,
        'total': total,
        'source': 'kg',
      };
    } catch (e) {
      throw Exception('search kg music failed $e');
    }
  }
}
