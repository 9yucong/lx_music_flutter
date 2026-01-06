import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/kg/music_info.dart';
import 'package:lx_music_flutter/music_sdk/kg/album.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class SongListNew {
  final Dio dio;
  final Album album;
  final MusicInfo musicInfo;
  SongListNew(this.dio, this.album, this.musicInfo);

  CancelToken? _cancelTokenTags;
  CancelToken? _cancelTokenListInfo;
  CancelToken? _cancelTokenList;
  CancelToken? _cancelTokenListRecommend;

  int listDetailLimit = 10000;
  Map<String, dynamic> currentTagInfo = {
    'id': null,
    'info': null,
  };

  List<Map<String, dynamic>> sortList = [
    {'name': '推荐', 'id': '5'},
    {'name': '最热', 'id': '6'},
    {'name': '最新', 'id': '7'},
    {'name': '热藏', 'id': '3'},
    {'name': '飙升', 'id': '8'},
  ];

  final Map<String, Map<String, dynamic>> cache = {};
  final Map<String, Map<String, dynamic>> collectionIdListInfoCache = {};

  final Map<String, RegExp> regExps = {
    'listData': RegExp(r'global\.data = (\\[.+\\]);'),
    'listInfo': RegExp(
        r'global = {[\\s\\S]+?name: "(.+)"[\\s\\S]+?pic: "(.+)"[\\s\\S]+?};'),
    'listDetailLink': RegExp(r'^.+\\/(\\d+)\\.html(?:\\?.*|&.*$|#.*$|$)'),
  };

  /// 获取歌曲列表内的音乐
  Future<Map<String, dynamic>> getListDetail(String id, int page) async {
    id = id.toString();
    if (id.contains('special/single/')) {
      id = id.replaceAll(regExps['listDetailLink']!, r'$1');
    }
    // 修复 https://www.kugou.com/songlist/xxx/?uid=xxx&chl=qq_client&cover=http%3A%2F%2Fimge.kugou.com%xxx.jpg&iszlist=1
    if (RegExp(r'https?:').hasMatch(id)) {
      if (id.contains('#')) id = id.replaceAll(RegExp(r'#.*$'), '');
      if (id.contains('global_collection_id')) {
        return getUserListDetailByCollectionId(
            id.replaceAll(
                RegExp(r'.*?global_collection_id=(\\w+)(?:&.*$|#.*$|$)'),
                r'$1'),
            page);
      }
      if (id.contains('chain=')) {
        return getUserListDetail3(
            id.replaceAll(RegExp(r'.*?chain=(\\w+)(?:&.*$|#.*$|$)'), r'$1'),
            page);
      }
      if (id.contains('.html')) {
        if (id.contains('zlist.html')) {
          id = id.replaceAll(
              RegExp(r'^(.*)zlist\.html'), 'https://m3ws.kugou.com/zlist/list');
          if (id.contains('pagesize')) {
            id = id
                .replaceAll('pagesize=30', 'pagesize=$listDetailLimit')
                .replaceAll('page=1', 'page=$page');
          } else {
            id += '&pagesize=$listDetailLimit&page=$page';
          }
        } else if (!id.contains('song.html')) {
          return getUserListDetail3(
              id.replaceAll(
                  RegExp(r'.+\\/(\\w+)\\.html(?:\\?.*|&.*$|#.*$|$)'), r'$1'),
              page);
        }
      }
      return getUserListDetail(id.replaceAll(RegExp(r'.*?http'), 'http'), page);
    }

    if (RegExp(r'^\\d+$').hasMatch(id)) {
      return getUserListDetailByCode(id, page);
    }
    if (id.startsWith('gid_')) {
      return getUserListDetailByCollectionId(id.replaceAll('gid_', ''), page);
    }
    if (id.startsWith('id_')) {
      return getUserListDetailBySpecialId(id.replaceAll('id_', ''), page);
    }

    throw Exception('Failed.');
  }

  /// 获取SpecialId歌单
  Future<Map<String, dynamic>> getUserListDetailBySpecialId(
      String id, int page) async {
    try {
      final url = getSongListDetailUrl(id);
      final body = await dio.get(url);
      final listDataMatch = regExps['listData']!.firstMatch(body.data);
      final listInfoMatch = regExps['listInfo']!.firstMatch(body.data);
      if (listDataMatch == null) {
        throw Exception('Failed to get list data.');
      }
      final list = musicInfo
          .createGetMusicInfosTask(json.decode(listDataMatch.group(1)!));
      String? name, pic;
      if (listInfoMatch != null) {
        name = listInfoMatch.group(1);
        pic = listInfoMatch.group(2);
      }
      final desc = parseHtmlDesc(body.data);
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
      return getUserListDetailBySpecialId(id, page);
    }
  }

  String? parseHtmlDesc(String html) {
    const prefix =
        '<div class="pc_specail_text pc_singer_tab_content" id="specailIntroduceWrap">';
    final index = html.indexOf(prefix);
    if (index < 0) return null;
    final afterStr = html.substring(index + prefix.length);
    final endIndex = afterStr.indexOf('</div>');
    if (endIndex < 0) return null;
    return Utils.decodeName(afterStr.substring(0, endIndex));
  }

  /// 使用SpecialId获取CollectionId
  Future<String> getCollectionIdBySpecialId(String specialId) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        'http://mobilecdnbj.kugou.com/api/v5/special/info?specialid=$specialId',
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 10; HLK-AL00) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/104.0.5112.102 Mobile Safari/537.36 EdgA/104.0.1293.70',
          },
        ),
      );
      if (response.data?['data'] == null ||
          response.data?['data']['global_specialid'] == null) {
        throw Exception('Failed to get global collection id.');
      }
      return response.data?['global_specialid'];
    } catch (e) {
      throw Exception('获取CollectionId失败: $e');
    }
  }

  /// 获取歌单URL
  String getSongListUrl(String sortId, String tagId, int page) {
    if (tagId.isEmpty) tagId = '';
    return 'http://www2.kugou.kugou.com/yueku/v9/special/getSpecial?is_ajax=1&cdn=cdn&t=$sortId&c=$tagId&p=$page';
  }

  String getInfoUrl(String tagId) {
    return tagId.isNotEmpty
        ? 'http://www2.kugou.kugou.com/yueku/v9/special/getSpecial?is_smarty=1&cdn=cdn&t=5&c=$tagId'
        : 'http://www2.kugou.kugou.com/yueku/v9/special/getSpecial?is_smarty=1&';
  }

  String getSongListDetailUrl(String id) {
    return 'http://www2.kugou.kugou.com/yueku/v9/special/single/$id-5-9999.html';
  }

  List<Map<String, dynamic>> filterInfoHotTag(Map<String, dynamic> rawData) {
    final List<Map<String, dynamic>> result = [];
    if (rawData['status'] != 1) return result;

    for (final key in rawData['data'].keys) {
      final tag = rawData['data'][key];
      result.add({
        'id': tag['special_id'],
        'name': tag['special_name'],
        'source': 'kg',
      });
    }

    return result;
  }

  List<Map<String, dynamic>> filterTagInfo(Map<String, dynamic> rawData) {
    final List<Map<String, dynamic>> result = [];

    for (final name in rawData.keys) {
      result.add({
        'name': name,
        'list': (rawData[name]['data'] as List)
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

  List<Map<String, dynamic>> filterSongList(List<dynamic> rawData) {
    return rawData.map((item) {
      return {
        'play_count': item['total_play_count'] ??
            Utils.formatPlayCount(item['play_count']),
        'id': 'id_${item['specialid']}',
        'author': item['nickname'],
        'name': item['specialname'],
        'time': Utils.dateFormat(item['publish_time'] ?? item['publishtime']),
        'img': item['img'] ?? item['imgurl'],
        'total': item['songcount'],
        'grade': item['grade'],
        'desc': item['intro'],
        'source': 'kg',
      };
    }).toList();
  }

  Future<List<Map<String, dynamic>>> getSongList(
      String sortId, String tagId, int page) async {
    try {
      final url = getSongListUrl(sortId, tagId, page);
      final body = await dio.get(url);
      if (body.data?['status'] != 1) {
        throw Exception('get song list error');
      }
      return filterSongList(body.data?['special_db'] ?? []);
    } catch (e) {
      throw Exception('get song list error: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getSongListRecommend() async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        'http://everydayrec.service.kugou.com/guess_special_recommend',
        options: Options(
          headers: {
            'User-Agent': 'KuGou2012-8275-web_browser_event_handler',
          },
        ),
        data: {
          'appid': 1001,
          'clienttime': 1566798337219,
          'clientver': 8275,
          'key': 'f1f93580115bb106680d2375f8032d96',
          'mid': '21511157a05844bd085308bc76ef3343',
          'platform': 'pc',
          'userid': '262643156',
          'return_min': 6,
          'return_max': 15,
        },
      );

      if (response.data?['status'] != 1) {
        throw Exception('get song list recommend error');
      }
      return filterSongList(response.data?['data']['special_list'] ?? []);
    } catch (e) {
      throw Exception('get song list recommend error: $e');
    }
  }

  /// 通过CollectionId获取歌单信息
  Future<Map<String, dynamic>> getUserListInfoByCollectionId(String id) async {
    if (id.isEmpty || id.length > 1000) throw Exception('get list error');
    if (collectionIdListInfoCache.containsKey(id)) {
      return collectionIdListInfoCache[id]!;
    }
    final params =
        'appid=1058&specialid=0&global_specialid=$id&format=jsonp&srcappid=2919&clientver=20000&clienttime=1586163242519&mid=1586163242519&uuid=1586163242519&dfid=-';
    final response = await dio.get<Map<String, dynamic>>(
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
    );
    final body = response.data!;
    final info = {
      'type': body['type'],
      'userName': body['nickname'],
      'userAvatar': body['user_avatar'],
      'imageUrl': body['imgurl'],
      'desc': body['intro'],
      'name': body['specialname'],
      'globalSpecialid': body['global_specialid'],
      'total': body['songcount'],
      'playCount': body['playcount'],
    };
    collectionIdListInfoCache[id] = info;
    return info;
  }

  /// 通过CollectionId获取歌单
  Future<Map<String, dynamic>> getUserListDetailByCollectionId(
      String id, int page,
      {int limit = 300}) async {
    if (id.isEmpty || id.length > 1000) throw Exception('ID error.');
    final listInfo = await getUserListInfoByCollectionId(id);
    final params =
        'need_sort=1&module=CloudMusic&clientver=11589&pagesize=$limit&global_collection_id=$id&userid=0&page=$page&type=0&area_code=1&appid=1005';
    final response = await dio.get<Map<String, dynamic>>(
      'http://pubsongs.kugou.com/v2/get_other_list_file?$params&signature=${Utils.signatureParams(params, platform: 'android')}',
      options: Options(
        headers: {
          'User-Agent': 'Android10-AndroidPhone-11589-201-0-playlist-wifi',
        },
      ),
    );
    final body = response.data!;
    if (body['info'] == null) throw Exception('Get list failed.');
    final songList = filterListByCollectionId(body['info']);
    return {
      'list': songList ?? [],
      'page': page,
      'limit': limit,
      'total': listInfo['total'],
      'source': 'kg',
      'info': {
        'name': listInfo['name'],
        'img': listInfo['imageUrl']?.replaceAll('{size}', '240'),
        'desc': listInfo['desc'],
        'author': listInfo['userName'],
        'play_count': Utils.formatPlayCount(listInfo['playCount']),
      },
    };
  }

  /// 过滤GlobalSpecialId歌单数据
  List<Map<String, dynamic>> filterListByCollectionId(List<dynamic> rawData) {
    final Set<String> ids = {};
    final List<Map<String, dynamic>> list = [];
    for (final item in rawData) {
      if (item == null) continue;
      if (ids.contains(item['hash'])) continue;
      ids.add(item['hash']);
      final List<Map<String, dynamic>> types = [];
      final Map<String, dynamic> _types = {};
      for (final data in item['relate_goods']) {
        final size = Utils.sizeFormate(data['size']);
        switch (data['level']) {
          case 2:
            types.add({'type': '128k', 'size': size, 'hash': data['hash']});
            _types['128k'] = {'size': size, 'hash': data['hash']};
            break;
          case 4:
            types.add({'type': '320k', 'size': size, 'hash': data['hash']});
            _types['320k'] = {'size': size, 'hash': data['hash']};
            break;
          case 5:
            types.add({'type': 'flac', 'size': size, 'hash': data['hash']});
            _types['flac'] = {'size': size, 'hash': data['hash']};
            break;
          case 6:
            types
                .add({'type': 'flac24bit', 'size': size, 'hash': data['hash']});
            _types['flac24bit'] = {'size': size, 'hash': data['hash']};
            break;
        }
      }

      final singer =
          Utils.formatSingerName(item['singerinfo'], nameKey: 'name');
      final name = Utils.decodeName(item['name']).split(' - ')[1];
      final albumName = Utils.decodeName(item['albuminfo']['name']);
      list.add({
        'singer': singer,
        'name': name,
        'albumName': albumName,
        'albumId': item['albuminfo']['id'],
        'songmid': item['audio_id'],
        'source': 'kg',
        'interval': Utils.formatPlayTime(int.parse(item['timelen']) ~/ 1000),
        'img': null,
        'lrc': null,
        'hash': item['hash'],
        'otherSource': null,
        'types': types,
        '_types': _types,
        'typeUrl': {},
      });
    }
    return list;
  }

  /// 通过酷狗码获取歌单
  Future<Map<String, dynamic>> getUserListDetailByCode(
      String id, int page) async {
    // type 1单曲，2歌单，3电台，4酷狗码，5别人的播放队列
    final codeData = await dio.post(
      'http://t.kugou.com/command/',
      options: Options(
        headers: {
          'KG-RC': '1',
          'KG-THash': 'network_super_call.cpp:3676261689:379',
          'User-Agent': '',
        },
      ),
      data: {
        'appid': 1001,
        'clientver': 9020,
        'mid': '21511157a05844bd085308bc76ef3343',
        'clienttime': 640612895,
        'key': '36164c4015e704673c588ee202b9ecb8',
        'data': id,
      },
    );

    if (codeData.data == null) throw Exception('Get list failed.');
    final codeInfo = codeData.data['info'];

    switch (codeInfo['type']) {
      case 2:
        if (codeInfo['global_collection_id'] == null) {
          return getUserListDetailBySpecialId(codeInfo['id'], page);
        }
        break;
      case 3:
        return album.getAlbumDetail(codeInfo['id'], page);
    }

    if (codeInfo['global_collection_id'] != null) {
      return getUserListDetailByCollectionId(
          codeInfo['global_collection_id'], page);
    }

    if (codeInfo['userid'] != null) {
      final songList = await dio.post(
        'http://www2.kugou.kugou.com/apps/kucodeAndShare/app/',
        options: Options(
          headers: {
            'KG-RC': '1',
            'KG-THash': 'network_super_call.cpp:3676261689:379',
            'User-Agent': '',
          },
        ),
        data: {
          'appid': 1001,
          'clientver': 9020,
          'mid': '21511157a05844bd085308bc76ef3343',
          'clienttime': 640612895,
          'key': '36164c4015e704673c588ee202b9ecb8',
          'data': {
            'id': codeInfo['id'],
            'type': 3,
            'userid': codeInfo['userid'],
            'collect_type': 0,
            'page': 1,
            'pagesize': codeInfo['count']
          },
        },
      );

      final list = songList.data != null
          ? musicInfo.createGetMusicInfosTask(songList.data)
          : musicInfo.createGetMusicInfosTask(codeInfo['list']);

      return {
        'list': list,
        'page': 1,
        'limit': codeInfo['count'],
        'total': list.length,
        'source': 'kg',
        'info': {
          'name': codeInfo['name'],
          'img': (codeInfo['img_size'] != null
              ? codeInfo['img_size'].replaceAll('{size}', '240')
              : codeInfo['img']),
          'author': codeInfo['username'],
        },
      };
    }

    throw Exception('Invalid code type.');
  }

  Future<Map<String, dynamic>> getUserListDetail3(
      String chain, int page) async {
    final response = await dio.get<Map<String, dynamic>>(
      'http://m.kugou.com/schain/transfer',
      queryParameters: {
        'pagesize': listDetailLimit,
        'chain': chain,
        'su': 1,
        'page': page,
        'n': 0.7928855356604456,
      },
      options: Options(
        headers: {
          'User-Agent':
              'Mozilla/5.0 (iPhone; CPU iPhone OS 9_1 like Mac OS X) AppleWebKit/601.1.46 (KHTML, like Gecko) Version/9.0 Mobile/13B143 Safari/601.1',
        },
      ),
    );
    final songInfo = response.data!;

    if (songInfo['list'] == null) {
      if (songInfo['global_collection_id'] != null) {
        return getUserListDetailByCollectionId(
            songInfo['global_collection_id'], page);
      } else {
        try {
          return await getUserListDetail4(songInfo, chain, page);
        } catch (e) {
          return await getUserListDetail5(chain);
        }
      }
    }

    final list = await musicInfo.getMusicInfo(songInfo['list']);
    return {
      'list': list,
      'page': 1,
      'limit': listDetailLimit,
      'total': list.length,
      'source': 'kg',
      'info': {
        'name': songInfo['info']['name'],
        'img': songInfo['info']['img'],
        'author': songInfo['info']['username'],
      },
    };
  }

  Future<Map<String, dynamic>> getUserListDetailByLink(
      Map<String, dynamic> info, String link) async {
    final listInfo = info['0'];
    final total = listInfo['count'];
    final List<Future<List<dynamic>>> tasks = [];
    var remainingTotal = total;
    var currentPage = 0;

    while (remainingTotal > 0) {
      final limit = remainingTotal > 90 ? 90 : remainingTotal;
      remainingTotal -= limit;
      currentPage += 1;

      final updatedLink = link
          .replaceAll(RegExp(r'pagesize=\d+'), 'pagesize=$limit')
          .replaceAll(RegExp(r'page=\d+'), 'page=$currentPage');

      tasks.add(
        dio
            .get<Map<String, dynamic>>(
              updatedLink,
              options: Options(
                headers: {
                  'User-Agent':
                      'Mozilla/5.0 (iPhone; CPU iPhone OS 9_1 like Mac OS X) AppleWebKit/601.1.46 (KHTML, like Gecko) Version/9.0 Mobile/13B143 Safari/601.1',
                  'Referer': link,
                },
              ),
            )
            .then((response) => response.data!['list']['info']),
      );
    }

    final List<List<dynamic>> taskResults = await Future.wait(tasks);
    final List<dynamic> result =
        taskResults.expand((element) => element).toList();
    final list = await musicInfo.createGetMusicInfosTask(result);

    return {
      'list': list,
      'page': currentPage,
      'limit': listDetailLimit,
      'total': list.length,
      'source': 'kg',
      'info': {
        'name': listInfo['name'],
        'img': listInfo['pic'] != null
            ? listInfo['pic'].replaceAll('{size}', '240')
            : null,
        'author': listInfo['list_create_username'],
      },
    };
  }

  List<Future<List<dynamic>>> createGetListDetail2Task(String id, int total) {
    final List<Future<List<dynamic>>> tasks = [];
    var remainingTotal = total;
    var currentPage = 0;

    while (remainingTotal > 0) {
      final limit = remainingTotal > 300 ? 300 : remainingTotal;
      remainingTotal -= limit;
      currentPage += 1;

      final params =
          'appid=1058&global_specialid=$id&specialid=0&plat=0&version=8000&page=$currentPage&pagesize=$limit&srcappid=2919&clientver=20000&clienttime=1586163263991&mid=1586163263991&uuid=1586163263991&dfid=-';

      tasks.add(
        dio
            .get<Map<String, dynamic>>(
              'https://mobiles.kugou.com/api/v5/special/song_v2?$params&signature=${Utils.signatureParams(params, platform: 'web')}',
              options: Options(
                headers: {
                  'mid': '1586163263991',
                  'Referer': 'https://m3ws.kugou.com/share/index.php',
                  'User-Agent':
                      'Mozilla/5.0 (iPhone; CPU iPhone OS 11_0 like Mac OS X) AppleWebKit/604.1.38 (KHTML, like Gecko) Version/11.0 Mobile/15A372 Safari/604.1',
                  'dfid': '-',
                  'clienttime': '1586163263991',
                },
              ),
            )
            .then((response) => response.data!['info']),
      );
    }

    return tasks;
  }

  Future<Map<String, dynamic>> getUserListDetail2(
      String global_collection_id) async {
    final id = global_collection_id;
    if (id.length > 1000) throw Exception('get list error');

    final params =
        'appid=1058&specialid=0&global_specialid=$id&format=jsonp&srcappid=2919&clientver=20000&clienttime=1586163242519&mid=1586163242519&uuid=1586163242519&dfid=-';

    final response = await dio.get<Map<String, dynamic>>(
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
    );
    final info = response.data!;

    final tasks = createGetListDetail2Task(id, info['songcount']);
    final List<List<dynamic>> taskResults = await Future.wait(tasks);
    final List<dynamic> songInfo =
        taskResults.expand((element) => element).toList();
    final list = musicInfo.createGetMusicInfosTask(songInfo);

    return {
      'list': list,
      'page': 1,
      'limit': listDetailLimit,
      'total': list.length,
      'source': 'kg',
      'info': {
        'name': info['specialname'],
        'img': info['sizable_cover']?.replaceAll('{size}', '240'),
        'desc': info['intro'],
        'author': info['author_name'],
        'play_count': Utils.formatPlayCount(info['playcount']),
      },
    };
  }

  Future<Map<String, dynamic>> getUserListDetail(String link, int page) async {
    final body = (await dio.get<String>(
      link,
      options: Options(
        headers: {
          'User-Agent':
              'Mozilla/5.0 (iPhone; CPU iPhone OS 9_1 like Mac OS X) AppleWebKit/601.1.46 (KHTML, like Gecko) Version/9.0 Mobile/13B143 Safari/601.1',
          'Referer': link,
        },
      ),
    ))
        .data!;
    final listDataMatch = regExps['listData']!.firstMatch(body);
    final listInfoMatch = regExps['listInfo']!.firstMatch(body);
    if (listDataMatch == null) throw Exception('Failed to get list data.');
    final list = await musicInfo
        .getMusicInfosByList(json.decode(listDataMatch.group(1)!));
    String? name, pic;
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
  }

  Future<Map<String, dynamic>> getUserListDetail4(
      Map<String, dynamic> songInfo, String chain, int page) async {
    final response = await dio.get<Map<String, dynamic>>(
      'http://m.kugou.com/share/index.php?chain=$chain&plat=android&appid=1005&clientver=11589&mid=1&uuid=1&dfid=-',
      options: Options(
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 10; HLK-AL00) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/104.0.5112.102 Mobile Safari/537.36 EdgA/104.0.1293.70',
        },
      ),
    );
    final data = response.data;
    if (data?['data'] == null || data?['share_url'] == null) {
      throw Exception('Failed to get list.');
    }
    return getUserListDetailByLink(data?['data'], data?['share_url']);
  }

  Future<Map<String, dynamic>> getUserListDetail5(String chain) async {
    final response = await dio.get<Map<String, dynamic>>(
      'https://m3ws.kugou.com/share/index.php?chain=$chain&appid=1005&clientver=11589&mid=1&uuid=1&dfid=-',
      options: Options(
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 10; HLK-AL00) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/104.0.5112.102 Mobile Safari/537.36 EdgA/104.0.1293.70',
        },
      ),
    );
    final data = response.data;
    if (data?['data'] == null || data?['data']['info'] == null) {
      throw Exception('Failed to get list.');
    }
    return getUserListDetailByLink(data?['data'], data?['share_url']);
  }
}
