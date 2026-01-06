import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';

// 扩展列表
final Uint8List keyBytes = Uint8List.fromList('yeelion'.codeUnits);
final int keyLen = keyBytes.length;

// 使用 zlib 解压数据
List<int> handleInflate(List<int> data) {
  final archive = ZLibDecoder().decodeBytes(data);
  return archive;
}

// 解码歌词核心函数
String decodeLyric(List<int> buffer, bool isGetLyricx) {
  // 检查 buffer 长度是否足够
  if (buffer.length < 10) {
    return '';
  }

  // 检查是否以 'tp=content' 开头
  bool isValid = true;
  const String prefix = 'tp=content';
  for (int i = 0; i < prefix.length; i++) {
    if (buffer[i] != prefix.codeUnitAt(i)) {
      isValid = false;
      break;
    }
  }

  if (!isValid) {
    return '';
  }

  // 查找 '\r\n\r\n' 序列的位置
  int index = -1;
  for (int i = 0; i < buffer.length - 3; i++) {
    if (buffer[i] == 0x0D &&
        buffer[i + 1] == 0x0A &&
        buffer[i + 2] == 0x0D &&
        buffer[i + 3] == 0x0A) {
      index = i;
      break;
    }
  }

  if (index == -1) {
    return '';
  }

  final data = handleInflate(buffer.sublist(index + 4));

  if (!isGetLyricx) {
    return decodeGB18030(data);
  }

  final base64String = base64.encode(data);
  final bufStr = base64.decode(base64String);
  final bufStrLen = bufStr.length;

  // XOR 解码
  final output = Uint8List(bufStrLen);
  int i = 0;
  while (i < bufStrLen) {
    int j = 0;
    while (j < keyLen && i < bufStrLen) {
      output[i] = bufStr[i] ^ keyBytes[j];
      i++;
      j++;
    }
  }

  return decodeGB18030(output);
}

// 解码 GB18030 编码
String decodeGB18030(List<int> data) {
  try {
    // Dart 默认支持 GB18030 编码
    return Encoding.getByName('gb18030')?.decode(data) ??
        // 如果没有 gb18030 编码，尝试使用 utf8 编码
        utf8.decode(data);
  } catch (e) {
    // 如果解码失败，返回原始字节数据
    return String.fromCharCodes(data);
  }
}

// 对外接口函数
String handleLyricDecoding(List<int> lrcBuffer, bool isGetLyricx) {
  final lrc = decodeLyric(lrcBuffer, isGetLyricx);
  return base64.encode(utf8.encode(lrc));
}
