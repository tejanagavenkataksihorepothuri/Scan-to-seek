import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../presentation/blocs/auth/auth_bloc.dart';
import '../presentation/pages/splash/splash_page.dart';
import '../presentation/pages/auth/login_page.dart';
import '../presentation/pages/common/profile_page.dart';
import '../presentation/pages/admin/admin_dashboard_page.dart';
import '../presentation/pages/admin/manage_coordinators_page.dart';
import '../presentation/pages/admin/manage_teams_page.dart';
import '../presentation/pages/admin/event_management_page.dart';
import '../presentation/pages/admin/global_analytics_page.dart';
import '../presentation/pages/coordinator/coordinator_dashboard_page.dart';
import '../presentation/pages/coordinator/create_hunt_page.dart';
import '../presentation/pages/coordinator/question_bank_page.dart';
import '../presentation/pages/coordinator/team_monitoring_page.dart';
import '../presentation/pages/coordinator/qr_code_manager_page.dart';
import '../presentation/pages/team/team_dashboard_page.dart';
import '../presentation/pages/team/hunt_selection_page.dart';
import '../presentation/pages/team/qr_scanner_page.dart';
import '../presentation/pages/team/question_interface_page.dart';
import '../presentation/pages/team/results_page.dart';
import '../presentation/pages/team/leaderboard_page.dart';
import '../core/constants.dart';

class AppRouter {
  static GoRouter createRouter(AuthBloc authBloc) {
    return GoRouter(
      initialLocation: '/splash',
      redirect: (context, state) {
        final authState = authBloc.state;
        final isAuthenticating = state.uri.path == '/splash';
        final isLoggingIn = state.uri.path == '/login';

        // If user is not authenticated and not on login/splash page
        if (authState is AuthUnauthenticated && !isLoggingIn && !isAuthenticating) {
          return '/login';
        }

        // If user is authenticated and on login/splash page
        if (authState is AuthAuthenticated && (isLoggingIn || isAuthenticating)) {
          final user = authState.user;
          switch (user.role) {
            case AppConstants.adminRole:
              return '/admin/dashboard';
            case AppConstants.coordinatorRole:
              return '/coordinator/dashboard';
            case AppConstants.teamRole:
              return '/team/dashboard';
            default:
              return '/login';
          }
        }

        return null; // No redirect needed
      },
      routes: [
        // Common Routes
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfilePage(),
        ),

        // Admin Routes
        GoRoute(
          path: '/admin/dashboard',
          builder: (context, state) => const AdminDashboardPage(),
        ),
        GoRoute(
          path: '/admin/coordinators',
          builder: (context, state) => const ManageCoordinatorsPage(),
        ),
        GoRoute(
          path: '/admin/teams',
          builder: (context, state) => const ManageTeamsPage(),
        ),
        GoRoute(
          path: '/admin/events',
          builder: (context, state) => const EventManagementPage(),
        ),
        GoRoute(
          path: '/admin/analytics',
          builder: (context, state) => const GlobalAnalyticsPage(),
        ),

        // Coordinator Routes
        GoRoute(
          path: '/coordinator/dashboard',
          builder: (context, state) => const CoordinatorDashboardPage(),
        ),
        GoRoute(
          path: '/coordinator/create-hunt',
          builder: (context, state) => const CreateHuntPage(),
        ),
        GoRoute(
          path: '/coordinator/questions',
          builder: (context, state) => const QuestionBankPage(),
        ),
        GoRoute(
          path: '/coordinator/teams',
          builder: (context, state) => const TeamMonitoringPage(),
        ),
        GoRoute(
          path: '/coordinator/qr-codes',
          builder: (context, state) => const QRCodeManagerPage(),
        ),

        // Team Routes
        GoRoute(
          path: '/team/dashboard',
          builder: (context, state) => const TeamDashboardPage(),
        ),
        GoRoute(
          path: '/team/hunts',
          builder: (context, state) => const HuntSelectionPage(),
        ),
        GoRoute(
          path: '/team/scanner',
          builder: (context, state) => const QRScannerPage(),
        ),
        GoRoute(
          path: '/team/question/:questionId',
          builder: (context, state) {
            final questionId = state.pathParameters['questionId']!;
            final huntId = state.uri.queryParameters['huntId'];
            return QuestionInterfacePage(
              questionId: questionId,
              huntId: huntId,
            );
          },
        ),
        GoRoute(
          path: '/team/results/:huntId',
          builder: (context, state) {
            final huntId = state.pathParameters['huntId']!;
            return ResultsPage(huntId: huntId);
          },
        ),
        GoRoute(
          path: '/team/leaderboard',
          builder: (context, state) {
            final eventId = state.uri.queryParameters['eventId'];
            final huntId = state.uri.queryParameters['huntId'];
            return LeaderboardPage(
              eventId: eventId,
              huntId: huntId,
            );
          },
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(
          title: const Text('Page Not Found'),
          backgroundColor: const Color(AppConstants.errorRed),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 64,
                color: Color(AppConstants.errorRed),
              ),
              const SizedBox(height: 16),
              Text(
                'Page not found: ${state.uri.path}',
                style: const TextStyle(fontSize: 18),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go('/login'),
                child: const Text('Go to Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
