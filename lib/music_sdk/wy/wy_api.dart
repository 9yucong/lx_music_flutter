import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/api.dart';
import 'package:lx_music_flutter/music_sdk/wy/model/wy_search_response_entity.dart';
import 'music_info.dart';
import 'lyric.dart';
import 'utils/crypto.dart';
import 'utils/index.dart';

class WyApi extends Api {
  final Dio _dio = Dio();

  @override
  Future<String> getMusicUrl(String songMid, String type) async {
    Response response =
        await _dio.get('http://ts.tempmusics.tk/url/wy/$songMid/$type',
            options: Options(headers: {
              'Accept': 'application/json',
              'User-Agent': 'lx-music mobile request',
            }));
    return response.toString();
  }

  @override
  Future<String> getMusicDetailPageUrl(String songInfo) async {
    return 'https://music.163.com/song?id=$songInfo';
  }

  @override
  Future<Map<String, String>> getLyric(String songMid) async {
    try {
      final lyricData = await Lyric.getLyric(songMid);
      return {
        'lyric': lyricData['lyric'] ?? '',
        'tlyric': lyricData['tlyric'] ?? '',
      };
    } catch (e) {
      return {};
    }
  }

  @override
  Future<String> getPic(String songMid) async {
    try {
      final musicInfo = await MusicInfo.getInfo(int.parse(songMid));
      return musicInfo['al']?['picUrl'] ?? '';
    } catch (e) {
      return '';
    }
  }

  Future<List<WySearchResponseResultSongs>?> searchMusic(String key,
      {int type = 1, int limit = 20, int page = 1}) async {
    try {
      final formObject = {
        's': key,
        'type': type,
        'limit': limit,
        'total': page == 1,
        'offset': limit * (page - 1)
      };

      final map = <String, dynamic>{};
      map['params'] =
          Crypto.eapi('/api/cloudsearch/pc', json.encode(formObject));

      Response response =
          await _dio.post('http://interface.music.163.com/eapi/batch',
              options: Options(headers: {
                "Accept": "application/json",
                "Content-type": "application/x-www-form-urlencoded",
                "User-Agent":
                    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36",
                "origin": "https://music.163.com",
                "family": 4,
              }),
              data: map);

      return WySearchResponseEntity.fromJson(response.data).result?.songs;
    } catch (e) {
      return null;
    }
  }
}
