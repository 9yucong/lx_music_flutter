import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';

import 'music_info.dart';
import 'mrc.dart';

class Lyric {
  Lyric(this._dio, this._musicInfo);
  final Dio _dio;
  final MusicInfo _musicInfo;

  final Map<String, RegExp> rxps = {
    'lineTime': RegExp(r'^\s*\[(\d+),\d+\]'),
    'wordTime': RegExp(r'\(\d+,\d+\)'),
    'wordTimeAll': RegExp(r'(\(\d+,\d+\))'),
  };

  Map<String, String> parseLyric(String str) {
    str = str.replaceAll('\r', '');
    final lines = str.split('\n');
    final lxlrcLines = <String>[];
    final lrcLines = <String>[];
    for (final line in lines) {
      if (line.length < 6) continue;
      final lineTimeMatch = rxps['lineTime']!.firstMatch(line);
      if (lineTimeMatch == null) continue;
      final startTime = int.parse(lineTimeMatch.group(1)!);
      var time = startTime;
      final ms = time % 1000;
      time ~/= 1000;
      final m = (time ~/ 60).toString().padLeft(2, '0');
      time %= 60;
      final s = time.toString().padLeft(2, '0');
      final formattedTime = '$m:$s.$ms';
      var words = line.replaceAll(rxps['lineTime']!, '');

      lrcLines
          .add('[$formattedTime]${words.replaceAll(rxps['wordTimeAll']!, '')}');

      final times = rxps['wordTimeAll']!.allMatches(words).map((match) {
        final timeMatch =
            RegExp(r'\((\d+),(\d+)\)').firstMatch(match.group(1)!);
        final result = timeMatch!;
        return '<${int.parse(result.group(1)!) - startTime},${result.group(2)!}>';
      }).toList();

      if (times.isEmpty) continue;
      final wordArr = words.split(rxps['wordTime']!);
      final newWords = <String>[];
      for (int i = 0; i < times.length && i < wordArr.length; i++) {
        newWords.add('${times[i]}${wordArr[i]}');
      }
      lxlrcLines.add('[$formattedTime]${newWords.join('')}');
    }
    return {
      'lyric': lrcLines.join('\n'),
      'lxlyric': lxlrcLines.join('\n'),
    };
  }

  Future<String> getText(String url) async {
    try {
      final response = await _dio.get<String>(
        url,
        options: Options(
          headers: {
            'Referer': 'https://app.c.nf.migu.cn/',
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 5.1.1; Nexus 6 Build/LYZ28E) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/59.0.3071.115 Mobile Safari/537.36',
            'channel': '0146921',
          },
        ),
      );
      if (response.statusCode == 200) {
        return response.data ?? '';
      }
      return '';
    } catch (e) {
      throw Exception('歌词获取失败: $e');
    }
  }

  Future<Map<String, String>> getMrc(String url) async {
    final text = await getText(url);
    final decryptedText = Mrc.decrypt(text);
    return parseLyric(decryptedText);
  }

  Future<Map<String, String>> getLrc(String url) async {
    final text = await getText(url);
    return {'lxlyric': '', 'lyric': text};
  }

  Future<String> getTrc(String? url) async {
    if (url == null || url.isEmpty) {
      return '';
    }
    return getText(url);
  }

  Future<Map<String, dynamic>> getMusicInfo(
      Map<String, dynamic> songInfo) async {
    if (songInfo['mrcUrl'] == null) {
      return await _musicInfo.getMusicInfo(songInfo['copyrightId'].toString());
    }
    return songInfo;
  }

  Future<Map<String, dynamic>> getLyric(Map<String, dynamic> songInfo) async {
    final info = await getMusicInfo(songInfo);
    Future<Map<String, String>>? p;
    if (info['mrcUrl'] != null) {
      p = getMrc(info['mrcUrl']);
    } else if (info['lrcUrl'] != null) {
      p = getLrc(info['lrcUrl']);
    }

    if (p == null) {
      throw Exception('获取歌词失败');
    }

    final lrcInfo = await p;
    final tlyric = await getTrc(info['trcUrl']);
    lrcInfo['tlyric'] = tlyric;

    return lrcInfo;
  }
}
