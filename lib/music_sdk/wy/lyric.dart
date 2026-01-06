import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'utils/crypto.dart';

/// 解析工具类
class ParseTools {
  static final Map<String, RegExp> rxps = {
    'info': RegExp(r'^{\"'),
    'lineTime': RegExp(r'^\[(\d+),\d+\]'),
    'wordTime': RegExp(r'\(\d+,\d+,\d+\)'),
    'wordTimeAll': RegExp(r'(\(\d+,\d+,\d+\))'),
  };

  /// 将毫秒转换为时间格式
  static String msFormat(int timeMs) {
    if (timeMs.isNaN) return '';
    int ms = timeMs % 1000;
    timeMs = (timeMs / 1000).floor();
    int m = (timeMs / 60).floor();
    timeMs = timeMs % 60;
    int s = timeMs;
    String mStr = m.toString().padLeft(2, '0');
    String sStr = s.toString().padLeft(2, '0');
    return '[$mStr:$sStr.${ms}]';
  }

  /// 解析歌词
  static Map<String, String> parseLyric(List<String> lines) {
    List<String> lxlrcLines = [];
    List<String> lrcLines = [];

    for (String line in lines) {
      line = line.trim();
      final lineTimeMatch = rxps['lineTime']!.firstMatch(line);
      if (lineTimeMatch == null) {
        if (line.startsWith('[offset')) {
          lxlrcLines.add(line);
          lrcLines.add(line);
        }
        continue;
      }

      final startMsTime = int.parse(lineTimeMatch.group(1)!);
      final startTimeStr = msFormat(startMsTime);
      if (startTimeStr.isEmpty) continue;

      String words = line.replaceAll(rxps['lineTime']!, '');

      lrcLines
          .add('$startTimeStr${words.replaceAll(rxps['wordTimeAll']!, '')}');

      Iterable<RegExpMatch> timesIterable =
          rxps['wordTimeAll']!.allMatches(words);
      if (timesIterable.isEmpty) continue;

      List<String> times = timesIterable.map((match) {
        final matchResult =
            RegExp(r'\((\d+),(\d+),\d+\)').firstMatch(match.group(0)!);
        int start = int.parse(matchResult!.group(1)!);
        int end = int.parse(matchResult.group(2)!);
        return '<${max(start - startMsTime, 0)},$end>';
      }).toList();

      List<String> wordArr = words.split(rxps['wordTime']!);
      wordArr.removeAt(0);

      List<String> newWords = [];
      for (int i = 0; i < times.length; i++) {
        newWords.add('${times.elementAt(i)}${wordArr.elementAt(i)}');
      }

      lxlrcLines.add('$startTimeStr${newWords.join('')}');
    }

    return {
      'lyric': lrcLines.join('\n'),
      'lxlyric': lxlrcLines.join('\n'),
    };
  }

  /// 解析头部信息
  static List<String>? parseHeaderInfo(String str) {
    str = str.trim().replaceAll('\r', '');
    if (str.isEmpty) return null;

    List<String> lines = str.split('\n');
    return lines.map((line) {
      if (!rxps['info']!.hasMatch(line)) return line;
      try {
        final info = json.decode(line);
        final timeTag = msFormat(info['t']);
        return timeTag.isNotEmpty
            ? '$timeTag${(info['c'] as List).map((t) => t['tx']).join('')}'
            : '';
      } catch (e) {
        return '';
      }
    }).toList();
  }

  /// 获取时间间隔
  static int getIntv(String? interval) {
    if (interval == null || interval.isEmpty) return 0;
    if (!interval.contains('.')) interval = '${interval}.0';
    List<String> arr = interval.split(RegExp(r':|\.'));
    while (arr.length < 3) arr.insert(0, '0');
    String m = arr[arr.length - 3];
    String s = arr[arr.length - 2];
    String ms = arr[arr.length - 1];
    return int.parse(m) * 3600000 + int.parse(s) * 1000 + int.parse(ms);
  }

  /// 修复时间标签
  static String fixTimeTag(String lrc, String targetlrc) {
    List<String> lrcLines = lrc.split('\n');
    List<String> targetlrcLines = targetlrc.split('\n');
    RegExp timeRxp = RegExp(r'^\[([\d:.]+)\]');
    List<String> temp = [];
    List<String> newLrc = [];

    for (String line in targetlrcLines) {
      final result = timeRxp.firstMatch(line);
      if (result == null) continue;
      String words = line.replaceAll(timeRxp, '');
      if (words.trim().isEmpty) continue;
      int t1 = getIntv(result.group(1));

      while (lrcLines.isNotEmpty) {
        String lrcLine = lrcLines.removeAt(0);
        final lrcLineResult = timeRxp.firstMatch(lrcLine);
        if (lrcLineResult == null) continue;
        int t2 = getIntv(lrcLineResult.group(1));
        if ((t1 - t2).abs() < 100) {
          String lrc = line.replaceAll(timeRxp, lrcLineResult.group(0)!).trim();
          if (lrc.isNotEmpty) newLrc.add(lrc);
          break;
        }
        temp.add(lrcLine);
      }
      lrcLines = [...temp, ...lrcLines];
      temp.clear();
    }
    return newLrc.join('\n');
  }

