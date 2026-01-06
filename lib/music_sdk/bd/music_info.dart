import 'package:dio/dio.dart';

class MusicInfo {
  static final Map<String, dynamic> _cache = {};

  Future<Map<String, dynamic>> getMusicInfo(String songmid) async {
    if (_cache.containsKey(songmid)) {
      return _cache[songmid];
    }
    try {
      final response = await Dio().get(
        'https://musicapi.qianqian.com/v1/restserver/ting?method=baidu.ting.song.getSongLink&format=json&from=bmpc&version=1.0.0&version_d=11.1.6.0&songid=$songmid&type=1&res=1&s_protocol=1&aac=2&project=tpass',
      );
      final body = response.data;
      if (body['error_code'] == 22000) {
        final songInfo = body['result']['songinfo'];
        _cache[songmid] = songInfo;
        return songInfo;
      } else {
        throw Exception('获取音乐信息失败');
      }
    } catch (e) {
      rethrow;
    }
  }
}
