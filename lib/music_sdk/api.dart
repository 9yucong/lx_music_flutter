abstract class Api {
  Future getMusicUrl(String songInfo, String type);

  Future getLyric(String songInfo);

  Future getPic(String songInfo);

  Future getMusicDetailPageUrl(String songInfo);
}
