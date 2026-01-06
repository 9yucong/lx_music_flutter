import 'dart:convert';
import 'dart:io';
import 'utils/crypto.dart';

/// 评论API类
class Comment {
  static final Comment _instance = Comment._internal();
  factory Comment() => _instance;
  Comment._internal();

  HttpClient? _requestObj;
  HttpClient? _requestObj2;

  /// 表情映射表
  static final List<List<String>> emojis = [
    ['大笑', '😃'],
    ['可爱', '😊'],
    ['憨笑', '☺️'],
    ['色', '😍'],
    ['亲亲', '😙'],
    ['惊恐', '😱'],
    ['流泪', '😭'],
    ['亲', '😚'],
    ['呆', '😳'],
    ['哀伤', '😔'],
    ['呲牙', '😁'],
    ['吐舌', '😝'],
    ['撇嘴', '😒'],
    ['怒', '😡'],
    ['奸笑', '😏'],
    ['汗', '😓'],
    ['痛苦', '😖'],
    ['惶恐', '😰'],
    ['生病', '😨'],
    ['口罩', '😷'],
    ['大哭', '😂'],
    ['晕', '😵'],
    ['发怒', '👿'],
    ['开心', '😄'],
    ['鬼脸', '😜'],
    ['皱眉', '😞'],
    ['流感', '😢'],
    ['爱心', '❤️'],
    ['心碎', '💔'],
    ['钟情', '💘'],
    ['星星', '⭐️'],
    ['生气', '💢'],
    ['便便', '💩'],
    ['强', '👍'],
    ['弱', '👎'],
    ['拜', '🙏'],
    ['牵手', '👫'],
    ['跳舞', '👯‍♀️'],
    ['禁止', '🙅‍♀️'],
    ['这边', '💁‍♀️'],
    ['爱意', '💏'],
    ['示爱', '👩‍❤️‍👨'],
    ['嘴唇', '👄'],
    ['狗', '🐶'],
    ['猫', '🐱'],
    ['猪', '🐷'],
    ['兔子', '🐰'],
    ['小鸡', '🐤'],
    ['公鸡', '🐔'],
    ['幽灵', '👻'],
    ['圣诞', '🎅'],
    ['外星', '👽'],
    ['钻石', '💎'],
    ['礼物', '🎁'],
    ['男孩', '👦'],
    ['女孩', '👧'],
    ['蛋糕', '🎂'],
    ['18', '🔞'],
    ['圈', '⭕'],
    ['叉', '❌'],
  ];

  /// 应用表情映射
  static String applyEmoji(String text) {
    var result = text;
    for (final e in emojis) {
      result = result.replaceAll('[${e[0]}]', e[1]);
    }
    return result;
  }

  /// 游标工具类
  static final cursorTools = _CursorTools();

  /// 获取评论
  Future<Map<String, dynamic>> getComment(Map<String, dynamic> songInfo,
      {int page = 1, int limit = 20}) async {
    final songmid = songInfo['songmid'] as String;
    final id = 'R_SO_4_$songmid';

    final cursorInfo = cursorTools.getCursor(songmid, page, limit);

    final response = await _makeRequest(
      'https://music.163.com/weapi/comment/resource/comments/get',
      {
        'cursor': cursorInfo['cursor'],
        'offset': cursorInfo['offset'],
        'orderType': cursorInfo['orderType'],
        'pageNo': page,
        'pageSize': limit,
        'rid': id,
        'threadId': id,
      },
    );

    if (response['code'] != 200) {
      throw Exception('获取评论失败');
    }

    cursorTools.setCursor(
      songmid,
      response['data']['cursor'],
      cursorInfo['orderType'],
      cursorInfo['offset'],
      page,
    );

    return {
      'source': 'wy',
      'comments': _filterComment(response['data']['comments']),
      'total': response['data']['totalCount'],
      'page': page,
      'limit': limit,
      'maxPage': (response['data']['totalCount'] / limit).ceil() == 0
          ? 1
          : (response['data']['totalCount'] / limit).ceil(),
    };
  }

