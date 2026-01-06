import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../utils.dart';
import 'utils/crypto.dart';
import 'utils/index.dart';
import 'music_detail.dart';

/// 歌单API
class SongList {
  static HttpClient? _requestObjTags;
  static HttpClient? _requestObjHotTags;
  static HttpClient? _requestObjList;
  static const int limitList = 30;
  static const int limitSong = 100000;
  static const int successCode = 200;
  static String cookie = 'MUSIC_U=';
  static const List<Map<String, dynamic>> sortList = [
    {
      'name': '最热',
      'tid': 'hot',
      'id': 'hot',
    },
    // {
    //   'name': '最新',
    //   'tid': 'new',
    //   'id': 'new',
    // },
  ];

  /// 解析歌单ID
  static Future<String> handleParseId(String link, {int retryNum = 0}) async {
    if (retryNum > 2) {
      throw Exception('解析链接尝试次数超过限制');
    }

    try {
      final client = HttpClient();
      final request = await client.getUrl(Uri.parse(link));
      final response = await request.close();
      final url = link;

      // 使用正则表达式提取ID
      final regExp1 = RegExp(r'.+(?:\?|&)id=(\d+)(?:&.*$|#.*$|$)');
      final regExp2 = RegExp(r'.+\/playlist\/(\d+)\/\d+\/.+$');

      if (regExp1.hasMatch(url)) {
        return regExp1.firstMatch(url)?.group(1) ?? '';
      } else if (regExp2.hasMatch(url)) {
        return regExp2.firstMatch(url)?.group(1) ?? '';
      }

      return handleParseId(link, retryNum: retryNum + 1);
    } catch (e) {
      return handleParseId(link, retryNum: retryNum + 1);
    }
  }

  /// 获取歌单ID
  static Future<Map<String, dynamic>> getListId(String id) async {
    String cookieValue;
    if (id.contains('###')) {
      final parts = id.split('###');
      id = parts[0];
      cookieValue = 'MUSIC_U=${parts[1]}';
    } else {
      cookieValue = cookie;
    }

    if (RegExp(r'[?&:/]').hasMatch(id)) {
      final regExp1 = RegExp(r'.+(?:\?|&)id=(\d+)(?:&.*$|#.*$|$)');
      final regExp2 = RegExp(r'.+\/playlist\/(\d+)\/\d+\/.+$');

      if (regExp1.hasMatch(id)) {
        id = regExp1.firstMatch(id)?.group(1) ?? '';
      } else if (regExp2.hasMatch(id)) {
        id = regExp2.firstMatch(id)?.group(1) ?? '';
      } else {
        id = await handleParseId(id);
      }
    }

    return {'id': id, 'cookie': cookieValue};
  }

