// 音乐时间格式化
String formatPlayTime(int seconds) {
  if (seconds == null || seconds <= 0) {
    return '00:00';
  }
  
  int minutes = seconds ~/ 60;
  int remainingSeconds = seconds % 60;
  
  return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
}

// 歌手名称格式化
String formatSinger(String singer) {
  if (singer == null || singer.isEmpty) {
    return '';
  }
  
  // 替换多个逗号为中文顿号
  return singer.replaceAll(',', '、');
}