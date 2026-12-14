import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const mockApiDelay = Duration(seconds: 5);
const _readFlagsPreferenceKey = 'notice_read_flags';

// Set this to true to exercise the empty-state UI.
const bool kSimulateEmpty = false;

class MockNoticesApi extends Interceptor {
  MockNoticesApi(this._preferences);

  final SharedPreferencesAsync _preferences;
  final Connectivity _connectivity = Connectivity();
  Map<String, bool>? _readFlags;
  List<Map<String, dynamic>>? _notices;
  bool _failureArmed = false;

  /// Called from the UI's debug switch. The next request fails once, then
  /// this disarms itself, whether that next request was a load or a save.
  void armNextFailure() => _failureArmed = true;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    await Future<void>.delayed(mockApiDelay);

    try {
      if (_failureArmed) {
        _failureArmed = false;
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.unknown,
        );
      }

      final connections = await _connectivity.checkConnectivity();
      if (connections.contains(ConnectivityResult.none)) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }

      await _ensureInitialized();
      final response = await _route(options);
      handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          data: response,
        ),
      );
    } on DioException catch (error) {
      handler.reject(error);
    } on Object catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          type: DioExceptionType.unknown,
        ),
      );
    }
  }

  Future<void> _ensureInitialized() async {
    if (_notices != null) return;

    final rawJson = await rootBundle.loadString('assets/mock/notices.json');
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final storedFlagsJson = await _preferences.getString(
      _readFlagsPreferenceKey,
    );
    final storedFlags = storedFlagsJson == null
        ? <String, bool>{}
        : (jsonDecode(storedFlagsJson) as Map<String, dynamic>).map(
            (id, value) => MapEntry(id, value as bool),
          );
    final sourceNotices = (decoded['notices'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    _readFlags = {
      for (final notice in sourceNotices)
        notice['id'] as String:
            storedFlags[notice['id']] ?? notice['is_read'] as bool,
    };
    _notices = [
      for (final notice in sourceNotices)
        {...notice, 'is_read': _readFlags![notice['id'] as String]},
    ];
  }

  Future<Map<String, dynamic>> _route(RequestOptions options) async {
    final path = Uri.parse(options.path).pathSegments;
    if (options.method == 'GET' &&
        path.length == 1 &&
        path.single == 'notices') {
      final allNotices = kSimulateEmpty ? <Map<String, dynamic>>[] : _notices!;
      final unreadOnly = options.queryParameters['filter'] == 'unread';
      return {
        'server_time': DateTime.now().toUtc().toIso8601String(),
        'notices': unreadOnly
            ? allNotices.where((notice) => notice['is_read'] == false).toList()
            : allNotices,
      };
    }

    if (options.method == 'POST' &&
        path.length == 3 &&
        path[0] == 'notices' &&
        path[2] == 'read') {
      final id = path[1];
      final notice = _findNotice(id);
      final previousRead = _readFlags![id]!;
      _readFlags![id] = true;
      notice['is_read'] = true;
      try {
        await _persistReadFlags();
      } on Object {
        _readFlags![id] = previousRead;
        notice['is_read'] = previousRead;
        rethrow;
      }
      return {'id': id, 'is_read': true};
    }

    if (options.method == 'POST' &&
        path.length == 2 &&
        path[0] == 'notices' &&
        path[1] == 'read-all') {
      final unreadNotices = _notices!
          .where((notice) => notice['is_read'] == false)
          .toList();
      for (final notice in unreadNotices) {
        final id = notice['id'] as String;
        _readFlags![id] = true;
        notice['is_read'] = true;
      }
      try {
        await _persistReadFlags();
      } on Object {
        for (final notice in unreadNotices) {
          final id = notice['id'] as String;
          _readFlags![id] = false;
          notice['is_read'] = false;
        }
        rethrow;
      }
      return {'updated': unreadNotices.length};
    }

    throw DioException(
      requestOptions: options,
      response: Response<dynamic>(requestOptions: options, statusCode: 404),
      type: DioExceptionType.badResponse,
    );
  }

  Map<String, dynamic> _findNotice(String id) {
    return _notices!.firstWhere(
      (notice) => notice['id'] == id,
      orElse: () => throw StateError('Unknown notice id'),
    );
  }

  Future<void> _persistReadFlags() async {
    await _preferences.setString(
      _readFlagsPreferenceKey,
      jsonEncode(_readFlags),
    );
  }
}
