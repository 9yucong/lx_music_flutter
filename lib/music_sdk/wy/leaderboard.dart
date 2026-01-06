import 'dart:convert';
import 'package:dio/dio.dart';
import 'utils/crypto.dart';
import 'music_detail.dart';

/// 排行榜数据类
class BoardInfo {
  final String id;
  final String name;
  final String bangid;

  BoardInfo({
    required this.id,
    required this.name,
    required this.bangid,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'bangid': bangid,
    };
  }

  factory BoardInfo.fromMap(Map<String, dynamic> map) {
    return BoardInfo(
      id: map['id'],
      name: map['name'],
      bangid: map['bangid'],
    );
  }
}

/// 网易云音乐排行榜API
class Leaderboard {
  static const int limit = 100000;

  static final List<BoardInfo> topList = [
    BoardInfo(id: 'wy__19723756', name: '飙升榜', bangid: '19723756'),
    BoardInfo(id: 'wy__3779629', name: '新歌榜', bangid: '3779629'),
    BoardInfo(id: 'wy__2884035', name: '原创榜', bangid: '2884035'),
    BoardInfo(id: 'wy__3778678', name: '热歌榜', bangid: '3778678'),
    BoardInfo(id: 'wy__991319590', name: '说唱榜', bangid: '991319590'),
    BoardInfo(id: 'wy__71384707', name: '古典榜', bangid: '71384707'),
    BoardInfo(id: 'wy__1978921795', name: '电音榜', bangid: '1978921795'),
    BoardInfo(id: 'wy__5453912201', name: '黑胶VIP爱听榜', bangid: '5453912201'),
    BoardInfo(id: 'wy__71385702', name: 'ACG榜', bangid: '71385702'),
    BoardInfo(id: 'wy__745956260', name: '韩语榜', bangid: '745956260'),
    BoardInfo(id: 'wy__10520166', name: '国电榜', bangid: '10520166'),
    BoardInfo(id: 'wy__180106', name: 'UK排行榜周榜', bangid: '180106'),
    BoardInfo(id: 'wy__60198', name: '美国Billboard榜', bangid: '60198'),
    BoardInfo(id: 'wy__3812895', name: 'Beatport全球电子舞曲榜', bangid: '3812895'),
    BoardInfo(id: 'wy__21845217', name: 'KTV唛榜', bangid: '21845217'),
    BoardInfo(id: 'wy__60131', name: '日本Oricon榜', bangid: '60131'),
    BoardInfo(id: 'wy__2809513713', name: '欧美热歌榜', bangid: '2809513713'),
    BoardInfo(id: 'wy__2809577409', name: '欧美新歌榜', bangid: '2809577409'),
    BoardInfo(
        id: 'wy__27135204', name: '法国 NRJ Vos Hits 周榜', bangid: '27135204'),
    BoardInfo(id: 'wy__3001835560', name: 'ACG动画榜', bangid: '3001835560'),
    BoardInfo(id: 'wy__3001795926', name: 'ACG游戏榜', bangid: '3001795926'),
    BoardInfo(
        id: 'wy__3001890046', name: 'ACG VOCALOID榜', bangid: '3001890046'),
    BoardInfo(id: 'wy__3112516681', name: '中国新乡村音乐排行榜', bangid: '3112516681'),
    BoardInfo(id: 'wy__5059644681', name: '日语榜', bangid: '5059644681'),
    BoardInfo(id: 'wy__5059633707', name: '摇滚榜', bangid: '5059633707'),
    BoardInfo(id: 'wy__5059642708', name: '国风榜', bangid: '5059642708'),
    BoardInfo(id: 'wy__5338990334', name: '潜力爆款榜', bangid: '5338990334'),
    BoardInfo(id: 'wy__5059661515', name: '民谣榜', bangid: '5059661515'),
    BoardInfo(id: 'wy__6688069460', name: '听歌识曲榜', bangid: '6688069460'),
    BoardInfo(id: 'wy__6723173524', name: '网络热歌榜', bangid: '6723173524'),
    BoardInfo(id: 'wy__6732051320', name: '俄语榜', bangid: '6732051320'),
    BoardInfo(id: 'wy__6732014811', name: '越南语榜', bangid: '6732014811'),
    BoardInfo(id: 'wy__6886768100', name: '中文DJ榜', bangid: '6886768100'),
    BoardInfo(
        id: 'wy__6939992364', name: '俄罗斯top hit流行音乐榜', bangid: '6939992364'),
    BoardInfo(id: 'wy__7095271308', name: '泰语榜', bangid: '7095271308'),
    BoardInfo(id: 'wy__7356827205', name: 'BEAT排行榜', bangid: '7356827205'),
    BoardInfo(
        id: 'wy__7325478166',
        name: '编辑推荐榜VOL.44 天才女子摇滚乐队boygenius剖白卑微心迹',
        bangid: '7325478166'),
    BoardInfo(id: 'wy__7603212484', name: 'LOOK直播歌曲榜', bangid: '7603212484'),
    BoardInfo(id: 'wy__7775163417', name: '赏音榜', bangid: '7775163417'),
    BoardInfo(id: 'wy__7785123708', name: '黑胶VIP新歌榜', bangid: '7785123708'),
    BoardInfo(id: 'wy__7785066739', name: '黑胶VIP热歌榜', bangid: '7785066739'),
    BoardInfo(id: 'wy__7785091694', name: '黑胶VIP爱搜榜', bangid: '7785091694'),
  ];

