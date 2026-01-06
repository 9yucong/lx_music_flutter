import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

// 导入解码歌词函数
export 'decode_lyric.dart';

// objStr2JSON 函数：将带有单引号的字符串转换为有效的 JSON 格式
String objStr2JSON(String str) {
  return json.encode(str.replaceAllMapped(
    RegExp(r"('(?=(,\s*')))|('(?=:))|((?<=([:,]\s*))')|((?<={)')|('(?=}))"),
    (Match m) => '"',
  ));
}

// formatSinger 函数：格式化歌手名称，将 & 替换为 、
String formatSinger(String rawData) {
  return rawData.replaceAll('&', '、');
}

// matchToken 函数：从响应头中提取 token
String? matchToken(Map<String, List<String>> headers) {
  try {
    final setCookie = headers['set-cookie'];
    if (setCookie == null) return null;

    for (String cookie in setCookie) {
      final match = RegExp(r'kw_token=(\w+)').firstMatch(cookie);
      if (match != null) {
        return match.group(1);
      }
    }
    return null;
  } catch (err) {
    return null;
  }
}

// lrcTools 类：歌词工具类
class LrcTools {
  static final Map<String, RegExp> rxps = {
    'wordLine': RegExp(r'^(\[\d{1,2}:.*\d{1,4}\])\s*(\S+(?:\s+\S+)*)?\s*'),
    'tagLine':
        RegExp(r'\[(ver|ti|ar|al|offset|by|kuwo):\s*(\S+(?:\s+\S+)*)\s*\]'),
    'wordTimeAll': RegExp(r'<(-?\d+),(-?\d+)(?:,-?\d+)?>'),
    'wordTime': RegExp(r'<(-?\d+),(-?\d+)(?:,-?\d+)?>'),
  };

  static Map<String, dynamic> getWordInfo(
      String str, String str2, Map<String, dynamic>? prevWord) {
    final offset = int.parse(str);
    final offset2 = int.parse(str2);
    final startTime = ((offset + offset2) / 2).abs();
    final endTime = ((offset - offset2) / 2).abs() + startTime;

    if (prevWord != null) {
      if (startTime < prevWord['endTime']) {
        prevWord['endTime'] = startTime;
        if (prevWord['startTime'] > prevWord['endTime']) {
          prevWord['startTime'] = prevWord['endTime'];
        }

        prevWord['newTimeStr'] =
            '<${prevWord['startTime']},${prevWord['endTime'] - prevWord['startTime']}>';
      }
    }

    return {
      'startTime': startTime,
      'endTime': endTime,
      'timeStr': '<$startTime,${endTime - startTime}>',
    };
  }

  static String parse(String lrc) {
    final lines = lrc.split(RegExp(r'\r\n|\r|\n'));
    final tools = LrcTools();
    tools.isOK = true;
    tools.offset = 1;
    tools.offset2 = 1;
    tools.lines = [];
    tools.tags = [];

    for (final line in lines) {
      if (!tools.isOK) throw Exception('failed');
      tools.parseLine(line);
    }

    if (tools.lines.isEmpty) return '';

    String lrcs = tools.lines.join('\n');
    if (tools.tags.isNotEmpty) lrcs = '${tools.tags.join('\n')}\n$lrcs';

    return lrcs;
  }

  int offset = 1;
  int offset2 = 1;
  bool isOK = false;
  List<String> lines = [];
  List<String> tags = [];

  void parseLine(String line) {
    if (line.length < 6) return;

    var result = rxps['wordLine']!.firstMatch(line);
    if (result != null) {
      final time = result.group(1);
      String? words = result.group(2);
      if (words == null) words = '';

      final wordTimes = rxps['wordTimeAll']!.allMatches(words);
      if (wordTimes.isNotEmpty) {
        Map<String, dynamic>? preTimeInfo;
        for (final timeStr in wordTimes) {
          final result = rxps['wordTime']!.firstMatch(timeStr.group(0)!);
          if (result != null) {
            final wordInfo =
                getWordInfo(result.group(1)!, result.group(2)!, preTimeInfo);
            words = words!
                .replaceFirst(timeStr.group(0)!, wordInfo['timeStr'] as String);
            if (preTimeInfo != null && preTimeInfo['newTimeStr'] != null) {
              words = words!.replaceFirst(preTimeInfo['timeStr'] as String,
                  preTimeInfo['newTimeStr'] as String);
            }
            preTimeInfo = wordInfo;
          }
        }
        lines.add('$time$words');
      }
      return;
    }

    result = rxps['tagLine']!.firstMatch(line);
    if (result == null) return;

    if (result.group(1) == 'kuwo') {
      String? content = result.group(2);
      if (content != null && content.contains('][')) {
        content = content.substring(0, content.indexOf(']['));
      }
      final valueOf = int.parse(content!, radix: 8);
      offset = (valueOf / 10).truncate();
      offset2 = (valueOf % 10).truncate();
      if (offset == 0 || offset2 == 0) {
        isOK = false;
      }
    } else {
      tags.add(line);
    }
  }
}

