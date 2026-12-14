import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notices_repository.g.dart';

enum NoticeFilter { all, unread }

abstract interface class NoticesRepository {
  Future<List<Notice>> fetchNotices({required NoticeFilter filter});

  Future<void> markRead(String id);

  Future<int> markAllRead();

  /// Arms a one-shot failure: the next load or save call fails, then the
  /// switch disarms itself. Lets the error and rollback states be shown
  /// on demand instead of needing a flaky real backend.
  void armNextFailure();
}

final class NoticeRepositoryException implements Exception {
  const NoticeRepositoryException.load() : isLoadFailure = true;
  const NoticeRepositoryException.save() : isLoadFailure = false;

  final bool isLoadFailure;
}

@Riverpod(keepAlive: true)
NoticesRepository noticesRepository(Ref ref) {
  throw StateError('A NoticesRepository implementation must be provided.');
}
