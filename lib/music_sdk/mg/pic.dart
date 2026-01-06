import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';

import 'song_id.dart';

class Pic {
  Pic(this._dio, this._songId);
  final Dio _dio;
  final SongId _songId;

  Future<String> getPicUrl(String songId) async {
    try {
      final response = await _dio.get<String>(
        'http://music.migu.cn/v3/api/music/audioPlayer/getSongPic',
        queryParameters: {'songId': songId},
        options: Options(
          headers: {
            'Referer': 'http://music.migu.cn/v3/music/player/audio?from=migu',
          },
        ),
      );
      final body = json.decode(response.data!);
      if (body['returnCode'] != '000000') {
        throw Exception('获取图片失败');
      }
      final url = body['largePic'] ?? body['mediumPic'] ?? body['smallPic'];
      if (!url.toString().startsWith('http')) {
        return 'http:$url';
      }
      return url.toString();
    } catch (e) {
      throw Exception('获取图片失败');
    }
  }

  Future<String> getPic(Map<String, dynamic> songInfo) async {
    final songId = await _songId.getSongId(songInfo);
    return getPicUrl(songId);
  }
}
