import 'package:dio/dio.dart';
import 'util.dart';

class Leaderboard {
  static final List<Map<String, dynamic>> boardList = [
    {'id': 'kw__93', 'name': '飙升榜', 'bangid': '93'},
    {'id': 'kw__17', 'name': '新歌榜', 'bangid': '17'},
    {'id': 'kw__16', 'name': '热歌榜', 'bangid': '16'},
    {'id': 'kw__158', 'name': '抖音热歌榜', 'bangid': '158'},
    {'id': 'kw__292', 'name': '铃声榜', 'bangid': '292'},
    {'id': 'kw__284', 'name': '热评榜', 'bangid': '284'},
    {'id': 'kw__290', 'name': 'ACG新歌榜', 'bangid': '290'},
    {'id': 'kw__286', 'name': '台湾KKBOX榜', 'bangid': '286'},
    {'id': 'kw__279', 'name': '冬日暖心榜', 'bangid': '279'},
    {'id': 'kw__281', 'name': '巴士随身听榜', 'bangid': '281'},
    {'id': 'kw__255', 'name': 'KTV点唱榜', 'bangid': '255'},
    {'id': 'kw__280', 'name': '家务进行曲榜', 'bangid': '280'},
    {'id': 'kw__282', 'name': '熬夜修仙榜', 'bangid': '282'},
    {'id': 'kw__283', 'name': '枕边轻音乐榜', 'bangid': '283'},
    {'id': 'kw__278', 'name': '古风音乐榜', 'bangid': '278'},
    {'id': 'kw__264', 'name': 'Vlog音乐榜', 'bangid': '264'},
    {'id': 'kw__242', 'name': '电音榜', 'bangid': '242'},
    {'id': 'kw__187', 'name': '流行趋势榜', 'bangid': '187'},
    {'id': 'kw__204', 'name': '现场音乐榜', 'bangid': '204'},
    {'id': 'kw__186', 'name': 'ACG神曲榜', 'bangid': '186'},
    {'id': 'kw__185', 'name': '最强翻唱榜', 'bangid': '185'},
    {'id': 'kw__26', 'name': '经典怀旧榜', 'bangid': '26'},
    {'id': 'kw__104', 'name': '华语榜', 'bangid': '104'},
    {'id': 'kw__182', 'name': '粤语榜', 'bangid': '182'},
    {'id': 'kw__22', 'name': '欧美榜', 'bangid': '22'},
    {'id': 'kw__184', 'name': '韩语榜', 'bangid': '184'},
    {'id': 'kw__183', 'name': '日语榜', 'bangid': '183'},
    {'id': 'kw__145', 'name': '会员畅听榜', 'bangid': '145'},
    {'id': 'kw__153', 'name': '网红新歌榜', 'bangid': '153'},
    {'id': 'kw__64', 'name': '影视金曲榜', 'bangid': '64'},
    {'id': 'kw__176', 'name': 'DJ嗨歌榜', 'bangid': '176'},
    {'id': 'kw__106', 'name': '真声音', 'bangid': '106'},
    {'id': 'kw__12', 'name': 'Billboard榜', 'bangid': '12'},
    {'id': 'kw__49', 'name': 'iTunes音乐榜', 'bangid': '49'},
    {'id': 'kw__180', 'name': 'beatport电音榜', 'bangid': '180'},
    {'id': 'kw__13', 'name': '英国UK榜', 'bangid': '13'},
    {'id': 'kw__164', 'name': '百大DJ榜', 'bangid': '164'},
    {'id': 'kw__246', 'name': 'YouTube音乐排行榜', 'bangid': '246'},
    {'id': 'kw__265', 'name': '韩国Genie榜', 'bangid': '265'},
    {'id': 'kw__14', 'name': '韩国M-net榜', 'bangid': '14'},
    {'id': 'kw__8', 'name': '香港电台榜', 'bangid': '8'},
  ];

  final RegExp mInfo = RegExp(r'level:(\w+),bitrate:(\d+),format:(\w+),size:([\w.]+)');
  int limit = 100;
  CancelToken? _requestBoardsToken;
  CancelToken? _requestDataToken;

  List<Map<String, dynamic>> list = [
    {
      'id': 'kwbiaosb',
      'name': '飙升榜',
      'bangid': '93',
    },
    {
      'id': 'kwregb',
      'name': '热歌榜',
      'bangid': '16',
    },
    {
      'id': 'kwhuiyb',
      'name': '会员榜',
      'bangid': '145',
    },
    {
      'id': 'kwdouyb',
      'name': '抖音榜',
      'bangid': '158',
    },
    {
      'id': 'kwqsb',
      'name': '趋势榜',
      'bangid': '187',
    },
    {
      'id': 'kwhuaijb',
      'name': '怀旧榜',
      'bangid': '26',
    },
    {
      'id': 'kwhuayb',
      'name': '华语榜',
      'bangid': '104',
    },
    {
      'id': 'kwyueyb',
      'name': '粤语榜',
      'bangid': '182',
    },
    {
      'id': 'kwoumb',
      'name': '欧美榜',
      'bangid': '22',
    },
    {
      'id': 'kwhanyb',
      'name': '韩语榜',
      'bangid': '184',
    },
    {
      'id': 'kwriyb',
      'name': '日语榜',
      'bangid': '183',
    },
  ];

