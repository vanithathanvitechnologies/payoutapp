import 'package:flutter/material.dart';

class AppTheme {
  // 🌟 EXACT Modern Banking Palette (Navy Blue + Teal + Mint Green)
  // Palette strictly from user 2nd screenshot:
  // - Navy: #063B70
  // - Teal: #008C95
  // - Mint: #20D6A0
  // - White: #FFFFFF
  // - Background: #F3F8FC
  static const Color navy = Color(0xFF063B70);
  static const Color navyDark = Color(0xFF031E3B);
  static const Color teal = Color(0xFF008C95);
  static const Color tealDark = Color(0xFF006B73);
  static const Color mint = Color(0xFF20D6A0);
  static const Color mintLight = Color(0xFFE8FAF4);
  static const Color bgLight = Color(0xFFF3F8FC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color overlayPendingBg = Color(0xFFF0F7FD); // Soft light blue/navy banking tint
  static const Color overlayPaidBg = Color(0xFFE8FAF4);    // Soft mint green tint
  static const Color overlayBorder = Color(0xFFD4E3F0);
  static const Color inputBg = Color(0xFFF1F6FA);
  static const Color inputBorder = Color(0xFFD4E3F0);
  static const Color textPrimary = Color(0xFF063B70);
  static const Color textDark = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color slate = Color(0xFF64748B);
  static const Color slateLight = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF94A3B8);

  // Status Badges
  static const Color greenPaid = Color(0xFF10B981);
  static const Color greenPaidBg = Color(0xFFE8FAF4);
  static const Color greenPaidBorder = Color(0xFFA7F3D0);
  static const Color amberPending = Color(0xFFD97706);
  static const Color amberPendingBg = Color(0xFFFEF3C7);
  static const Color amberPendingBorder = Color(0xFFFDE68A);

  // 🌟 Signature Modern Banking Gradients
  // Primary Button: Navy -> Teal -> Mint
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF063B70),
      Color(0xFF008C95),
      Color(0xFF20D6A0),
    ],
  );

  // Header Banner Gradient: Deep Navy -> Navy -> Teal
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF031E3B),
      Color(0xFF063B70),
      Color(0xFF008C95),
    ],
  );

  static const LinearGradient bgAtmosphereGradient = headerGradient;

  static const LinearGradient mintTealGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF008C95),
      Color(0xFF20D6A0),
    ],
  );

  // Theme Aliases (Strictly Light Banking Navy + Teal + Mint, ZERO dark brown/ember)
  static const Color petrolDark = Color(0xFFF3F8FC);       // Scaffold Background
  static const Color petrolTeal = Color(0xFF063B70);       // Primary Navy
  static const Color petrolMid = Color(0xFF008C95);        // Primary Teal
  static const Color petrolCard = Color(0xFFFFFFFF);       // Crisp White Cards
  static const Color petrolBorder = Color(0xFFE2E8F0);     // Subtle Card Border

  static const Color emberOrange = Color(0xFF008C95);
  static const Color emberGlow = Color(0xFF20D6A0);
  static const Color emberDark = Color(0xFFF0F7FD);        // Bottom Overlay Box Background
  static const Color emberCard = Color(0xFFF0F7FD);
  static const Color emberBorder = Color(0xFFD4E3F0);      // Bottom Overlay Box Border

  static const Color cyanAccent = Color(0xFF008C95);
  static const Color cyanLight = Color(0xFFE8FAF4);
  static const Color goldAccent = Color(0xFF063B70);

  static const Color textWhite = Color(0xFF063B70);        // Card Text is crisp Navy
  static const Color textSubtitle = Color(0xFF64748B);
  static const Color buttonWhite = Color(0xFFFFFFFF);
  static const Color buttonDarkText = Color(0xFF063B70);

  static const LinearGradient emberButtonGradient = primaryGradient;
  static const LinearGradient tealButtonGradient = mintTealGradient;
}

class AppFonts {
  static TextStyle font({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: 'Lato',
      fontFamilyFallback: const ['sans-serif'],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? AppTheme.textPrimary,
      letterSpacing: letterSpacing,
      height: height,
    );
  }
}


