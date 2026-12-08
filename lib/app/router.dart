import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_motion.dart';
import '../features/auth/screens/sign_in_screen.dart';
import '../features/home/screens/home_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String signIn = '/sign-in';
  static const String home = '/home';
}

CustomTransitionPage<void> _fadeSlidePage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    transitionDuration: AppMotion.normal,
    reverseTransitionDuration: AppMotion.fast,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.standard,
      );

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.signIn,
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(
      path: AppRoutes.signIn,
      pageBuilder: (context, state) => _fadeSlidePage(
        key: state.pageKey,
        child: const SignInScreen(),
      ),
    ),
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (context, state) => _fadeSlidePage(
        key: state.pageKey,
        child: const HomeScreen(),
      ),
    ),
  ],
);
