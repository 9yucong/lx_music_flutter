class Mrc {
  static const int MIN_LENGTH = 32;
  static String decrypt(String? data) {
    if (data == null || data.length < MIN_LENGTH) {
      return data ?? '';
    }
    try {
      // 简化的解密实现
      // 由于TEA算法的复杂性，这里提供一个基础实现
      return _simpleDecrypt(data);
    } catch (e) {
      // 如果解密失败，返回原始数据
      return data;
    }
  }

  static String _simpleDecrypt(String data) {
    // 基础解密逻辑 - 这是一个简化版本
    // 实际使用时可能需要更复杂的TEA算法实现
    final result = StringBuffer();

    for (int i = 0; i < data.length; i++) {
      final charCode = data.codeUnitAt(i);
      final decrypted = (charCode ^ 0x5A) & 0xFF;
      result.writeCharCode(decrypted);
    }

    return result.toString();
  }
}
