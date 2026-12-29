import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/labeled_field.dart';
import '../data/project_repository.dart';
import '../logic/project_tag.dart';

/// Each has a contrast of at least 3.5 on the light and the dark page.
const _palette = [
  0xFF5878D2,
  0xFF2B918A,
  0xFF57964A,
  0xFFAE7F1F,
  0xFFCB6239,
  0xFFC7577A,
  0xFF9168C6,
  0xFF75809A,
];

/// Creates a project, or edits [project].
Future<void> showProjectForm(BuildContext context, {Project? project}) =>
    showDialog(
      context: context,
      builder: (_) => _ProjectForm(project: project),
    );

class _ProjectForm extends ConsumerStatefulWidget {
  const _ProjectForm({this.project});

  final Project? project;

  @override
  ConsumerState<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends ConsumerState<_ProjectForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.project?.name);
  late final _tag = TextEditingController(text: widget.project?.tag);
  late final _nextStep = TextEditingController(text: widget.project?.nextStep);
  late final _folder = TextEditingController(text: widget.project?.folderPath);
  late int _color = widget.project?.color ?? _palette.first;

  /// A new project's tag follows its name until the user types a tag.
  late bool _tagFollowsName = widget.project == null;
  String? _takenTag;

  @override
  void dispose() {
    for (final controller in [_name, _tag, _nextStep, _folder]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    String? optional(TextEditingController controller) {
      final text = controller.text.trim();
      return text.isEmpty ? null : text;
    }

    final projects = ref.read(projectRepositoryProvider);
    final draft = ProjectDraft(
      name: _name.text.trim(),
      tag: normalizeTag(_tag.text),
      color: _color,
      nextStep: optional(_nextStep),
      folderPath: optional(_folder),
    );
    try {
      if (widget.project case final project?) {
        await projects.edit(project.id, draft);
      } else {
        await projects.create(draft);
      }
      if (mounted) Navigator.pop(context);
    } on TagTakenException catch (e) {
      _takenTag = e.tag;
      _form.currentState?.validate();
    }
  }

  Future<void> _browse() async {
    final path = await getDirectoryPath();
    if (path != null) _folder.text = path;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isNew = widget.project == null;
    return AlertDialog(
      title: Text(isNew ? l10n.newProject : l10n.editProject),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabeledField(
                  label: l10n.projectName,
                  child: TextFormField(
                    controller: _name,
                    autofocus: true,
                    style: context.texts.bodyMedium,
                    validator: (text) =>
                        text!.trim().isEmpty ? l10n.projectNameRequired : null,
                    onChanged: (name) {
                      if (_tagFollowsName) _tag.text = normalizeTag(name);
                    },
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
                LabeledField(
                  label: l10n.projectTag,
                  child: TextFormField(
                    controller: _tag,
                    style: context.texts.bodyMedium,
                    // Not prefixText, which hides while the field is empty.
                    decoration: InputDecoration(
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 12, right: 2),
                        child: Text('#', style: context.texts.bodySmall),
                      ),
                      prefixIconConstraints: const BoxConstraints(),
                    ),
                    validator: (text) {
                      final tag = normalizeTag(text!);
                      if (tag.isEmpty) return l10n.projectTagRequired;
                      if (tag == _takenTag) return l10n.projectTagTaken(tag);
                      return null;
                    },
                    onChanged: (_) => _tagFollowsName = false,
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
                LabeledField(
                  label: l10n.projectColor,
                  child: Wrap(
                    spacing: 2,
                    children: [
                      for (final (index, color) in _palette.indexed)
                        IconButton(
                          tooltip: l10n.projectColorOption(index + 1),
                          isSelected: color == _color,
                          icon: Icon(
                            color == _color ? Icons.check_circle : Icons.circle,
                            color: Color(color),
                            size: 22,
                          ),
                          onPressed: () => setState(() => _color = color),
                        ),
                    ],
                  ),
                ),
                LabeledField(
                  label: l10n.nextStep,
                  child: TextFormField(
                    controller: _nextStep,
                    style: context.texts.bodyMedium,
                    decoration: InputDecoration(hintText: l10n.optional),
                    onFieldSubmitted: (_) => _save(),
                  ),
                ),
                LabeledField(
                  label: l10n.projectFolder,
                  child: TextFormField(
                    controller: _folder,
                    style: context.texts.bodyMedium,
                    decoration: InputDecoration(
                      hintText: l10n.optional,
                      suffixIcon: IconButton(
                        tooltip: l10n.browse,
                        icon: const Icon(Icons.folder_open_outlined),
                        onPressed: _browse,
                      ),
                      suffixIconConstraints: const BoxConstraints(),
                    ),
                    onFieldSubmitted: (_) => _save(),
                  ),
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
        FilledButton(
          onPressed: _save,
          child: Text(isNew ? l10n.create : l10n.save),
        ),
      ],
    );
  }
}
