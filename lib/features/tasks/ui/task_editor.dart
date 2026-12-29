import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/time/local_date.dart';
import '../../../core/ui/async_view.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/day_text.dart';
import '../../../core/ui/labeled_field.dart';
import '../../focus/logic/session_time.dart';
import '../../projects/data/project_repository.dart';
import '../../projects/logic/project_board.dart';
import '../../settings/data/settings_repository.dart';
import '../data/task_repository.dart';
import 'main_limit.dart';
import 'task_actions.dart';

Future<void> showTaskEditor(BuildContext context, Task task) => showDialog(
  context: context,
  builder: (_) => _TaskEditor(task: task),
);

class _TaskEditor extends ConsumerStatefulWidget {
  const _TaskEditor({required this.task});

  final Task task;

  @override
  ConsumerState<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends ConsumerState<_TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task.title);
  late final _minutes = TextEditingController(
    text: widget.task.estimateMinutes?.toString(),
  );
  late String? _projectId = widget.task.projectId;
  late LocalDate? _date = widget.task.plannedDate;

  @override
  void dispose() {
    _title.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final tasks = ref.read(taskRepositoryProvider);
    final title = _title.text.trim();
    final minutes = int.tryParse(_minutes.text);
    final saved = await saveWithMainLimit(
      context,
      title: title,
      save: (answer) => tasks.edit(
        widget.task.id,
        title: title,
        projectId: _projectId,
        plannedDate: _date,
        estimateMinutes: minutes == 0 ? null : minutes,
        answer: answer,
      ),
    );
    if (saved && mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await pickDay(context, initial: _date?.toDateTime());
    if (picked != null) setState(() => _date = LocalDate.of(picked));
  }

  Widget _buildProjectField(List<ProjectOverview> all) {
    final projects = [
      for (final item in all)
        if (item.project.status == ProjectStatus.active ||
            item.project.id == widget.task.projectId)
          item.project,
    ];
    return DropdownButtonFormField<String?>(
      initialValue: _projectId,
      isExpanded: true,
      borderRadius: BorderRadius.circular(10),
      style: context.texts.bodyMedium,
      items: [
        DropdownMenuItem(child: Text(context.l10n.noProject)),
        for (final project in projects)
          DropdownMenuItem(
            value: project.id,
            child: Text(
              '${project.name}  #${project.tag}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: (id) => _projectId = id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = _date;
    final defaultMinutes = ref.watch(settingsProvider).value?.focusMinutes;
    return AlertDialog(
      title: Text(l10n.editTask),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: l10n.taskTitle,
                  child: TextFormField(
                    controller: _title,
                    autofocus: true,
                    style: context.texts.bodyMedium,
                    validator: (text) =>
                        text!.trim().isEmpty ? l10n.taskTitleRequired : null,
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
                LabeledField(
                  label: l10n.taskProject,
                  // The field needs the task's project among its options.
                  child: AsyncView(
                    value: ref.watch(projectsProvider),
                    builder: _buildProjectField,
                  ),
                ),
                LabeledField(
                  label: l10n.taskDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.fromLTRB(12, 2, 4, 2),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            date == null ? l10n.noDate : dayText(context, date),
                            style: context.texts.bodyMedium,
                          ),
                        ),
                        if (date != null)
                          IconButton(
                            tooltip: l10n.clearDate,
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => _date = null),
                          ),
                        IconButton(
                          tooltip: l10n.chooseDate,
                          icon: const Icon(Icons.calendar_today_outlined),
                          onPressed: _pickDate,
                        ),
                      ],
                    ),
                  ),
                ),
                LabeledField(
                  label: l10n.taskTime,
                  child: TextFormField(
                    controller: _minutes,
                    style: context.texts.bodyMedium,
                    decoration: InputDecoration(
                      hintText: defaultMinutes == null
                          ? null
                          : l10n.taskTimeHint(defaultMinutes),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final minutes in commonMinutes)
                      OutlinedButton(
                        onPressed: () => _minutes.text = '$minutes',
                        child: Text('$minutes'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.save)),
      ],
    );
  }
}
