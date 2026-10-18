import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';

class ClinicalPageScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Future<void> Function()? onRefresh;
  final EdgeInsetsGeometry padding;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Color backgroundColor;
  final bool applySafeArea;
  final bool scrollable;

  const ClinicalPageScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.onRefresh,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0),
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.backgroundColor = AppColors.surface,
    this.applySafeArea = true,
    this.scrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(
      padding: padding,
      child: body,
    );

    if (scrollable) {
      content = SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: content,
      );
    }

    if (onRefresh != null) {
      content = RefreshIndicator(
        color: AppColors.primary,
        onRefresh: onRefresh!,
        child: scrollable
            ? content
            : CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: content,
                  ),
                ],
              ),
      );
    }

    if (applySafeArea) {
      content = SafeArea(child: content);
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: appBar,
      body: content,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
    );
  }
}
