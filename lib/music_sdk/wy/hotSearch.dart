import 'dart:convert';
import 'dart:io';
import 'utils/index.dart';

/// 热搜API类
class HotSearch {
  static final HotSearch _instance = HotSearch._internal();
  factory HotSearch() => _instance;
  HotSearch._internal();

  HttpClient? _requestObj;

  /// 获取热搜列表
  Future<Map<String, dynamic>> getList({int retryNum = 0}) async {
    if (retryNum > 2) {
      throw Exception('try max num');
    }

    try {
      final response = await EapiRequest.eapiRequest('/api/search/chart/detail', {
        'id': 'HOT_SEARCH_SONG#@#',
      });

      if (response['code'] != 200) {
        throw Exception('获取热搜词失败');
      }

      return {
        'source': 'wy',
        'list': _filterList(response['data']['itemList']),
      };
    } catch (e) {
      if (retryNum < 2) {
        return getList(retryNum: retryNum + 1);
      }
      rethrow;
    }
  }

  /// 过滤热搜列表
  List<String> _filterList(List<dynamic> rawList) {
    return rawList.map((item) => item['searchWord'] as String).toList();
  }
}