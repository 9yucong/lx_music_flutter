import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'util.dart';

class SongList {
  static CancelToken? _cancelTokenTags;
  static CancelToken? _cancelTokenList;
  static CancelToken? _cancelTokenListRecommend;

  static const int limitList = 30;
  static const int limitSong = 10000;
  static const int successCode = 22000;

  static const List<Map<String, String>> sortList = [
    {'name': '最热', 'tid': 'hot', 'id': '1'},
    {'name': '最新', 'tid': 'new', 'id': '0'},
  ];

  static final RegExp listDetailLink =
      RegExp(r'^.+\/songlist\/(\d+)(?:\?.*|&.*$|#.*$|$)');

  static String _toMD5(String input) {
    var bytes = utf8.encode(input);
    var digest = md5.convert(bytes);
    return digest.toString();
  }

  static Map<String, dynamic> aesPassEncod(Map<String, dynamic> jsonData) {
    int timestamp = (DateTime.now().millisecondsSinceEpoch / 1000).floor();
    String privateKey =
        _toMD5('baidu_taihe_music_secret_key$timestamp').substring(8, 24);
    List<int> key = utf8.encode(privateKey);
    List<int> iv = utf8.encode(privateKey);

    List<String> arrData = jsonData.keys.toList();
    arrData.sort();

    String strData = '';
    for (int i = 0; i < arrData.length; i++) {
      String keyStr = arrData[i];
      strData += (i == 0 ? '' : '&') +
          keyStr +
          '=' +
          Uri.encodeQueryComponent(jsonData[keyStr].toString());
    }

    // 注意：这里没有完全复制CryptoJS.AES.encrypt的复杂实现，因为它在Flutter/Dart中需要额外的处理
    // 在实际项目中，可能需要使用Dart的crypto包或其他加密库来实现等效功能
    // 下面的代码是简化版本

    // 模拟加密后的字符串
    String encryptedStr = base64Encode(utf8.encode(strData));

    String ciphertext = encryptedStr;
    String sign = _toMD5('baidu_taihe_music$ciphertext$timestamp');

    Map<String, dynamic> jsonRet = {
      'timestamp': timestamp,
      'param': ciphertext,
      'sign': sign,
    };

    return jsonRet;
  }

  static String createUrl(Map<String, dynamic> param, String method) {
    Map<String, dynamic> data = aesPassEncod(param);
    return 'http://musicmini.qianqian.com/v1/restserver/ting?method=$method&time=${DateTime.now().millisecondsSinceEpoch}&timestamp=${data['timestamp']}&param=${data['param']}&sign=${data['sign']}';
  }

  static String getTagsUrl() {
    return createUrl({
      'from': 'qianqianmini',
      'type': 'diy',
      'version': '10.1.8',
    }, 'baidu.ting.ugcdiy.getChannels');
  }

  static String getListUrl(String sortType, String tagName, int page) {
    return createUrl({
      'channelname': tagName ?? '全部',
      'from': 'qianqianmini',
      'offset': (page - 1) * limitList,
      'order_type': sortType,
      'size': limitList,
      'version': '10.1.8',
    }, 'baidu.ting.ugcdiy.getChanneldiy');
  }

  static String getListDetailUrl(String listId, int page) {
    return createUrl({
      'list_id': listId,
      'offset': (page - 1) * limitSong,
      'size': limitSong,
      'withcount': '1',
      'withsong': '1',
    }, 'baidu.ting.ugcdiy.getBaseInfo');
  }

  // 获取标签
  static Future<Map<String, dynamic>> getTags({int tryNum = 0}) async {
    if (_cancelTokenTags != null) {
      _cancelTokenTags!.cancel();
    }
    _cancelTokenTags = CancelToken();

    if (tryNum > 2) {
      throw Exception('try max num');
    }

    try {
      final response =
          await Dio().get(getTagsUrl(), cancelToken: _cancelTokenTags);
      final body = response.data;

      if (body['error_code'] != successCode) {
        return getTags(tryNum: ++tryNum);
      }

      return {
        'hotTag': filterInfoHotTag(body['result']['hot']),
        'tags': filterTagInfo(body['result']['tags']),
        'source': 'bd',
      };
    } catch (e) {
      if (tryNum > 2) rethrow;
      return getTags(tryNum: ++tryNum);
    }
  }

  static List<Map<String, String>> filterInfoHotTag(List<dynamic> rawList) {
    return rawList
        .map((item) => {
              'name': item,
              'id': item,
              'source': 'bd',
            })
        .cast<Map<String, String>>()
        .toList();
  }

