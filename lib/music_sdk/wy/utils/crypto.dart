import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart';
import 'package:encrypt/encrypt_io.dart';
import 'package:lx_music_flutter/common/log.dart';
import 'package:pointycastle/asymmetric/api.dart';

class Crypto {
  static const String _eapiKey = 'e82ckenh8dichen8';
  static const String _iv = '0102030405060708';
  static const String _presetKey = '0CoJUm6Qyw8W8jud';
  static const String _linuxApiKey = 'rFgB&h#%2?^eDg:Q';

  static Map<String, String> eapi(String url, String formData) {
    String message = 'nobody${url}use${formData}md5forencrypt';
    Log.d('message = $message');
    var bytes = utf8.encode(message);
    Digest digest = md5.convert(bytes);
    String data = '$url-36cd479b6b5-$formData-36cd479b6b5-$digest';
    Log.d('data = $data');
    Log.d('eapiKey = $_eapiKey');
    Log.d('ba64 data = ${utf8.encode(data)}');
    final encrypter = Encrypter(AES(Key.fromUtf8(_eapiKey), mode: AESMode.ecb));
    final iv = IV.fromLength(16);
    String result =
        base64ToHex(encrypter.encrypt(data, iv: iv).base64).toUpperCase();
    Log.d('eapi result = $result');
    return {'params': result};
  }

  static Future<Map<String, String>> weapi(String data) async {
    final presetEncrypter =
        Encrypter(AES(Key.fromUtf8(_presetKey), mode: AESMode.cbc));
    final String presetResult =
        presetEncrypter.encrypt(data, iv: IV.fromUtf8(_iv)).base64;

    final random = Random();
    final secretKey = random.nextDouble().toString().substring(2, 18);
    final secretEncrypter =
        Encrypter(AES(Key.fromUtf8(secretKey), mode: AESMode.cbc));
    final String secretResult =
        secretEncrypter.encrypt(presetResult, iv: IV.fromUtf8(_iv)).base64;
    Log.d('secretResult result = $secretResult');

    final publicKey =
        await parseKeyFromFile<RSAPublicKey>('assets/doc/public.pem');
    final encSecEncrypter = Encrypter(RSA(publicKey: publicKey));
    final buffer = utf8.encode(secretKey).reversed;
    final padded = Uint8List(128)..setAll(128 - buffer.length, buffer);
    final encSecResult =
        base64ToHex(encSecEncrypter.encryptBytes(padded).base64);

    return {
      'params': secretResult,
      'encSecKey': encSecResult,
    };
  }

  static Future<Map<String, String>> linuxapi(String data) async {
    final encrypter =
        Encrypter(AES(Key.fromUtf8(_linuxApiKey), mode: AESMode.ecb));
    String result =
        base64ToHex(encrypter.encrypt(data, iv: IV.fromUtf8(_iv)).base64)
            .toUpperCase();
    Log.d('linuxapi result = $result');
    return {'eparams': result};
  }

  static String base64ToHex(String source) =>
      base64Decode(LineSplitter.split(source).join())
          .map((e) => e.toRadixString(16).padLeft(2, '0'))
          .join();
}
