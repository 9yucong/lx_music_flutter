import 'package:dio/dio.dart';
import 'dart:convert';

import '../kw/util.dart';
import '../kw/decode_lyric.dart';

class Album {
  int limitList = 36;
  int limitSong = 1000;

  List<Map<String, dynamic>> filterListDetail(List<dynamic> rawList, String albumName, String albumId) {
    return rawList.map((item) {
      final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
      final List<String> formats = (itemMap['formats'] as String).split('|');
      final List<Map<String, dynamic>> types = [];
      final Map<String, Map<String, dynamic>> _types = {};

      if (formats.contains('MP3128')) {
        types.add({'type': '128k', 'size': null});
        _types['128k'] = {
          'size': null,
        };
      }
      if (formats.contains('MP3H')) {
        types.add({'type': '320k', 'size': null});
        _types['320k'] = {
          'size': null,
        };
      }
      if (formats.contains('ALFLAC')) {
        types.add({'type': 'flac', 'size': null});
        _types['flac'] = {
          'size': null,
        };
      }
      if (formats.contains('HIRFLAC')) {
        types.add({'type': 'flac24bit', 'size': null});
        _types['flac24bit'] = {
          'size': null,
        };
      }
      types.reversed.toList();

      return {
        'singer': formatSinger(decodeName(itemMap['artist'])),
        'name': decodeName(itemMap['name']),
        'albumName': albumName,
        'albumId': albumId,
        'songmid': itemMap['id'],
        'source': 'kw',
        'interval': null,
        'img': itemMap['pic'],
        'lrc': null,
        'otherSource': null,
        'types': types,
        '_types': _types,
        'typeUrl': {},
      };
    }).toList();
  }

  String formatPlayCount(dynamic num) {
    final int numInt = int.tryParse(num.toString()) ?? 0;
    if (numInt > 100000000) return '${(numInt / 10000000).floor() / 10}亿';
    if (numInt > 10000) return '${(numInt / 1000).floor() / 10}万';
    return numInt.toString();
  }

  Future<Map<String, dynamic>> getAlbumListDetail(String id, int page, {int retryNum = 0}) async {
    if (retryNum > 2) {
      throw Exception('尝试次数超过最大限制');
    }

    try {
      final url = 'http://search.kuwo.cn/r.s?pn=${page - 1}&rn=$limitSong&stype=albuminfo&albumid=$id&show_copyright_off=0&encoding=utf&vipver=MUSIC_9.1.0';
      final response = await createHttpFetch(url);
      
      if (response['musiclist'] == null) {
        return getAlbumListDetail(id, page, retryNum: retryNum + 1);
      }
      
      final String name = decodeName(response['name']);
      final List<dynamic> musicList = response['musiclist'] as List<dynamic>;
      
      return {
        'list': filterListDetail(musicList, name, id),
        'page': page,
        'limit': limitSong,
        'total': int.tryParse(response['songnum'].toString()) ?? 0,
        'source': 'kw',
        'info': {
          'name': name,
          'img': response['img'] ?? response['hts_img'],
          'desc': decodeName(response['info']),
          'author': decodeName(response['artist']),
        },
      };
    } catch (e) {
      return getAlbumListDetail(id, page, retryNum: retryNum + 1);
    }
  }
}