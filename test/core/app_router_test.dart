import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kayutangan_heritage/core/routing/app_router.dart';
import 'package:kayutangan_heritage/core/routing/app_routes.dart';
import 'package:kayutangan_heritage/features/auth/data/session/session_store.dart';
import 'package:kayutangan_heritage/features/auth/domain/entities/user.dart';

String? _routeName(Route<dynamic> route) => route.settings.name;

void main() {
  test('protected routes redirect to login when signed out', () {
    final router = AppRouter(sessionStore: SessionStore());

    final route = router.onGenerateRoute(
      const RouteSettings(name: AppRoutes.myTickets),
    );
    expect(_routeName(route), AppRoutes.login);

    final publicRoute = router.onGenerateRoute(
      const RouteSettings(name: AppRoutes.register),
    );
    expect(_routeName(publicRoute), AppRoutes.register);
  });

  test('admin route is blocked for visitors and allowed for admins', () {
    final session = SessionStore()
      ..setUser(const User(id: '1', name: 'Nina', email: 'n@e.co'));
    final router = AppRouter(sessionStore: session);

    final blocked = router.onGenerateRoute(
      const RouteSettings(name: AppRoutes.adminPlacePhoto),
    ) as MaterialPageRoute<dynamic>;
    expect(
      blocked.builder(_FakeContext()).runtimeType.toString(),
      'RouteErrorPage',
    );

    session.setUser(
      const User(id: '2', name: 'Admin', email: 'a@e.co', role: UserRole.admin),
    );
    final allowed = router.onGenerateRoute(
      const RouteSettings(name: AppRoutes.adminPlacePhoto),
    ) as MaterialPageRoute<dynamic>;
    expect(
      allowed.builder(_FakeContext()).runtimeType.toString(),
      'PlacePhotoCapturePage',
    );
  });

  test('invalid arguments produce a not-found page instead of crashing', () {
    final session = SessionStore()
      ..setUser(const User(id: '1', name: 'Nina', email: 'n@e.co'));
    final router = AppRouter(sessionStore: session);

    final route = router.onGenerateRoute(
      const RouteSettings(name: AppRoutes.ticketDetail, arguments: 42),
    ) as MaterialPageRoute<dynamic>;
    expect(
      route.builder(_FakeContext()).runtimeType.toString(),
      'RouteErrorPage',
    );
  });
}

class _FakeContext extends Fake implements BuildContext {}
