import 'package:flutter/material.dart';

import '../../../core/constants.dart';

/// Asks for a watchlist name. [onSubmit] returns an error message to show
/// inline, or null to close the dialog.
Future<void> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String action,
  String initial = '',
  required String? Function(String name) onSubmit,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _NameDialog(
      title: title,
      action: action,
      initial: initial,
      onSubmit: onSubmit,
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.action,
    required this.initial,
    required this.onSubmit,
  });

  final String title;
  final String action;
  final String initial;
  final String? Function(String name) onSubmit;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.onSubmit(_controller.text);
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: kMaxWatchlistNameLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: 'Name', errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
