import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:repository_app/core/models/models.dart';
import 'package:repository_app/core/network/api_client.dart';
import 'package:repository_app/core/storage/token_storage.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  ApiService(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<UserModel> login(String email, String password) async {
    final response = await _dio.post('/login', data: {
      'email': email,
      'password': password,
    });
    final token = response.data['token'] as String;
    await _tokenStorage.saveToken(token);
    return UserModel.fromJson(response.data['user'] as Map<String, dynamic>);
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    int? departmentId,
  }) async {
    final response = await _dio.post('/register', data: {
      'name': name,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
      if (departmentId != null) 'department_id': departmentId,
    });
    final token = response.data['token'] as String;
    await _tokenStorage.saveToken(token);
    return UserModel.fromJson(response.data['user'] as Map<String, dynamic>);
  }

  Future<void> logout() async {
    try {
      await _dio.post('/logout');
    } finally {
      await _tokenStorage.deleteToken();
    }
  }

  Future<UserModel> getMe() async {
    final response = await _dio.get('/me');
    return UserModel.fromJson(response.data['data'] as Map<String, dynamic>? ??
        response.data as Map<String, dynamic>);
  }

  Future<List<DepartmentModel>> getDepartments() async {
    final response = await _dio.get('/departments');
    return _parseList(response.data, DepartmentModel.fromJson);
  }

  Future<List<CategoryModel>> getCategories() async {
    final response = await _dio.get('/categories');
    return _parseList(response.data, CategoryModel.fromJson);
  }

  Future<PaginatedResponse<RepositoryItemModel>> getItems({
    String? search,
    int? categoryId,
    String? sort,
    int page = 1,
  }) async {
    final response = await _dio.get('/items', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      if (categoryId != null) 'category_id': categoryId,
      if (sort != null) 'sort': sort,
      'page': page,
    });
    return _parsePaginated(response.data, RepositoryItemModel.fromJson);
  }

  Future<PaginatedResponse<RepositoryItemModel>> getMyItems({int page = 1}) async {
    final response = await _dio.get('/my-items', queryParameters: {'page': page});
    return _parsePaginated(response.data, RepositoryItemModel.fromJson);
  }

  Future<RepositoryItemModel> getItem(int id) async {
    final response = await _dio.get('/items/$id');
    return RepositoryItemModel.fromJson(
      response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>,
    );
  }

  Future<RepositoryItemModel> createItem(FormData formData) async {
    final response = await _dio.post('/items', data: formData);
    return RepositoryItemModel.fromJson(
      response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>,
    );
  }

  Future<RepositoryItemModel> updateItem(int id, FormData formData) async {
    final response = await _dio.post('/items/$id', data: formData);
    return RepositoryItemModel.fromJson(
      response.data['data'] as Map<String, dynamic>? ?? response.data as Map<String, dynamic>,
    );
  }

  Future<void> submitItem(int id) async {
    await _dio.post('/items/$id/submit');
  }

  Future<void> deleteItem(int id) async {
    await _dio.delete('/items/$id');
  }

  Future<PaginatedResponse<RepositoryItemModel>> getFavorites({int page = 1}) async {
    final response = await _dio.get('/favorites', queryParameters: {'page': page});
    return _parsePaginated(response.data, RepositoryItemModel.fromJson);
  }

  Future<void> toggleFavorite(int itemId, bool isFavorited) async {
    if (isFavorited) {
      await _dio.delete('/favorites/$itemId');
    } else {
      await _dio.post('/favorites/$itemId');
    }
  }

  Future<PaginatedResponse<RepositoryItemModel>> getPendingReviews({int page = 1}) async {
    final response = await _dio.get('/reviews/pending', queryParameters: {'page': page});
    return _parsePaginated(response.data, RepositoryItemModel.fromJson);
  }

  Future<void> submitReview(int itemId, String status, String? comment) async {
    await _dio.post('/reviews/$itemId', data: {
      'status': status,
      if (comment != null) 'comment': comment,
    });
  }

  Future<List<NotificationModel>> getNotifications() async {
    final response = await _dio.get('/notifications');
    return _parseList(response.data, NotificationModel.fromJson);
  }

  Future<int> getUnreadNotificationCount() async {
    final response = await _dio.get('/notifications/unread-count');
    return response.data['count'] as int? ?? 0;
  }

  Future<void> markAllNotificationsRead() async {
    await _dio.post('/notifications/read-all');
  }

  Future<Map<String, dynamic>> getAdminStats() async {
    final response = await _dio.get('/admin/stats');
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await _dio.get('/stats');
    return response.data as Map<String, dynamic>;
  }

  List<T> _parseList<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) {
    final list = data is Map ? data['data'] as List<dynamic>? ?? [] : data as List<dynamic>? ?? [];
    return list.map((e) => fromJson(e as Map<String, dynamic>)).toList();
  }

  PaginatedResponse<T> _parsePaginated<T>(
    dynamic data,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final map = data as Map<String, dynamic>;
    final list = map['data'] as List<dynamic>? ?? [];
    final meta = map['meta'] as Map<String, dynamic>? ?? {};
    return PaginatedResponse(
      data: list.map((e) => fromJson(e as Map<String, dynamic>)).toList(),
      currentPage: meta['current_page'] as int? ?? 1,
      lastPage: meta['last_page'] as int? ?? 1,
    );
  }

  String extractError(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return e.message ?? 'Something went wrong';
  }
}

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService(ref.watch(dioProvider), ref.watch(tokenStorageProvider));
});
