import 'package:flutter/widgets.dart';

import 'app_dependencies.dart';

/// Menyediakan [AppDependencies] ke seluruh widget tree, menggantikan
/// pola lama yang meneruskan 7 ViewModel lewat konstruktor setiap halaman.
class AppScope extends InheritedWidget {
  final AppDependencies dependencies;

  const AppScope({super.key, required this.dependencies, required super.child});

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope tidak ditemukan di widget tree.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}

extension AppScopeContext on BuildContext {
  AppDependencies get deps => AppScope.of(this);
}
