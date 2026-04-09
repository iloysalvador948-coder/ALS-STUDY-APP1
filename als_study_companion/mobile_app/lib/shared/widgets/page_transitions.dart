import 'package:flutter/material.dart';

class FadePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  FadePageRoute({required this.page})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 300),
      );
}

class SlidePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SlidePageRoute({required this.page})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      );
}

class ScalePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  ScalePageRoute({required this.page})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
            ),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      );
}

class SlideUpPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SlideUpPageRoute({required this.page})
    : super(
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.0, 1.0);
          const end = Offset.zero;
          const curve = Curves.easeOutCubic;

          var tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: curve));

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      );
}

class AnimatedNavigation {
  static void push(
    BuildContext context,
    Widget page, {
    PageTransition? transition,
  }) {
    Navigator.of(
      context,
    ).push(_getRoute(page, transition ?? PageTransition.fade));
  }

  static void pushReplacement(
    BuildContext context,
    Widget page, {
    PageTransition? transition,
  }) {
    Navigator.of(
      context,
    ).pushReplacement(_getRoute(page, transition ?? PageTransition.fade));
  }

  static Future<T?> pushAndWait<T>(
    BuildContext context,
    Widget page, {
    PageTransition? transition,
  }) {
    return Navigator.of(
      context,
    ).push<T>(_getRoute(page, transition ?? PageTransition.fade));
  }

  static PageRoute<T> _getRoute<T>(Widget page, PageTransition transition) {
    switch (transition) {
      case PageTransition.fade:
        return FadePageRoute(page: page);
      case PageTransition.slide:
        return SlidePageRoute(page: page);
      case PageTransition.scale:
        return ScalePageRoute(page: page);
      case PageTransition.slideUp:
        return SlideUpPageRoute(page: page);
    }
  }
}

enum PageTransition { fade, slide, scale, slideUp }

class PageTransitionSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const PageTransitionSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.05, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class AnimatedContainerWidget extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Curve curve;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? color;
  final double? borderRadius;

  const AnimatedContainerWidget({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 300),
    this.curve = Curves.easeInOut,
    this.padding,
    this.margin,
    this.color,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: duration,
      curve: curve,
      builder: (context, value, child) {
        return TweenAnimationBuilder<EdgeInsets?>(
          tween: EdgeInsetsTween(end: margin),
          duration: duration,
          curve: curve,
          builder: (context, marginValue, child) {
            return Container(
              margin: marginValue,
              padding: padding,
              decoration: BoxDecoration(
                color: value,
                borderRadius: BorderRadius.circular(borderRadius ?? 0),
              ),
              child: child,
            );
          },
          child: child,
        );
      },
      child: child,
    );
  }
}
