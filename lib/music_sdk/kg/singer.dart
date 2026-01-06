import 'package:dio/dio.dart';
import 'music_info.dart';

class Singer {
  Singer(this._dio, this._musicInfo);
  final Dio _dio;
  final MusicInfo _musicInfo;

  List<Map<String, dynamic>> filterAlbum(List<dynamic> rawList) {
    final returnList = <Map<String, dynamic>>[];
    for (var albumInfo in rawList) {
      returnList.add({
        'name': albumInfo['albumname'],
        'author': albumInfo['singername'],
        'img': albumInfo['image'].replaceAll('{size}', '480'),
        'album_id': albumInfo['albumid'],
      });
    }
    return returnList;
  }

  Future<Map<String, dynamic>> getSingerInfo(String singerid) async {
    if (singerid == '0') {
      throw Exception('歌手不存在');
    }
    try {
      final dio = Dio();
      final response = await dio.get(
        'http://mobiles.kugou.com/api/v5/singer/info?singerid=$singerid',
      );
      if (response.statusCode != 200) {
        throw Exception('获取歌手信息失败');
      }
      final body = response.data;
      return {
        'source': 'kg',
        'singerid': singerid,
        'info': {
          'name': body['data']['singername'],
          'desc': body['data']['intro'],
          'img': body['data']['imgurl'].replaceAll('{size}', '480'),
        },
      };
    } catch (e) {
      throw Exception('获取歌手信息失败: $e');
    }
  }

  Future<Map<String, dynamic>> getSingerSongList(
      String singerid, int page, int limit) async {
    if (singerid == '0') {
      throw Exception('歌手不存在');
    }
    try {
      final response = await _dio.get(
        'http://mobiles.kugou.com/api/v5/singer/song?singerid=$singerid&page=$page&pagesize=$limit',
      );
      if (response.statusCode != 200) {
        throw Exception('获取歌手歌曲列表失败');
      }

      final body = response.data;
      final listData =
          await _musicInfo.getMusicInfosByList(body['data']['info']);
      return {
        'source': 'kg',
        'list': listData,
        'id': 'kg__singer_$singerid',
        'singerid': singerid,
        'total': body['data']['total'],
        'allPage': (body['data']['total'] / limit).ceil(),
      };
    } catch (e) {
      throw Exception('获取歌手歌曲列表失败: $e');
    }
  }

  Future<Map<String, dynamic>> getSingerAlbumList(
      String singerid, int page, int limit) async {
    if (singerid == '0') {
      throw Exception('歌手不存在');
    }
    try {
      final response = await _dio.get(
        'http://mobiles.kugou.com/api/v5/singer/song?singerid=$singerid&page=$page&pagesize=$limit',
      );
      if (response.statusCode != 200) {
        throw Exception('获取歌手专辑列表失败');
      }
      final body = response.data;
      return {
        'source': 'kg',
        'albums': filterAlbum(body['data']['info']),
        'singerid': singerid,
      };
    } catch (e) {
      throw Exception('获取歌手专辑列表失败: $e');
    }
  }
}
