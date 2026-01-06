import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:dio/dio.dart';

import 'music_info.dart';
import 'music_search.dart';
import 'util.dart';

class SongList {
  SongList(this._dio, this._musicInfo);
  final Dio _dio;
  final MusicInfo _musicInfo;

  final int limitList = 30;
  final int limitSong = 30;
  final String successCode = '000000';
  final Map<String, dynamic> cachedDetailInfo = {};
  final Map<String, String> cachedUrl = {};

  final List<Map<String, dynamic>> sortList = [
    {
      'name': '推荐',
      'id': '15127315',
      'tid': 'recommend',
    },
  ];

  final Map<String, RegExp> regExps = {
    'list': RegExp(r'<li><div class="thumb">.+?<\/li>',
        multiLine: true, caseSensitive: false),
    'listInfo': RegExp(
        r'.+data-original="(.+?)".*data-id="(\d+)".*<div class="song-list-name"><a\s.*?>(.+?)<\/a>.+<i class="iconfont cf-bofangliang"><\/i>(.+?)<\/div>',
        caseSensitive: false),
    'listDetailLink': RegExp(r'^.+\/playlist\/(\d+)(?:\?.*|&.*$|#.*$|$)'),
  };

  final String tagsUrl =
      'https://app.c.nf.migu.cn/pc/v1.0/template/musiclistplaza-taglist/release';

  String getSongListUrl(String sortId, String? tagId, int page) {
    if (tagId == null || tagId.isEmpty) {
      return 'https://app.c.nf.migu.cn/pc/bmw/page-data/playlist-square-recommend/v1.0?templateVersion=2&pageNo=$page';
    }
    return 'https://app.c.nf.migu.cn/pc/v1.0/template/musiclistplaza-listbytag/release?pageNumber=$page&templateVersion=2&tagId=$tagId';
  }

  String getSongListDetailUrl(String id, int page) {
    return 'https://app.c.nf.migu.cn/MIGUM3.0/resource/playlist/song/v2.0?pageNo=$page&pageSize=$limitSong&playlistId=$id';
  }

  Map<String, String> get defaultHeaders => {
        'User-Agent':
            'Mozilla/5.0 (iPhone; CPU iPhone OS 13_2_3 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.0.3 Mobile/15E148 Safari/604.1',
        'Referer': 'https://m.music.migu.cn/',
      };