  /// 获取歌单详情
  static Future<Map<String, dynamic>> getListDetail(String rawId, int page,
      {int tryNum = 0}) async {
    if (tryNum > 2) {
      throw Exception('尝试次数超过限制');
    }

    final listIdInfo = await getListId(rawId);
    final id = listIdInfo['id'];
    final cookieValue = listIdInfo['cookie'];

    if (cookieValue != cookie) {
      cookie = cookieValue;
    }

    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Cookie': cookie,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = await Crypto.linuxapi({
      'method': 'POST',
      'url': 'https://music.163.com/api/v3/playlist/detail',
      'params': {
        'id': int.parse(id),
        'n': limitSong,
        's': 8,
      },
    }.toString());

    try {
      final response = await dio.post(
        'https://music.163.com/api/linux/forward',
        data: formData,
        options: options,
      );

      if (response.statusCode != 200 || response.data['code'] != successCode) {
        return getListDetail(id, page, tryNum: tryNum + 1);
      }

      final playlist = response.data['playlist'];
      final trackIds = playlist['trackIds'] as List;
      final privileges = response.data['privileges'] as List;

      int limit = 1000;
      int rangeStart = (page - 1) * limit;
      List<Map<String, dynamic>> list;

      if (trackIds.length == privileges.length) {
        list = filterListDetail({
          'playlist': {'tracks': playlist['tracks']},
          'privileges': privileges
        });
      } else {
        try {
          final trackIdList = trackIds
              .sublist(rangeStart, (limit * page).clamp(0, trackIds.length))
              .map<int>((trackId) => trackId['id'] as int)
              .toList();

          final musicDetailResult = await MusicDetail.getList(trackIdList);
          list = musicDetailResult['list'] as List<Map<String, dynamic>>;
        } catch (err) {
          if (err.toString().contains('尝试次数超过限制')) {
            rethrow;
          } else {
            return getListDetail(id, page, tryNum: tryNum + 1);
          }
        }
      }

      return {
        'list': list,
        'page': page,
        'limit': limit,
        'total': trackIds.length,
        'source': 'wy',
        'info': {
          'play_count': Utils.formatPlayCount(playlist['playCount']),
          'name': playlist['name'],
          'img': playlist['coverImgUrl'],
          'desc': playlist['description'],
          'author': playlist['creator']['nickname'],
        },
      };
    } catch (e) {
      if (tryNum > 2) {
        rethrow;
      }
      return getListDetail(id, page, tryNum: tryNum + 1);
    }
  }

  /// 过滤歌单详情列表
  static List<Map<String, dynamic>> filterListDetail(
      Map<String, dynamic> data) {
    final playlist = data['playlist'];
    final tracks = playlist['tracks'] as List;
    final privileges = data['privileges'] as List;

    final list = <Map<String, dynamic>>[];

    for (int index = 0; index < tracks.length; index++) {
      final item = tracks[index];
      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};
      String? size;

      // 查找对应的权限信息
      dynamic privilege = privileges.firstWhere(
        (p) => p['id'] == item['id'],
        orElse: () => null,
      );

      if (privilege == null) continue;

      // 处理高分辨率音质
      if (privilege['maxBrLevel'] == 'hires') {
        size =
            item['hr'] != null ? Utils.sizeFormate(item['hr']['size']) : null;
        types.add({'type': 'flac24bit', 'size': size});
        _types['flac24bit'] = {'size': size};
      }

      // 根据最大码率处理不同音质
      switch (privilege['maxbr']) {
        case 999000:
          size = null;
          types.add({'type': 'flac', 'size': size});
          _types['flac'] = {'size': size};
        case 320000:
          size =
              item['h'] != null ? Utils.sizeFormate(item['h']['size']) : null;
          types.add({'type': '320k', 'size': size});
          _types['320k'] = {'size': size};
        case 192000:
        case 128000:
          size =
              item['l'] != null ? Utils.sizeFormate(item['l']['size']) : null;
          types.add({'type': '128k', 'size': size});
          _types['128k'] = {'size': size};
      }

      types.reversed.toList();

      // 构建音乐信息
      if (item['pc'] != null) {
        list.add({
          'singer': item['pc']['ar'] ?? '',
          'name': item['pc']['sn'] ?? '',
          'albumName': item['pc']['alb'] ?? '',
          'albumId': item['al']?['id'],
          'source': 'wy',
          'interval': Utils.formatPlayTime((item['dt'] ?? 0) ~/ 1000),
          'songmid': item['id'],
          'img': item['al']?['picUrl'] ?? '',
          'lrc': null,
          'otherSource': null,
          'types': types,
          '_types': _types,
          'typeUrl': <String, dynamic>{},
        });
      } else {
        list.add({
          'singer': Utils.formatSingerName(item['ar'], nameKey: 'name'),
          'name': item['name'] ?? '',
          'albumName': item['al']?['name'],
          'albumId': item['al']?['id'],
          'source': 'wy',
          'interval': Utils.formatPlayTime((item['dt'] ?? 0) ~/ 1000),
          'songmid': item['id'],
          'img': item['al']?['picUrl'],
          'lrc': null,
          'otherSource': null,
          'types': types,
          '_types': _types,
          'typeUrl': <String, dynamic>{},
        });
      }
    }

    return list;
  }

  /// 获取歌单列表
  static Future<Map<String, dynamic>> getList(
      String sortId, String? tagId, int page,
      {int tryNum = 0}) async {
    if (tryNum > 2) {
      throw Exception('尝试次数超过限制');
    }

    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = await Crypto.weapi({
      'cat': tagId ?? '全部',
      'order': sortId,
      'limit': limitList,
      'offset': limitList * (page - 1),
      'total': true,
    }.toString());

    try {
      final response = await dio.post(
        'https://music.163.com/weapi/playlist/list',
        data: formData,
        options: options,
      );

      if (response.data['code'] != successCode) {
        return getList(sortId, tagId, page, tryNum: tryNum + 1);
      }

      return {
        'list': filterList(response.data['playlists'] as List),
        'total': int.parse(response.data['total'].toString()),
        'page': page,
        'limit': limitList,
        'source': 'wy',
      };
    } catch (e) {
      if (tryNum > 2) {
        rethrow;
      }
      return getList(sortId, tagId, page, tryNum: tryNum + 1);
    }
  }

  /// 过滤歌单列表
  static List<Map<String, dynamic>> filterList(List<dynamic> rawData) {
    return rawData
        .map((item) => {
              'play_count': Utils.formatPlayCount(item['playCount']),
              'id': item['id'].toString(),
              'author': item['creator']['nickname'],
              'name': item['name'],
              'time': item['createTime'] != null
                  ? Utils.dateFormat(item['createTime'])
                  : '',
              'img': item['coverImgUrl'],
              'grade': item['grade'],
              'total': item['trackCount'],
              'desc': item['description'],
              'source': 'wy',
            })
        .toList();
  }

  /// 获取标签
  static Future<List<dynamic>> getTag({int tryNum = 0}) async {
    if (tryNum > 2) {
      throw Exception('尝试次数超过限制');
    }

    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = await Crypto.weapi({}.toString());

    try {
      final response = await dio.post(
        'https://music.163.com/weapi/playlist/catalogue',
        data: formData,
        options: options,
      );

      if (response.data['code'] != successCode) {
        return getTag(tryNum: tryNum + 1);
      }

      return filterTagInfo({
        'sub': response.data['sub'],
        'categories': response.data['categories'],
      });
    } catch (e) {
      if (tryNum > 2) {
        rethrow;
      }
      return getTag(tryNum: tryNum + 1);
    }
  }

  /// 过滤标签信息
  static List<dynamic> filterTagInfo(Map<String, dynamic> data) {
    final sub = data['sub'] as List;
    final categories = data['categories'] as Map<String, dynamic>;

    final subList = <String, List<dynamic>>{};

    for (final item in sub) {
      final category = item['category'].toString();
      if (!subList.containsKey(category)) {
        subList[category] = [];
      }
      subList[category]!.add({
        'parent_id': categories[category],
        'parent_name': categories[category],
        'id': item['name'],
        'name': item['name'],
        'source': 'wy',
      });
    }

    final list = <dynamic>[];
    for (final key in categories.keys) {
      list.add({
        'name': categories[key],
        'list': subList[key] ?? [],
        'source': 'wy',
      });
    }

    return list;
  }

  /// 获取热门标签
  static Future<List<dynamic>> getHotTag({int tryNum = 0}) async {
    if (tryNum > 2) {
      throw Exception('尝试次数超过限制');
    }

    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = await Crypto.weapi({}.toString());

    try {
      final response = await dio.post(
        'https://music.163.com/weapi/playlist/hottags',
        data: formData,
        options: options,
      );

      if (response.data['code'] != successCode) {
        return getHotTag(tryNum: tryNum + 1);
      }

      return filterHotTagInfo(response.data['tags'] as List);
    } catch (e) {
      if (tryNum > 2) {
        rethrow;
      }
      return getHotTag(tryNum: tryNum + 1);
    }
  }

  /// 过滤热门标签信息
  static List<dynamic> filterHotTagInfo(List<dynamic> rawList) {
    return rawList
        .map((item) => ({
              'id': item['playlistTag']['name'],
              'name': item['playlistTag']['name'],
              'source': 'wy',
            }))
        .toList();
  }

  /// 获取所有标签
  static Future<Map<String, dynamic>> getTags() async {
    final tags = await getTag();
    final hotTag = await getHotTag();
    return {'tags': tags, 'hotTag': hotTag, 'source': 'wy'};
  }

  /// 获取详情页面URL
  static Future<String> getDetailPageUrl(String rawId) async {
    final listIdInfo = await getListId(rawId);
    final id = listIdInfo['id'];
    return 'https://music.163.com/#/playlist?id=$id';
  }

  /// 搜索歌单
  static Future<Map<String, dynamic>> search(String text, int page,
      {int limit = 20}) async {
    final response = await EapiRequest.eapiRequest('/api/cloudsearch/pc', {
      's': text,
      'type':
          1000, // 1: 单曲, 10: 专辑, 100: 歌手, 1000: 歌单, 1002: 用户, 1004: MV, 1006: 歌词, 1009: 电台, 1014: 视频
      'limit': limit,
      'total': page == 1,
      'offset': limit * (page - 1),
    });

    if (response['code'] != successCode) {
      throw Exception('搜索失败');
    }

    return {
      'list': filterList(response['result']['playlists'] as List),
      'limit': limit,
      'total': response['result']['playlistCount'],
      'source': 'wy',
    };
  }
}
