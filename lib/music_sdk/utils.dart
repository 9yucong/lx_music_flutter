import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:html/dom.dart';

class Utils {
  static String decodeName(String str) {
    final element = DocumentFragment.html(str);
    return element.text ?? str;
  }

  static String signatureParams(String params,
      {String platform = 'android', String body = ''}) {
    String keyparam = 'OIlwieks28dk2k092lksi2UIkp';
    if (platform == 'web') keyparam = 'NVPh5oo715z5DIWAeQlhMDsWXXQV4hwt';
    final paramList = params.split('&')..sort();
    final signParams = '$keyparam${paramList.join('')}$body$keyparam';
    return toMD5(signParams);
  }

  static String toMD5(String input) {
    var bytes = utf8.encode(input);
    var digest = md5.convert(bytes);
    return digest.toString();
  }

  /// 文件大小格式化
  static sizeFormate(int size) {
    if (size == 0) return '0B';
    if (size < 1024) return '${size}B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)}KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)}MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)}GB';
  }

  /// Format singer names
  /// @param singers List of singer maps/objects
  /// @param nameKey Key to extract singer name
  /// @param join Separator between singer names
  static String formatSingerName(dynamic singers,
      {String nameKey = 'name', String join = '、'}) {
    if (singers is List) {
      final singerNames = <String>[];
      for (final item in singers) {
        final name = item is Map ? item[nameKey] : null;
        if (name == null) continue;
        singerNames.add(name.toString());
      }
      return decodeName(singerNames.join(join));
    }
    return decodeName(singers?.toString() ?? '');
  }

  static String formatPlayTime(int time) {
    int m = time ~/ 60;
    int s = time % 60;
    return m == 0 && s == 0 ? '--/--' : '${_numFix(m)}:${_numFix(s)}';
  }

  static _numFix(int n) {
    return n < 10 ? '0$n' : n.toString();
  }

// 加密密钥
  static final encKey = Uint8List.fromList([
    0x40,
    0x47,
    0x61,
    0x77,
    0x5e,
    0x32,
    0x74,
    0x47,
    0x51,
    0x36,
    0x31,
    0x2d,
    0xce,
    0xd2,
    0x6e,
    0x69
  ]);

  static Future<String> decodeLyric(String str) async {
    if (str.isEmpty) {
      return '';
    }
    try {
      final base64Decoded = base64Decode(str);
      final buffer = base64Decoded.sublist(4);
      final decrypted = Uint8List(buffer.length);
      for (var i = 0; i < buffer.length; i++) {
        decrypted[i] = buffer[i] ^ encKey[i % 16];
      }
      final archive = Inflate.buffer(InputStream(decrypted));
      return utf8.decode(archive.getBytes());
    } catch (e) {
      throw Exception('解码失败: $e');
    }
  }

  /// 播放次数格式化
  static String formatPlayCount(int count) {
    if (count < 10000) return count.toString();
    if (count < 100000000) return '${(count / 10000).toStringAsFixed(1)}万';
    return '${(count / 100000000).toStringAsFixed(1)}亿';
  }

  /// 日期格式化
  static String dateFormat(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
