class ApiConstants {
  // Windows / Chrome / iOS simulator: use 127.0.0.1
  // Android emulator: change to http://10.0.2.2:8000/api/v1
  // Physical phone: use your PC's LAN IP, e.g. http://192.168.1.5:8000/api/v1
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
