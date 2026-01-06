import 'package:dio/dio.dart';
import 'util.dart';

class SongList {
  int limitList = 36;
  int limitSong = 1000;
  CancelToken? _requestToken;

  Future<Map<String, dynamic>> getList(String sortId, String tagId, int page, {int retryNum = 0}) async {
    if (retryNum > 3) {
      throw Exception('尝试次数超过最大限制');
    }

    _requestToken?.cancel();
    _requestToken = CancelToken();

    final url = 'http://wbd.kuwo.cn/api/bd/bang/bang_list?fmt=json&pn=${page - 1}&rn=$limitList&id=$sortId&source=1';
    
    try {
      final response = await Dio().get(
        url,
        cancelToken: _requestToken,
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      
      if (response.statusCode != 200) {
        return getList(sortId, tagId, page, retryNum: retryNum + 1);
      }
      
      final data = response.data;
      if (data['code'] != 200) {
        return getList(sortId, tagId, page, retryNum: retryNum + 1);
      }
      
      final songList = data['data']['songlist'] as List<dynamic>;
      final total = int.parse(data['data']['total'].toString());
      
      return {
        'list': filterSongList(songList),
        'page': page,
        'limit': limitList,
        'total': total,
        'source': 'kw',
      };
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('请求被取消');
      }
      return getList(sortId, tagId, page, retryNum: retryNum + 1);
    }
  }

  List<Map<String, dynamic>> filterSongList(List<dynamic> rawList) {
    return rawList.map((item) {
      final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
      final String singer = formatSinger(decodeName(itemMap['artist'] as String));
      final String name = decodeName(itemMap['name'] as String);
      final String album = decodeName(itemMap['album'] as String);
      final String albumId = itemMap['albumid'].toString();
      final String songmid = itemMap['id'].toString();
      final String interval = itemMap['duration'] != null ? formatPlayTime(int.parse(itemMap['duration'].toString())) : '';
      
      final Map<String, dynamic> picInfo = {};
      if (itemMap['pic'] != null && itemMap['pic'].isNotEmpty) {
        picInfo['url'] = itemMap['pic'];
      } else {
        picInfo['url'] = 'http://star.kuwo.cn/star/starheads/300/${songmid.substring(0, 2)}/$songmid.jpg';
      }
      
      return {
        'name': name,
        'singer': singer,
        'albumName': album,
        'albumId': albumId,
        'songmid': songmid,
        'source': 'kw',
        'interval': interval,
        'img': picInfo['url'],
        'lrc': null,
        'otherSource': null,
        'types': [],
        '_types': {},
        'typeUrl': {},
      };
    }).toList();
  }
}