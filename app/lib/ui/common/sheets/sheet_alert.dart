import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'package:spendwise/ui/theme/palette_colors.dart';
import 'package:spendwise/ui/theme/spendwise_text.dart';

enum SheetAlertSeverity { error, warning }

class SheetAlertData extends Equatable {
  const SheetAlertData({
    required this.message,
    required this.severity,
    this.actionLabel,
  });

  final String message;

  final SheetAlertSeverity severity;

  final String? actionLabel;

  @override
  List<Object?> get props => [message, severity, actionLabel];
}

class SheetAlert extends StatelessWidget {
  const SheetAlert({super.key, required this.data, this.onAction});

  final SheetAlertData data;

  final VoidCallback? onAction;

  static const _actionGap = 8.0;

  static const _cornerRadius = 10.0;

  static const _shadowColor = sheetAlertShadowColor;

  static const _shadowBlur = 14.0;

  static const _shadowOffset = Offset(0, 4);

  static const _horizontalPadding = 12.0;

  static const _verticalPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground) = switch (data.severity) {
      SheetAlertSeverity.error => (colors.errorBg, colors.error),
      SheetAlertSeverity.warning => (colors.noticeBg, colors.notice),
    };
    final actionLabel = data.actionLabel;
    final onAction = this.onAction;
    final message = Text(
      data.message,
      style: context.text.body.copyWith(color: foreground),
    );
    final action = actionLabel != null && onAction != null
        ? _BannerAction(label: actionLabel, onPressed: onAction)
        : null;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        message,
        if (action != null) ...[const SizedBox(height: _actionGap), action],
      ],
    );
    final decoration = BoxDecoration(
      color: background,
      border: Border.all(color: foreground),
      borderRadius: BorderRadius.circular(_cornerRadius),
      boxShadow: const [
        BoxShadow(
          color: _shadowColor,
          blurRadius: _shadowBlur,
          offset: _shadowOffset,
        ),
      ],
    );

    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: decoration,
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: _verticalPadding,
        ),
        child: content,
      ),
    );
  }
}

class _BannerAction extends StatelessWidget {
  const _BannerAction({required this.label, required this.onPressed});

  final String label;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(onPressed: onPressed, child: Text(label));
  }
}
