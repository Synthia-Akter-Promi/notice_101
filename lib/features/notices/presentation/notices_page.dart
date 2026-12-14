import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notice_101/features/notices/domain/notice.dart';
import 'package:notice_101/features/notices/domain/notices_repository.dart';
import 'package:notice_101/features/notices/presentation/notices_controller.dart';
import 'package:notice_101/features/notices/presentation/notices_state.dart';
import 'package:notice_101/theme/app_theme.dart';

class NoticesPage extends ConsumerStatefulWidget {
  const NoticesPage({super.key});

  @override
  ConsumerState<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends ConsumerState<NoticesPage> {
  @override
  Widget build(BuildContext context) {
    final noticesAsync = ref.watch(noticesControllerProvider);
    final spacing = Theme.of(context).extension<AppSpacing>()!;

    return Scaffold(
      appBar: AppBar(
        title: noticesAsync.maybeWhen(
          data: (state) => _TitleWithCount(
            unreadCount: state.notices.where((notice) => !notice.isRead).length,
          ),
          orElse: () => Text('appTitle').tr(),
        ),
        actions: [
          IconButton(
            tooltip: 'debugFailure'.tr(),
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: _armNextFailure,
          ),
          TextButton(
            onPressed: _toggleLanguage,
            child: const Text('switchLanguage').tr(),
          ),
          noticesAsync.maybeWhen(
            data: (state) => TextButton(
              onPressed:
                  state.isMarkingAllRead ||
                      state.notices.every((notice) => notice.isRead)
                  ? null
                  : _markAllRead,
              child: state.isMarkingAllRead
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('markAllRead').tr(),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: noticesAsync.when(
        loading: () => const _NoticesSkeleton(),
        error: (error, stackTrace) => _LoadError(onRetry: _retryLoad),
        data: (state) => _NoticesContent(
          state: state,
          spacing: spacing,
          onFilterSelected: (filter) {
            ref.read(noticesControllerProvider.notifier).selectFilter(filter);
          },
          onCategorySelected: (category) {
            ref
                .read(noticesControllerProvider.notifier)
                .selectCategory(category);
          },
          onNoticeTapped: _toggleNotice,
          onRefresh: _refresh,
        ),
      ),
    );
  }

  Future<void> _toggleNotice(String id) async {
    final failed = await ref
        .read(noticesControllerProvider.notifier)
        .toggleExpanded(id);
    if (failed == false && mounted) _showSaveFailure(id: id);
  }

  Future<void> _markAllRead() async {
    final succeeded = await ref
        .read(noticesControllerProvider.notifier)
        .markAllRead();
    if (!succeeded && mounted) _showSaveFailure(markAll: true);
  }

  Future<void> _retryLoad() async {
    await ref.read(noticesControllerProvider.notifier).retryLoad();
  }

  void _armNextFailure() {
    ref.read(noticesRepositoryProvider).armNextFailure();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('debugFailureArmed'.tr())));
  }

  Future<void> _toggleLanguage() async {
    final next = context.locale.languageCode == 'en'
        ? const Locale('bn')
        : const Locale('en');
    await context.setLocale(next);
  }

  Future<void> _refresh() async {
    final succeeded = await ref
        .read(noticesControllerProvider.notifier)
        .refresh();
    if (!succeeded && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('loadErrorDescription').tr(),
            action: SnackBarAction(label: 'retry'.tr(), onPressed: _retryLoad),
          ),
        );
    }
  }

  void _showSaveFailure({String? id, bool markAll = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('saveError').tr(),
          action: SnackBarAction(
            label: 'retry'.tr(),
            onPressed: () async {
              final controller = ref.read(noticesControllerProvider.notifier);
              final succeeded = markAll
                  ? await controller.markAllRead()
                  : await controller.retryMarkRead(id!);
              if (!succeeded && mounted) {
                _showSaveFailure(id: id, markAll: markAll);
              }
            },
          ),
        ),
      );
  }
}

