import 'dart:convert';
import 'package:dio/dio.dart';

import 'util.dart';
import 'decode_lyric.dart';

class Lyric {
  static final List<int> bufKey = 'yeelion'.codeUnits;
  static final int bufKeyLen = bufKey.length;

  static String _buildParams(String id, bool isGetLyricx) {
    String params =
        'user=12345,web,web,web&requester=localhost&req=1&rid=MUSIC_$id';
    if (isGetLyricx) params += '&lrcx=1';

    final bufStr = params.codeUnits;
    final bufStrLen = bufStr.length;
    final output = List<int>.filled(bufStrLen, 0);

    int i = 0;
    while (i < bufStrLen) {
      int j = 0;
      while (j < bufKeyLen && i < bufStrLen) {
        output[i] = bufKey[j] ^ bufStr[i];
        i++;
        j++;
      }
    }

    return base64.encode(output);
  }

  static final RegExp timeExp = RegExp(r'^\[([\d:.]*)\]{1}');
  static final RegExp existTimeExp = RegExp(r'\[\d{1,2}:.*\d{1,4}\]');
  static final RegExp lyricxTag = RegExp(r'<-?\d+,-?\d+>');

  static Map<String, List<Map<String, String>>> sortLrcArr(
      List<Map<String, String>> arr) {
    final lrcSet = <String>{};
    final lrc = <Map<String, String>>[];
    final lrcT = <Map<String, String>>[];

    bool isLyricx = false;
    for (final item in arr) {
      if (lrcSet.contains(item['time'])) {
        if (lrc.length < 2) continue;
        final tItem = lrc.removeLast();
        tItem['time'] = lrc[lrc.length - 1]['time']!;
        lrcT.add(tItem);
        lrc.add(item);
      } else {
        lrc.add(item);
        lrcSet.add(item['time']!);
      }

      if (!isLyricx && lyricxTag.hasMatch(item['text'] ?? '')) {
        isLyricx = true;
      }
    }

    if (!isLyricx &&
        lrcT.length > lrc.length * 0.3 &&
        lrc.length - lrcT.length > 6) {
      throw Exception('failed');
    }

    return {
      'lrc': lrc,
      'lrcT': lrcT,
    };
  }

  static String transformLrc(
      List<String> tags, List<Map<String, String>>? lrclist) {
    return '${tags.join('\n')}\n${lrclist != null ? lrclist.map((l) => '[${l['time']}]${l['text']}\n').join('') : '暂无歌词'}';
  }

  static Map<String, String> parseLrc(String lrc) {
    final lines = lrc.split(RegExp(r'\r\n|\r|\n'));
    final tags = <String>[];
    final lrcArr = <Map<String, String>>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      final match = timeExp.firstMatch(line);
      if (match != null) {
        final text = line.replaceFirst(timeExp, '').trim();
        var time = match.group(1)!;
        if (RegExp(r'\.\d\d$').hasMatch(time)) time += '0';
        lrcArr.add({
          'time': time,
          'text': text,
        });
      } else if (LrcTools.rxps['tagLine']!.hasMatch(line)) {
        tags.add(line);
      }
    }

    final lrcInfo = sortLrcArr(lrcArr);
    return {
      'lyric': decodeName(transformLrc(tags, lrcInfo['lrc'])),
      'tlyric': lrcInfo['lrcT']!.isNotEmpty
          ? decodeName(transformLrc(tags, lrcInfo['lrcT']))
          : '',
    };
  }

  static Future<Map<String, dynamic>> getLyric(
      Map<String, dynamic> musicInfo, bool isGetLyricx) async {
    final requestObj = await Dio().get(
      'http://newlyric.kuwo.cn/newlyric.lrc?${_buildParams(musicInfo['songmid'].toString(), isGetLyricx)}',
      options: Options(
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        responseType: ResponseType.bytes,
      ),
    );

    if (requestObj.statusCode != 200) {
      throw Exception('请求失败');
    }

    final lrcBuffer = requestObj.data as List<int>;

    final base64Data = await handleLyricDecoding(lrcBuffer, isGetLyricx);

    Map<String, String> lrcInfo;
    try {
      lrcInfo = parseLrc(utf8.decode(base64.decode(base64Data)));
    } catch (err) {
      throw Exception('获取歌词失败');
    }

    if (lrcInfo['tlyric'] != null && lrcInfo['tlyric']!.isNotEmpty) {
      lrcInfo['tlyric'] =
          lrcInfo['tlyric']!.replaceAll(LrcTools.rxps['wordTimeAll']!, '');
    }

    try {
      lrcInfo['lxlyric'] = LrcTools.parse(lrcInfo['lyric'] ?? '');
    } catch (e) {
      lrcInfo['lxlyric'] = '';
    }

    lrcInfo['lyric'] =
        (lrcInfo['lyric'] ?? '').replaceAll(LrcTools.rxps['wordTimeAll']!, '');

    if (!existTimeExp.hasMatch(lrcInfo['lyric'] ?? '')) {
      throw Exception('获取歌词失败');
    }

    return lrcInfo;
  }
}
