import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';

class AppAuthUser {
  const AppAuthUser({
    required this.uid,
    required this.email,
    this.isSimulatorFallback = false,
  });

  final String uid;
  final String? email;
  final bool isSimulatorFallback;
}

class AuthService {
  AuthService._() {
    _auth.authStateChanges().listen((user) {
      _controller.add(_fromFirebaseUser(user));
    });
  }

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final StreamController<AppAuthUser?> _controller =
      StreamController<AppAuthUser?>.broadcast();

  AppAuthUser? getCurrentUser() {
    return _fromFirebaseUser(_auth.currentUser);
  }

  bool isSimulatorFallbackUid(String userId) => false;

  Stream<AppAuthUser?> authStateChanges() async* {
    yield getCurrentUser();
    yield* _controller.stream;
  }

  Future<AppAuthUser> register({
    required String email,
    required String password,
  }) async {
    final userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    return _fromFirebaseUser(userCredential.user)!;
  }

  Future<AppAuthUser> login({
    required String email,
    required String password,
  }) async {
    final userCredential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return _fromFirebaseUser(userCredential.user)!;
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final email = user?.email;

    if (user == null || email == null || email.isEmpty) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'No signed-in user is available for password change.',
      );
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: currentPassword,
    );

    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  AppAuthUser? _fromFirebaseUser(User? user) {
    if (user == null) return null;
    return AppAuthUser(
      uid: user.uid,
      email: user.email,
    );
  }
}
