import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/analyze/analyze_loading_screen.dart';
import '../features/auth/auth_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/memories/memories_screen.dart';
import '../features/memories/memory_detail_screen.dart';
import '../features/outcome/outcome_screen.dart';
import '../features/output/output_screen.dart';
import '../features/people/people_screen.dart';
import '../features/people/person_detail_screen.dart';
import '../features/people/person_edit_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/splash/splash_screen.dart';
import 'auth_controller.dart';

/// Bridges Riverpod auth state to go_router's [GoRouter.refreshListenable] and
/// centralises redirect logic.
class _RouterNotifier extends ChangeNotifier {
  _RouterNotifier(this.ref) {
    ref.listen<AuthState>(authControllerProvider, (_, __) => notifyListeners());
  }

  final Ref ref;

  String? redirect(BuildContext context, GoRouterState state) {
    final status = ref.read(authControllerProvider).status;
    final loc = state.matchedLocation;

    if (status == AuthStatus.unknown) {
      return loc == '/' ? null : '/';
    }
    if (status == AuthStatus.unauthenticated) {
      return loc == '/auth' ? null : '/auth';
    }
    // Authenticated: bounce away from splash/auth.
    if (loc == '/' || loc == '/auth') return '/home';
    return null;
  }
}

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/auth', builder: (_, __) => const AuthScreen()),

      // Full-screen analysis flow.
      GoRoute(
        path: '/analyze',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const AnalyzeLoadingScreen(),
      ),
      GoRoute(
        path: '/output',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const OutputScreen(),
      ),
      GoRoute(
        path: '/outcome',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            OutcomeScreen(sessionId: state.uri.queryParameters['sessionId']),
      ),

      // People sub-routes.
      GoRoute(
        path: '/person/new',
        parentNavigatorKey: _rootKey,
        builder: (_, __) => const PersonEditScreen(),
      ),
      GoRoute(
        path: '/person/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            PersonDetailScreen(personId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/person/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            PersonEditScreen(personId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/memory/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            MemoryDetailScreen(memoryId: state.pathParameters['id']!),
      ),

      // Bottom-nav shell.
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (_, __, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
          GoRoute(path: '/people', builder: (_, __) => const PeopleScreen()),
          GoRoute(path: '/memories', builder: (_, __) => const MemoriesScreen()),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
        ],
      ),
    ],
  );
});
