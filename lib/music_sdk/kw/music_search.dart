import 'dart:convert';
import 'util.dart';

class MusicSearch {
  // 正则表达式
  final RegExp mInfo =
      RegExp(r'level:(\w+),bitrate:(\d+),format:(\w+),size:([\w.]+)');

  // 默认限制
  int limit = 30;
  int total = 0;
  int page = 0;
  int allPage = 1;

  // 音乐搜索
  Future<Map<String, dynamic>> musicSearch(
      String str, int page, int limit) async {
    final url =
        'http://search.kuwo.cn/r.s?client=kt&all=${Uri.encodeComponent(str)}&pn=${page - 1}&rn=$limit&uid=794762570&ver=kwplayer_ar_9.2.2.1&vipver=1&show_copyright_off=1&newver=1&ft=music&cluster=0&strategy=2012&encoding=utf8&rformat=json&vermerge=1&mobi=1&issubtitle=1';
    final response = await createHttpFetch(url);
    return response as Map<String, dynamic>;
  }

  // 处理搜索结果
  List<Map<String, dynamic>> handleResult(List<dynamic>? rawData) {
    final result = <Map<String, dynamic>>[];
    if (rawData == null) return result;

    for (var i = 0; i < rawData.length; i++) {
      final info = rawData[i] as Map<String, dynamic>;
      final songId = (info['MUSICRID'] as String).replaceAll('MUSIC_', '');

      if (info['N_MINFO'] == null) {
        print('N_MINFO is undefined');
        return [];
      }

      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};

      final infoArr = (info['N_MINFO'] as String).split(';');
      for (var infoStr in infoArr) {
        final match = mInfo.firstMatch(infoStr);
        if (match != null) {
          switch (match.group(2)) {
            case '4000':
              types.add({'type': 'flac24bit', 'size': match.group(4)});
              _types['flac24bit'] = {
                'size': match.group(4)!.toUpperCase(),
              };
              break;
            case '2000':
              types.add({'type': 'flac', 'size': match.group(4)});
              _types['flac'] = {
                'size': match.group(4)!.toUpperCase(),
              };
              break;
            case '320':
              types.add({'type': '320k', 'size': match.group(4)});
              _types['320k'] = {
                'size': match.group(4)!.toUpperCase(),
              };
              break;
            case '128':
              types.add({'type': '128k', 'size': match.group(4)});
              _types['128k'] = {
                'size': match.group(4)!.toUpperCase(),
              };
              break;
          }
        }
      }
      types.reversed.toList();

      final intervalStr = info['DURATION'] as String? ?? '0';
      final interval = int.tryParse(intervalStr) ?? 0;

      result.add({
        'name': decodeName(info['SONGNAME'] as String),
        'singer': formatSinger(decodeName(info['ARTIST'] as String)),
        'source': 'kw',
        'songmid': songId,
        'albumId': decodeName(info['ALBUMID'] as String? ?? ''),
        'interval': interval == 0 ? 0 : formatPlayTime(interval),
        'albumName':
            info['ALBUM'] != null ? decodeName(info['ALBUM'] as String) : '',
        'lrc': null,
        'img': null,
        'otherSource': null,
        'types': types,
        '_types': _types,
        'typeUrl': {},
      });
    }
    return result;
  }

  // 搜索
  Future<Map<String, dynamic>> search(String str,
      {int page = 1, int? limit, int retryNum = 0}) async {
    if (retryNum > 2) {
      throw Exception('尝试次数超过最大限制');
    }

    if (limit == null) {
      limit = this.limit;
    }

    try {
      final result = await musicSearch(str, page, limit);

      if (result['TOTAL'] != '0' && result['SHOW'] == '0') {
        return search(str, page: page, limit: limit, retryNum: retryNum + 1);
      }

      final list = handleResult(result['abslist']);

      if (list.isEmpty) {
        return search(str, page: page, limit: limit, retryNum: retryNum + 1);
      }

      this.total = int.parse(result['TOTAL'].toString());
      this.page = page;
      this.allPage = (this.total / limit).ceil();

      return {
        'list': list,
        'allPage': this.allPage,
        'total': this.total,
        'limit': limit,
        'source': 'kw',
      };
    } catch (e) {
      return search(str, page: page, limit: limit, retryNum: retryNum + 1);
    }
  }
}
