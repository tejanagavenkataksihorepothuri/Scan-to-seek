import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import '../presentation/blocs/auth/auth_bloc.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'router.dart';
import 'theme.dart';
import 'constants.dart';

class ScanToSeekApp extends StatelessWidget {
  const ScanToSeekApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthService>(
          create: (context) => AuthService(),
        ),
        RepositoryProvider<FirestoreService>(
          create: (context) => FirestoreService(),
        ),
      ],
      child: BlocProvider(
        create: (context) => AuthBloc(
          authService: context.read<AuthService>(),
        )..add(AuthStarted()),
        child: const ScanToSeekAppView(),
      ),
    );
  }
}

class ScanToSeekAppView extends StatelessWidget {
  const ScanToSeekAppView({super.key});

  @override
  Widget build(BuildContext context) {
    final authBloc = context.read<AuthBloc>();
    final router = AppRouter.createRouter(authBloc);

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // Handle navigation based on auth state changes
        if (state is AuthAuthenticated) {
          router.refresh();
        } else if (state is AuthUnauthenticated) {
          router.refresh();
        }
      },
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: router,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaleFactor: MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.4),
            ),
            child: child!,
          );
        },
      ),
    );
  }
}
