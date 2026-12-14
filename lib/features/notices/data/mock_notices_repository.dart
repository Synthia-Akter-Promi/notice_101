import 'package:dio/dio.dart';
import 'package:notice_101/features/notices/data/mock_notices_api.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'mock_notices_repository.g.dart';

@Riverpod(keepAlive: true)
MockNoticesApi mockNoticesApi(Ref ref) {
  return MockNoticesApi(SharedPreferencesAsync());
}

@Riverpod(keepAlive: true)
Dio mockDio(Ref ref) {
  final dio = Dio(BaseOptions(baseUrl: 'https://notice101.mock'));
  dio.interceptors.add(ref.watch(mockNoticesApiProvider));
  ref.onDispose(dio.close);
  return dio;
}

@Riverpod(keepAlive: true)
NoticesRepository mockNoticesRepository(Ref ref) {
  return DioNoticesRepository(
    ref.watch(mockDioProvider),
    ref.watch(mockNoticesApiProvider),
  );
}

class DioNoticesRepository implements NoticesRepository {
  const DioNoticesRepository(this._dio, this._mockApi);

  final Dio _dio;
  final MockNoticesApi _mockApi;

  @override
  Future<List<Notice>> fetchNotices({required NoticeFilter filter}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/notices',
        queryParameters: {
          if (filter == NoticeFilter.unread) 'filter': 'unread',
        },
      );
      final notices = response.data?['notices'] as List<dynamic>? ?? const [];
      return notices
          .map((item) => Notice.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException {
      throw const NoticeRepositoryException.load();
    } on FormatException {
      throw const NoticeRepositoryException.load();
    }
  }

  @override
  Future<void> markRead(String id) async {
    try {
      await _dio.post<Map<String, dynamic>>('/notices/$id/read');
    } on DioException {
      throw const NoticeRepositoryException.save();
    }
  }

  @override
  Future<int> markAllRead() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/notices/read-all',
      );
      return response.data?['updated'] as int? ?? 0;
    } on DioException {
      throw const NoticeRepositoryException.save();
    }
  }

  @override
  void armNextFailure() => _mockApi.armNextFailure();
}
