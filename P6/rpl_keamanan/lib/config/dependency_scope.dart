import 'package:flutter/widgets.dart';
import 'dependency_injector.dart';

class DependencyScope extends InheritedWidget {
  final DependencyInjector injector;

  const DependencyScope({
    super.key,
    required this.injector,
    required super.child,
  });

  static DependencyInjector of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<
        DependencyScope>();

    assert(
      scope != null,
      'DependencyScope tidak ditemukan.',
    );

    return scope!.injector;
  }

  @override
  bool updateShouldNotify(DependencyScope oldWidget) {
    return injector != oldWidget.injector;
  }
}