  static final List<BoardInfo> list = [
    BoardInfo(id: 'wybsb', name: '飙升榜', bangid: '19723756'),
    BoardInfo(id: 'wyrgb', name: '热歌榜', bangid: '3778678'),
    BoardInfo(id: 'wyxgb', name: '新歌榜', bangid: '3779629'),
    BoardInfo(id: 'wyycb', name: '原创榜', bangid: '2884035'),
    BoardInfo(id: 'wygdb', name: '古典榜', bangid: '71384707'),
    BoardInfo(id: 'wydouyb', name: '抖音榜', bangid: '2250011882'),
    BoardInfo(id: 'wyhyb', name: '韩语榜', bangid: '745956260'),
    BoardInfo(id: 'wydianyb', name: '电音榜', bangid: '1978921795'),
    BoardInfo(id: 'wydjb', name: '电竞榜', bangid: '2006508653'),
    BoardInfo(id: 'wyktvbb', name: 'KTV唛榜', bangid: '21845217'),
  ];

  /// 获取排行榜URL
  static String getUrl(String id) {
    return 'https://music.163.com/discover/toplist?id=$id';
  }

  /// 获取排行榜数据
  static Future<Map<String, dynamic>> getBoardsData() async {
    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = FormData.fromMap(await Crypto.weapi({}.toString()));
    final response = await dio.post(
      'https://music.163.com/weapi/toplist',
      data: formData,
      options: options,
    );

    return response.data;
  }

  /// 获取特定排行榜数据
  static Future<Map<String, dynamic>> getData(String id) async {
    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = FormData.fromMap(await Crypto.weapi({
      'id': id,
      'n': limit,
      'p': 1,
    }.toString()));

    final response = await dio.post(
      'https://music.163.com/weapi/v3/playlist/detail',
      data: formData,
      options: options,
    );

    return response.data;
  }

  /// 过滤排行榜数据
  static List<BoardInfo> filterBoardsData(List<dynamic> rawList) {
    List<BoardInfo> list = [];
    for (final board in rawList) {
      list.add(BoardInfo(
        id: 'wy__' + board['id'].toString(),
        name: board['name'],
        bangid: board['id'].toString(),
      ));
    }
    return list;
  }

  /// 获取排行榜列表
  static Future<Map<String, dynamic>> getBoards({int retryNum = 0}) async {
    // 简化实现，直接返回预定义的排行榜列表
    return {
      'list': topList.map((board) => board.toMap()).toList(),
      'source': 'wy',
    };
  }

  /// 获取排行榜音乐列表
  static Future<Map<String, dynamic>> getList(String bangid, int page,
      {int retryNum = 0}) async {
    if (retryNum > 6) {
      throw Exception('尝试次数超过限制');
    }

    try {
      final resp = await getData(bangid);

      if (resp['code'] != 200) {
        return getList(bangid, page, retryNum: retryNum + 1);
      }

      // 获取音乐详情
      final List<int> trackIds = (resp['playlist']['trackIds'] as List)
          .map<int>((trackId) => trackId['id'] as int)
          .toList();

      final musicDetail = await MusicDetail.getList(trackIds);

      return {
        'total': musicDetail['list'].length,
        'list': musicDetail['list'],
        'limit': limit,
        'page': page,
        'source': 'wy',
      };
    } catch (e) {
      if (retryNum > 6) {
        rethrow;
      }
      return getList(bangid, page, retryNum: retryNum + 1);
    }
  }

  /// 获取排行榜详情页面URL
  static String getDetailPageUrl(dynamic id) {
    if (id is String && id.startsWith('wy__')) {
      id = id.replaceAll('wy__', '');
    }
    return 'https://music.163.com/#/discover/toplist?id=$id';
  }
}
