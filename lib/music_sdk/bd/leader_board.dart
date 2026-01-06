import 'package:dio/dio.dart';
import 'dart:convert';

class LeaderBoard {
  static const int _limit = 20;

  static const List<Map<String, String>> _boardList = [
    // { id: 'bd__601', name: '歌单榜', bangid: '601' },
    {'id': 'bd__2', 'name': '热歌榜', 'bangid': '2'},
    {'id': 'bd__20', 'name': '华语金曲榜', 'bangid': '20'},
    {'id': 'bd__25', 'name': '网络歌曲榜', 'bangid': '25'},
    {'id': 'bd__1', 'name': '新歌榜', 'bangid': '1'},
    {'id': 'bd__21', 'name': '欧美金曲榜', 'bangid': '21'},
    {'id': 'bd__200', 'name': '原创音乐榜', 'bangid': '200'},
    {'id': 'bd__22', 'name': '经典老歌榜', 'bangid': '22'},
    {'id': 'bd__24', 'name': '影视金曲榜', 'bangid': '24'},
    {'id': 'bd__23', 'name': '情歌对唱榜', 'bangid': '23'},
    {'id': 'bd__11', 'name': '摇滚榜', 'bangid': '11'},
    {'id': 'bd__105', 'name': '好童星榜', 'bangid': '105'},
    {'id': 'bd__106', 'name': '雅克•藏羌彝原创音乐榜', 'bangid': '106'},
  ];

  static const List<Map<String, String>> _list = [
    {'id': 'bdrgb', 'name': '热歌榜', 'bangid': '2'},
    {'id': 'bdxgb', 'name': '新歌榜', 'bangid': '1'},
    {'id': 'bdycb', 'name': '原创榜', 'bangid': '200'},
    {'id': 'bdhyjqb', 'name': '华语榜', 'bangid': '20'},
    {'id': 'bdomjqb', 'name': '欧美榜', 'bangid': '21'},
    {'id': 'bdwugqb', 'name': '网络榜', 'bangid': '25'},
    {'id': 'bdjdlgb', 'name': '老歌榜', 'bangid': '22'},
    {'id': 'bdysjqb', 'name': '影视金曲榜', 'bangid': '24'},
    {'id': 'bdqgdcb', 'name': '情歌对唱榜', 'bangid': '23'},
    {'id': 'bdygb', 'name': '摇滚榜', 'bangid': '11'},
  ];

  String getUrl(String id, int page) {
    return 'http://musicmini.qianqian.com/2018/static/bangdan/bangdanList_${id}_${page}.html';
  }

  static RegExp get regExpItem => RegExp(r'data-song="({.+?})"');
  static RegExp get regExpInfo =>
      RegExp(r'{total[\s:]+"(\d+)", size[\s:]+"(\d+)", page[\s:]+"(\d+)"}');

  Future<String> getData(String url) async {
    try {
      final response = await Dio().get(url);
      return response.data.toString();
    } catch (e) {
      rethrow;
    }
  }

  List<Map<String, dynamic>> filterData(List<dynamic> rawList) {
    return rawList.map((item) {
      final types = <Map<String, dynamic>>[];
      final _types = <String, Map<String, dynamic>>{};
      dynamic size = null;

      types.add({'type': '128k', 'size': size});
      _types['128k'] = {'size': size};

      if (item['biaoshi'] != null) {
        types.add({'type': '320k', 'size': size});
        _types['320k'] = {'size': size};
        types.add({'type': 'flac', 'size': size});
        _types['flac'] = {'size': size};
      }

      return {
        'singer': (item['song_artist'] as String?)?.replaceAll(',', '、') ?? '',
        'name': item['song_title'] ?? '',
        'albumName': item['album_title'] ?? '',
        'albumId': item['album_id'] ?? '',
        'source': 'bd',
        'interval': '',
        'songmid': item['song_id'] ?? '',
        'img': null,
        'lrc': null,
        'types': types,
        '_types': _types,
        'typeUrl': <String, String>{},
      };
    }).toList();
  }

  List<dynamic> parseData(List<String> rawData) {
    return rawData.map((item) {
      final processedItem = item
          .replaceAllMapped(regExpItem, (match) => match.group(1) ?? '')
          .replaceAll('&quot;', '"')
          .replaceAll('\\/', '/');
      return jsonDecode(processedItem);
    }).toList();
  }

  Future<Map<String, dynamic>> getBoards({int retryNum = 0}) async {
    return {
      'list': _boardList,
      'source': 'bd',
    };
  }

  Future<Map<String, dynamic>> getList(String bangid, int page,
      {int retryNum = 0}) async {
    if (retryNum > 3) {
      throw Exception('try max num');
    }

    try {
      final body = await getData(getUrl(bangid, page));

      final result =
          regExpItem.allMatches(body).map((m) => m.group(1) ?? '').toList();
      if (result.isEmpty) {
        return getList(bangid, page, retryNum: retryNum + 1);
      }

      final info = regExpInfo.firstMatch(body);
      if (info == null) {
        return getList(bangid, page, retryNum: retryNum + 1);
      }

      final parsedData = parseData(result);
      final list = filterData(parsedData);

      return {
        'total': int.parse(info.group(1) ?? '0'),
        'list': list,
        'limit': int.parse(info.group(2) ?? '0'),
        'page': int.parse(info.group(3) ?? '0'),
        'source': 'bd',
      };
    } catch (e) {
      if (retryNum >= 3) rethrow;
      return getList(bangid, page, retryNum: retryNum + 1);
    }
  }
}
