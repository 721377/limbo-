import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/time/today_provider.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/day_text.dart';
import '../../../core/ui/page_body.dart';
import '../../focus/logic/focus_controller.dart';
import '../../focus/ui/start_button.dart';
import '../data/task_repository.dart';
import 'check_circle.dart';
import 'task_actions.dart';
import 'task_editor.dart';

/// A task in a list. With the keyboard: S starts a focus session, Space
/// finishes it, Enter edits it, M moves it between the main tasks and Later, Delete deletes it.
class TaskRow extends ConsumerStatefulWidget {
  const TaskRow({
    super.key,
    required this.item,
    this.showProject = true,
    this.large = false,
  });

  final TaskItem item;
  final bool showProject;

  /// The larger style of the main tasks.
  final bool large;

  @override
  ConsumerState<TaskRow> createState() => _TaskRowState();
}

class _TaskRowState extends ConsumerState<TaskRow> {
  bool _hovered = false;
  bool _focused = false;

  Task get _task => widget.item.task;
  bool get _isOpen => _task.status == TaskStatus.open;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isAltPressed) {
      return KeyEventResult.ignored;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.space:
        toggleDone(context, ref, _task);
      case LogicalKeyboardKey.enter || LogicalKeyboardKey.numpadEnter
          when _isOpen:
        showTaskEditor(context, _task);
      case LogicalKeyboardKey.keyS when _isOpen:
        ref.read(focusControllerProvider.notifier).start(_task);
      case LogicalKeyboardKey.keyM when _isOpen:
        toggleMain(context, ref, _task);
      case LogicalKeyboardKey.delete when _isOpen:
        deleteTask(context, ref, _task);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  bool get _isMainToday =>
      _task.isMain && _task.plannedDate == ref.watch(todayProvider);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final active = _hovered || _focused;
    return Focus(
      onKeyEvent: _onKey,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: MouseRegion(
        cursor: _isOpen ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _isOpen ? () => showTaskEditor(context, _task) : null,
          child: Container(
            constraints: BoxConstraints(minHeight: widget.large ? 44 : 38),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _focused ? colors.outline : Colors.transparent,
              ),
            ),
            decoration: BoxDecoration(
              color: active ? colors.surfaceContainerHighest : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  _buildContent(context, constraints.maxWidth, active),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, double width, bool active) {
    final l10n = context.l10n;
    final colors = context.colors;
    final project = widget.item.project;
    final style = widget.large
        ? context.texts.bodyLarge
        : context.texts.bodyMedium;
    return Row(
      children: [
        CheckCircle(
          done: !_isOpen,
          color: project == null ? colors.outline : Color(project.color),
          tooltip: _isOpen ? l10n.markDone : l10n.markOpen,
          onTap: () => toggleDone(context, ref, _task),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              _task.title,
              style: _isOpen
                  ? style
                  : style?.copyWith(
                      color: colors.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: colors.onSurfaceVariant,
                    ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: width * 0.4),
          // While the row is hovered or focused, the actions replace the
          // details.
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              Opacity(
                opacity: active && _isOpen ? 0 : 1,
                alwaysIncludeSemantics: true,
                child: _buildDetails(context),
              ),
              if (_isOpen)
                IgnorePointer(
                  ignoring: !active,
                  child: Opacity(
                    opacity: active ? 1 : 0,
                    alwaysIncludeSemantics: true,
                    child: _buildActions(context),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: PageBody.inset),
      ],
    );
  }

  Widget _buildDetails(BuildContext context) {
    final project = widget.item.project;
    final details = [
      if (project != null && widget.showProject) '#${project.tag}',
      if (_task.estimateMinutes case final minutes?)
        context.l10n.minutesShort(minutes),
      if (_task.plannedDate case final date? when _isOpen && !_isMainToday)
        dayText(context, date),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, text) in details.indexed)
          Flexible(
            child: Padding(
              padding: EdgeInsets.only(left: index == 0 ? 0 : 12),
              child: Text(
                text,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: context.texts.bodySmall,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final l10n = context.l10n;
    return ExcludeFocus(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StartButton(_task),
          IconButton(
            tooltip: _isMainToday ? l10n.moveToLater : l10n.makeMain,
            icon: Icon(
              _isMainToday ? Icons.arrow_downward : Icons.arrow_upward,
            ),
            onPressed: () => toggleMain(context, ref, _task),
          ),
          IconButton(
            tooltip: l10n.deleteTask,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => deleteTask(context, ref, _task),
          ),
        ],
      ),
    );
  }
}
