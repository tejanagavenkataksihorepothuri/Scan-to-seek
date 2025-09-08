import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart' as user_model;
import '../core/constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? get currentUser => _auth.currentUser;
  String? get currentUserId => _auth.currentUser?.uid;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Sign in with username and password
  Future<user_model.UserModel?> signInWithUsernameAndPassword({
    required String username,
    required String password,
  }) async {
    try {
      // First, find the user by username in Firestore
      final usernameQuery = await _firestore
          .collection(AppConstants.usersCollection)
          .where('metadata.preferences.username', isEqualTo: username)
          .limit(1)
          .get();

      if (usernameQuery.docs.isEmpty) {
        throw Exception('No user found with this username.');
      }

      final userDoc = usernameQuery.docs.first;
      final userData = user_model.UserModel.fromFirestore(userDoc);

      // Now sign in with the email associated with this username
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: userData.email,
        password: password,
      );

      if (result.user != null) {
        // Update last login time
        await _updateLastLogin(result.user!.uid);
        
        if (userData.isActive) {
          // Save user role to SharedPreferences
          await _saveUserRole(userData.role);
          return userData;
        } else {
          await signOut();
          throw Exception('User account is inactive');
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Sign in failed: ${e.toString()}');
    }
  }

  // Sign in with email and password
  Future<user_model.UserModel?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        // Update last login time
        await _updateLastLogin(result.user!.uid);
        
        // Get user data from Firestore
        final userModel = await getUserData(result.user!.uid);
        
        if (userModel != null && userModel.isActive) {
          // Save user role to SharedPreferences
          await _saveUserRole(userModel.role);
          return userModel;
        } else {
          await signOut();
          throw Exception('User account is inactive');
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Sign in failed: ${e.toString()}');
    }
  }

  // Create user account (Admin/Coordinator only)
  Future<user_model.UserModel?> createUser({
    required String email,
    required String password,
    required String displayName,
    required String role,
    required String createdBy,
    List<String>? teamMembers,
    List<String>? assignedEvents,
  }) async {
    try {
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        final userModel = user_model.UserModel(
          id: result.user!.uid,
          email: email,
          displayName: displayName,
          role: role,
          isActive: true,
          createdAt: DateTime.now(),
          metadata: user_model.UserMetadata(
            teamMembers: teamMembers,
            assignedEvents: assignedEvents,
          ),
        );

        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(result.user!.uid)
            .set(userModel.toFirestore());

        return userModel;
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('User creation failed: ${e.toString()}');
    }
  }

  // Get user data from Firestore
  Future<user_model.UserModel?> getUserData(String userId) async {
    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (doc.exists) {
        return user_model.UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user data: ${e.toString()}');
    }
  }

  // Update user profile
  Future<void> updateUserProfile({
    required String userId,
    String? displayName,
    String? profileImage,
    Map<String, dynamic>? preferences,
  }) async {
    try {
      final Map<String, dynamic> updates = {};
      
      if (displayName != null) {
        updates['displayName'] = displayName;
      }
      
      if (profileImage != null || preferences != null) {
        final currentUser = await getUserData(userId);
        if (currentUser != null) {
          final updatedMetadata = currentUser.metadata.copyWith(
            profileImage: profileImage,
            preferences: preferences,
          );
          updates['metadata'] = updatedMetadata.toMap();
        }
      }

      if (updates.isNotEmpty) {
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(userId)
            .update(updates);
      }
    } catch (e) {
      throw Exception('Failed to update user profile: ${e.toString()}');
    }
  }

  // Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('No user logged in');

      // Reauthenticate user
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);

      // Update password
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Password change failed: ${e.toString()}');
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Password reset failed: ${e.toString()}');
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      await _clearUserRole();
    } catch (e) {
      throw Exception('Sign out failed: ${e.toString()}');
    }
  }

  // Get user role from SharedPreferences
  Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.userRoleKey);
  }

  // Create coordinator (admin only)
  Future<user_model.UserModel?> createCoordinator({
    required String email,
    required String password,
    required String displayName,
    String? phone,
  }) async {
    return await createUser(
      email: email,
      password: password,
      displayName: displayName,
      role: 'coordinator',
      createdBy: currentUserId ?? '',
    );
  }

  // Deactivate user account (Admin only)
  Future<void> deactivateUser(String userId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .update({'isActive': false});
    } catch (e) {
      throw Exception('Failed to deactivate user: ${e.toString()}');
    }
  }

  // Activate user account (Admin only)
  Future<void> activateUser(String userId) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .update({'isActive': true});
    } catch (e) {
      throw Exception('Failed to activate user: ${e.toString()}');
    }
  }

  // Get users by role
  Future<List<user_model.UserModel>> getUsersByRole(String role) async {
    try {
      final querySnapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: role)
          .get();

      return querySnapshot.docs
          .map((doc) => user_model.UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get users by role: ${e.toString()}');
    }
  }

  // Check and create admin account if it doesn't exist
  Future<Map<String, String>> ensureAdminAccountExists() async {
    try {
      // Check if any admin user exists
      final adminQuery = await _firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: 'admin')
          .limit(1)
          .get();

      if (adminQuery.docs.isNotEmpty) {
        // Admin exists, return existing credentials
        final adminUser = user_model.UserModel.fromFirestore(adminQuery.docs.first);
        return {
          'exists': 'true',
          'email': adminUser.email,
          'message': 'Admin account already exists',
          'displayName': adminUser.displayName,
          'id': adminUser.id,
        };
      }

      // No admin exists, create one
      const String adminEmail = '23NG1A0543@scanseek.com'; // Using username as email domain
      const String adminUsername = '23NG1A0543';
      const String adminPassword = 'Teja@4569';
      const String adminDisplayName = 'Super Administrator';

      // Create the admin user
      final UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: adminEmail,
        password: adminPassword,
      );

      if (result.user != null) {
        final adminUserModel = user_model.UserModel(
          id: result.user!.uid,
          email: adminEmail,
          displayName: adminDisplayName,
          role: 'admin',
          isActive: true,
          createdAt: DateTime.now(),
          metadata: user_model.UserMetadata(
            preferences: {
              'isDefaultAdmin': true,
              'canCreateCoordinators': true,
              'canManageAllEvents': true,
              'username': adminUsername,
            },
          ),
        );

        // Save to Firestore
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(result.user!.uid)
            .set(adminUserModel.toFirestore());

        // Sign out the newly created admin (so current user session isn't affected)
        await _auth.signOut();

        return {
          'exists': 'false',
          'email': adminEmail,
          'username': adminUsername,
          'password': adminPassword,
          'displayName': adminDisplayName,
          'id': result.user!.uid,
          'message': 'Admin account created successfully',
        };
      }

      throw Exception('Failed to create admin user');
    } catch (e) {
      throw Exception('Failed to ensure admin account: ${e.toString()}');
    }
  }

  // Get admin credentials for display
  Future<Map<String, String>> getAdminCredentials() async {
    try {
      final adminQuery = await _firestore
          .collection(AppConstants.usersCollection)
          .where('role', isEqualTo: 'admin')
          .limit(1)
          .get();

      if (adminQuery.docs.isNotEmpty) {
        final adminUser = user_model.UserModel.fromFirestore(adminQuery.docs.first);
        return {
          'exists': 'true',
          'email': adminUser.email,
          'displayName': adminUser.displayName,
          'id': adminUser.id,
          'message': 'Admin account found',
        };
      } else {
        return {
          'exists': 'false',
          'message': 'No admin account found',
        };
      }
    } catch (e) {
      throw Exception('Failed to get admin credentials: ${e.toString()}');
    }
  }

  // Private helper methods
  Future<void> _updateLastLogin(String userId) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .update({'lastLoginAt': Timestamp.now()});
  }

  Future<void> _saveUserRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.userRoleKey, role);
  }

  Future<void> _clearUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.userRoleKey);
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many failed login attempts. Please try again later.';
      case 'email-already-in-use':
        return 'This email address is already in use.';
      case 'weak-password':
        return 'Password is too weak. Please choose a stronger password.';
      case 'invalid-email':
        return 'Invalid email address format.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      case 'requires-recent-login':
        return 'Please log in again to perform this action.';
      default:
        return 'Authentication error: ${e.message}';
    }
  }
}
