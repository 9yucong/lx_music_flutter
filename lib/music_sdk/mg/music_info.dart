import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';

import '../utils.dart';

class MusicInfo {
  MusicInfo(this._dio);
  final Dio _dio;

  List<Map<String, dynamic>> filterMusicInfoList(List<dynamic> rawList) {
    final Set<String> ids = {};
    final List<Map<String, dynamic>> list = [];
    for (final item in rawList) {
      if (item['songId'] == null || ids.contains(item['songId'])) continue;
      ids.add(item['songId']);
      final List<Map<String, dynamic>> types = [];
      final Map<String, dynamic> _types = {};
      if (item['newRateFormats'] != null) {
        for (final type in item['newRateFormats']) {
          String? size;
          switch (type['formatType']) {
            case 'PQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': '128k', 'size': size});
              _types['128k'] = {'size': size};
              break;
            case 'HQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': '320k', 'size': size});
              _types['320k'] = {'size': size};
              break;
            case 'SQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': 'flac', 'size': size});
              _types['flac'] = {'size': size};
              break;
            case 'ZQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': 'flac24bit', 'size': size});
              _types['flac24bit'] = {'size': size};
              break;
          }
        }
      }

      final intervalTest =
          RegExp(r'(\d\d:\d\d)$').hasMatch(item['length'].toString());

      list.add({
        'singer': Utils.formatSingerName(item['artists'], nameKey: 'name'),
        'name': item['songName'],
        'albumName': item['album'],
        'albumId': item['albumId'],
        'songmid': item['songId'],
        'copyrightId': item['copyrightId'],
        'source': 'mg',
        'interval': intervalTest
            ? RegExp(r'(\d\d:\d\d)$')
                .firstMatch(item['length'].toString())
                ?.group(1)
            : null,
        'img': (item['albumImgs'] != null && item['albumImgs'].isNotEmpty)
            ? item['albumImgs'][0]['img']
            : null,
        'lrc': null,
        'lrcUrl': item['lrcUrl'],
        'mrcUrl': item['mrcUrl'],
        'trcUrl': item['trcUrl'],
        'otherSource': null,
        'types': types,
        '_types': _types,
        'typeUrl': {},
      });
    }
    return list;
  }

  List<Map<String, dynamic>> filterMusicInfoListV5(List<dynamic> rawList) {
    final Set<String> ids = {};
    final List<Map<String, dynamic>> list = [];
    for (final item in rawList) {
      if (item['songId'] == null || ids.contains(item['songId'])) continue;
      ids.add(item['songId']);

      final List<Map<String, dynamic>> types = [];
      final Map<String, dynamic> _types = {};

      if (item['audioFormats'] != null) {
        for (final type in item['audioFormats']) {
          String? size;
          switch (type['formatType']) {
            case 'PQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': '128k', 'size': size});
              _types['128k'] = {'size': size};
              break;
            case 'HQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': '320k', 'size': size});
              _types['320k'] = {'size': size};
              break;
            case 'SQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': 'flac', 'size': size});
              _types['flac'] = {'size': size};
              break;
            case 'ZQ':
              size = _sizeFormate(type['size'] ?? type['androidSize']);
              types.add({'type': 'flac24bit', 'size': size});
              _types['flac24bit'] = {'size': size};
              break;
          }
        }
      }

      list.add({
        'singer': Utils.formatSingerName(item['singerList'], nameKey: 'name'),
        'name': item['songName'],
        'albumName': item['album'],
        'albumId': item['albumId'],
        'songmid': item['songId'],
        'copyrightId': item['copyrightId'],
        'source': 'mg',
        'interval': _formatPlayTime(item['duration']),
        'img': item['img3'] ?? item['img2'] ?? item['img1'] ?? null,
        'lrc': null,
        'lrcUrl': item['lrcUrl'],
        'mrcUrl': item['mrcUrl'],
        'trcUrl': item['trcUrl'],
        'otherSource': null,
        'types': types,
        '_types': _types,
        'typeUrl': {},
      });
    }
    return list;
  }

  Future<Map<String, dynamic>> getMusicInfo(String copyrightId) async {
    final data = await getMusicInfos([copyrightId]);
    return data.first;
  }

  Future<List<Map<String, dynamic>>> getMusicInfos(
      List<String> copyrightIds) async {
    final List<List<String>> tasks = [];
    List<String> list = List.from(copyrightIds);

    while (list.isNotEmpty) {
      tasks.add(list.take(100).toList());
      if (list.length < 100) break;
      list = list.skip(100).toList();
    }
    const url =
        'https://c.musicapp.migu.cn/MIGUM2.0/v1.0/content/resourceinfo.do?resourceType=2';
    final List<List<dynamic>> results = [];
    for (final task in tasks) {
      final response = await _dio.post(
        url,
        data: 'resourceId=${task.join('|')}',
        options: Options(
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        ),
      );
      results.add(response.data['resource']);
    }

    final flatResults = results.expand((element) => element).toList();
    return filterMusicInfoList(flatResults);
  }

  String _sizeFormate(dynamic size) {
    if (size == null) return '';
    final sizeNum = int.tryParse(size.toString()) ?? 0;
    if (sizeNum >= 1073741824) {
      return '${(sizeNum / 1073741824).toStringAsFixed(1)}GB';
    } else if (sizeNum >= 1048576) {
      return '${(sizeNum / 1048576).toStringAsFixed(1)}MB';
    } else if (sizeNum >= 1024) {
      return '${(sizeNum / 1024).toStringAsFixed(1)}KB';
    }
    return '${sizeNum}B';
  }

  String _formatPlayTime(duration) {
    if (duration == null) return '';
    final durationNum = int.tryParse(duration.toString()) ?? 0;
    final minutes = durationNum ~/ 60;
    final seconds = durationNum % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}
