import 'dart:convert';
import 'package:dio/dio.dart';
import 'utils/crypto.dart';

/// 音乐信息API
class MusicInfo {
  /// 获取音乐信息
  static Future<Map<String, dynamic>> getInfo(int songmid) async {
    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Referer': 'https://music.163.com/song?id=$songmid',
        'origin': 'https://music.163.com',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    // 构建请求参数
    final c = '[{"id":$songmid}]';
    final ids = '[$songmid]';

    final formData = await Crypto.weapi({
      'c': c,
      'ids': ids,
    }.toString());

    try {
      final response = await dio.post(
        'https://music.163.com/weapi/v3/song/detail',
        data: formData,
        options: options,
      );

      if (response.statusCode != 200 ||
          response.data['code'] != 200 ||
          (response.data['songs'] == null || response.data['songs'].isEmpty)) {
        throw Exception('获取歌曲信息失败');
      }

      return response.data['songs'][0];
    } catch (e) {
      throw Exception('获取歌曲信息失败: $e');
    }
  }
}
