import 'dart:convert';
import 'dart:io';

class TipSearch {
  static HttpClientRequest? _requestObj;

  static void cancelTipSearch() {
    _requestObj?.close();
  }

  static Future<List<Map<String, dynamic>>> tipSearchBySong(String str) async {
    cancelTipSearch();

    final client = HttpClient();
    final url = 'https://music.migu.cn/v3/api/search/suggest?keyword=${Uri.encodeComponent(str)}';
    
    final request = await client.getUrl(Uri.parse(url));
    request.headers.set('referer', 'https://music.migu.cn/v3');
    
    _requestObj = request;
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    
    final data = json.decode(body);
    return (data['songs'] as List?)?.cast<Map<String, dynamic>>() ?? [];
  }

  static List<String> handleResult(List<Map<String, dynamic>> rawData) {
    return rawData.map((info) => '${info['name']} - ${info['singerName']}').toList();
  }

  static Future<List<String>> search(String str) async {
    final result = await tipSearchBySong(str);
    return handleResult(result);
  }
}