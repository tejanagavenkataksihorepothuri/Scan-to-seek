import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../services/auth_service.dart';
import '../../../models/user_model.dart';

// Events
abstract class AuthEvent {}

class AuthStarted extends AuthEvent {}

class AuthSignInRequested extends AuthEvent {
  final String email;
  final String password;

  AuthSignInRequested({required this.email, required this.password});
}

class AuthSignInWithUsernameRequested extends AuthEvent {
  final String username;
  final String password;

  AuthSignInWithUsernameRequested({required this.username, required this.password});
}

class AuthSignOutRequested extends AuthEvent {}

class AuthUserChanged extends AuthEvent {
  final User? user;

  AuthUserChanged(this.user);
}

class AuthCreateUserRequested extends AuthEvent {
  final String email;
  final String password;
  final String displayName;
  final String role;
  final String createdBy;
  final List<String>? teamMembers;
  final List<String>? assignedEvents;

  AuthCreateUserRequested({
    required this.email,
    required this.password,
    required this.displayName,
    required this.role,
    required this.createdBy,
    this.teamMembers,
    this.assignedEvents,
  });
}

class AuthPasswordResetRequested extends AuthEvent {
  final String email;

  AuthPasswordResetRequested({required this.email});
}

class AuthPasswordChangeRequested extends AuthEvent {
  final String currentPassword;
  final String newPassword;

  AuthPasswordChangeRequested({
    required this.currentPassword,
    required this.newPassword,
  });
}

class AuthProfileUpdateRequested extends AuthEvent {
  final String? displayName;
  final String? profileImage;
  final Map<String, dynamic>? preferences;

  AuthProfileUpdateRequested({
    this.displayName,
    this.profileImage,
    this.preferences,
  });
}

// States
abstract class AuthState {}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  final UserModel user;

  AuthAuthenticated({required this.user});
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;

  AuthError({required this.message});
}

class AuthPasswordResetSent extends AuthState {
  final String email;

  AuthPasswordResetSent({required this.email});
}

class AuthPasswordChanged extends AuthState {}

class AuthProfileUpdated extends AuthState {}

class AuthUserCreated extends AuthState {
  final UserModel user;

  AuthUserCreated({required this.user});
}

// BLoC
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthService _authService;

  AuthBloc({required AuthService authService})
      : _authService = authService,
        super(AuthInitial()) {
    
    on<AuthStarted>(_onAuthStarted);
    on<AuthSignInRequested>(_onSignInRequested);
    on<AuthSignInWithUsernameRequested>(_onSignInWithUsernameRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
    on<AuthUserChanged>(_onUserChanged);
    on<AuthCreateUserRequested>(_onCreateUserRequested);
    on<AuthPasswordResetRequested>(_onPasswordResetRequested);
    on<AuthPasswordChangeRequested>(_onPasswordChangeRequested);
    on<AuthProfileUpdateRequested>(_onProfileUpdateRequested);

    // Listen to auth state changes
    _authService.authStateChanges.listen((user) {
      add(AuthUserChanged(user));
    });
  }

  Future<void> _onAuthStarted(AuthStarted event, Emitter<AuthState> emit) async {
    try {
      final user = _authService.currentUser;
      if (user != null) {
        final userModel = await _authService.getUserData(user.uid);
        if (userModel != null && userModel.isActive) {
          emit(AuthAuthenticated(user: userModel));
        } else {
          await _authService.signOut();
          emit(AuthUnauthenticated());
        }
      } else {
        emit(AuthUnauthenticated());
      }
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onSignInRequested(
    AuthSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final userModel = await _authService.signInWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      if (userModel != null) {
        emit(AuthAuthenticated(user: userModel));
      } else {
        emit(AuthError(message: 'Sign in failed'));
      }
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onSignInWithUsernameRequested(
    AuthSignInWithUsernameRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final userModel = await _authService.signInWithUsernameAndPassword(
        username: event.username,
        password: event.password,
      );

      if (userModel != null) {
        emit(AuthAuthenticated(user: userModel));
      } else {
        emit(AuthError(message: 'Sign in failed'));
      }
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authService.signOut();
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onUserChanged(
    AuthUserChanged event,
    Emitter<AuthState> emit,
  ) async {
    if (event.user != null) {
      try {
        final userModel = await _authService.getUserData(event.user!.uid);
        if (userModel != null && userModel.isActive) {
          emit(AuthAuthenticated(user: userModel));
        } else {
          emit(AuthUnauthenticated());
        }
      } catch (e) {
        emit(AuthError(message: e.toString()));
      }
    } else {
      emit(AuthUnauthenticated());
    }
  }

  Future<void> _onCreateUserRequested(
    AuthCreateUserRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      final userModel = await _authService.createUser(
        email: event.email,
        password: event.password,
        displayName: event.displayName,
        role: event.role,
        createdBy: event.createdBy,
        teamMembers: event.teamMembers,
        assignedEvents: event.assignedEvents,
      );

      if (userModel != null) {
        emit(AuthUserCreated(user: userModel));
      } else {
        emit(AuthError(message: 'User creation failed'));
      }
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onPasswordResetRequested(
    AuthPasswordResetRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authService.resetPassword(event.email);
      emit(AuthPasswordResetSent(email: event.email));
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onPasswordChangeRequested(
    AuthPasswordChangeRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authService.changePassword(
        currentPassword: event.currentPassword,
        newPassword: event.newPassword,
      );
      emit(AuthPasswordChanged());
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onProfileUpdateRequested(
    AuthProfileUpdateRequested event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthAuthenticated) {
      emit(AuthLoading());
      try {
        final currentUser = (state as AuthAuthenticated).user;
        await _authService.updateUserProfile(
          userId: currentUser.id,
          displayName: event.displayName,
          profileImage: event.profileImage,
          preferences: event.preferences,
        );

        // Reload user data
        final updatedUser = await _authService.getUserData(currentUser.id);
        if (updatedUser != null) {
          emit(AuthAuthenticated(user: updatedUser));
        } else {
          emit(AuthError(message: 'Failed to reload user data'));
        }
      } catch (e) {
        emit(AuthError(message: e.toString()));
      }
    }
  }
}
