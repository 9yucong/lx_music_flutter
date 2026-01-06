import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class SongList {
  SongList(this._dio);
  final Dio _dio;

  CancelToken? _cancelTokenList;
  CancelToken? _cancelTokenListRecommend;
  final int listDetailLimit = 10000;
  final Map<String, dynamic> currentTagInfo = {
    'id': null,
    'info': null,
  };

  final List<Map<String, dynamic>> sortList = [
    {
      'name': '推荐',
      'tid': 'recommend',
      'id': '5',
    },
    {
      'name': '最热',
      'tid': 'hot',
      'id': '6',
    },
    {
      'name': '最新',
      'tid': 'new',
      'id': '7',
    },
    {
      'name': '热藏',
      'tid': 'hot_collect',
      'id': '3',
    },
    {
      'name': '飙升',
      'tid': 'rise',
      'id': '8',
    },
  ];

  final Map<String, RegExp> regExps = {
    'listData': RegExp(r'global\.data = (\[.+\]);'),
    'listInfo':
        RegExp(r'global = {[\s\S]+?name: "(.+)"[\s\S]+?pic: "(.+)"[\s\S]+?};/'),
    'listDetailLink': RegExp(r'^.+\/(\d+)\.html(?:\?.*|&.*$|#.*$|$)/'),
  };

  final Map<String, dynamic> cache = {};

  String getInfoUrl(dynamic tagId) {
    return tagId != null
        ? 'http://www2.kugou.kugou.com/yueku/v9/special/getSpecial?is_smarty=1&cdn=cdn&t=5&c=$tagId'
        : 'http://www2.kugou.kugou.com/yueku/v9/special/getSpecial?is_smarty=1&';
  }

  String getSongListUrl(dynamic sortId, dynamic tagId, int page) {
    tagId = tagId ?? '';
    return 'http://www2.kugou.kugou.com/yueku/v9/special/getSpecial?is_ajax=1&cdn=cdn&t=$sortId&c=$tagId&p=$page';
  }

  String getSongListDetailUrl(dynamic id) {
    return 'http://www2.kugou.kugou.com/yueku/v9/special/single/$id-5-9999.html';
  }

  String? parseHtmlDesc(String html) {
    const prefix =
        '<div class="pc_specail_text pc_singer_tab_content" id="specailIntroduceWrap">';
    int index = html.indexOf(prefix);
    if (index < 0) return null;
    final afterStr = html.substring(index + prefix.length);
    index = afterStr.indexOf('</div>');
    if (index < 0) return null;
    return Utils.decodeName(afterStr.substring(0, index));
  }

  List<Map<String, dynamic>> filterInfoHotTag(dynamic rawData) {
    final result = <Map<String, dynamic>>[];
    if (rawData['status'] != 1) return result;
    for (final key in (rawData['data'] as Map).keys) {
      final tag = rawData['data'][key];
      result.add({
        'id': tag['special_id'],
        'name': tag['special_name'],
        'source': 'kg',
      });
    }
    return result;
  }

  List<Map<String, dynamic>> filterTagInfo(dynamic rawData) {
    final result = <Map<String, dynamic>>[];
    for (final name in (rawData as Map).keys) {
      final tagData = rawData[name];
      result.add({
        'name': name,
        'list': (tagData['data'] as List)
            .map((tag) => {
                  'parent_id': tag['parent_id'],
                  'parent_name': tag['pname'],
                  'id': tag['id'],
                  'name': tag['name'],
                  'source': 'kg',
                })
            .toList(),
      });
    }
    return result;
  }

  Future<List<Map<String, dynamic>>> getSongList(
      dynamic sortId, dynamic tagId, int page) async {
    _cancelTokenList?.cancel();
    final url = getSongListUrl(sortId, tagId, page);
    _cancelTokenList = CancelToken();
    try {
      final response = await _dio.get(url, cancelToken: _cancelTokenList);
      final body = response.data;
      if (body['status'] != 1) {
        throw Exception('获取歌曲列表失败: ${body['msg']}');
      }
      return filterList(body['special_db']);
    } catch (e) {
      throw Exception('获取歌曲列表失败: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getSongListRecommend() async {
    _cancelTokenListRecommend?.cancel();
    const url = 'http://everydayrec.service.kugou.com/guess_special_recommend';
    _cancelTokenListRecommend = CancelToken();
    try {
      final response = await _dio.post(
        url,
        cancelToken: _cancelTokenListRecommend,
        data: {
          'appid': 1001,
          'clienttime': DateTime.now().millisecondsSinceEpoch,
          'clientver': 8275,
          'key': 'f1f93580115bb106680d2375f8032d96',
          'mid': '21511157a05844bd085308bc76ef3343',
          'platform': 'pc',
          'userid': '262643156',
          'return_min': 6,
          'return_max': 15,
        },
        options: Options(
          headers: {
            'User-Agent': 'KuGou2012-8275-web_browser_event_handler',
          },
        ),
      );

      final body = response.data;
      if (body['status'] != 1) {
        throw Exception('获取推荐歌曲列表失败: ${body['msg']}');
      }
      return filterList(body['data']['special_list']);
    } catch (e) {
      throw Exception('获取推荐歌曲列表失败: $e');
    }
  }

  List<Map<String, dynamic>> filterList(List<dynamic> rawData) {
    return rawData
        .map((item) => {
              'play_count': item['total_play_count'] ??
                  formatPlayCount(item['play_count']),
              'id': 'id_${item['specialid']}',
              'author': item['nickname'],
              'name': item['specialname'],
              'time': dateFormat(
                  item['publish_time'] ?? item['publishtime'], 'Y-M-D'),
              'img': item['img'] ?? item['imgurl'],
              'total': item['songcount'],
              'grade': item['grade'],
              'desc': item['intro'],
              'source': 'kg',
            })
        .toList();
  }

  Future<Map<String, dynamic>> getListDetailBySpecialId(
      dynamic id, int page) async {
    final url = getSongListDetailUrl(id);
    try {
      final response = await _dio.get(url);
      final body = response.data;
      final listDataMatch = regExps['listData']!.firstMatch(body);
      final listInfoMatch = regExps['listInfo']!.firstMatch(body);
      if (listDataMatch == null) {
        throw Exception('获取歌曲列表详情失败: 未找到歌曲列表数据');
      }
      final listJson = jsonDecode(listDataMatch.group(1)!);
      final list = await getMusicInfos(listJson);
      String? name;
      String? pic;
      if (listInfoMatch != null) {
        name = listInfoMatch.group(1);
        pic = listInfoMatch.group(2);
      }
      final desc = parseHtmlDesc(body);
      return {
        'list': list,
        'page': 1,
        'limit': 10000,
        'total': list.length,
        'source': 'kg',
        'info': {
          'name': name,
          'img': pic,
          'desc': desc,
        },
      };
    } catch (e) {
      throw Exception('获取歌曲列表详情失败: $e');
    }
  }

  List<Map<String, dynamic>> deDuplication(List<Map<String, dynamic>> datas) {
    final Set<String> ids = <String>{};
    return datas.where((item) {
      final hash = item['hash'] as String;
      return ids.add(hash);
    }).toList();
  }

  List<Map<String, dynamic>> createTask(List<dynamic> hashs) {
    final data = {
      'area_code': '1',
      'show_privilege': 1,
      'show_album_info': '1',
      'is_publish': '',
      'appid': 1005,
      'clientver': 11451,
      'mid': '1',
      'dfid': '-',
      'clienttime': DateTime.now().millisecondsSinceEpoch,
      'key': 'OIlwieks28dk2k092lksi2UIkp',
      'fields':
          'album_info,author_name,audio_info,ori_audio_name,base,songname',
    };

    final list = hashs;
    final tasks = <Map<String, dynamic>>[];
    var remaining = list;

    while (remaining.isNotEmpty) {
      final batch = remaining.take(100).toList();
      tasks.add({
        'data': batch,
        ...data,
      });

      if (remaining.length < 100) break;
      remaining = remaining.skip(100).toList();
    }

    return tasks;
  }

  Future<Map<String, dynamic>> createHttp(
      String url, Map<String, dynamic> options) async {
    Map<String, dynamic> result;
    try {
      Response response;
      if (options['method'] == 'POST') {
        response = await _dio.post(
          url,
          data: options['body'],
          options: Options(
            headers: options['headers'],
          ),
        );
      } else {
        response = await _dio.get(
          url,
          options: Options(
            headers: options['headers'],
          ),
        );
      }
      result = response.data;
      if (response.statusCode != 200) {
        throw Exception('获取歌曲列表详情失败: ${response.statusMessage}');
      }
      if (result['data'] != null) return result['data'];
      if (result['info'] is List) return result['info'];
      return result['info'];
    } catch (e) {
      throw Exception('获取歌曲列表详情失败: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getMusicInfos(
      List<Map<String, dynamic>> list) async {
    final deduplicatedList = deDuplication(list);
    final tasks = createTask(
        deduplicatedList.map((item) => {'hash': item['hash']}).toList());
    const url = 'http://gateway.kugou.com/v2/album_audio/audio';
    final results = await Future.wait(
      tasks.map((task) => _dio
          .post(
            url,
            data: task,
            options: Options(
              headers: {
                'KG-THash': '13a3164',
                'KG-RC': '1',
                'KG-Fake': '0',
                'KG-RF': '00869891',
                'User-Agent':
                    'Android712-AndroidPhone-11451-376-0-FeeCacheUpdate-wifi',
                'x-router': 'kmr.service.kugou.com',
              },
            ),
          )
          .then(
              (response) => (response.data as List).map((s) => s[0]).toList())),
    );
    final allData = results.expand((data) => data).toList();
    return filterData2(allData);
  }

  List<Map<String, dynamic>> filterData2(List<dynamic> rawList) {
    return rawList.map((item) {
      final types = <Map<String, dynamic>>[];
      final types0 = <String, Map<String, dynamic>>{};
      if ((item['filesize'] ?? 0) != 0) {
        final size = Utils.sizeFormate(item['filesize']);
        types.add({'type': '128k', 'size': size, 'hash': item['hash']});
        types0['128k'] = {'size': size, 'hash': item['hash']};
      }
      if ((item['320filesize'] ?? 0) != 0) {
        final size = Utils.sizeFormate(item['320filesize']);
        types.add({'type': '320k', 'size': size, 'hash': item['320hash']});
        types0['320k'] = {'size': size, 'hash': item['320hash']};
      }
      if ((item['sqfilesize'] ?? 0) != 0) {
        final size = Utils.sizeFormate(item['sqfilesize']);
        types.add({'type': 'flac', 'size': size, 'hash': item['sqhash']});
        types0['flac'] = {'size': size, 'hash': item['sqhash']};
      }
      if ((item['filesize_high'] ?? 0) != 0) {
        final size = Utils.sizeFormate(item['filesize_high']);
        types.add(
            {'type': 'flac24bit', 'size': size, 'hash': item['hash_high']});
        types0['flac24bit'] = {'size': size, 'hash': item['hash_high']};
      }
      return {
        'singer': Utils.decodeName(
            Utils.formatSingerName(item['authors'], nameKey: 'author_name')),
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
        '_types': types0,
        'typeUrl': {},
      };
    }).toList();
  }

  Future<Map<String, dynamic>> getUserListDetailByCode(dynamic id) async {
    final songInfo = await _dio
        .post(
          'http://t.kugou.com/command/',
          data: {
            'appid': 1001,
            'clientver': 9020,
            'mid': '21511157a05844bd085308bc76ef3343',
            'clienttime': 640612895,
            'key': '36164c4015e704673c588ee202b9ecb8',
            'data': id,
          },
          options: Options(
            headers: {
              'KG-RC': 1,
              'KG-THash': 'network_super_call.cpp:3676261689:379',
              'User-Agent': '',
            },
          ),
        )
        .then((response) => response.data);

    final info = songInfo['info'];
    dynamic songList;
    switch (info['type']) {
      case 2:
        if (info['global_collection_id'] == null) {
          return getListDetailBySpecialId(info['id'], 1);
        }
        break;
    }

    if (info['global_collection_id'] != null) {
      return getUserListDetail2(info['global_collection_id']);
    }

    if (info['userid'] != null) {
      songList = (await _dio.post(
        'http://www2.kugou.kugou.com/apps/kucodeAndShare/app/',
        data: {
          'appid': 1001,
          'clientver': 9020,
          'mid': '21511157a05844bd085308bc76ef3343',
          'clienttime': 640612895,
          'key': '36164c4015e704673c588ee202b9ecb8',
          'data': {
            'id': info['id'],
            'type': 3,
            'userid': info['userid'],
            'collect_type': 0,
            'page': 1,
            'pagesize': info['count'],
          },
        },
        options: Options(
          headers: {
            'KG-RC': 1,
            'KG-THash': 'network_super_call.cpp:3676261689:379',
            'User-Agent': '',
          },
        ),
      ))
          .data;
    }

    final list = await getMusicInfos(songList ?? songInfo['list']);
    return {
      'list': list,
      'page': 1,
      'limit': info['count'],
      'total': list.length,
      'source': 'kg',
      'info': {
        'name': info['name'],
        'img': (info['img_size'] != null
            ? info['img_size'].replaceAll('{size}', '240')
            : info['img']),
        'author': info['username'],
      },
    };
  }

  Future<Map<String, dynamic>> getUserListDetail2(
      dynamic globalCollectionId) async {
    final id = globalCollectionId;
    if ((id as String).length > 1000) throw Exception('get list error');
    final params =
        'appid=1058&specialid=0&global_specialid=$id&format=jsonp&srcappid=2919&clientver=20000&clienttime=1586163242519&mid=1586163242519&uuid=1586163242519&dfid=-';
    final info = await _dio
        .get(
          'https://mobiles.kugou.com/api/v5/special/info_v2?$params&signature=${Utils.signatureParams(params, platform: 'web')}',
          options: Options(
            headers: {
              'mid': '1586163242519',
              'Referer': 'https://m3ws.kugou.com/share/index.php',
              'User-Agent':
                  'Mozilla/5.0 (iPhone; CPU iPhone OS 11_0 like Mac OS X) AppleWebKit/604.1.38 (KHTML, like Gecko) Version/11.0 Mobile/15A372 Safari/604.1',
              'dfid': '-',
              'clienttime': '1586163242519',
            },
          ),
        )
        .then((response) => response.data);
    final songInfo = await createGetListDetail2Task(id, info['songcount']);
    final list = await getMusicInfos(songInfo);
    return {
      'list': list,
      'page': 1,
      'limit': listDetailLimit,
      'total': list.length,
      'source': 'kg',
      'info': {
        'name': info['specialname'],
        'img': info['imgurl']?.replaceAll('{size}', '240'),
        'desc': info['intro'],
        'author': info['nickname'],
        'play_count': formatPlayCount(info['playcount']),
      },
    };
  }

  Future<List<Map<String, dynamic>>> createGetListDetail2Task(
      dynamic id, int total) async {
    final tasks = <Future<List<Map<String, dynamic>>>>[];
    var remaining = total;
    var page = 0;
    while (remaining > 0) {
      final limit = remaining > 300 ? 300 : remaining;
      remaining -= limit;
      page += 1;
      final params =
          'appid=1058&global_specialid=$id&specialid=0&plat=0&version=8000&page=$page&pagesize=$limit&srcappid=2919&clientver=20000&clienttime=1586163263991&mid=1586163263991&uuid=1586163263991&dfid=-';
      tasks.add(_dio
          .get(
            'https://mobiles.kugou.com/api/v5/special/song_v2?$params&signature=${Utils.signatureParams(params, platform: 'web')}',
            options: Options(headers: {
              'mid': '1586163263991',
              'Referer': 'https://m3ws.kugou.com/share/index.php',
              'User-Agent':
                  'Mozilla/5.0 (iPhone; CPU iPhone OS 11_0 like Mac OS X) AppleWebKit/604.1.38 (KHTML, like Gecko) Version/11.0 Mobile/15A372 Safari/604.1',
              'dfid': '-',
              'clienttime': '1586163263991',
            }),
          )
          .then((response) => response.data['info']));
    }
    final results = await Future.wait(tasks);
    return results.expand((data) => data).toList();
  }

  String formatPlayCount(int count) {
    if (count < 10000) return count.toString();
    if (count < 100000000) return '${(count / 10000).toStringAsFixed(1)}万';
    return '${(count / 100000000).toStringAsFixed(1)}亿';
  }

  String dateFormat(dynamic date, String format) {
    if (date == null) return '';
    // 简单的日期格式化实现
    return date.toString();
  }
}
