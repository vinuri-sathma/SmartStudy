import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/constants/app_colors.dart';
import 'authenticated_session.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  final bool enableFirestore;

  const AuthGate({super.key, this.enableFirestore = false});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _activeUserId;

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    if (authController.isInitializing) {
      return const Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: AppColors.primary),
                SizedBox(height: 20),
                Text('Loading SmartStudy...'),
              ],
            ),
          ),
        ),
      );
    }

    if (authController.isAuthenticated) {
      if (!authController.isLoading) {
        _activeUserId = authController.userId;
      }

      if (_activeUserId == authController.userId) {
        return AuthenticatedSession(
          key: ValueKey(authController.userId),
          enableFirestore: widget.enableFirestore,
        );
      }

      return const Scaffold(
        body: SafeArea(
          child: Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
      );
    }

    _activeUserId = null;

    return const LoginScreen();
  }
}
