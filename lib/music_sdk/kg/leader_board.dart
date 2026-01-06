import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class Leaderboard {
  Leaderboard(this._dio);
  final Dio _dio;

  final int listDetailLimit = 100;

  static final List<Map<String, dynamic>> boardList = [
    {'id': 'kg__8888', 'name': 'TOP500', 'bangid': '8888'},
    {'id': 'kg__6666', 'name': '飙升榜', 'bangid': '6666'},
    {'id': 'kg__59703', 'name': '蜂鸟流行音乐榜', 'bangid': '59703'},
    {'id': 'kg__52144', 'name': '抖音热歌榜', 'bangid': '52144'},
    {'id': 'kg__52767', 'name': '快手热歌榜', 'bangid': '52767'},
    {'id': 'kg__24971', 'name': 'DJ热歌榜', 'bangid': '24971'},
    {'id': 'kg__23784', 'name': '网络红歌榜', 'bangid': '23784'},
    {'id': 'kg__44412', 'name': '说唱先锋榜', 'bangid': '44412'},
    {'id': 'kg__31308', 'name': '内地榜', 'bangid': '31308'},
    {'id': 'kg__33160', 'name': '电音榜', 'bangid': '33160'},
    {'id': 'kg__31313', 'name': '香港地区榜', 'bangid': '31313'},
    {'id': 'kg__51341', 'name': '民谣榜', 'bangid': '51341'},
    {'id': 'kg__54848', 'name': '台湾地区榜', 'bangid': '54848'},
    {'id': 'kg__31310', 'name': '欧美榜', 'bangid': '31310'},
    {'id': 'kg__33162', 'name': 'ACG新歌榜', 'bangid': '33162'},
    {'id': 'kg__31311', 'name': '韩国榜', 'bangid': '31313'},
    {'id': 'kg__31312', 'name': '日本榜', 'bangid': '31312'},
    {'id': 'kg__49225', 'name': '80后热歌榜', 'bangid': '49225'},
    {'id': 'kg__49223', 'name': '90后热歌榜', 'bangid': '49223'},
    {'id': 'kg__49224', 'name': '00后热歌榜', 'bangid': '49224'},
    {'id': 'kg__33165', 'name': '粤语金曲榜', 'bangid': '33165'},
    {'id': 'kg__33166', 'name': '欧美金曲榜', 'bangid': '33166'},
    {'id': 'kg__33163', 'name': '影视金曲榜', 'bangid': '33163'},
    {'id': 'kg__51340', 'name': '伤感榜', 'bangid': '51340'},
    {'id': 'kg__35811', 'name': '会员专享榜', 'bangid': '35811'},
    {'id': 'kg__37361', 'name': '雷达榜', 'bangid': '37361'},
    {'id': 'kg__21101', 'name': '分享榜', 'bangid': '21101'},
    {'id': 'kg__46910', 'name': '综艺新歌榜', 'bangid': '46910'},
    {'id': 'kg__30972', 'name': '酷狗音乐人原创榜', 'bangid': '30972'},
    {'id': 'kg__60170', 'name': '闽南语榜', 'bangid': '60170'},
    {'id': 'kg__65234', 'name': '儿歌榜', 'bangid': '65234'},
    {'id': 'kg__4681', 'name': '美国BillBoard榜', 'bangid': '4681'},
    {'id': 'kg__25028', 'name': 'Beatport电子舞曲榜', 'bangid': '25028'},
    {'id': 'kg__4680', 'name': '英国单曲榜', 'bangid': '4680'},
    {'id': 'kg__38623', 'name': '韩国Melon音乐榜', 'bangid': '38623'},
    {'id': 'kg__42807', 'name': 'joox本地热歌榜', 'bangid': '42807'},
    {'id': 'kg__36107', 'name': '小语种热歌榜', 'bangid': '36107'},
    {'id': 'kg__4673', 'name': '日本Oricon榜', 'bangid': '4673'},
    {'id': 'kg__4675', 'name': '法国NRJ榜', 'bangid': '4675'},
    {'id': 'kg__33164', 'name': '纯音乐榜', 'bangid': '33164'},
    {'id': 'kg__33161', 'name': '古风榜', 'bangid': '33161'},
    {'id': 'kg__4682', 'name': '俄罗斯榜', 'bangid': '4682'},
    {'id': 'kg__59707', 'name': '民谣新歌榜', 'bangid': '59707'},
    {'id': 'kg__59704', 'name': '摇滚榜', 'bangid': '59704'},
    {'id': 'kg__59705', 'name': '金属榜', 'bangid': '59705'},
    {'id': 'kg__59706', 'name': '嘻哈榜', 'bangid': '59706'},
  ];

  List<Map<String, dynamic>> list = [
    {
      'id': 'kgtop500',
      'name': 'TOP500',
      'bangid': '8888',
    },
    {
      'id': 'kgwlhgb',
      'name': '网络榜',
      'bangid': '23784',
    },
    {
      'id': 'kgbsb',
      'name': '飙升榜',
      'bangid': '6666',
    },
    {
      'id': 'kgfxb',
      'name': '分享榜',
      'bangid': '21101',
    },
    {
      'id': 'kgcyyb',
      'name': '纯音乐榜',
      'bangid': '33164',
    },
    {
      'id': 'kggfjqb',
      'name': '古风榜',
      'bangid': '33161',
    },
    {
      'id': 'kgyyjqb',
      'name': '粤语榜',
      'bangid': '33165',
    },
    {
      'id': 'kgomjqb',
      'name': '欧美榜',
      'bangid': '33166',
    },
    {
      'id': 'kgdyrgb',
      'name': '电音榜',
      'bangid': '33160',
    },
    {
      'id': 'kgjdrgb',
      'name': 'DJ热歌榜',
      'bangid': '24971',
    },
    {
      'id': 'kghyxgb',
      'name': '华语新歌榜',
      'bangid': '31308',
    },
  ];

  String getUrl(int page, String id, int limit) {
    return 'http://mobilecdnbj.kugou.com/api/v3/rank/song?version=9108&ranktype=1&plat=0&pagesize=$limit&area_code=1&page=$page&rankid=$id&with_res_tag=0&show_portrait_mv=1';
  }

  final Map<String, RegExp> regExps = {
    'total': RegExp(r"total: '(\d+)'"),
    'page': RegExp(r"page: '(\d+)'"),
    'limit': RegExp(r"pagesize: '(\d+)'"),
    'listData': RegExp(r"global\.features = (\[.+\])"),
  };

  CancelToken? _requestBoardsObj;

  Future<Response> getBoardsData() {
    _cancelBoardsRequest();
    _requestBoardsObj = CancelToken();
    return _dio.get(
      'http://mobilecdnbj.kugou.com/api/v5/rank/list?version=9108&plat=0&showtype=2&parentid=0&apiver=6&area_code=1&withsong=1',
      cancelToken: _requestBoardsObj,
    );
  }

  void _cancelBoardsRequest() {
    _requestBoardsObj?.cancel();
  }

  String getSinger(List<dynamic> singers) {
    List<String> arr = [];
    for (var singer in singers) {
      if (singer is Map && singer.containsKey('author_name')) {
        arr.add(singer['author_name']);
      }
    }
    return arr.join('、');
  }

  List<Map<String, dynamic>> filterData(List<dynamic> rawList) {
    return rawList.map((item) {
      if (item is! Map) return <String, dynamic>{};
      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};
      if (item['filesize'] != null && item['filesize'] != 0) {
        final size = Utils.sizeFormate(item['filesize']);
        types.add({'type': '128k', 'size': size, 'hash': item['hash']});
        _types['128k'] = {
          'size': size,
          'hash': item['hash'],
        };
      }
      if (item['320filesize'] != null && item['320filesize'] != 0) {
        final size = Utils.sizeFormate(item['320filesize']);
        types.add({'type': '320k', 'size': size, 'hash': item['320hash']});
        _types['320k'] = {
          'size': size,
          'hash': item['320hash'],
        };
      }
      if (item['sqfilesize'] != null && item['sqfilesize'] != 0) {
        final size = Utils.sizeFormate(item['sqfilesize']);
        types.add({'type': 'flac', 'size': size, 'hash': item['sqhash']});
        _types['flac'] = {
          'size': size,
          'hash': item['sqhash'],
        };
      }
      if (item['filesize_high'] != null && item['filesize_high'] != 0) {
        final size = Utils.sizeFormate(item['filesize_high']);
        types.add(
            {'type': 'flac24bit', 'size': size, 'hash': item['hash_high']});
        _types['flac24bit'] = {
          'size': size,
          'hash': item['hash_high'],
        };
      }
      return <String, dynamic>{
        'singer':
            Utils.formatSingerName(item['authors'], nameKey: 'author_name'),
        'name': Utils.decodeName(item['songname']),
        'albumName': Utils.decodeName(item['remark']),
        'albumId': item['album_id'],
        'songmid': item['audio_id'],
        'source': 'kg',
        'interval': Utils.formatPlayTime(item['duration']),
        'img': null,
        'lrc': null,
        'hash': item['hash'],
        'otherSource': null,
        'types': types,
        '_types': _types,
        'typeUrl': {},
      };
    }).toList();
  }

  List<Map<String, dynamic>> filterBoardsData(List<dynamic> rawList) {
    final list = <Map<String, dynamic>>[];
    for (var board in rawList) {
      if (board is Map && board['isvol'] != 1) continue;
      list.add({
        'id': 'kg__${board['rankid']}',
        'name': board['rankname'],
        'bangid': board['rankid'].toString(),
      });
    }
    return list;
  }

  Future<Map<String, dynamic>> getBoards() async {
    return {
      'list': boardList,
      'source': 'kg',
    };
  }

  Future<Map<String, dynamic>> getList(String bangid, int page) async {
    try {
      final response = await _dio.get(getUrl(page, bangid, listDetailLimit));
      final body = response.data;
      if (body['errcode'] != 0) {
        throw Exception('get list error: ${body['errmsg']}');
      }
      final total = body['data']['total'];
      const limit = 100;
      final listData = filterData(body['data']['info']);
      return {
        'total': total,
        'list': listData,
        'limit': limit,
        'page': page,
        'source': 'kg',
      };
    } catch (e) {
      throw Exception('get list error: $e');
    }
  }

  String getDetailPageUrl(String id) {
    if (id.startsWith('kg__')) {
      id = id.substring(4);
    }
    return 'https://www.kugou.com/yy/rank/home/1-$id.html';
  }
}
