import 'package:dio/dio.dart';

class Album {
  Album(this._dio);
  final Dio _dio;

  /// 通过AlbumId获取专辑信息
  Future<Map<String, dynamic>> getAlbumInfo(String id) async {
    try {
      final response = await _dio.post(
        'http://kmrserviceretry.kugou.com/container/v1/album?dfid=1tT5He3kxrNC4D29ad1MMb6F&mid=22945702112173152889429073101964063697&userid=0&appid=1005&clientver=11589',
        data: {
          'appid': 1005,
          'clienttime': 1681833686,
          'clientver': 11589,
          'data': [
            {'album_id': id}
          ],
          'fields':
              'language,grade_count,intro,mix_intro,heat,category,sizable_cover,cover,album_name,type,quality,publish_company,grade,special_tag,author_name,publish_date,language_id,album_id,exclusive,is_publish,trans_param,authors,album_tag',
          'isBuy': 0,
          'key': 'e6f3306ff7e2afb494e89fbbda0becbf',
          'mid': '22945702112173152889429073101964063697',
          'show_album_tag': 0,
        },
      );
      final albumInfoRequest = response.data;
      if (albumInfoRequest == null) {
        throw Exception('get album info failed.');
      }
      final albumInfo = albumInfoRequest[0];
      return {
        'name': albumInfo['album_name'],
        'image': albumInfo['sizable_cover'].replaceAll('{size}', '240'),
        'desc': albumInfo['intro'],
        'authorName': albumInfo['author_name'],
      };
    } catch (e) {
      throw Exception('获取专辑信息失败: $e');
    }
  }

  /// 通过AlbumId获取专辑
  Future<Map<String, dynamic>> getAlbumDetail(String id,
      [int page = 1, int limit = 200]) async {
    try {
      final response = await _dio.get(
        'http://mobiles.kugou.com/api/v3/album/song',
        queryParameters: {
          'version': 9108,
          'albumid': id,
          'plat': 0,
          'pagesize': limit,
          'area_code': 0,
          'page': page,
          'with_res_tag': 0,
        },
      );
      final albumList = response.data;
      if (albumList['info'] == null) {
        throw Exception('Get album list failed.');
      }

      // 注意：getMusicInfosByList 函数需要从 music_info.dart 中导入，这里先返回空列表
      final result = <Map<String, dynamic>>[];
      final info = await getAlbumInfo(id);
      return {
        'list': result,
        'page': page,
        'limit': limit,
        'total': albumList['total'],
        'source': 'kg',
        'info': {
          'name': info['name'],
          'img': info['image'],
          'desc': info['desc'],
          'author': info['authorName'],
        },
      };
    } catch (e) {
      throw Exception('获取专辑详情失败: $e');
    }
  }
}
