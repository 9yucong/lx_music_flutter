import 'package:dio/dio.dart';

/// 排行榜管理类
class Leaderboard {
  final Dio _dio;
  Leaderboard(this._dio);

  final limit = 200;

  /// 排行榜列表
  List<Map<String, dynamic>> list = [
    {
      'id': 'mgyyb',
      'name': '音乐榜',
      'bangid': '27553319',
    },
    {
      'id': 'mgysb',
      'name': '影视榜',
      'bangid': '23603721',
    },
    {
      'id': 'mghybnd',
      'name': '华语内地榜',
      'bangid': '23603926',
    },
    {
      'id': 'mghyjqbgt',
      'name': '华语港台榜',
      'bangid': '23603954',
    },
    {
      'id': 'mgomb',
      'name': '欧美榜',
      'bangid': '23603974',
    },
    {
      'id': 'mgrhb',
      'name': '日韩榜',
      'bangid': '23603982',
    },
    {
      'id': 'mgwlb',
      'name': '网络榜',
      'bangid': '23604058',
    },
    {
      'id': 'mgclb',
      'name': '彩铃榜',
      'bangid': '23604023',
    },
    {
      'id': 'mgktvb',
      'name': 'KTV榜',
      'bangid': '23604040',
    },
    {
      'id': 'mgrcb',
      'name': '原创榜',
      'bangid': '23604032',
    },
  ];

  /// 预定义排行榜列表
  final List<Map<String, dynamic>> boardList = [
    {
      'id': 'mg__27553319',
      'name': '新歌榜',
      'bangid': '27553319',
      'source': 'mg',
    },
    {
      'id': 'mg__27186466',
      'name': '热歌榜',
      'bangid': '27186466',
      'source': 'mg',
    },
    {
      'id': 'mg__27553408',
      'name': '原创榜',
      'bangid': '27553408',
      'source': 'mg',
    },
    {
      'id': 'mg__75959118',
      'name': '音乐风向榜',
      'bangid': '75959118',
      'source': 'mg',
    },
    {
      'id': 'mg__76557036',
      'name': '彩铃分贝榜',
      'bangid': '76557036',
      'source': 'mg',
    },
    {
      'id': 'mg__76557745',
      'name': '会员臻爱榜',
      'bangid': '76557745',
      'source': 'mg',
    },
    {
      'id': 'mg__23189800',
      'name': '港台榜',
      'bangid': '23189800',
      'source': 'mg',
    },
    {
      'id': 'mg__23189399',
      'name': '内地榜',
      'bangid': '23189399',
      'source': 'mg',
    },
    {
      'id': 'mg__19190036',
      'name': '欧美榜',
      'bangid': '19190036',
      'source': 'mg',
    },
    {
      'id': 'mg__83176390',
      'name': '国风金曲榜',
      'bangid': '83176390',
      'source': 'mg',
    },
  ];

  /// 构建URL
  String getUrl(String id, int page) {
    return 'https://app.c.nf.migu.cn/MIGUM2.0/v1.0/content/querycontentbyId.do?'
        'columnId=$id&needAll=0';
  }

  /// 成功代码
  static const String successCode = '000000';

  /// 获取排行榜数据
  Future<Map<String, dynamic>> getBoardsData() async {
    const url = 'https://app.c.nf.migu.cn/pc/bmw/rank/rank-index/v1.0';
    final response = await _dio.get(
      url,
      options: Options(
        headers: {
          'Referer': 'https://app.c.nf.migu.cn/',
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 5.1.1; Nexus 6 Build/LYZ28E) '
                  'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/59.0.3071.115 '
                  'Mobile Safari/537.36',
          'channel': '0146921',
        },
      ),
    );
    return response.data;
  }

  /// 获取所有排行榜
  Future<Map<String, dynamic>> getBoards() async {
    try {
      // 使用预定义的排行榜列表而不是从API获取
      list = boardList;
      return {
        'list': boardList,
        'source': 'mg',
      };
    } catch (error) {
      throw Exception('获取排行榜失败');
    }
  }

  /// 获取排行榜列表
  Future<Map<String, dynamic>> getList(String bangid, int page) async {
    try {
      final response = await _dio.get(
        getUrl(bangid, page),
        options: Options(
          headers: {
            'Referer': 'https://app.c.nf.migu.cn/',
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 5.1.1; Nexus 6 Build/LYZ28E) '
                    'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/59.0.3071.115 '
                    'Mobile Safari/537.36',
            'channel': '0146921',
          },
        ),
      );

      final data = response.data;
      if (response.statusCode != 200 || data['code'] != successCode) {
        throw Exception('获取排行榜列表失败');
      }
      final contents = data['columnInfo']['contents'] as List<dynamic>;
      final list = contents.map((item) => item['objectInfo']).toList();
      return {
        'total': list.length,
        'list': list,
        'limit': limit,
        'page': page,
        'source': 'mg',
      };
    } catch (error) {
      throw Exception('获取排行榜列表失败');
    }
  }

  /// 获取详情页面URL
  String? getDetailPageUrl(dynamic id) {
    String idStr = id.toString();
    if (idStr.startsWith('mg__')) {
      idStr = idStr.replaceFirst('mg__', '');
    }
    for (final item in boardList) {
      if (item['bangid'].toString() == idStr) {
        return 'https://music.migu.cn/v3/music/top/${item['webId'] ?? item['id']}';
      }
    }
    return null;
  }
}
