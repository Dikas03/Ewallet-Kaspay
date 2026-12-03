import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1'; // localhost di emulator Android
    }
    return 'http://127.0.0.1:8000/api/v1'; // localhost di Chrome/Web/Windows/iOS
  }
  static const _storage = FlutterSecureStorage();

  late final Dio _dio;

  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));

    // Interceptor: tambahkan token otomatis ke setiap request
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'auth_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        handler.next(error);
      },
    ));
  }

  // ============ AUTH ============
  Future<Map<String, dynamic>> login(String phone, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'phone': phone,
      'password': password,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> loginWithPin(String? phone, String pin) async {
    final response = await _dio.post('/auth/login-pin', data: {
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      'pin': pin,
    });
    return response.data;
  }

  static String extractErrorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        if (data['errors'] is Map) {
          final errors = data['errors'] as Map;
          if (errors.isNotEmpty) {
            final first = errors.values.first;
            if (first is List && first.isNotEmpty) {
              return first.first.toString();
            }
          }
        }
        if (data['message'] != null) {
          return data['message'].toString();
        }
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'Tidak dapat terhubung ke server. Pastikan php artisan serve aktif.';
      }
      return error.message ?? 'Terjadi kesalahan jaringan.';
    }
    return error.toString();
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
    required String pin,
  }) async {
    final response = await _dio.post('/auth/register', data: {
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'password_confirmation': passwordConfirmation,
      'pin': pin,
    });
    return response.data;
  }

  Future<void> logout() async {
    await _dio.post('/auth/logout');
    await _storage.delete(key: 'auth_token');
  }

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get('/auth/profile');
    return response.data;
  }

  // ============ TRANSAKSI ============
  Future<Map<String, dynamic>> getTransactions({int page = 1}) async {
    final response = await _dio.get('/transactions', queryParameters: {'page': page});
    return response.data;
  }

  Future<Map<String, dynamic>> transfer({
    required String receiverWallet,
    required double amount,
    required String pin,
    String? description,
    String transferType = 'EWALLET',
    String? destinationProvider,
  }) async {
    final response = await _dio.post('/transactions/transfer', data: {
      'receiver_wallet': receiverWallet,
      'amount': amount,
      'pin': pin,
      'description': description,
      'transfer_type': transferType,
      if (destinationProvider != null) 'destination_provider': destinationProvider,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> topUp({
    required double amount,
    required String method,
  }) async {
    final response = await _dio.post('/transactions/top-up', data: {
      'amount': amount,
      'method': method,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> withdraw({
    required String channel,
    required double amount,
    required String pin,
  }) async {
    final response = await _dio.post('/transactions/withdraw', data: {
      'channel': channel,
      'amount': amount,
      'pin': pin,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> payment({
    required String category,
    required String provider,
    required String productName,
    required String customerNumber,
    required double amount,
    required String pin,
  }) async {
    final response = await _dio.post('/transactions/payment', data: {
      'category': category,
      'provider': provider,
      'product_name': productName,
      'customer_number': customerNumber,
      'amount': amount,
      'pin': pin,
    });
    return response.data;
  }

  // ============ PRODUK KEUANGAN (TABUNGAN, PINJAMAN, DEPOSITO) ============
  Future<Map<String, dynamic>> getFinanceProducts() async {
    final response = await _dio.get('/finance');
    return response.data;
  }

  Future<Map<String, dynamic>> createFinanceProduct({
    required String category,
    required String title,
    required double amount,
    int? tenorMonths,
    required String pin,
  }) async {
    final response = await _dio.post('/finance', data: {
      'category': category,
      'title': title,
      'amount': amount,
      if (tenorMonths != null) 'tenor_months': tenorMonths,
      'pin': pin,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> financeAction({
    required int id,
    required String action,
    double? amount,
    required String pin,
  }) async {
    final response = await _dio.post('/finance/$id/action', data: {
      'action': action,
      if (amount != null) 'amount': amount,
      'pin': pin,
    });
    return response.data;
  }

  // ============ BLOCKCHAIN ============
  Future<Map<String, dynamic>> getBlocks({int page = 1}) async {
    final response = await _dio.get('/blockchain', queryParameters: {'page': page});
    return response.data;
  }

  Future<Map<String, dynamic>> validateBlockchain() async {
    final response = await _dio.get('/blockchain/validate');
    return response.data;
  }

  Future<Map<String, dynamic>> getBlockchainStats() async {
    final response = await _dio.get('/blockchain/stats');
    return response.data;
  }

  // ============ STORAGE ============
  Future<void> saveToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: 'auth_token');
  }

  Future<void> clearToken() async {
    await _storage.delete(key: 'auth_token');
  }

  Future<void> saveLastAccount(String phone, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_phone', phone);
    await prefs.setString('saved_name', name);
  }

  Future<Map<String, String>?> getLastAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('saved_phone');
    final name = prefs.getString('saved_name');
    if (phone == null || phone.isEmpty) return null;
    return {'phone': phone, 'name': name ?? ''};
  }

  Future<void> clearLastAccount() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_phone');
    await prefs.remove('saved_name');
  }
}

// Singleton instance
final apiClient = ApiClient();
