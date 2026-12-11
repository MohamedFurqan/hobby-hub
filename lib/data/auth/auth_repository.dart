import 'package:firebase_auth/firebase_auth.dart';
import 'package:hobby_hub/domain/auth/auth_result.dart';

/// Data layer repository wrapping Firebase Authentication.
class AuthRepository {
  final FirebaseAuth _firebaseAuth;

  AuthRepository({FirebaseAuth? firebaseAuth})
    : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  /// Stream of authentication state changes.
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  /// Current authenticated user or null.
  User? get currentUser => _firebaseAuth.currentUser;

  /// Register new user with email and password.
  Future<AuthResult> register({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return AuthSuccess(userId: credential.user?.uid);
    } on FirebaseAuthException catch (e) {
      return AuthFailure(_mapAuthError(e));
    } catch (_) {
      return const AuthFailure(
        'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Sign in existing user with email and password.
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return AuthSuccess(userId: credential.user?.uid);
    } on FirebaseAuthException catch (e) {
      return AuthFailure(_mapAuthError(e));
    } catch (_) {
      return const AuthFailure(
        'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Sign out current user.
  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }

  /// Maps Firebase error codes to user-friendly messages.
  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters long.';
      case 'user-not-found':
        return 'No account found with this email address.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password. Please try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait before trying again.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return 'Authentication failed. Please try again later.';
    }
  }
}