class _TitleWithCount extends StatelessWidget {
  const _TitleWithCount({required this.unreadCount});

  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('appTitle').tr(),
        if (unreadCount > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$unreadCount',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _NoticesContent extends StatelessWidget {
  const _NoticesContent({
    required this.state,
    required this.spacing,
    required this.onFilterSelected,
    required this.onCategorySelected,
    required this.onNoticeTapped,
    required this.onRefresh,
  });

  final NoticesState state;
  final AppSpacing spacing;
  final ValueChanged<NoticeFilter> onFilterSelected;
  final ValueChanged<String?> onCategorySelected;
  final ValueChanged<String> onNoticeTapped;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final visibleNotices = state.notices.where((notice) {
      final matchesReadFilter =
          state.filter == NoticeFilter.all ||
          !notice.isRead ||
          notice.id == state.expandedNoticeId;
      final matchesCategory =
          state.categoryFilter == null ||
          notice.category == state.categoryFilter;
      return matchesReadFilter && matchesCategory;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            spacing.md,
            spacing.xs,
            spacing.md,
            spacing.sm,
          ),
          child: _FilterChips(
            state: state,
            onFilterSelected: onFilterSelected,
            onCategorySelected: onCategorySelected,
          ),
        ),
        Expanded(
          child: ScrollConfiguration(
            behavior: const MaterialScrollBehavior().copyWith(
              dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
            ),
            child: RefreshIndicator(
              onRefresh: onRefresh,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  spacing.md,
                  spacing.xs,
                  spacing.md,
                  spacing.xl,
                ),
                itemCount: visibleNotices.isEmpty ? 1 : visibleNotices.length,
                separatorBuilder: (context, index) =>
                    SizedBox(height: spacing.sm),
                itemBuilder: (context, index) {
                  if (visibleNotices.isEmpty) {
                    return SizedBox(
                      height: 320,
                      child: _EmptyNotices(
                        isUnreadFilter: state.filter == NoticeFilter.unread,
                      ),
                    );
                  }
                  final notice = visibleNotices[index];
                  return _NoticeCard(
                    notice: notice,
                    isExpanded: notice.id == state.expandedNoticeId,
                    isSaving: state.savingIds.contains(notice.id),
                    onTap: () => onNoticeTapped(notice.id),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.state,
    required this.onFilterSelected,
    required this.onCategorySelected,
  });

  final NoticesState state;
  final ValueChanged<NoticeFilter> onFilterSelected;
  final ValueChanged<String?> onCategorySelected;

  @override
  Widget build(BuildContext context) {
    final spacing = Theme.of(context).extension<AppSpacing>()!;
    return Wrap(
      spacing: spacing.sm,
      runSpacing: spacing.xs,
      children: [
        _FilterChip(
          label: 'all'.tr(),
          selected: state.filter == NoticeFilter.all,
          onSelected: () => onFilterSelected(NoticeFilter.all),
        ),
        _FilterChip(
          label: 'unread'.tr(),
          selected: state.filter == NoticeFilter.unread,
          onSelected: () => onFilterSelected(NoticeFilter.unread),
        ),
        for (final category in const ['exams', 'classes', 'general'])
          _FilterChip(
            label: category.tr(),
            selected: state.categoryFilter == category,
            onSelected: () => onCategorySelected(
              state.categoryFilter == category ? null : category,
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.notice,
    required this.isExpanded,
    required this.isSaving,
    required this.onTap,
  });

  final Notice notice;
  final bool isExpanded;
  final bool isSaving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = theme.extension<AppSpacing>()!;
    final isBangla = context.locale.languageCode == 'bn';
    final title = isBangla ? notice.titleBn : notice.titleEn;
    final body = isBangla ? notice.bodyBn : notice.bodyEn;
    final icon = switch (notice.category) {
      'exams' => Icons.assignment_outlined,
      'classes' => Icons.menu_book_outlined,
      _ => Icons.campaign_outlined,
    };

    return AnimatedOpacity(
      opacity: notice.isRead ? 0.58 : 1,
      duration: const Duration(milliseconds: 220),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(spacing.md),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          icon,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      SizedBox(width: spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: notice.isRead
                                    ? FontWeight.w500
                                    : FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: spacing.xs),
                            Text(
                              '${_relativeTime(context, notice.publishedAt)} · ${notice.category.tr()}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSaving)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (!notice.isRead) ...[
                        Text(
                          'new'.tr(),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: spacing.xs),
                        Icon(
                          Icons.circle,
                          size: 9,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ],
                  ),
                  if (isExpanded) ...[
                    SizedBox(height: spacing.md),
                    Divider(color: theme.colorScheme.outlineVariant),
                    SizedBox(height: spacing.sm),
                    Text(body, style: theme.textTheme.bodyLarge),
                    if (notice.link != null) ...[
                      SizedBox(height: spacing.md),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Chip(
                          avatar: const Icon(Icons.attach_file, size: 18),
                          label: const Text('attachment').tr(),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static const _weekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  String _relativeTime(BuildContext context, String publishedAt) {
    if (publishedAt.startsWith('Yesterday')) return 'yesterday'.tr();

    final parts = publishedAt.split(' ');
    final weekdayIndex = _weekdayNames.indexOf(parts.first);
    if (weekdayIndex != -1) {
      // parts.first names the weekday the notice was published on; count
      // back from today's weekday so this stays correct on any given day.
      final today = DateTime.now().weekday - 1;
      var daysAgo = today - weekdayIndex;
      if (daysAgo <= 1) daysAgo += 7;
      return 'daysAgo'.tr(namedArgs: {'count': '$daysAgo'});
    }

    final time =
        DateTime.tryParse(publishedAt) ??
        _parseTimeOfDay(parts.last, DateTime.now());
    if (time == null) return publishedAt;
    final now = DateTime.now();
    var difference = now.difference(time);
    if (difference.isNegative) {
      difference += const Duration(days: 1);
    }
    if (difference.inDays >= 1) return 'yesterday'.tr();
    if (difference.inHours >= 1) {
      return 'hoursAgo'.tr(namedArgs: {'count': '${difference.inHours}'});
    }
    return 'minutesAgo'.tr(
      namedArgs: {'count': '${difference.inMinutes.clamp(1, 59)}'},
    );
  }

  DateTime? _parseTimeOfDay(String value, DateTime today) {
    final parts = value.split(':');
    if (parts.length != 3) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    final second = int.tryParse(parts[2]);
    if (hour == null || minute == null || second == null) return null;
    return DateTime(today.year, today.month, today.day, hour, minute, second);
  }
}

class _NoticesSkeleton extends StatelessWidget {
  const _NoticesSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spacing = theme.extension<AppSpacing>()!;
    final skeletonColor = theme.colorScheme.surfaceContainerHighest;

    return ListView.separated(
      padding: EdgeInsets.all(spacing.md),
      itemCount: 6,
      separatorBuilder: (context, index) => SizedBox(height: spacing.sm),
      itemBuilder: (context, index) => Card(
        child: Padding(
          padding: EdgeInsets.all(spacing.md),
          child: Row(
            children: [
              _SkeletonBlock(color: skeletonColor, width: 44, height: 44),
              SizedBox(width: spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SkeletonBlock(
                      color: skeletonColor,
                      width: double.infinity,
                      height: 14,
                    ),
                    SizedBox(height: spacing.sm),
                    _SkeletonBlock(
                      color: skeletonColor,
                      width: 140,
                      height: 12,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.color,
    required this.width,
    required this.height,
  });

  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _EmptyNotices extends StatelessWidget {
  const _EmptyNotices({required this.isUnreadFilter});

  final bool isUnreadFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final caughtUp = isUnreadFilter;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 42,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                caughtUp ? Icons.done_all : Icons.campaign_outlined,
                size: 36,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              caughtUp ? 'allCaughtUp'.tr() : 'noNotices'.tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (!caughtUp) ...[
              const SizedBox(height: 8),
              Text(
                'noNoticesDescription'.tr(),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 38,
              backgroundColor: theme.colorScheme.errorContainer,
              child: Icon(
                Icons.warning_amber_rounded,
                size: 34,
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'loadErrorTitle'.tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'loadErrorDescription'.tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('retry').tr()),
          ],
        ),
      ),
    );
  }
}
