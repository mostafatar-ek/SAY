import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'login_screen.dart';

/// Shown after sign-up until the user opens the link Firebase emailed.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key, required this.user});

  final User user;

  void _show(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _checkVerified(BuildContext context) async {
    try {
      // emailVerified is cached on the phone; reload() fetches it from
      // Firebase, and the auth gate opens HomeScreen once it is true.
      await user.reload();
    } on FirebaseAuthException catch (e) {
      if (context.mounted) _show(context, authErrorMessage(e));
      return;
    }
    if (!context.mounted) return;
    if (!(FirebaseAuth.instance.currentUser?.emailVerified ?? false)) {
      _show(context, 'Not verified yet. Open the link in your inbox first.');
    }
  }

  Future<void> _resend(BuildContext context) async {
    try {
      await user.sendEmailVerification();
      if (context.mounted) _show(context, 'Email sent to ${user.email}');
    } on FirebaseAuthException catch (e) {
      if (context.mounted) _show(context, authErrorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your email')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: AppColors.stoneBlueLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.mark_email_unread_rounded,
                  size: 44,
                  color: AppColors.egyptianBlue,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Check your inbox',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We sent a verification link to ${user.email}. '
              'Open it, then come back and tap the button below.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: () => _checkVerified(context),
              icon: const Icon(Icons.check_rounded),
              label: const Text("I've verified my email"),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _resend(context),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Resend email'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => FirebaseAuth.instance.signOut(),
              child: const Text('Use a different account'),
            ),
          ],
        ),
      ),
    );
  }
}
