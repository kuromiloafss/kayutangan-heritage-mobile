import 'package:flutter/material.dart';

import '../../features/account/presentation/views/account_info_page.dart';
import '../../features/account/presentation/views/edit_account_info_page.dart';
import '../../features/account/presentation/views/settings_page.dart';
import '../../features/admin/presentation/views/place_photo_capture_page.dart';
import '../../features/auth/data/session/session_store.dart';
import '../../features/auth/presentation/views/login_page.dart';
import '../../features/auth/presentation/views/register_page.dart';
import '../../features/auth/presentation/views/splash_page.dart';
import '../../features/auth/presentation/views/welcome_page.dart';
import '../../features/category/presentation/views/category_detail_page.dart';
import '../../features/category/presentation/views/place_detail_page.dart';
import '../../features/home/presentation/views/home_page.dart';
import '../../features/ticket/domain/entities/order.dart';
import '../../features/ticket/presentation/views/my_tickets_page.dart';
import '../../features/ticket/presentation/views/order_summary_page.dart';
import '../../features/ticket/presentation/views/payment_method_page.dart';
import '../../features/ticket/presentation/views/payment_page.dart';
import '../../features/ticket/presentation/views/payment_success_page.dart';
import '../../features/ticket/presentation/views/ticket_detail_page.dart';
import '../utils/app_logger.dart';
import 'app_routes.dart';
import 'route_error_page.dart';

/// Router terpusat dengan guard:
/// - route non-publik wajib login,
/// - route admin wajib role admin (least privilege),
/// - argumen tidak valid menghasilkan halaman error, bukan crash.
class AppRouter {
  final SessionStore sessionStore;

  const AppRouter({required this.sessionStore});

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? AppRoutes.splash;

    if (!AppRoutes.publicRoutes.contains(name) && !sessionStore.isLoggedIn) {
      return _page(const LoginPage(), RouteSettings(name: AppRoutes.login));
    }
    if (AppRoutes.adminRoutes.contains(name) && !sessionStore.isAdmin) {
      AppLogger.warning('Blocked non-admin access to $name');
      return _page(const RouteErrorPage.accessDenied(), settings);
    }

    final page = _build(name, settings.arguments);
    if (page == null) {
      AppLogger.warning('Unknown route or invalid arguments: $name');
      return _page(const RouteErrorPage.notFound(), settings);
    }
    return _page(page, settings);
  }

  Widget? _build(String name, Object? args) {
    switch (name) {
      case AppRoutes.splash:
        return const SplashPage();
      case AppRoutes.welcome:
        return const WelcomePage();
      case AppRoutes.login:
        return const LoginPage();
      case AppRoutes.register:
        return const RegisterPage();
      case AppRoutes.home:
        return const HomePage();
      case AppRoutes.categoryPlaces:
        return args is CategoryPlacesArgs
            ? CategoryDetailPage(args: args)
            : null;
      case AppRoutes.placeDetail:
        return args is PlaceDetailArgs ? PlaceDetailPage(args: args) : null;
      case AppRoutes.orderSummary:
        return args is Order ? OrderSummaryPage(order: args) : null;
      case AppRoutes.paymentMethod:
        return args is Order ? PaymentMethodPage(order: args) : null;
      case AppRoutes.payment:
        return args is Order ? PaymentPage(order: args) : null;
      case AppRoutes.paymentSuccess:
        return args is ReceiptArgs ? PaymentSuccessPage(args: args) : null;
      case AppRoutes.myTickets:
        return const MyTicketsPage();
      case AppRoutes.ticketDetail:
        return args is String && args.isNotEmpty
            ? TicketDetailPage(ticketCode: args)
            : null;
      case AppRoutes.accountInfo:
        return const AccountInfoPage();
      case AppRoutes.editAccount:
        return const EditAccountPage();
      case AppRoutes.settings:
        return const SettingsPage();
      case AppRoutes.adminPlacePhoto:
        return const PlacePhotoCapturePage();
    }
    return null;
  }

  Route<dynamic> _page(Widget page, RouteSettings settings) {
    return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
  }
}
