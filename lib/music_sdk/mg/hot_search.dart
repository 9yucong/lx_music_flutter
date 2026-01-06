import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

class HotSearch {
  final Dio _dio;
  HotSearch(this._dio);

  Future<Map<String, dynamic>> getList({int retryNum = 0}) async {
    try {
      final response = await _dio.get(
        'http://jadeite.migu.cn:7090/music_search/v3/search/hotword',
      );
      final data = response.data;
      if (response.statusCode != 200 || data['code'] != '000000') {
        throw Exception('获取热搜词失败');
      }
      final hotwords = data['data']['hotwords'][0]['hotwordList'] as List;
      return {
        'source': 'mg',
        'list': filterList(hotwords),
      };
    } catch (e) {
      throw Exception('获取热搜词失败');
    }
  }

  static List<String> filterList(List<dynamic> rawList) {
    return rawList
        .where((item) => item['resourceType'] == 'song')
        .map((item) => item['word'].toString())
        .toList();
  }
}
