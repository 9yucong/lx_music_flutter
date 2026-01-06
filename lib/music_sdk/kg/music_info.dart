import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class MusicInfo {
  MusicInfo(this._dio);
  final Dio _dio;

  List<Map<String, dynamic>> createGetMusicInfosTask(List<dynamic> hashs) {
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
          'album_info,author_name,audio_info,ori_audio_name,base,songname,classification',
    };

    final list = hashs;
    final tasks = <Map<String, dynamic>>[];
    var remainingList = List<Map<String, dynamic>>.from(list);
    while (remainingList.isNotEmpty) {
      final chunk = remainingList.take(100).toList();
      tasks.add({
        ...data,
        'data': chunk,
      });
      remainingList = remainingList.skip(100).toList();
    }
    return tasks;
  }

  Future<List<Map<String, dynamic>>> fetchMusicInfos(
      List<Map<String, dynamic>> tasks) async {
    const url = 'http://gateway.kugou.com/v3/album_audio/audio';
    final results = <Map<String, dynamic>>[];

    for (final task in tasks) {
      try {
        final response = await _dio.post(
          url,
          data: task,
          options: Options(
            method: 'POST',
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
        );
        final data = response.data;
        final taskResults = data
            .map<Map<String, dynamic>>(
                (item) => item[0] as Map<String, dynamic>)
            .toList();
        results.addAll(taskResults);
      } catch (e) {
        throw Exception('请求失败: $e');
      }
    }
    return results;
  }

  List<Map<String, dynamic>> filterMusicInfoList(List<dynamic> rawList) {
    final ids = <String>{};
    final list = <Map<String, dynamic>>[];

    for (var item in rawList) {
      if (item == null) continue;
      final audioInfo = item['audio_info'];
      final audioId = audioInfo['audio_id'].toString();
      if (ids.contains(audioId)) continue;
      ids.add(audioId);
      final types = <Map<String, dynamic>>[];
      final typesMap = <String, Map<String, dynamic>>{};
      if (audioInfo['filesize'] != '0') {
        final size = Utils.sizeFormate(int.parse(audioInfo['filesize']));
        types.add({
          'type': '128k',
          'size': size,
          'hash': audioInfo['hash'],
        });
        typesMap['128k'] = {
          'size': size,
          'hash': audioInfo['hash'],
        };
      }

      if (audioInfo['filesize_320'] != '0') {
        final size = Utils.sizeFormate(int.parse(audioInfo['filesize_320']));
        types.add({
          'type': '320k',
          'size': size,
          'hash': audioInfo['hash_320'],
        });
        typesMap['320k'] = {
          'size': size,
          'hash': audioInfo['hash_320'],
        };
      }

      if (audioInfo['filesize_flac'] != '0') {
        final size = Utils.sizeFormate(int.parse(audioInfo['filesize_flac']));
        types.add({
          'type': 'flac',
          'size': size,
          'hash': audioInfo['hash_flac'],
        });
        typesMap['flac'] = {
          'size': size,
          'hash': audioInfo['hash_flac'],
        };
      }

      if (audioInfo['filesize_high'] != '0') {
        final size = Utils.sizeFormate(int.parse(audioInfo['filesize_high']));
        types.add({
          'type': 'flac24bit',
          'size': size,
          'hash': audioInfo['hash_high'],
        });
        typesMap['flac24bit'] = {
          'size': size,
          'hash': audioInfo['hash_high'],
        };
      }

      list.add({
        'singer': Utils.decodeName(item['author_name']),
        'name': Utils.decodeName(item['songname']),
        'albumName': Utils.decodeName(item['album_info']['album_name']),
        'albumId': item['album_info']['album_id'],
        'songmid': audioInfo['audio_id'],
        'source': 'kg',
        'interval': Utils.formatPlayTime(
            (int.parse(audioInfo['timelength']) / 1000) as int),
        'img': null,
        'lrc': null,
        'hash': audioInfo['hash'],
        'otherSource': null,
        'types': types,
        '_types': typesMap,
        'typeUrl': {},
      });
    }

    return list;
  }

  Future<List<Map<String, dynamic>>> getMusicInfos(
      List<Map<String, dynamic>> hashs) async {
    final tasks = createGetMusicInfosTask(hashs);
    final data = await fetchMusicInfos(tasks);
    return filterMusicInfoList(data);
  }

  Future<Map<String, dynamic>> getMusicInfoRaw(String hash) async {
    final tasks = createGetMusicInfosTask([
      {'hash': hash}
    ]);
    final data = await fetchMusicInfos(tasks);
    return data.first;
  }

  Future<Map<String, dynamic>> getMusicInfo(String hash) async {
    final results = await getMusicInfos([
      {'hash': hash}
    ]);
    return results.first;
  }

  Future<List<Map<String, dynamic>>> getMusicInfosByList(
      List<dynamic> list) async {
    final hashList = list
        .map<Map<String, dynamic>>((item) => {'hash': item['hash']})
        .toList();
    return getMusicInfos(hashList);
  }
}
