import 'dart:async';

import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/di/app_scope.dart';
import 'core/localization/app_language.dart';
import 'core/localization/language_rebuild_scope.dart';
import 'core/routing/app_router.dart';
import 'core/routing/app_routes.dart';
import 'core/services/notification_payload.dart';
import 'core/theme/app_theme.dart';

class KayutanganApp extends StatefulWidget {
  final AppDependencies dependencies;

  const KayutanganApp({super.key, required this.dependencies});

  @override
  State<KayutanganApp> createState() => _KayutanganAppState();
}

class _KayutanganAppState extends State<KayutanganApp> {
  late final AppRouter _router = AppRouter(
    sessionStore: widget.dependencies.sessionStore,
  );
  final List<StreamSubscription<NotificationPayload>> _subscriptions = [];

  AppDependencies get _deps => widget.dependencies;

  @override
  void initState() {
    super.initState();
    final notifications = _deps.notificationService;
    _subscriptions
      ..add(notifications.onNotificationOpened.listen(_openFromNotification))
      ..add(notifications.onForegroundMessage.listen(_showForegroundMessage));
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _deps.dispose();
    super.dispose();
  }

  /// Navigasi saat notifikasi ditekan (background / terminated).
  void _openFromNotification(NotificationPayload payload) =>
      _deps.openNotification(payload);

  /// Notifikasi saat aplikasi terbuka ditampilkan sebagai snackbar.
  void _showForegroundMessage(NotificationPayload payload) {
    final messenger = _deps.messengerKey.currentState;
    final text = payload.title ?? payload.body;
    if (messenger == null || text == null) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        action: payload.type == NotificationType.general
            ? null
            : SnackBarAction(
                label: AppLanguage.t('Lihat', 'View'),
                onPressed: () => _openFromNotification(payload),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: _deps,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Kayutangan Heritage',
        theme: AppTheme.light(),
        navigatorKey: _deps.navigatorKey,
        scaffoldMessengerKey: _deps.messengerKey,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: _router.onGenerateRoute,
        // Saat bahasa berubah, seluruh halaman dibangun ulang dengan bahasa
        // baru tanpa kehilangan posisi navigasi.
        builder: (context, child) =>
            LanguageRebuildScope(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
