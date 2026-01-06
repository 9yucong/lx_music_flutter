import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// 评论管理类
class Comment {
  Comment(this._dio);
  final Dio _dio;

  Map<String, String> lastCommentIds = {};

  /// 获取评论
  /// [musicInfo] 音乐信息
  /// [page] 页码，默认1
  /// [limit] 每页数量，默认20
  Future<Map<String, dynamic>> getComment(
    Map<String, dynamic> musicInfo, {
    int page = 1,
    int limit = 20,
  }) async {
    if (musicInfo['songId'] == null) {
      final id = await _getSongId(musicInfo);
      if (id == null) {
        throw Exception('获取评论失败');
      }
      musicInfo['songId'] = id;
    }

    if (page == 1) {
      lastCommentIds.clear();
    }

    final lastCommentId = lastCommentIds['$page'] ?? '';

    if (lastCommentId.isEmpty && page > 1) {
      throw Exception('获取评论失败');
    }

    const url = 'https://app.c.nf.migu.cn/MIGUM3.0/user/comment/stack/v1.0';
    final queryParams = {
      'pageSize': '$limit',
      'queryType': '1',
      'resourceId': musicInfo['songId'],
      'resourceType': '2',
      'commentId': lastCommentId,
    };

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        url,
        queryParameters: queryParams,
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 13_2_3 like Mac OS X) '
                    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.0.3 '
                    'Mobile/15E148 Safari/604.1',
          },
        ),
      );
      final body = response.data!;
      if (body['code'] != '000000') {
        throw Exception('获取评论失败');
      }
      final total = int.parse(body['data']['commentNums']);
      final list = _filterComment(body['data']['comments']);
      final nextPageCommentId = list.isNotEmpty ? list.last['id'] : '';
      lastCommentIds['${page + 1}'] = nextPageCommentId;
      return {
        'source': 'mg',
        'comments': list,
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } on DioException catch (e) {
      throw Exception('获取评论失败: ${e.message}');
    }
  }

  /// 获取热门评论
  /// [musicInfo] 音乐信息
  /// [page] 页码，默认1
  /// [limit] 每页数量，默认20
  Future<Map<String, dynamic>> getHotComment(
    Map<String, dynamic> musicInfo, {
    int page = 1,
    int limit = 20,
  }) async {
    if (musicInfo['songId'] == null) {
      final id = await _getSongId(musicInfo);
      if (id == null) {
        throw Exception('获取评论失败');
      }
      musicInfo['songId'] = id;
    }
    const url = 'https://app.c.nf.migu.cn/MIGUM3.0/user/comment/stack/v1.0';
    final queryParams = {
      'pageSize': '$limit',
      'queryType': '2',
      'resourceId': musicInfo['songId'],
      'resourceType': '2',
      'hotCommentStart': '${(page - 1) * limit}',
    };
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        url,
        queryParameters: queryParams,
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 13_2_3 like Mac OS X) '
                    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.0.3 '
                    'Mobile/15E148 Safari/604.1',
          },
        ),
      );
      final body = response.data!;
      if (body['code'] != '000000') {
        throw Exception('获取热门评论失败');
      }
      final total = int.parse(body['data']['cfgHotCount']);
      return {
        'source': 'mg',
        'comments': _filterComment(body['data']['hotComments']),
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } on DioException catch (e) {
      throw Exception('获取热门评论失败: ${e.message}');
    }
  }

  /// 获取回复评论
  /// [musicInfo] 音乐信息
  /// [replyId] 回复ID
  /// [page] 页码，默认1
  /// [limit] 每页数量，默认10
  Future<Map<String, dynamic>> getReplyComment(
    Map<String, dynamic> musicInfo,
    String replyId, {
    int page = 1,
    int limit = 10,
  }) async {
    const url = 'https://app.c.nf.migu.cn/MIGUM3.0/user/comment/stack/v1.0';
    final queryParams = {
      'pageSize': '$limit',
      'queryType': '2',
      'resourceId': musicInfo['songId'],
      'resourceType': '2',
      'start': '${(page - 1) * limit}',
    };
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        url,
        queryParameters: queryParams,
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (iPhone; CPU iPhone OS 13_2_3 like Mac OS X) '
                    'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/13.0.3 '
                    'Mobile/15E148 Safari/604.1',
          },
        ),
      );
      final body = response.data!;
      if (body['code'] != '000000') {
        throw Exception('获取回复评论失败');
      }
      final total = int.parse(body['data']['replyTotalCount']);
      return {
        'source': 'mg',
        'comments':
            _filterComment(body['data']['mainCommentItem']['replyComments']),
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } on DioException catch (e) {
      throw Exception('获取回复评论失败: ${e.message}');
    }
  }

  /// 过滤评论数据
  List<Map<String, dynamic>> _filterComment(List<dynamic> rawList) {
    return rawList.map((item) {
      final replies = (item['replyComments'] as List<dynamic>?)
              ?.map((c) => _createReplyItem(c))
              .toList() ??
          [];

      return {
        'id': item['commentId'],
        'text': item['commentInfo'],
        'time': item['commentTime'],
        'timeStr': _dateFormat2(item['commentTime']),
        'userName': item['user']['nickName'],
        'avatar': item['user']['middleIcon'] ??
            item['user']['bigIcon'] ??
            item['user']['smallIcon'],
        'userId': item['user']['userId'],
        'likedCount': item['opNumItem']['thumbNum'],
        'replyNum': item['replyTotalCount'],
        'reply': replies,
      };
    }).toList();
  }

  /// 创建回复项
  Map<String, dynamic> _createReplyItem(dynamic c) {
    return {
      'id': c['replyId'],
      'text': c['replyInfo'],
      'time': c['replyTime'],
      'timeStr': _dateFormat2(c['replyTime']),
      'userName': c['user']['nickName'],
      'avatar': c['user']['middleIcon'] ??
          c['user']['bigIcon'] ??
          c['user']['smallIcon'],
      'userId': c['user']['userId'],
      'likedCount': null,
      'replyNum': null,
    };
  }

  /// 日期格式化
  String _dateFormat2(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) {
      return '刚刚';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}分钟前';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}小时前';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}天前';
    } else if (diff.inDays < 30) {
      return '${(diff.inDays / 7).floor()}周前';
    } else if (diff.inDays < 365) {
      return '${(diff.inDays / 30).floor()}个月前';
    } else {
      return '${(diff.inDays / 365).floor()}年前';
    }
  }

  /// 获取歌曲ID
  Future<String?> _getSongId(Map<String, dynamic> musicInfo) async {
    if (musicInfo['songmid'] != musicInfo['copyrightId']) {
      return musicInfo['songmid'];
    }
    // 这里需要实现从musicInfo获取歌曲ID的逻辑
    // 可以调用music_info.dart中的getMusicInfo方法
    return musicInfo['songmid'];
  }
}
