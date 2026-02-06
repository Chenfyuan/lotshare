import 'package:flutter/material.dart';
import '../main.dart';
import 'glass_widgets.dart';

void showAppToast(
  BuildContext context,
  String message, {
  bool? useGlass,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final scope =
      context.getElementForInheritedWidgetOfExactType<AppThemeScope>();
  final resolvedUseGlass = useGlass ??
      (scope?.widget is AppThemeScope
      ? (scope!.widget as AppThemeScope).notifier?.useGlassEffect ?? false
      : false);

  final content = Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Text(
      message,
      style: TextStyle(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  final decorated = resolvedUseGlass
      ? GlassSurface(
          blur: 24,
          opacity: 0.78,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.outlineVariant.withOpacity(0.6),
          ),
          child: content,
        )
      : Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outlineVariant.withOpacity(0.6),
            ),
          ),
          child: content,
        );

  //final bottom = MediaQuery.of(context).padding.bottom;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: Colors.transparent,
      content: decorated,
      margin: EdgeInsets.fromLTRB(16, 0, 16, 0),
      duration: const Duration(seconds: 2),
    ),
  );
}
