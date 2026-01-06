import 'dart:convert';
import 'package:dio/dio.dart';
import 'utils/crypto.dart';
import '../utils.dart';

/// 搜索建议API
class TipSearch {
  static final Dio _dio = Dio();
  static CancelToken? _cancelToken;

  /// 取消搜索建议请求
  static void cancelTipSearch() {
    if (_cancelToken != null) {
      _cancelToken!.cancel();
      _cancelToken = null;
    }
  }

  /// 通过歌曲进行搜索建议
  static Future<List<dynamic>> tipSearchBySong(String str) async {
    cancelTipSearch();
    _cancelToken = CancelToken();

    final options = Options(
      method: 'POST',
      headers: {
        'referer': 'https://music.163.com/',
        'origin': 'https://music.163.com/',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );

    final formData = await Crypto.weapi({
      's': str,
    }.toString());

    try {
      final response = await _dio.post(
        'https://music.163.com/weapi/search/suggest/web',
        data: formData,
        options: options,
        cancelToken: _cancelToken,
      );

      if (response.statusCode != 200 || response.data['code'] != 200) {
        throw Exception('请求失败');
      }

      return response.data['result']['songs'] as List;
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) {
        // 请求被取消
        return [];
      }
      throw Exception('搜索建议请求失败: $e');
    } finally {
      _cancelToken = null;
    }
  }

  /// 处理搜索结果
  static List<String> handleResult(List<dynamic> rawData) {
    return rawData.map((info) {
      final name = info['name'] ?? '';
      final artists = info['artists'] ?? [];
      final singerName = Utils.formatSingerName(artists, nameKey: 'name');
      return '$name - $singerName';
    }).toList();
  }

  /// 执行搜索建议
  static Future<List<String>> search(String str) async {
    try {
      final result = await tipSearchBySong(str);
      return handleResult(result);
    } catch (e) {
      throw Exception('搜索建议失败: $e');
    }
  }
}
