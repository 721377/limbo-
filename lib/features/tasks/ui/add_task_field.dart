import 'package:flutter/material.dart';

import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/page_body.dart';

/// One line to add a task with Enter. The text stays if [onAdd] returns false.
class AddTaskField extends StatefulWidget {
  const AddTaskField({
    super.key,
    required this.hint,
    required this.onAdd,
    this.focusNode,
  });

  final String hint;
  final Future<bool> Function(String title) onAdd;
  final FocusNode? focusNode;

  @override
  State<AddTaskField> createState() => _AddTaskFieldState();
}

class _AddTaskFieldState extends State<AddTaskField> {
  final _controller = TextEditingController();
  late final _focusNode = widget.focusNode ?? FocusNode();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _saving) return;
    _saving = true;
    try {
      final added = await widget.onAdd(title);
      if (added && mounted) _controller.clear();
    } finally {
      _saving = false;
    }
    if (mounted) _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final active = context.colors.surfaceContainerHighest;
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      onEditingComplete: _submit,
      style: context.texts.bodyMedium,
      decoration: InputDecoration(
        hintText: widget.hint,
        fillColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? active
              : Colors.transparent,
        ),
        hoverColor: active,
        // The plus sits exactly under the check circles of the rows.
        prefixIcon: const Padding(
          padding: EdgeInsets.only(left: PageBody.inset, right: 8),
          child: Icon(Icons.add, size: 18),
        ),
        prefixIconConstraints: const BoxConstraints(),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: _noBorder,
        enabledBorder: _noBorder,
        focusedBorder: _noBorder,
      ),
    );
  }

  static const _noBorder = OutlineInputBorder(
    borderSide: BorderSide.none,
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );
}
