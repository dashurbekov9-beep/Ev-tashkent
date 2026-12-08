import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign In (Optional)')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sync across devices',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sign in to sync favorite stations and vehicles, or submit station reviews and reports.',
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: () => _notifyStage4(context, 'Google Sign-In'),
              icon: const Icon(Icons.g_mobiledata, size: 28),
              label: const Text('Continue with Google'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _notifyStage4(context, 'Sign in with Apple'),
              icon: const Icon(Icons.apple),
              label: const Text('Sign in with Apple'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _notifyStage4(context, 'Email Authentication'),
              icon: const Icon(Icons.email_outlined),
              label: const Text('Continue with Email'),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Continue as Guest'),
            ),
          ],
        ),
      ),
    );
  }

  void _notifyStage4(BuildContext context, String method) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$method connects to FastAPI backend in Stage 4/5.'),
      ),
    );
  }
}
