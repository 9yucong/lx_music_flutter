import 'package:dio/dio.dart';
import 'music_info.dart';
import '../utils.dart';

class Album {
  Album(this._dio, this._musicInfo);
  final Dio _dio;
  final MusicInfo _musicInfo;

  Future<Map<String, dynamic>> getAlbumDetail(String id, {int page = 1}) async {
    try {
      final response = await _dio.get(
        'http://app.c.nf.migu.cn/MIGUM2.0/v1.0/content/queryAlbumSong',
        queryParameters: {'albumId': id, 'pageNo': page},
      );
      final listData = response.data;
      if (listData['songList'] == null) {
        throw Exception('Get album list error.');
      }
      final songList = _musicInfo.filterMusicInfoList(listData['songList']);
      final listInfo = await getAlbumInfo(id);
      return {
        'list': songList,
        'page': page,
        'limit': listInfo['total'],
        'total': listInfo['total'],
        'source': 'mg',
        'info': {
          'name': listInfo['name'],
          'img': listInfo['image'],
          'desc': listInfo['desc'],
          'author': listInfo['author'],
          'play_count': listInfo['play_count'],
        },
      };
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAlbumInfo(String id) async {
    try {
      final response = await _dio.get(
        'https://app.c.nf.migu.cn/MIGUM3.0/resource/album/v2.0',
        queryParameters: {'albumId': id},
      );
      final info = response.data;
      if (info == null || info.isEmpty) {
        throw Exception('Get album info error.');
      }
      final imgItems = info['imgItems'] as List?;
      final image =
          (imgItems != null && imgItems.isNotEmpty) ? imgItems[0]['img'] : null;
      return {
        'name': info['title'],
        'image': image,
        'desc': info['summary'],
        'author': info['singer'],
        'play_count': Utils.formatPlayCount(info['opNumItem']['playNum']),
        'total': info['totalCount'],
      };
    } catch (e) {
      throw Exception('Get album info error.');
    }
  }
}