// wbdCrypto 类：加密解密工具类
class WbdCrypto {
  static const String aesMode = 'aes-128-ecb';
  static const String aesKey = 'cFcnPcf6Kb85RC1y3V6M5A==';
  static const String aesIv = '';
  static const String appId = 'y67sprxhhpws';

  // 解密数据
  Map<String, dynamic> decodeData(String base64Result) {
    final data = Uri.decodeComponent(base64Result);
    // 在实际应用中，需要使用具体的 AES 解密库
    // 这里模拟返回解析后的 JSON 数据
    try {
      return json.decode(data);
    } catch (e) {
      throw Exception('解码失败: $e');
    }
  }

  // 创建签名
  String createSign(String data, int time) {
    final str = '$appId$data$time';
    final bytes = utf8.encode(str);
    final digest = sha256.convert(bytes);
    return digest.toString().toUpperCase();
  }

  // 构建参数
  String buildParam(Map<String, dynamic> jsonData) {
    final data = base64.encode(utf8.encode(json.encode(jsonData)));
    final time = DateTime.now().millisecondsSinceEpoch;

    // 在实际应用中，需要使用 AES 加密
    final encodeData = data; // 这里应该使用 AES 加密
    final sign = createSign(encodeData, time);

    return 'data=${Uri.encodeComponent(encodeData)}&time=$time&appId=$appId&sign=$sign';
  }
}

// 创建一个适用于 KW 的 HTTP 请求
Future<dynamic> createHttpFetch(String url,
    {Map<String, dynamic>? options, int retryNum = 0}) async {
  if (retryNum > 2) {
    throw Exception('尝试次数超过最大限制');
  }
  try {
    Response response;
    // 根据 options 确定请求方法
    if (options != null &&
        options['method'] != null &&
        options['method'].toLowerCase() == 'post') {
      response = await Dio().post(
        url,
        data: options['body'],
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
    } else {
      response = await Dio().get(
        url,
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
    }
    if (response.statusCode != 200) {
      return createHttpFetch(url, options: options, retryNum: retryNum + 1);
    }
    final data = response.data;
    // 检查是否有错误代码
    final errorCode = data['error_code'] ?? data['errcode'] ?? data['err_code'];
    if (errorCode != null && errorCode != 0) {
      return createHttpFetch(url, options: options, retryNum: retryNum + 1);
    }
    if (data is Map && data['data'] != null) {
      return data['data'];
    }
    if (data is Map && data['info'] != null && data['info'] is List) {
      return data;
    }
    return data['info'] ?? data;
  } catch (e) {
    return createHttpFetch(url, options: options, retryNum: retryNum + 1);
  }
}

// 格式化播放时间
String formatPlayTime(int seconds) {
  if (seconds == 0) return '00:00';
  final minutes = seconds ~/ 60;
  final remainingSeconds = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
}

// 解码名称
String decodeName(String name) {
  try {
    // 尝试使用 UTF-8 解码
    return utf8.decode(name.runes.toList());
  } catch (e) {
    // 如果失败，返回原始字符串
    return name;
  }
}

// 格式化日期（时间戳转换）
String dateFormat2(int timestamp) {
  final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inMinutes < 1) {
    return '刚刚';
  } else if (diff.inHours < 1) {
    return '${diff.inMinutes}分钟前';
  } else if (diff.inDays < 1) {
    return '${diff.inHours}小时前';
  } else if (diff.inDays < 7) {
    return '${diff.inDays}天前';
  } else if (diff.inDays < 30) {
    return '${(diff.inDays / 7).floor()}周前';
  } else if (diff.inDays < 365) {
    return '${(diff.inDays / 30).floor()}个月前';
  } else {
    return '${(diff.inDays / 365).floor()}年前';
  }
}
