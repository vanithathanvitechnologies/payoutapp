import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: AppTheme.headerGradient,
          ),
        ),
        elevation: 0,
        title: Row(
          children: [
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/payout_logo.png',
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Image.asset(
                  'assets/images/site_logo.png',
                  height: 28,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Settings & Security',
                overflow: TextOverflow.ellipsis,
                style: AppFonts.font(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // User Profile Card with Gradient
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppTheme.cardBorder),
                boxShadow: [
                  BoxShadow(color: AppTheme.navy.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4)),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        provider.currentUser?.fullName.isNotEmpty == true
                            ? provider.currentUser!.fullName[0].toUpperCase()
                            : 'U',
                        style: AppFonts.font(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider.currentUser?.fullName ?? 'Field Operator',
                          style: AppFonts.font(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.navy),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8FAF4),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Text(
                            '@${provider.currentUser?.username ?? "operator"} • ${provider.currentUser?.role.toUpperCase() ?? "OPERATOR"}',
                            style: AppFonts.font(fontSize: 11, color: AppTheme.teal, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Biometric Authentication Section
            Text(
              'Biometric Security (Face ID / Thumb)',
              style: AppFonts.font(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.navy),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.cardBorder),
                boxShadow: [
                  BoxShadow(color: AppTheme.navy.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 4)),
                ],
              ),
              child: SwitchListTile(
                value: provider.isBiometricEnabled,
                activeColor: AppTheme.teal,
                title: Text(
                  'Biometric Direct Login',
                  style: AppFonts.font(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.navy),
                ),
                subtitle: Text(
                  'Login instantly using Face ID or Thumb without typing password',
                  style: AppFonts.font(fontSize: 12, color: AppTheme.slate),
                ),
                secondary: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8FAF4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: const Icon(Icons.fingerprint_rounded, color: AppTheme.teal, size: 26),
                ),
                onChanged: (bool value) async {
                  if (value) {
                    await provider.enableBiometrics();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Biometric Login Enabled')),
                      );
                    }
                  } else {
                    await _authService.disableBiometrics();
                    await provider.initializeAuth();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Biometric Login Disabled')),
                      );
                    }
                  }
                },
              ),
            ),
            const SizedBox(height: 36),

            // Logout Button
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: TextButton.icon(
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
                label: Text('Log Out', style: AppFonts.font(fontWeight: FontWeight.w800, fontSize: 15, color: const Color(0xFFDC2626))),
                onPressed: () async {
                  await provider.logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 36),

            // Branded Footer Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.navy.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/payout_logo.png',
                    height: 54,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Investor & Payout Management System',
                    style: AppFonts.font(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
