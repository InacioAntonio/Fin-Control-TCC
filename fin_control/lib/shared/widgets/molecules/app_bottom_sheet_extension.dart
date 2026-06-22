import 'package:flutter/material.dart';
import 'package:fin_control/shared/widgets/app_bottom_sheet.dart';

extension AppBottomSheetExtension on BuildContext {
  Future<T?> showAppBottomSheet<T>({
    String? title,
    String? subtitle,
    required Widget child,
    bool showHandle = true,
    bool showCloseButton = true,
    Widget? trailing,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return showModalBottomSheet<T>(
      context: this,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      builder: (context) => AppBottomSheet(
        title: title,
        subtitle: subtitle,
        showHandle: showHandle,
        showCloseButton: showCloseButton,
        trailing: trailing,
        child: child,
      ),
    );
  }

  Future<T?> showAppDialog<T>({
    String? title,
    String? subtitle,
    required Widget child,
    List<Widget>? actions,
    bool barrierDismissible = false,
  }) {
    return showDialog<T>(
      context: this,
      barrierDismissible: barrierDismissible,
      builder: (context) => AppDialog(
        title: title,
        subtitle: subtitle,
        actions: actions,
        child: child,
      ),
    );
  }
}
