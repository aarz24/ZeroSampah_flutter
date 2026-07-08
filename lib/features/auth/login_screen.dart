import 'package:flutter/material.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ClerkAuthBuilder(
          signedInBuilder: (context, authState) {
            // When signed in, redirect to dashboard or show profile
            // For now, we show a placeholder and a sign-out button
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Welcome to ZeroSampah!',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  const ClerkUserButton(),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      GoRouter.of(context).push('/report');
                    },
                    child: const Text('Go to Waste Report'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      GoRouter.of(context).push('/map');
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                    child: const Text('View Waste Map'),
                  ),
                ],
              ),
            );
          },
          signedOutBuilder: (context, authState) {
            // Clerk provides a fully featured UI for sign in / sign up
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: ClerkAuthentication(),
              ),
            );
          },
        ),
      ),
    );
  }
}