  /// 完整解析歌词
  static Map<String, String> parse(String? ylrc, String? ytlrc, String? yrlrc,
      String? lrc, String? tlrc, String? rlrc) {
    Map<String, String> info = {
      'lyric': '',
      'tlyric': '',
      'rlyric': '',
      'lxlyric': '',
    };

    if (ylrc != null) {
      List<String>? lines = parseHeaderInfo(ylrc);
      if (lines != null) {
        Map<String, String> result = parseLyric(lines);

        if (ytlrc != null) {
          List<String>? lines = parseHeaderInfo(ytlrc);
          if (lines != null) {
            info['tlyric'] = fixTimeTag(result['lyric']!, lines.join('\n'));
          }
        }

        if (yrlrc != null) {
          List<String>? lines = parseHeaderInfo(yrlrc);
          if (lines != null) {
            info['rlyric'] = fixTimeTag(result['lyric']!, lines.join('\n'));
          }
        }

        RegExp timeRxp = RegExp(r'^\[[\d:.]+\]');
        List<String> headers = lines.where((l) => timeRxp.hasMatch(l)).toList();
        info['lyric'] = '${headers.join('\n')}\n${result['lyric']}';
        info['lxlyric'] = result['lxlyric']!;
        return info;
      }
    }

    if (lrc != null) {
      List<String>? lines = parseHeaderInfo(lrc);
      if (lines != null) info['lyric'] = lines.join('\n');
    }

    if (tlrc != null) {
      List<String>? lines = parseHeaderInfo(tlrc);
      if (lines != null) info['tlyric'] = lines.join('\n');
    }

    if (rlrc != null) {
      List<String>? lines = parseHeaderInfo(rlrc);
      if (lines != null) info['rlyric'] = lines.join('\n');
    }

    return info;
  }
}

class Lyric {
  /// 修复时间标签格式
  static Map<String, String?> fixTimeLabel(
      String? lrc, String? tlrc, String? romalrc) {
    if (lrc != null) {
      String newLrc =
          lrc.replaceAll(RegExp(r'\[(\d{2}:\d{2}):(\d{2})]'), r'[$1.$2]');
      String? newTlrc =
          tlrc?.replaceAll(RegExp(r'\[(\d{2}:\d{2}):(\d{2})]'), r'[$1.$2]');

      if (newLrc != lrc || newTlrc != tlrc) {
        lrc = newLrc;
        tlrc = newTlrc;
        if (romalrc != null) {
          romalrc = romalrc
              .replaceAll(RegExp(r'\[(\d{2}:\d{2}):(\d{2,3})]'), r'[$1.$2]')
              .replaceAll(RegExp(r'\[(\d{2}:\d{2}\.\d{2})0]'), r'[$1]');
        }
      }
    }

    return {
      'lrc': lrc,
      'tlrc': tlrc,
      'romalrc': romalrc,
    };
  }

  /// EAPI请求函数
  static Future<Map<String, dynamic>> eapiRequest(
      String url, Map<String, dynamic> data) async {
    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'origin': 'https://music.163.com',
      },
    );

    final formData = Crypto.eapi(url, json.encode(data));

    final response = await dio.post(
      'https://interface3.music.163.com/eapi/song/lyric/v1',
      data: formData,
      options: options,
    );

    return response.data;
  }

  /// 获取歌词
  static Future<Map<String, String>> getLyric(String songmid) async {
    try {
      final response = await eapiRequest('/api/song/lyric/v1', {
        'id': songmid,
        'cp': false,
        'tv': 0,
        'lv': 0,
        'rv': 0,
        'kv': 0,
        'yv': 0,
        'ytv': 0,
        'yrv': 0,
      });

      if (response['code'] != 200 ||
          response['lrc'] == null ||
          response['lrc']['lyric'] == null) {
        throw Exception('获取歌词失败');
      }

      Map<String, String?> fixTimeLabelLrc = fixTimeLabel(
          response['lrc']['lyric'],
          response['tlyric']?['lyric'],
          response['romalrc']?['lyric']);

      Map<String, String> info = ParseTools.parse(
          response['yrc']?['lyric'],
          response['ytlrc']?['lyric'],
          response['yromalrc']?['lyric'],
          fixTimeLabelLrc['lrc'],
          fixTimeLabelLrc['tlrc'],
          fixTimeLabelLrc['romalrc']);

      if (info['lyric']!.isEmpty) {
        throw Exception('获取歌词失败');
      }

      return {
        'lyric': info['lyric']!,
        'tlyric': info['tlyric']!,
        'rlyric': info['rlyric']!,
        'lxlyric': info['lxlyric']!,
      };
    } catch (e) {
      throw Exception('获取歌词失败: $e');
    }
  }
}