  Future<Map<String, dynamic>> getListDetailList(String id, int page) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        getSongListDetailUrl(id, page),
        options: Options(headers: defaultHeaders),
      );
      final body = response.data!;

      if (body['code'] != successCode) {
        throw Exception('获取列表详情失败');
      }

      return {
        'list': _musicInfo.filterMusicInfoListV5(body['data']['songList']),
        'page': page,
        'limit': limitSong,
        'total': body['data']['totalCount'],
        'source': 'mg',
      };
    } catch (e) {
      throw Exception('获取列表详情失败');
    }
  }

  Future<Map<String, dynamic>> getListDetailInfo(String id) async {
    if (cachedDetailInfo.containsKey(id)) {
      return cachedDetailInfo[id];
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://c.musicapp.migu.cn/MIGUM3.0/resource/playlist/v2.0?playlistId=$id',
        options: Options(headers: defaultHeaders),
      );
      final body = response.data!;
      if (body['code'] != successCode) {
        throw Exception('获取列表详情失败');
      }
      final cachedDetailInfo = this.cachedDetailInfo[id] = {
        'name': body['data']['title'],
        'img': body['data']['imgItem']['img'],
        'desc': body['data']['summary'],
        'author': body['data']['ownerName'],
        'play_count': _formatPlayCount(body['data']['opNumItem']['playNum']),
      };
      return cachedDetailInfo;
    } catch (e) {
      throw Exception('获取列表详情失败');
    }
  }

  Future<Map<String, dynamic>> getDetailUrl(String link, int page) async {
    try {
      final response = await _dio.get(
        link,
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 9_1 like Mac OS X) AppleWebKit/601.1.46 (KHTML, like Gecko) Version/9.0 Mobile/13B143 Safari/601.1',
            'Referer': link,
          },
          followRedirects: false,
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      final location = response.headers['location']?.first ?? '';
      if (response.statusCode != null && response.statusCode! > 400) {
        throw Exception('link get failed');
      }
      cachedUrl[link] = location;
      return getListDetail(location, page);
    } catch (e) {
      throw Exception('link get failed');
    }
  }

  Future<Map<String, dynamic>> getListDetail(String id, int page,
      {int retryNum = 0}) async {
    if (id.contains('/playlist/')) {
      final match = RegExp(r'(?:playlistId|id)=(\d+)').firstMatch(id);
      id = match?.group(1) ?? '';
      if (id.isEmpty) {
        throw Exception('list detail id parse failed');
      }
    } else if (regExps['listDetailLink']!.hasMatch(id)) {
      id = id.replaceAll(regExps['listDetailLink']!, r'$1');
    } else if (RegExp(r'[?&:/]').hasMatch(id)) {
      final cached = cachedUrl[id];
      if (cached != null) {
        return getListDetail(cached, page);
      }
      return getDetailUrl(id, page);
    }
    try {
      final listData = await getListDetailList(id, page);
      final info = await getListDetailInfo(id);
      listData['info'] = info;
      return listData;
    } catch (e) {
      throw Exception('获取列表详情失败');
    }
  }

  Future<Map<String, dynamic>> getList(
      String sortId, String? tagId, int page) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        getSongListUrl(sortId, tagId, page),
        options: Options(headers: defaultHeaders),
      );
      final body = response.data!;
      if (body['code'] != successCode) {
        return getList(sortId, tagId, page);
      }
      final list = body['data']['contents'] != null
          ? _filterList2(body['data']['contents'])
          : _filterList(body['data']['contentItemList'][1]['itemList']);
      return {
        'list': list,
        'total': 99999,
        'page': page,
        'limit': limitList,
        'source': 'mg',
      };
    } catch (e) {
      throw Exception('获取列表详情失败');
    }
  }

  List<Map<String, dynamic>> _filterList2(List<dynamic> listData,
      [List<Map<String, dynamic>>? list, Set<String>? ids]) {
    list ??= [];
    ids ??= {};

    for (final item in listData) {
      if (item['contents'] != null) {
        _filterList2(item['contents'], list, ids);
      } else if (item['resType'] == '2021' && !ids!.contains(item['resId'])) {
        ids.add(item['resId']);
        list.add({
          'id': item['resId'].toString(),
          'author': '',
          'name': item['txt'],
          'img': item['img'],
          'desc': item['txt2'],
          'source': 'mg',
        });
      }
    }
    return list;
  }

  List<Map<String, dynamic>> _filterList(List<dynamic> rawData) {
    return rawData
        .map((item) => {
              'play_count': item['barList'][0]?['title'] ?? '',
              'id': item['logEvent']['contentId'].toString(),
              'author': '',
              'name': item['title'],
              'img': item['imageUrl'],
              'desc': '',
              'source': 'mg',
            })
        .toList();
  }

  Future<Map<String, dynamic>> getTag({int tryNum = 0}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        tagsUrl,
        options: Options(headers: defaultHeaders),
      );
      final body = response.data!;

      if (body['code'] != successCode) {
        throw Exception('获取标签失败');
      }
      return _filterTagInfo(body['data']);
    } catch (e) {
      throw Exception('获取标签失败');
    }
  }

  Map<String, dynamic> _filterTagInfo(List<dynamic> rawList) {
    return {
      'hotTag': (rawList[0]['content'] as List)
          .map((item) => {
                'id': (item['texts'] as List)[1],
                'name': (item['texts'] as List)[0],
                'source': 'mg',
              })
          .toList(),
      'tags': rawList
          .skip(1)
          .map((category) => {
                'name': category['header']['title'],
                'list': (category['content'] as List)
                    .map((item) => {
                          'id': (item['texts'] as List)[1],
                          'name': (item['texts'] as List)[0],
                          'source': 'mg',
                        })
                    .toList(),
              })
          .toList(),
      'source': 'mg',
    };
  }

  Future<Map<String, dynamic>> getTags() async {
    return getTag();
  }

  String getDetailPageUrl(String id) {
    if (id.contains('playlist/index.html?')) {
      id = id.replaceAll(RegExp(r'.*(?:\?|&)id=(\d+)(?:&.*|$)'), r'$1');
    } else if (regExps['listDetailLink']!.hasMatch(id)) {
      id = id.replaceAll(regExps['listDetailLink']!, r'$1');
    }
    return 'https://music.migu.cn/v3/music/playlist/$id';
  }

  List<Map<String, dynamic>> filterSongListResult(List<dynamic> raw) {
    final List<Map<String, dynamic>> list = [];
    for (final item in raw) {
      if (item['id'] == null) continue;
      final playCount = int.tryParse(item['playNum'].toString()) ?? 0;
      list.add({
        'play_count': _formatPlayCount(playCount),
        'id': item['id'].toString(),
        'author': item['userName'] ?? '',
        'name': item['name'] ?? '',
        'img': item['musicListPicUrl'] ?? '',
        'total': item['musicNum'] ?? 0,
        'source': 'mg',
      });
    }
    return list;
  }

  Future<Map<String, dynamic>> search(String text, int page,
      {int limit = 20}) async {
    final timeStr = DateTime.now().millisecondsSinceEpoch.toString();
    final signResult = MusicSearch.createSignature(timeStr, text);
    final response = await _dio.get<Map<String, dynamic>>(
      'https://jadeite.migu.cn/music_search/v3/search/searchAll',
      queryParameters: {
        'isCorrect': '1',
        'isCopyright': '1',
        'searchSwitch':
            '{"song":0,"album":0,"singer":0,"tagSong":0,"mvSong":0,"bestShow":0,"songlist":1,"lyricSong":0}',
        'pageSize': limit.toString(),
        'text': text,
        'pageNo': page.toString(),
        'sort': '0',
        'sid': 'USS',
      },
      options: Options(
        headers: {
          'uiVersion': 'A_music_3.6.1',
          'deviceId': signResult['deviceId']!,
          'timestamp': timeStr,
          'sign': signResult['sign']!,
          'channel': '0146921',
          'User-Agent':
              'Mozilla/5.0 (Linux; U; Android 11.0.0; zh-cn; MI 11 Build/OPR1.170623.032) AppleWebKit/534.30 (KHTML, like Gecko) Version/4.0 Mobile Safari/534.30',
        },
      ),
    );
    final body = response.data!;
    if (body['songListResultData'] == null) {
      throw Exception('get song list faild.');
    }
    final list =
        filterSongListResult(body['songListResultData']['result'] ?? []);
    return {
      'list': list,
      'limit': limit,
      'total':
          int.tryParse(body['songListResultData']['totalCount'].toString()) ??
              0,
      'source': 'mg',
    };
  }

  String _formatPlayCount(int count) {
    if (count >= 100000000) {
      return '${(count / 100000000).toStringAsFixed(1)}亿';
    } else if (count >= 10000) {
      return '${(count / 10000).toStringAsFixed(1)}万';
    }
    return count.toString();
  }
}
