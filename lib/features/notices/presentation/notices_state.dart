import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';

part 'notices_state.freezed.dart';

@freezed
abstract class NoticesState with _$NoticesState {
  const factory NoticesState({
    @Default([]) List<Notice> notices,
    @Default(NoticeFilter.all) NoticeFilter filter,
    String? categoryFilter,
    String? expandedNoticeId,
    @Default({}) Set<String> savingIds,
    @Default(false) bool isMarkingAllRead,
    @Default(false) bool isRefreshing,
  }) = _NoticesState;
}
