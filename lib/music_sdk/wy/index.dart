/// 网易云音乐API主类
class WyApi {
  static final WyApi _instance = WyApi._internal();
  factory WyApi() => _instance;
  WyApi._internal();

  /// 获取音乐URL
  Future<String> getMusicUrl(Map<String, dynamic> songInfo, String type) async {
    // 这里需要实现获取音乐URL的逻辑
    // 可以通过调用相应的API或第三方服务来实现
    return 'https://example.com/music/${songInfo['songmid']}';
  }

  /// 获取歌词
  Future<String> getLyric(Map<String, dynamic> songInfo) async {
    // 这里需要实现获取歌词的逻辑
    return '歌词内容';
  }

  /// 获取图片
  Future<String> getPic(Map<String, dynamic> songInfo) async {
    // 这里需要实现获取图片的逻辑
    return 'https://example.com/pic/${songInfo['songmid']}';
  }

  /// 获取音乐详情页面URL
  String getMusicDetailPageUrl(Map<String, dynamic> songInfo) {
    return 'https://music.163.com/#/song?id=${songInfo['songmid']}';
  }
}
