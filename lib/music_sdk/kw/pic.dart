import 'package:dio/dio.dart';
import 'util.dart';

class Pic {
  static Future<String?> getPic(Map<String, dynamic> songInfo) async {
    final songmid = songInfo['songmid'];
    
    try {
      final response = await Dio().get(
        'http://artistpicserver.kuwo.cn/pic.web?corp=kuwo&type=rid_pic&pictype=500&size=500&rid=$songmid',
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      
      if (response.statusCode == 200) {
        final body = response.data;
        if (body.startsWith('http')) {
          return body;
        }
      }
      return null;
    } catch (e) {
      print('获取图片失败: $e');
      return null;
    }
  }
}