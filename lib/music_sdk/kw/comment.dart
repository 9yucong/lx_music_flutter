import 'package:dio/dio.dart';
import 'dart:convert';

import 'util.dart';

class Comment {
  CancelToken? _requestToken;
  CancelToken? _requestToken2;

  Future<Map<String, dynamic>> getComment(
      Map<String, dynamic> songInfo, int page, int limit) async {
    _requestToken?.cancel();
    _requestToken = CancelToken();

    final songmid = songInfo['songmid'];
    final url =
        'http://ncomment.kuwo.cn/com.s?f=web&type=get_comment&aapiver=1&prod=kwplayer_ar_10.5.2.0&digest=15&sid=$songmid&start=${limit * (page - 1)}&msgflag=1&count=$limit&newver=3&uid=0';

    try {
      final response = await Dio().get(
        url,
        cancelToken: _requestToken,
        options: Options(
          headers: {
            'User-Agent': 'Dalvik/2.1.0 (Linux; U; Android 9;)',
          },
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('获取评论失败');
      }

      final body = response.data;
      if (body['code'] != '200') {
        throw Exception('获取评论失败');
      }

      final total = body['comments_counts'];
      return {
        'source': 'kw',
        'comments': filterComment(body['comments']),
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('请求被取消');
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getHotComment(
      Map<String, dynamic> songInfo, int page, int limit) async {
    _requestToken2?.cancel();
    _requestToken2 = CancelToken();

    final songmid = songInfo['songmid'];
    final url =
        'http://ncomment.kuwo.cn/com.s?f=web&type=get_rec_comment&aapiver=1&prod=kwplayer_ar_10.5.2.0&digest=15&sid=$songmid&start=${limit * (page - 1)}&msgflag=1&count=$limit&newver=3&uid=0';

    try {
      final response = await Dio().get(
        url,
        cancelToken: _requestToken2,
        options: Options(
          headers: {
            'User-Agent': 'Dalvik/2.1.0 (Linux; U; Android 9;)',
          },
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('获取热门评论失败');
      }

      final body = response.data;
      if (body['code'] != '200') {
        throw Exception('获取热门评论失败');
      }

      final total = body['hot_comments_counts'];
      return {
        'source': 'kw',
        'comments': filterComment(body['hot_comments']),
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('请求被取消');
      }
      rethrow;
    }
  }

  List<Map<String, dynamic>> filterComment(List<dynamic>? rawList) {
    if (rawList == null) return [];

    return rawList.map((item) {
      final Map<String, dynamic> itemMap = item as Map<String, dynamic>;

      List<dynamic>? childComments = itemMap['child_comments'];
      List<Map<String, dynamic>>? replies;

      if (childComments != null) {
        replies = childComments.map((i) {
          final Map<String, dynamic> iMap = i as Map<String, dynamic>;

          List<dynamic>? mpic = iMap['mpic'];
          List<String> images = [];
          if (mpic != null && mpic.isNotEmpty) {
            images.add(mpic[0]);
          }

          return {
            'id': iMap['id'],
            'text': iMap['msg'],
            'time': iMap['time'],
            'timeStr': dateFormat2(int.tryParse(iMap['time'].toString()) ?? 0),
            'userName': iMap['u_name'],
            'avatar': iMap['u_pic'],
            'userId': iMap['u_id'],
            'likedCount': iMap['like_num'],
            'images': images,
          };
        }).toList();
      } else {
        replies = [];
      }

      List<dynamic>? mpic = itemMap['mpic'];
      List<String> images = [];
      if (mpic != null && mpic.isNotEmpty) {
        images.add(Uri.decodeComponent(mpic[0]));
      }

      return {
        'id': itemMap['id'],
        'text': itemMap['msg'],
        'time': itemMap['time'],
        'timeStr': dateFormat2(int.tryParse(itemMap['time'].toString()) ?? 0),
        'userName': itemMap['u_name'],
        'avatar': itemMap['u_pic'],
        'userId': itemMap['u_id'],
        'likedCount': itemMap['like_num'],
        'images': images,
        'reply': replies,
      };
    }).toList();
  }
}