  static List<Map<String, dynamic>> filterTagInfo(List<dynamic> rawList) {
    return rawList.map((type) {
      return {
        'name': type[0],
        'list': (type[1] as List)
            .map((item) => {
                  'parent_id': type[0],
                  'parent_name': type[0],
                  'id': item,
                  'name': item,
                  'source': 'bd',
                })
            .toList(),
      };
    }).toList();
  }

  // 获取列表数据
  static Future<Map<String, dynamic>> getList(
      String sortId, String tagId, int page,
      {int tryNum = 0}) async {
    if (_cancelTokenList != null) {
      _cancelTokenList!.cancel();
    }
    _cancelTokenList = CancelToken();

    if (tryNum > 2) {
      throw Exception('try max num');
    }

    try {
      final response = await Dio()
          .get(getListUrl(sortId, tagId, page), cancelToken: _cancelTokenList);
      final body = response.data;

      if (body['error_code'] != successCode) {
        return getList(sortId, tagId, page, tryNum: ++tryNum);
      }

      return {
        'list': filterList(body['diyInfo']),
        'total': body['nums'],
        'page': page,
        'limit': limitList,
        'source': 'bd',
      };
    } catch (e) {
      if (tryNum > 2) rethrow;
      return getList(sortId, tagId, page, tryNum: ++tryNum);
    }
  }

  /**
   * 格式化播放数量
   */
  static String formatPlayCount(dynamic num) {
    int number = int.parse(num.toString());
    if (number > 100000000) return '${(number / 10000000).floor() / 10}亿';
    if (number > 10000) return '${(number / 1000).floor() / 10}万';
    return number.toString();
  }

  static List<Map<String, dynamic>> filterList(List<dynamic> rawData) {
    return rawData
        .map((item) => {
              'play_count': formatPlayCount(item['listen_num']),
              'id': item['list_id'].toString(),
              'author': item['username'],
              'name': item['title'],
              // 'time': item['publish_time'],
              'img': item['list_pic_large'] ?? item['list_pic'],
              'grade': item['grade'],
              'desc': item['desc'] ?? item['tag'],
              'source': 'bd',
            })
        .toList();
  }

  // 获取歌曲列表内的音乐
  static Future<Map<String, dynamic>> getListDetail(String id, int page,
      {int tryNum = 0}) async {
    if (tryNum > 2) {
      throw Exception('try max num');
    }

    if (RegExp(r'[?&:/]').hasMatch(id)) {
      id = id.replaceFirst(listDetailLink, r'$1');
    }

    try {
      final response = await Dio().get(getListDetailUrl(id, page));
      final body = response.data;

      if (body['error_code'] != successCode) {
        return getListDetail(id, page, tryNum: ++tryNum);
      }

      final listData = filterData(body['result']['songlist']);
      return {
        'list': listData,
        'page': page,
        'limit': limitSong,
        'total': body['result']['song_num'],
        'source': 'bd',
        'info': {
          'name': body['result']['info']['list_title'],
          'img': body['result']['info']['list_pic'],
          'desc': body['result']['info']['list_desc'],
          'author': body['result']['info']['userinfo']['username'],
          'play_count': formatPlayCount(body['result']['listen_num']),
        },
      };
    } catch (e) {
      if (tryNum > 2) rethrow;
      return getListDetail(id, page, tryNum: ++tryNum);
    }
  }

  static List<Map<String, dynamic>> filterData(List<dynamic> rawList) {
    return rawList.map((item) {
      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};
      dynamic size = null;
      final itemTypes = item['all_rate'].split(',');

      if (itemTypes.contains('128')) {
        types.add({'type': '128k', 'size': size});
        _types['128k'] = {'size': size};
      }
      if (itemTypes.contains('320')) {
        types.add({'type': '320k', 'size': size});
        _types['320k'] = {'size': size};
      }
      if (itemTypes.contains('flac')) {
        types.add({'type': 'flac', 'size': size});
        _types['flac'] = {'size': size};
      }
      // types.reverse()

      return {
        'singer': formatSinger(item['author']),
        'name': item['title'],
        'albumName': item['album_title'],
        'albumId': item['album_id'],
        'source': 'bd',
        'interval': formatPlayTime(int.parse(item['file_duration'])),
        'songmid': item['song_id'],
        'img': item['pic_s500'],
        'lrc': null,
        'types': types,
        '_types': _types,
        'typeUrl': <String, dynamic>{},
      };
    }).toList();
  }
}

// getList
// getTags
// getListDetail