  Future<Map<String, dynamic>> getBoards({int retryNum = 0}) async {
    // 使用预设的榜单列表
    list = boardList;
    return {
      'list': list,
      'source': 'kw',
    };
  }

  List<Map<String, dynamic>> sortQualityArray(List<Map<String, dynamic>> array) {
    final qualityMap = {
      'flac24bit': 4,
      'flac': 3,
      '320k': 2,
      '128k': 1,
    };
    
    final rawQualityArray = <Map<String, dynamic>>[];
    final newQualityArray = <Map<String, dynamic>>[];
    
    for (var index = 0; index < array.length; index++) {
      final item = array[index];
      final type = qualityMap[item['type']];
      if (type == null) continue;
      
      rawQualityArray.add({'type': type, 'index': index});
    }
    
    rawQualityArray.sort((a, b) => (a['type'] as int) - (b['type'] as int));
    
    for (var item in rawQualityArray) {
      newQualityArray.add(array[item['index'] as int]);
    }
    
    return newQualityArray;
  }

  List<Map<String, dynamic>> filterData(List<dynamic> rawList) {
    return rawList.map((item) {
      final Map<String, dynamic> itemMap = item as Map<String, dynamic>;
      final List<Map<String, dynamic>> types = [];
      final Map<String, Map<String, dynamic>> _types = {};
      final Set<String> qualitys = {};
      
      final minfoList = (itemMap['n_minfo'] as String).split(';');
      for (var i in minfoList) {
        final match = mInfo.firstMatch(i);
        if (match == null) continue;
        
        final quality = match.group(2)!;
        final size = match.group(4)!.toUpperCase();
        
        if (qualitys.contains(quality)) continue;
        qualitys.add(quality);
        
        switch (quality) {
          case '4000':
            types.add({'type': 'flac24bit', 'size': size});
            _types['flac24bit'] = {'size': size};
            break;
          case '2000':
            types.add({'type': 'flac', 'size': size});
            _types['flac'] = {'size': size};
            break;
          case '320':
            types.add({'type': '320k', 'size': size});
            _types['320k'] = {'size': size};
            break;
          case '128':
            types.add({'type': '128k', 'size': size});
            _types['128k'] = {'size': size};
            break;
        }
      }
      
      return {
        'singer': formatSinger(decodeName(itemMap['artist'] as String)),
        'name': decodeName(itemMap['name'] as String),
        'albumName': decodeName(itemMap['album'] as String),
        'albumId': itemMap['albumId'],
        'songmid': itemMap['id'],
        'source': 'kw',
        'interval': formatPlayTime(int.parse(itemMap['duration'] as String)),
        'img': itemMap['pic'],
        'lrc': null,
        'otherSource': null,
        'types': sortQualityArray(types),
        '_types': _types,
        'typeUrl': {},
      };
    }).toList();
  }

  Future<Map<String, dynamic>> getList(String id, int page, {int retryNum = 0}) async {
    if (retryNum > 3) {
      throw Exception('尝试次数超过最大限制');
    }

    _requestDataToken?.cancel();
    _requestDataToken = CancelToken();

    final requestBody = {
      'uid': '',
      'devId': '',
      'sFrom': 'kuwo_sdk',
      'user_type': 'AP',
      'carSource': 'kwplayercar_ar_6.0.1.0_apk_keluze.apk',
      'id': id,
      'pn': page - 1,
      'rn': limit
    };
    
    final requestUrl = 'https://wbd.kuwo.cn/api/bd/bang/bang_info?${WbdCrypto().buildParam(requestBody)}';
    
    try {
      final response = await Dio().get(
        requestUrl,
        cancelToken: _requestDataToken,
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      
      if (response.statusCode != 200) {
        return getList(id, page, retryNum: retryNum + 1);
      }
      
      final rawData = WbdCrypto().decodeData(response.data);
      
      if (rawData['code'] != 200 || rawData['data']['musiclist'] == null) {
        return getList(id, page, retryNum: retryNum + 1);
      }
      
      final total = int.parse(rawData['data']['total'] as String);
      final list = filterData(rawData['data']['musiclist'] as List<dynamic>);
      
      return {
        'total': total,
        'list': list,
        'limit': limit,
        'page': page,
        'source': 'kw',
      };
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('请求被取消');
      }
      return getList(id, page, retryNum: retryNum + 1);
    }
  }
}