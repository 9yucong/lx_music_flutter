import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class Lyric {
  Lyric(this._dio);
  final Dio _dio;

  final RegExp _headExp = RegExp(r'^.*\[id:\$\w+\]\n');
  final RegExp _languageExp = RegExp(r'\[language:([\w=\\/+]+)\]');
  final RegExp _timeExp = RegExp(r'\[((\d+),\d+)\].*');
  final RegExp _timeFormatExp = RegExp(r'<(\d+,\d+),\d+>');

  Map<String, dynamic> parseLyric(String str) {
    str = str.replaceAll('\r', '');
    if (_headExp.hasMatch(str)) {
      str = str.replaceFirst(_headExp, '');
    }
    Match? trans = _languageExp.firstMatch(str);
    String? rlyric;
    String? tlyric;
    String? lyric;
    if (trans != null) {
      str = str.replaceFirst(_languageExp, '');
      final json = jsonDecode(utf8.decode(base64.decode(trans.group(1)!)));
      for (var item in json['content']) {
        switch (item['type']) {
          case 0:
            rlyric = item['lyricContent'];
            break;
          case 1:
            tlyric = item['lyricContent'];
            break;
        }
      }
    }
    int i = 0;
    String lxlyric = str.replaceAllMapped(_timeExp, (match) {
      final time = int.parse(match.group(2)!);
      final ms = time % 1000;
      final timeInSeconds = (time / 1000).round();
      final m = (timeInSeconds / 60).floor().toString().padLeft(2, '0');
      final s = (timeInSeconds % 60).toString().padLeft(2, '0');
      final timeStr = '$m:$s.$ms';
      if (rlyric != null && rlyric!.isNotEmpty) {
        final rlyricLines = rlyric!.split('\n');
        if (i < rlyricLines.length) {
          final startIndex = rlyric!.indexOf(rlyricLines[i]);
          if (startIndex != -1) {
            rlyric = rlyric!.replaceRange(
              startIndex,
              startIndex + rlyricLines[i].length,
              '[$timeStr]${rlyricLines[i]}',
            );
          }
        }
      }
      if (tlyric != null && tlyric!.isNotEmpty) {
        final tlyricLines = tlyric!.split('\n');
        if (i < tlyricLines.length) {
          final startIndex = tlyric!.indexOf(tlyricLines[i]);
          if (startIndex != -1) {
            tlyric = tlyric!.replaceRange(
              startIndex,
              startIndex + tlyricLines[i].length,
              '[$timeStr]${tlyricLines[i]}',
            );
          }
        }
      }
      i++;
      return match.input.replaceFirst(match.group(1)!, timeStr);
    });
    rlyric = rlyric ?? '';
    tlyric = tlyric ?? '';
    lxlyric = lxlyric.replaceAllMapped(
        _timeFormatExp, (match) => '<${match.group(1)}>');
    lxlyric = Utils.decodeName(lxlyric);
    lyric = lxlyric.replaceAll(RegExp(r'<\d+,\d+>'), '');
    rlyric = Utils.decodeName(rlyric!);
    tlyric = Utils.decodeName(tlyric!);
    return {
      'lyric': lyric,
      'tlyric': tlyric,
      'rlyric': rlyric,
      'lxlyric': lxlyric,
    };
  }

  int getIntv(String? interval) {
    if (interval == null || interval.isEmpty) return 0;
    final intvArr = interval.split(':');
    int intv = 0;
    int unit = 1;
    while (intvArr.isNotEmpty) {
      intv += int.parse(intvArr.removeLast()) * unit;
      unit *= 60;
    }
    return intv;
  }

  Future<Map<String, dynamic>?> searchLyric(
      String name, String hash, int time) async {
    try {
      final response = await _dio.get(
        'http://lyrics.kugou.com/search?ver=1&man=yes&client=pc&keyword=${Uri.encodeComponent(name)}&hash=$hash&timelength=$time&lrctxt=1',
        options: Options(
          headers: {
            'KG-RC': '1',
            'KG-THash': 'expand_search_manager.cpp:852736169:451',
            'User-Agent': 'KuGou2012-9020-ExpandSearchManager',
          },
        ),
      );
      if (response.statusCode != 200) {
        throw Exception('搜索歌词失败');
      }
      final body = response.data;
      if (body['candidates'] != null && body['candidates'].isNotEmpty) {
        final info = body['candidates'][0];
        return {
          'id': info['id'],
          'accessKey': info['accesskey'],
          'fmt': (info['krctype'] == 1 && info['contenttype'] != 1)
              ? 'krc'
              : 'lrc',
        };
      }
      return null;
    } catch (e) {
      throw Exception('搜索歌词失败: $e');
    }
  }

  Future<Map<String, dynamic>> getLyricDownload(
      String id, String accessKey, String fmt) async {
    try {
      final response = await _dio.get(
        'http://lyrics.kugou.com/download?ver=1&client=pc&id=$id&accesskey=$accessKey&fmt=$fmt&charset=utf8',
        options: Options(
          headers: {
            'KG-RC': '1',
            'KG-THash': 'expand_search_manager.cpp:852736169:451',
            'User-Agent': 'KuGou2012-9020-ExpandSearchManager',
          },
        ),
      );
      if (response.statusCode != 200) {
        throw Exception('下载歌词失败');
      }
      final body = response.data;
      switch (body['fmt']) {
        case 'krc':
          final result = await Utils.decodeLyric(body['content']);
          return parseLyric(result);
        case 'lrc':
          return {
            'lyric': utf8.decode(base64.decode(body['content'])),
            'tlyric': '',
            'rlyric': '',
            'lxlyric': '',
          };
        default:
          throw Exception('未知歌词格式: ${body['fmt']}');
      }
    } catch (e) {
      throw Exception('下载歌词失败: $e');
    }
  }

  Future<Map<String, dynamic>> getLyric(Map<String, dynamic> songInfo) async {
    final name = songInfo['name'];
    final hash = songInfo['hash'];
    final interval =
        songInfo['_interval'] ?? getIntv(songInfo['interval']?.toString());
    try {
      final result = await searchLyric(name, hash, interval);
      if (result == null) {
        throw Exception('Get lyric failed');
      }
      return await getLyricDownload(
          result['id'], result['accessKey'], result['fmt']);
    } catch (e) {
      throw Exception('获取歌词失败: $e');
    }
  }
}
