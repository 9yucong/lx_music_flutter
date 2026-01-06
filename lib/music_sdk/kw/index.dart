import 'dart:convert';
import 'package:dio/dio.dart';
import 'util.dart';
import 'tip_search.dart';
import 'music_search.dart';
import 'leaderboard.dart';
import 'song_list.dart';
import 'hot_search.dart';
import 'comment.dart';
import 'lyric.dart';
import 'pic.dart';

class Kw {
  static final Kw _instance = Kw._internal();
  static Kw get instance => _instance;
  Kw._internal() {
    _initModules();
  }

  dynamic _musicInfoRequestObj;
  dynamic _musicInfoPromiseCancelFn;
  dynamic _musicPicRequestObj;
  dynamic _musicPicPromiseCancelFn;

  // 功能模块
  late final TipSearch tipSearch;
  late final MusicSearch musicSearch;
  late final Leaderboard leaderboard;
  late final SongList songList;
  late final HotSearch hotSearch;
  late final Comment comment;

  void _initModules() {
    tipSearch = TipSearch();
    musicSearch = MusicSearch();
    leaderboard = Leaderboard();
    songList = SongList();
    hotSearch = HotSearch();
    comment = Comment();
  }

  // 获取歌词
  Future<Map<String, dynamic>> getLyric(
      Map<String, dynamic> songInfo, bool isGetLyricx) async {
    return await Lyric.getLyric(songInfo, isGetLyricx);
  }

  // 处理音乐信息
  Future<Map<String, dynamic>> handleMusicInfo(
      Map<String, dynamic> songInfo) async {
    final info = await getMusicInfo(songInfo);
    songInfo['name'] = info['name'];
    songInfo['singer'] = formatSinger(info['artist']);
    songInfo['img'] = info['pic'];
    songInfo['albumName'] = info['album'];
    return songInfo;
  }

  // 获取音乐 URL
  Future<Map<String, dynamic>> getMusicUrl(
      Map<String, dynamic> songInfo, String type) async {
    final url =
        'http://www.kuwo.cn/api/www/music/musicInfo?mid=${songInfo['songmid']}';
    final response = await createHttpFetch(url);
    if (response['code'] == 200) {
      return {
        'url': response['data']['url'],
        'type': type,
      };
    } else {
      throw Exception('获取音乐 URL 失败');
    }
  }

  // 获取音乐信息
  Future<Map<String, dynamic>> getMusicInfo(
      Map<String, dynamic> songInfo) async {
    if (_musicInfoRequestObj != null) {
      // 取消之前的请求
      // _musicInfoRequestObj.cancelHttp();
    }

    final url =
        'http://www.kuwo.cn/api/www/music/musicInfo?mid=${songInfo['songmid']}';
    final response = await createHttpFetch(url);

    if (response['code'] == 200) {
      return response['data'];
    } else {
      throw Exception('获取音乐信息失败: ${response['msg']}');
    }
  }

  // 获取多个音乐 URL
  Future<Map<String, String>> getMusicUrls(
      Map<String, dynamic> musicInfo, Function(Map<String, String>) cb) async {
    final tasks = <String, Future<Map<String, dynamic>>>{};
    final songId = musicInfo['songmid'];

    for (final type in musicInfo['types']) {
      tasks[type['type']] = getMusicUrl({'songmid': songId}, type['type']);
    }

    final urlInfoList = await Future.wait(tasks.values);
    final typeUrl = <String, String>{};

    for (var i = 0; i < urlInfoList.length; i++) {
      typeUrl[tasks.keys.elementAt(i)] = urlInfoList[i]['url'];
    }

    cb(typeUrl);
    return typeUrl;
  }

  // 获取图片
  Future<String?> getPic(Map<String, dynamic> songInfo) async {
    return await Pic.getPic(songInfo);
  }

  // 获取音乐详情页 URL
  String getMusicDetailPageUrl(Map<String, dynamic> songInfo) {
    return 'http://www.kuwo.cn/play_detail/${songInfo['songmid']}';
  }
}
