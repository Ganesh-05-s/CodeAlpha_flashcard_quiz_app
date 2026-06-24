import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../themes/app_theme.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;
  final bool useScaffold;
  final PreferredSizeWidget? appBar;

  const GradientBackground({
    super.key,
    required this.child,
    this.useScaffold = true,
    this.appBar,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final gradient = AppTheme.getGradient(isDarkMode);

    // Always use white icons/text on the gradient header
    const headerStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    );

    final decoration = BoxDecoration(gradient: gradient);

    // Wrap the provided appBar with a gradient-coloured background so
    // title text is always visible in both light and dark mode.
    PreferredSizeWidget? wrappedAppBar;
    if (appBar != null && appBar is AppBar) {
      final original = appBar as AppBar;
      wrappedAppBar = AppBar(
        key: original.key,
        leading: original.leading,
        automaticallyImplyLeading: original.automaticallyImplyLeading,
        title: original.title,
        actions: original.actions,
        bottom: original.bottom,
        flexibleSpace: original.flexibleSpace,
        backgroundColor: gradient.colors.first,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: headerStyle,
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actionsIconTheme: const IconThemeData(color: Colors.white),
        toolbarTextStyle: const TextStyle(color: Colors.white),
        scrolledUnderElevation: 0,
      );
    }

    if (useScaffold) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: wrappedAppBar ?? appBar,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: decoration,
          child: SafeArea(child: child),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: decoration,
      child: child,
    );
  }
}
