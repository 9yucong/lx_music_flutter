import 'package:dio/dio.dart';

class Pic {
  Pic(this._dio);
  final Dio _dio;

  Future<String> getPic(Map<String, dynamic> songInfo) async {
    try {
      final response = await _dio.post(
        'http://media.store.kugou.com/v1/get_res_privilege',
        options: Options(
          headers: {
            'KG-RC': '1',
            'KG-THash': 'expand_search_manager.cpp:852736169:451',
            'User-Agent': 'KuGou2012-9020-ExpandSearchManager',
          },
        ),
        data: {
          'appid': 1001,
          'area_code': '1',
          'behavior': 'play',
          'clientver': '9020',
          'need_hash_offset': 1,
          'relate': 1,
          'resource': [
            {
              'album_audio_id': songInfo['songmid'].length == 32
                  ? (songInfo['audioId'] as String).split('_')[0]
                  : songInfo['songmid'],
              'album_id': songInfo['albumId'],
              'hash': songInfo['hash'],
              'id': 0,
              'name': '${songInfo['singer']} - ${songInfo['name']}.mp3',
              'type': 'audio',
            },
          ],
          'token': '',
          'userid': 2626431536,
          'vip': 1,
        },
      );
      final body = response.data;
      if (body['error_code'] != 0) {
        throw Exception('图片获取失败');
      }
      final info = body['data'][0]['info'];
      final img = info['imgsize'] != null
          ? info['image'].replaceAll('{size}', info['imgsize'][0])
          : info['image'];
      if (img == null || img.isEmpty) {
        throw Exception('Pic get failed');
      }
      return img;
    } catch (e) {
      throw Exception('获取图片失败: $e');
    }
  }
}
