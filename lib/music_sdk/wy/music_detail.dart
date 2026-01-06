import 'dart:convert';
import 'package:dio/dio.dart';
import 'utils/crypto.dart';

/// 格式化播放时间
String formatPlayTime(int seconds) {
  int m = (seconds / 60).floor();
  int s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

/// 格式化文件大小
String sizeFormate(int size) {
  if (size < 1024) {
    return '$size B';
  } else if (size < 1024 * 1024) {
    return '${(size / 1024).toStringAsFixed(2)} KB';
  } else if (size < 1024 * 1024 * 1024) {
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  } else {
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

/// 音乐详情API
class MusicDetail {
  /// 获取歌手名称
  static String getSinger(List<dynamic>? singers) {
    if (singers == null || singers.isEmpty) return '';
    List<String> singerNames = [];
    for (var singer in singers) {
      if (singer['name'] != null) {
        singerNames.add(singer['name']);
      }
    }
    return singerNames.join('、');
  }

  /// 过滤音乐列表
  static List<Map<String, dynamic>> filterList(
      {required List<dynamic> songs, required List<dynamic> privileges}) {
    List<Map<String, dynamic>> list = [];

    for (int index = 0; index < songs.length; index++) {
      final item = songs[index];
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
        size = item['hr'] != null ? sizeFormate(item['hr']['size']) : null;
        types.add({'type': 'flac24bit', 'size': size});
        _types['flac24bit'] = {'size': size};
      }

      // 根据最大码率处理不同音质
      switch (privilege['maxbr']) {
        case 999000:
          size = item['sq'] != null ? sizeFormate(item['sq']['size']) : null;
          types.add({'type': 'flac', 'size': size});
          _types['flac'] = {'size': size};
        case 320000:
          size = item['h'] != null ? sizeFormate(item['h']['size']) : null;
          types.add({'type': '320k', 'size': size});
          _types['320k'] = {'size': size};
        case 192000:
        case 128000:
          size = item['l'] != null ? sizeFormate(item['l']['size']) : null;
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
          'interval': formatPlayTime((item['dt'] ?? 0) ~/ 1000),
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
          'singer': getSinger(item['ar']),
          'name': item['name'] ?? '',
          'albumName': item['al']?['name'],
          'albumId': item['al']?['id'],
          'source': 'wy',
          'interval': formatPlayTime((item['dt'] ?? 0) ~/ 1000),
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

  /// 获取音乐详情列表
  static Future<Map<String, dynamic>> getList(List<int> ids,
      {int retryNum = 0}) async {
    if (retryNum > 2) {
      throw Exception('尝试次数超过限制');
    }

    final dio = Dio();
    final options = Options(
      method: 'POST',
      headers: {
        'User-Agent':
            'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36',
        'origin': 'https://music.163.com',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    // 构建请求参数
    final c = '[' + ids.map((id) => '{"id":$id}').join(',') + ']';
    final idsStr = '[' + ids.join(',') + ']';

    final formData = await Crypto.weapi({
      'c': c,
      'ids': idsStr,
    }.toString());

    try {
      final response = await dio.post(
        'https://music.163.com/weapi/v3/song/detail',
        data: formData,
        options: options,
      );

      if (response.statusCode != 200 || response.data['code'] != 200) {
        throw Exception('获取歌曲详情失败');
      }

      return {
        'source': 'wy',
        'list': filterList(
            songs: response.data['songs'],
            privileges: response.data['privileges']),
      };
    } catch (e) {
      if (retryNum > 2) {
        rethrow;
      }
      return getList(ids, retryNum: retryNum + 1);
    }
  }
}
