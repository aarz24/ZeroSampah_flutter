import 'package:flutter/material.dart';
import 'package:clerk_flutter/clerk_flutter.dart';
import '../../core/theme/app_theme.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.pageGradient),
        child: SafeArea(
          child: ClerkAuthBuilder(
            signedInBuilder: (context, authState) {
              // The session-aware router handles navigation after sign-in.
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.emerald500),
                    SizedBox(height: 16),
                    Text(
                      'Mengalihkan ke beranda...',
                      style: TextStyle(color: AppColors.green800),
                    ),
                  ],
                ),
              );
            },
            signedOutBuilder: (context, authState) {
              return SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 28),
                      Text(
                        'Masuk untuk melanjutkan perjalanan hijau Anda',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.green700.withValues(alpha: 0.85),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Leaf logo + brand name
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: AppColors.logoGradient,
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.emerald400.withValues(
                                    alpha: 0.6,
                                  ),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.eco,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                          const Text(
                            'ZeroSampah',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emerald700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      // Glassy white card with gradient top accent bar
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: Colors.white),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.green500.withValues(alpha: 0.12),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Container(
                              height: 5,
                              decoration: const BoxDecoration(
                                gradient: AppColors.accentGradient,
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.fromLTRB(16, 20, 16, 20),
                              child: ClerkAuthentication(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Kelola sampah dengan cerdas,\njaga lingkungan bersama AI 🌱',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
