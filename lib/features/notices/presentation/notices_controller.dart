import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:notice_101/features/notices/presentation/notices_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notices_controller.g.dart';

@riverpod
class NoticesController extends _$NoticesController {
  NoticesRepository get _repository => ref.read(noticesRepositoryProvider);

  @override
  Future<NoticesState> build() async {
    final notices = await _repository.fetchNotices(filter: NoticeFilter.all);
    return NoticesState(notices: notices);
  }

  Future<void> retryLoad() async {
    final current = state.asData?.value;
    state = const AsyncLoading();
    try {
      final notices = await _repository.fetchNotices(
        filter: current?.filter ?? NoticeFilter.all,
      );
      state = AsyncData(
        NoticesState(
          notices: notices,
          filter: current?.filter ?? NoticeFilter.all,
          categoryFilter: current?.categoryFilter,
          expandedNoticeId: current?.expandedNoticeId,
        ),
      );
    } on NoticeRepositoryException catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<bool> refresh() async {
    final current = state.asData?.value;
    if (current == null || current.isRefreshing) return false;
    state = AsyncData(current.copyWith(isRefreshing: true));

    try {
      final notices = await _repository.fetchNotices(filter: current.filter);
      final latest = state.asData?.value ?? current;
      state = AsyncData(
        latest.copyWith(
          notices: _preserveInFlightNotices(notices, latest),
          isRefreshing: false,
        ),
      );
      return true;
    } on NoticeRepositoryException {
      final latest = state.asData?.value ?? current;
      state = AsyncData(latest.copyWith(isRefreshing: false));
      return false;
    }
  }

  Future<void> selectFilter(NoticeFilter filter) async {
    final current = state.asData?.value;
    if (current == null || current.filter == filter) return;
    if (current.savingIds.isNotEmpty || current.isMarkingAllRead) return;

    state = const AsyncLoading();
    try {
      final notices = await _repository.fetchNotices(filter: filter);
      state = AsyncData(
        current.copyWith(
          notices: notices,
          filter: filter,
          expandedNoticeId: null,
          isRefreshing: false,
        ),
      );
    } on NoticeRepositoryException catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  void selectCategory(String? category) {
    _update((current) => current.copyWith(categoryFilter: category));
  }

  Future<bool?> toggleExpanded(String id) async {
    final current = state.asData?.value;
    if (current == null ||
        current.isMarkingAllRead ||
        current.savingIds.contains(id)) {
      return null;
    }

    if (current.expandedNoticeId == id) {
      state = AsyncData(current.copyWith(expandedNoticeId: null));
      return true;
    }

    final notice = _findNotice(current.notices, id);
    state = AsyncData(current.copyWith(expandedNoticeId: id));
    if (notice != null && !notice.isRead) {
      return markRead(id);
    }
    return true;
  }

  Future<bool> markRead(String id) async {
    final current = state.asData?.value;
    if (current == null ||
        current.isMarkingAllRead ||
        current.savingIds.contains(id)) {
      return false;
    }

    final notice = _findNotice(current.notices, id);
    if (notice == null || notice.isRead) return true;

    state = AsyncData(
      current.copyWith(
        notices: _replaceNotice(current.notices, id, true),
        savingIds: {...current.savingIds, id},
      ),
    );

    try {
      await _repository.markRead(id);
      _update(
        (latest) =>
            latest.copyWith(savingIds: {...latest.savingIds}..remove(id)),
      );
      return true;
    } on NoticeRepositoryException {
      _update((latest) {
        return latest.copyWith(
          notices: _replaceNotice(latest.notices, id, false),
          savingIds: {...latest.savingIds}..remove(id),
        );
      });
      return false;
    }
  }

  Future<bool> markAllRead() async {
    final current = state.asData?.value;
    if (current == null ||
        current.isMarkingAllRead ||
        current.savingIds.isNotEmpty ||
        current.notices.every((notice) => notice.isRead)) {
      return false;
    }

    state = AsyncData(
      current.copyWith(
        notices: [
          for (final notice in current.notices) notice.copyWith(isRead: true),
        ],
        isMarkingAllRead: true,
      ),
    );

    try {
      await _repository.markAllRead();
      _update((latest) => latest.copyWith(isMarkingAllRead: false));
      return true;
    } on NoticeRepositoryException {
      _update((latest) {
        return latest.copyWith(
          notices: [
            for (final notice in latest.notices)
              notice.copyWith(
                isRead:
                    _findNotice(current.notices, notice.id)?.isRead ??
                    notice.isRead,
              ),
          ],
          isMarkingAllRead: false,
        );
      });
      return false;
    }
  }

  Future<bool> retryMarkRead(String id) => markRead(id);

  void _update(NoticesState Function(NoticesState) transform) {
    final current = state.asData?.value;
    if (current != null) state = AsyncData(transform(current));
  }

  static Notice? _findNotice(List<Notice> notices, String id) {
    for (final notice in notices) {
      if (notice.id == id) return notice;
    }
    return null;
  }

  static List<Notice> _replaceNotice(
    List<Notice> notices,
    String id,
    bool isRead,
  ) {
    return [
      for (final notice in notices)
        if (notice.id == id) notice.copyWith(isRead: isRead) else notice,
    ];
  }

  static List<Notice> _preserveInFlightNotices(
    List<Notice> fetched,
    NoticesState current,
  ) {
    final fetchedIds = fetched.map((notice) => notice.id).toSet();
    final pending = current.notices.where(
      (notice) =>
          current.savingIds.contains(notice.id) ||
          notice.id == current.expandedNoticeId &&
              !fetchedIds.contains(notice.id),
    );
    return [...fetched, ...pending];
  }
}
