import 'package:flutter/material.dart';

import 'package:spendwise/ui/theme/spendwise_text.dart';

// MARK: - HistorySearchField
class HistorySearchField extends StatefulWidget {
  const HistorySearchField({
    super.key,
    required this.query,
    required this.onChanged,
  });

  final String query;

  final ValueChanged<String> onChanged;

  static const hint = 'Search entries';

  static const clearTooltip = 'Clear search';

  static const _searchIcon = Icons.search;

  static const _clearIcon = Icons.close;

  static const _iconSize = 18.0;

  @override
  State<HistorySearchField> createState() => _HistorySearchFieldState();
}

class _HistorySearchFieldState extends State<HistorySearchField> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.query);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyle = context.text.body.copyWith(color: colors.text);
    final hintStyle = context.text.body.copyWith(color: colors.subtext);
    final searchIcon = Icon(
      HistorySearchField._searchIcon,
      size: HistorySearchField._iconSize,
      color: colors.subtext,
    );
    final clearButton = IconButton(
      tooltip: HistorySearchField.clearTooltip,
      iconSize: HistorySearchField._iconSize,
      color: colors.subtext,
      icon: const Icon(HistorySearchField._clearIcon),
      onPressed: _clear,
    );
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isEmpty = _controller.text.isEmpty;
        final decoration = InputDecoration(
          hintText: HistorySearchField.hint,
          hintStyle: hintStyle,
          prefixIcon: searchIcon,
          suffixIcon: isEmpty ? null : clearButton,
        );
        return TextField(
          controller: _controller,
          focusNode: _focusNode,
          style: textStyle,
          cursorColor: colors.focus,
          decoration: decoration,
          textInputAction: TextInputAction.search,
          onChanged: widget.onChanged,
        );
      },
    );
  }
}
