import 'music_info.dart';

class SongId {
  SongId(this._musicInfo);
  final MusicInfo _musicInfo;

  Future<String> getSongId(Map<String, dynamic> mInfo) async {
    if (mInfo['songmid'] != mInfo['copyrightId']) {
      return mInfo['songmid'].toString();
    }
    final musicInfo =
        await _musicInfo.getMusicInfo(mInfo['copyrightId'].toString());
    return musicInfo['songmid'].toString();
  }
}
