import 'package:dio/dio.dart';
import 'package:lx_music_flutter/music_sdk/utils.dart';

class Comment {
  Comment(this._dio);
  final Dio _dio;

  CancelToken? _commentCancelToken;
  CancelToken? _hotCommentCancelToken;
  CancelToken? _replyCancelToken;

  Future<Map<String, dynamic>> getComment(Map<String, dynamic> songInfo,
      [int page = 1, int limit = 20]) async {
    _commentCancelToken?.cancel();
    try {
      final hash = songInfo['hash'];
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final params =
          'dfid=0&mid=16249512204336365674023395779019&clienttime=$timestamp&uuid=0&extdata=$hash&appid=1005&code=fc4be23b4e972707f36b8a828a93ba8a&schash=$hash&clientver=11409&p=$page&clienttoken=&pagesize=$limit&ver=10&kugouid=0';
      final signature = Utils.signatureParams(params);
      final url =
          'http://m.comment.service.kugou.com/r/v1/rank/newest?$params&signature=$signature';
      _commentCancelToken = CancelToken();
      final response = await _dio.get(
        url,
        cancelToken: _commentCancelToken,
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/107.0.0.0 Safari/537.36 Edg/107.0.1418.24',
          },
        ),
      );

      final body = response.data;
      if (response.statusCode != 200 || body['err_code'] != 0) {
        throw Exception('获取评论失败');
      }
      final total = body['count'] ?? 0;
      final commentList = body['list'] ?? [];
      return {
        'source': 'kg',
        'comments': filterComment(commentList),
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        rethrow;
      }
      throw Exception('获取评论失败: $e');
    }
  }

  Future<Map<String, dynamic>> getHotComment(Map<String, dynamic> songInfo,
      [int page = 1, int limit = 20]) async {
    _hotCommentCancelToken?.cancel();
    try {
      final hash = songInfo['hash'];
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      final params =
          'dfid=0&mid=16249512204336365674023395779019&clienttime=$timestamp&uuid=0&extdata=$hash&appid=1005&code=fc4be23b4e972707f36b8a828a93ba8a&schash=$hash&clientver=11409&p=$page&clienttoken=&pagesize=$limit&ver=10&kugouid=0';
      final signature = Utils.signatureParams(params);
      final url =
          'http://m.comment.service.kugou.com/r/v1/rank/topliked?$params&signature=$signature';
      _hotCommentCancelToken = CancelToken();
      final response = await _dio.get(
        url,
        cancelToken: _hotCommentCancelToken,
        options: Options(
          headers: {
            'User-Agent':
                'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/107.0.0.0 Safari/537.36 Edg/107.0.1418.24',
          },
        ),
      );
      final body = response.data;
      if (response.statusCode != 200 || body['err_code'] != 0) {
        throw Exception('获取热门评论失败');
      }
      final total = body['count'] ?? 0;
      final commentList = body['list'] ?? [];
      return {
        'source': 'kg',
        'comments': filterComment(commentList),
        'total': total,
        'page': page,
        'limit': limit,
        'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
      };
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        rethrow;
      }
      throw Exception('获取热门评论失败: $e');
    }
  }

  Future<Map<String, dynamic>> getReplyComment(
      Map<String, dynamic> songInfo, String replyId,
      [int page = 1, int limit = 100]) async {
    _replyCancelToken?.cancel();
    try {
      final songmid = songInfo['songmid'];
      final audioId = songInfo['audioId'];
      String fixedSongmid =
          songmid.length == 32 ? audioId.split('_')[0] : songmid;
      final url =
          'http://comment.service.kugou.com/index.php?r=commentsv2/getReplyWithLike&code=fc4be23b4e972707f36b8a828a93ba8a&p=$page&pagesize=$limit&ver=1.01&clientver=8373&kugouid=687373022&need_show_image=1&appid=1001&childrenid=$fixedSongmid&tid=$replyId';
      _replyCancelToken = CancelToken();
      final response = await _dio.get(
        url,
        cancelToken: _replyCancelToken,
        options: Options(
          headers: {
            'User-Agent': 'Android712-AndroidPhone-8983-18-0-COMMENT-wifi',
          },
        ),
      );
      final body = response.data;
      if (response.statusCode != 200 || body['err_code'] != 0) {
        throw Exception('获取回复评论失败');
      }
      final commentList = body['list'] ?? [];
      return {
        'source': 'kg',
        'comments': filterComment(commentList),
      };
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        rethrow;
      }
      throw Exception('获取回复评论失败: $e');
    }
  }

  String replaceAt(String raw, List<dynamic> atList) {
    String result = raw;
    for (var atobj in atList) {
      if (atobj is Map) {
        final atId = atobj['id'];
        final atName = atobj['name'];
        result = result.replaceAll('[\$at=${atId}]', '@${atName} ');
      }
    }
    return result;
  }

  List<Map<String, dynamic>> filterComment(List<dynamic> rawList) {
    return rawList.map((item) {
      if (item is! Map) return <String, dynamic>{};
      final data = <String, dynamic>{
        'id': item['id'],
        'text': Utils.decodeName(item['atlist'] != null
            ? replaceAt(item['content'] ?? '', item['atlist'])
            : item['content'] ?? ''),
        'images': item['images'] != null
            ? (item['images'] as List).map((i) => i['url']).toList()
            : [],
        'location': item['location'],
        'time': item['addtime'],
        'timeStr': DateTime.fromMillisecondsSinceEpoch(item['addtime'] * 1000)
            .millisecondsSinceEpoch,
        'userName': item['user_name'],
        'avatar': item['user_pic'],
        'userId': item['user_id'],
        'likedCount': item['like']['likenum'],
        'replyNum': item['reply_num'],
        'reply': [],
      };

      // 处理父评论
      if (item['pcontent'] != null) {
        return <String, dynamic>{
          'id': item['id'],
          'text': Utils.decodeName(item['pcontent']),
          'time': null,
          'userName': item['puser'],
          'avatar': null,
          'userId': item['puser_id'],
          'likedCount': null,
          'replyNum': null,
          'reply': [data],
        };
      }

      return data;
    }).toList();
  }
}
