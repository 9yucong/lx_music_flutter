import 'package:dio/dio.dart';

class TipSearch {
  final RegExp relWord = RegExp(r'RELWORD=(.+)');
  CancelToken? _requestToken;

  Future<List<String>> tipSearchBySong(String str) async {
    _cancelTipSearch();
    
    final url = 'https://tips.kuwo.cn/t.s?corp=kuwo&newver=3&p2p=1&notrace=0&c=mbox&w=${Uri.encodeComponent(str)}&encoding=utf8&rformat=json';
    
    try {
      final response = await Dio().get(
        url,
        cancelToken: _requestToken,
        options: Options(
          headers: {
            'Referer': 'http://www.kuwo.cn/',
          },
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
      
      if (response.statusCode != 200 || response.data['WORDITEMS'] == null) {
        throw Exception('请求失败');
      }
      
      return response.data['WORDITEMS'].cast<Map<String, dynamic>>().map((item) => item['RELWORD'] as String).toList();
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        throw Exception('请求被取消');
      }
      rethrow;
    }
  }

  void _cancelTipSearch() {
    if (_requestToken != null) {
      _requestToken!.cancel();
      _requestToken = null;
    }
  }

  Future<List<String>> search(String str) async {
    final rawData = await tipSearchBySong(str);
    return handleResult(rawData);
  }

  List<String> handleResult(List<dynamic> rawData) {
    return rawData.map((item) => item['RELWORD'] as String).toList();
  }
}