  /// 获取热门评论
  Future<Map<String, dynamic>> getHotComment(Map<String, dynamic> songInfo,
      {int page = 1, int limit = 100}) async {
    final songmid = songInfo['songmid'] as String;
    final id = 'R_SO_4_$songmid';

    final response = await _makeRequest(
      'https://music.163.com/weapi/v1/resource/hotcomments/$id',
      {
        'rid': id,
        'limit': limit,
        'offset': limit * (page - 1),
        'beforeTime': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    );

    if (response['code'] != 200) {
      throw Exception('获取热门评论失败');
    }

    final total = response['total'] ?? 0;

    return {
      'source': 'wy',
      'comments': _filterComment(response['hotComments']),
      'total': total,
      'page': page,
      'limit': limit,
      'maxPage': (total / limit).ceil() == 0 ? 1 : (total / limit).ceil(),
    };
  }

  /// 过滤评论
  List<Map<String, dynamic>> _filterComment(List<dynamic> rawList) {
    return rawList.map((item) {
      final data = {
        'id': item['commentId'],
        'text': item['content'] != null ? applyEmoji(item['content']) : '',
        'time': item['time'] ?? '',
        'timeStr': item['time'] != null ? _dateFormat2(item['time']) : '',
        'location': item['ipLocation']?['location'],
        'userName': item['user']['nickname'],
        'avatar': item['user']['avatarUrl'],
        'userId': item['user']['userId'],
        'likedCount': item['likedCount'],
        'reply': [],
      };

      final replyData =
          item['beReplied'] != null && item['beReplied'].isNotEmpty
              ? item['beReplied'][0]
              : null;

      if (replyData != null) {
        return {
          'id': item['commentId'],
          'rootId': replyData['beRepliedCommentId'],
          'text': replyData['content'] != null
              ? applyEmoji(replyData['content'])
              : '',
          'time': item['time'],
          'timeStr': null,
          'location': replyData['ipLocation']?['location'],
          'userName': replyData['user']['nickname'],
          'avatar': replyData['user']['avatarUrl'],
          'userId': replyData['user']['userId'],
          'likedCount': null,
          'reply': [data],
        };
      }

      return data;
    }).toList();
  }

  /// 日期格式化
  String _dateFormat2(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// 发起HTTP请求
  Future<Map<String, dynamic>> _makeRequest(
      String url, Map<String, dynamic> data) async {
    final client = HttpClient();
    final request = await client.postUrl(Uri.parse(url));

    // 设置请求头
    request.headers.set('User-Agent',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36');
    request.headers.set('Origin', 'https://music.163.com');
    request.headers.set('Referer', 'http://music.163.com/');

    // 设置请求体
    final encryptedData = await Crypto.weapi(json.encode(data));
    final formData =
        encryptedData.map((key, value) => MapEntry(key, value.toString()));

    final body = formData.entries
        .map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    request.write(body);

    final response = await request.close();
    final responseBody = await response.transform(utf8.decoder).join();

    return json.decode(responseBody);
  }
}

/// 游标工具类
class _CursorTools {
  final Map<String, Map<String, dynamic>> cache = {};

  Map<String, dynamic> getCursor(String id, int page, int limit) {
    var cacheData = cache[id];
    if (cacheData == null) {
      cacheData = {};
      cache[id] = cacheData;
    }

    int? orderType;
    int? cursor;
    int? offset;

    if (page == 1) {
      cacheData['page'] = 1;
      cursor = DateTime.now().millisecondsSinceEpoch;
      cacheData['cursor'] = cursor;
      cacheData['prevCursor'] = cursor;
      orderType = 1;
      offset = 0;
    } else if (cacheData['page'] != null) {
      cursor = cacheData['cursor'] as int;
      if (page > (cacheData['page'] as int)) {
        orderType = 1;
        offset = (page - (cacheData['page'] as int) - 1) * limit;
      } else if (page < (cacheData['page'] as int)) {
        orderType = 0;
        offset = ((cacheData['page'] as int) - page - 1) * limit;
      } else {
        cursor = cacheData['cursor'] = cacheData['prevCursor'] as int;
        offset = cacheData['offset'] as int;
        orderType = cacheData['orderType'] as int;
      }
    }

    return {
      'orderType': orderType,
      'cursor': cursor,
      'offset': offset,
    };
  }

  void setCursor(
      String id, dynamic cursor, int orderType, int offset, int page) {
    var cacheData = cache[id];
    if (cacheData == null) {
      cacheData = {};
      cache[id] = cacheData;
    }

    cacheData['prevCursor'] = cacheData['cursor'];
    cacheData['cursor'] = cursor;
    cacheData['orderType'] = orderType;
    cacheData['offset'] = offset;
    cacheData['page'] = page;
  }
}
