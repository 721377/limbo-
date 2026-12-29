import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../core/time/local_date.dart';
import '../../../core/time/today_provider.dart';
import '../../../core/ui/async_view.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/day_text.dart';
import '../../../core/ui/page_body.dart';
import '../../../core/ui/section.dart';
import '../../settings/data/settings_repository.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/logic/task_providers.dart';
import '../../tasks/ui/add_task_field.dart';
import '../../tasks/ui/main_limit.dart';
import '../../tasks/ui/task_row.dart';
import '../logic/today_board.dart';
import 'review_view.dart';

class TodayPage extends ConsumerStatefulWidget {
  const TodayPage({super.key});

  @override
  ConsumerState<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends ConsumerState<TodayPage> {
  final _laterFocus = FocusNode();
  bool _reviewOpened = false;

  @override
  void dispose() {
    _laterFocus.dispose();
    super.dispose();
  }

  Future<void> _postponeReview(LocalDate today) async {
    await ref.read(settingsRepositoryProvider).setLastReviewDate(today);
    if (mounted) setState(() => _reviewOpened = false);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(newItemRequestProvider, (_, _) => _laterFocus.requestFocus());
    final today = ref.watch(todayProvider);
    final reviewDue = ref.watch(reviewDueProvider);
    return AsyncView(
      value: ref.watch(todayBoardProvider),
      builder: (board) {
        final unfinished = board.unfinished;
        if (unfinished.isNotEmpty && (reviewDue || _reviewOpened)) {
          return ReviewView(
            tasks: unfinished,
            onPostpone: () => _postponeReview(today),
          );
        }
        return _buildBoard(context, board, today);
      },
    );
  }

  Widget _buildBoard(BuildContext context, TodayBoard board, LocalDate today) {
    final l10n = context.l10n;
    final tasks = ref.read(taskRepositoryProvider);
    final done = ref.watch(doneTodayProvider).value ?? const [];
    return PageBody(
      children: [
        PageTitle(longDayText(context, today)),
        const SizedBox(height: 28),
        if (board.unfinished.isNotEmpty) ...[
          _UnfinishedBanner(
            count: board.unfinished.length,
            onReview: () => setState(() => _reviewOpened = true),
          ),
          const SizedBox(height: 28),
        ],
        Section(
          title: l10n.mainTasks,
          trailing: l10n.mainTasksCount(board.main.length, maxMainTasks),
          children: [
            if (board.main.isEmpty) PageNote(l10n.mainTasksEmpty(maxMainTasks)),
            ..._rows(board.main, large: true),
            AddTaskField(
              hint: l10n.addMainTask,
              onAdd: (title) => saveWithMainLimit(
                context,
                title: title,
                save: (answer) => tasks.create(
                  title: title,
                  plannedDate: today,
                  isMain: true,
                  answer: answer,
                ),
              ),
            ),
          ],
        ),
        Section(
          title: l10n.later,
          children: [
            if (board.later.isEmpty) PageNote(l10n.laterEmpty),
            ..._rows(board.later),
            AddTaskField(
              hint: l10n.addLaterTask,
              focusNode: _laterFocus,
              onAdd: (title) async {
                await tasks.create(title: title);
                return true;
              },
            ),
          ],
        ),
        if (board.upcoming.isNotEmpty)
          Section(
            title: l10n.upcoming,
            trailing: '${board.upcoming.length}',
            collapsible: true,
            initiallyOpen: false,
            children: _rows(board.upcoming),
          ),
        if (done.isNotEmpty)
          Section(
            title: l10n.doneToday,
            trailing: '${done.length}',
            collapsible: true,
            children: _rows(done),
          ),
      ],
    );
  }

  List<Widget> _rows(List<TaskItem> items, {bool large = false}) => [
    for (final item in items)
      TaskRow(key: ValueKey(item.task.id), item: item, large: large),
  ];
}

class _UnfinishedBanner extends StatelessWidget {
  const _UnfinishedBanner({required this.count, required this.onReview});

  final int count;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(child: Text(l10n.reviewBanner(count))),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: onReview, child: Text(l10n.reviewOpen)),
        ],
      ),
    );
  }
}
