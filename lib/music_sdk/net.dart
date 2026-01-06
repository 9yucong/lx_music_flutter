import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';

class Net {
  Dio dio = Dio();
  Net() {
    dio.interceptors.add(RetryInterceptor(dio: dio, retries: 3));
    dio.interceptors.add(LogInterceptor(responseBody: true, requestBody: true));
    // ..httpClientAdapter = IOHttpClientAdapter(createHttpClient: () {
    //   return HttpClient()
    //     ..badCertificateCallback =
    //         ((X509Certificate cert, String host, int port) => true)
    //     ..findProxy = (Uri uri) => 'PROXY localhost:7890';
    // });
  }
}
