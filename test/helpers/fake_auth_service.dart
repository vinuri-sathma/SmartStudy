import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:smartstudy/services/auth_service.dart';

class FakeAuthUser implements User {
  @override
  final String uid;

  @override
  final String email;

  @override
  String? displayName;

  FakeAuthUser({required this.uid, required this.email, this.displayName});

  @override
  Future<void> updateDisplayName(String? displayName) async {
    this.displayName = displayName;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

class FakeUserCredential implements UserCredential {
  @override
  final User? user;

  FakeUserCredential(this.user);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

class FakeAuthService implements AuthService {
  final StreamController<User?> _userController =
      StreamController<User?>.broadcast();

  final Map<String, FakeAuthUser> _users = {};
  final Map<String, String> _passwords = {};

  User? _currentUser;

  int _nextId = 1;

  int registerCallCount = 0;
  int loginCallCount = 0;
  int logoutCallCount = 0;

  FirebaseAuthException? registerError;
  FirebaseAuthException? loginError;
  FirebaseAuthException? logoutError;
  FirebaseAuthException? profileUpdateError;

  Completer<void>? operationCompleter;

  FakeAuthService({FakeAuthUser? initialUser}) {
    if (initialUser != null) {
      _currentUser = initialUser;
      _users[initialUser.email] = initialUser;
      _passwords[initialUser.email] = 'StudyTest@123';
    }
  }

  @override
  User? get currentUser => _currentUser;

  @override
  Stream<User?> get authStateChanges => userChanges;

  @override
  Stream<User?> get userChanges async* {
    yield _currentUser;
    yield* _userController.stream;
  }

  void addTestUser({
    required String uid,
    required String name,
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();

    _users[normalizedEmail] = FakeAuthUser(
      uid: uid,
      email: normalizedEmail,
      displayName: name.trim(),
    );

    _passwords[normalizedEmail] = password;
  }

  void setCurrentUser(User? user) {
    _currentUser = user;
    _userController.add(user);
  }

  void emitAuthError(Object error) {
    _userController.addError(error);
  }

  Future<void> _waitForOperation() async {
    final completer = operationCompleter;

    if (completer != null) {
      await completer.future;
    }
  }

  @override
  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCallCount++;

    await _waitForOperation();

    if (registerError != null) {
      throw registerError!;
    }

    final normalizedEmail = email.trim().toLowerCase();

    if (_users.containsKey(normalizedEmail)) {
      throw FirebaseAuthException(code: 'email-already-in-use');
    }

    if (password.length < 6) {
      throw FirebaseAuthException(code: 'weak-password');
    }

    String uid;

    do {
      uid = 'fake_user_${_nextId++}';
    } while (_users.values.any((user) => user.uid == uid));

    final user = FakeAuthUser(uid: uid, email: normalizedEmail);

    _users[normalizedEmail] = user;
    _passwords[normalizedEmail] = password;

    setCurrentUser(user);

    if (profileUpdateError != null) {
      throw profileUpdateError!;
    }

    await user.updateDisplayName(name.trim());

    setCurrentUser(user);

    return FakeUserCredential(user);
  }

  @override
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    loginCallCount++;

    await _waitForOperation();

    if (loginError != null) {
      throw loginError!;
    }

    final normalizedEmail = email.trim().toLowerCase();

    final user = _users[normalizedEmail];

    if (user == null || _passwords[normalizedEmail] != password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }

    setCurrentUser(user);

    return FakeUserCredential(user);
  }

  @override
  Future<void> logout() async {
    logoutCallCount++;

    await _waitForOperation();

    if (logoutError != null) {
      throw logoutError!;
    }

    setCurrentUser(null);
  }

  Future<void> dispose() async {
    await _userController.close();
  }
}
