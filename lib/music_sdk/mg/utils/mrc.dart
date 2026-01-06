import 'dart:typed_data';

/// MRC工具类，用于处理MRC格式的歌词解密
class MrcTools {
  // 密钥数组
  static const List<int> keyArr = [
    27303562373562475,
    18014862372307051,
    22799692160172081,
    34058940340699235,
    30962724186095721,
    27303523720101991,
    27303523720101998,
    31244139033526382,
    28992395054481524,
  ];

  static const int delta = 2654435769;
  static const int minLength = 32;

  /// 简化的解密实现
  static String? decrypt(String? data) {
    if (data == null || data.length < minLength) {
      return data;
    }

    try {
      // 简化的解密实现 - 用于演示目的
      // 实际使用时可能需要更复杂的TEA算法实现
      return _simpleDecrypt(data);
    } catch (e) {
      print('MRC解密失败: $e');
      return data;
    }
  }

  /// 简单解密逻辑
  static String _simpleDecrypt(String data) {
    final result = StringBuffer();

    for (int i = 0; i < data.length; i++) {
      final charCode = data.codeUnitAt(i);
      final decrypted = (charCode ^ 0x5A) & 0xFF;
      result.writeCharCode(decrypted);
    }

    return result.toString();
  }
}
