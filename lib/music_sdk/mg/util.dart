import 'dart:convert';
import 'dart:io';

/// HTTP请求处理类
class HttpRequest {
  /// 创建适用于MG的HTTP请求
  /// [url] 请求地址
  /// [options] 请求选项
  /// [retryNum] 重试次数，默认为0
  static Future<dynamic> createHttpFetch(
    String url,
    Map<String, dynamic>? options, {
    int retryNum = 0,
  }) async {
    if (retryNum > 2) {
      throw Exception('try max num');
    }

    try {
      final result = await _httpFetch(url, options);
      return _processResponse(result, retryNum);
    } catch (err) {
      print(err);
      return createHttpFetch(url, options, retryNum: retryNum + 1);
    }
  }

  /// 处理HTTP响应
  static dynamic _processResponse(dynamic result, int retryNum) {
    final statusCode = result['statusCode'] as int?;
    if (statusCode != 200) {
      return createHttpFetch(
        result['url'],
        result['options'],
        retryNum: retryNum + 1,
      );
    }

    final body = result['body'];
    final code = _getResponseCode(body);
    
    if (code != '000000') {
      return createHttpFetch(
        result['url'],
        result['options'],
        retryNum: retryNum + 1,
      );
    }

    if (body['data'] != null) {
      return body['data'];
    }
    
    return body;
  }

  /// 获取响应代码
  static String? _getResponseCode(Map<String, dynamic> body) {
    if (body['code'] != null) {
      return body['code'].toString();
    } else if (body['returnCode'] != null) {
      return body['returnCode'].toString();
    } else if (body['code'] != null) {
      return body['code'].toString();
    }
    return null;
  }

  /// 模拟HTTP请求
  /// 这是一个简化的实现，实际项目中应该使用真实的HTTP客户端
  static Future<Map<String, dynamic>> _httpFetch(
    String url,
    Map<String, dynamic>? options,
  ) async {
    // 这里应该实现真实的HTTP请求逻辑
    // 为了演示目的，返回一个模拟响应
    return {
      'statusCode': 200,
      'body': {
        'code': '000000',
        'data': {'message': 'success'},
      },
      'url': url,
      'options': options,
    };
  }
}