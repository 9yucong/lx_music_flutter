import 'dart:convert';
import 'dart:io';
import 'crypto.dart';

/// EAPI请求工具类
class EapiRequest {
  /// 执行eapi请求
  static Future<Map<String, dynamic>> eapiRequest(
      String url, Map<String, dynamic> data) async {
    final client = HttpClient();
    final request = await client
        .postUrl(Uri.parse('http://interface.music.163.com/eapi/batch'));

    // 设置请求头
    request.headers.set('User-Agent',
        'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/60.0.3112.90 Safari/537.36');
    request.headers.set('Origin', 'https://music.163.com');

    // 编码请求参数
    final encodedData = Crypto.eapi(url, data.toString());

    // 设置表单数据
    request.headers.set('Content-Type', 'application/x-www-form-urlencoded');
    request.write(Uri.encodeQueryComponent('params') +
        '=' +
        Uri.encodeQueryComponent(encodedData['params'] ?? ''));

    try {
      final response = await request.close();
      final responseBody = await response.transform(utf8.decoder).join();

      return json.decode(responseBody);
    } catch (e) {
      throw Exception('EAPI请求失败: $e');
    }
  }
}
