import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/api.dart';
import 'package:lx_music_flutter/music_sdk/kg/album.dart';
import 'package:lx_music_flutter/music_sdk/kg/comment.dart';
import 'package:lx_music_flutter/music_sdk/kg/hot_search.dart';
import 'package:lx_music_flutter/music_sdk/kg/leader_board.dart';
import 'package:lx_music_flutter/music_sdk/kg/lyric.dart';
import 'package:lx_music_flutter/music_sdk/kg/music_search.dart';
import 'package:lx_music_flutter/music_sdk/kg/song_list.dart';

// 主API类
class KgApi extends Api {
  late final Leaderboard leaderboard;
  late final SongList songList;
  late final MusicSearch musicSearch;
  late final HotSearch hotSearch;
  late final Comment comment;
  late final Album album;
  late final Lyric lyric;

  KgApi(Dio dio) {
    leaderboard = Leaderboard(dio);
    songList = SongList(dio);
    musicSearch = MusicSearch(dio);
    hotSearch = HotSearch(dio);
    comment = Comment(dio);
    album = Album(dio);
    lyric = Lyric(dio);
  }

  @override
  Future<Map<String, dynamic>> getLyric(String songInfo) {
    // 将字符串参数转换为Map<String, dynamic>
    // 这里假设songInfo是一个JSON字符串
    try {
      final songInfoMap = json.decode(songInfo) as Map<String, dynamic>;
      return lyric.getLyric(songInfoMap);
    } catch (e) {
      throw Exception('解析歌曲信息失败: $e');
    }
  }

  @override
  Future getMusicDetailPageUrl(String songInfo) {
    // TODO: implement getMusicDetailPageUrl
    throw UnimplementedError();
  }

  @override
  Future getMusicUrl(String songInfo, String type) {
    // TODO: implement getMusicUrl
    throw UnimplementedError();
  }

  @override
  Future getPic(String songInfo) {
    // TODO: implement getPic
    throw UnimplementedError();
  }
}
