import 'package:flutter/material.dart';

/// Design tokens for Kho Đất minimalist Light Mode palette.
class AppColors {
  AppColors._();

  // Brand Emerald
  static const primary = Color(0xFF059669);
  static const primaryDark = Color(0xFF047857);
  static const primaryLight = Color(0xFF10B981);
  static const primarySoft = Color(0xFFECFDF5);
  static const primaryBorder = Color(0xFFA7F3D0);
  static const accent = Color(0xFF0D9488);

  // Neutral Light Surfaces
  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFF1F5F9);
  static const surfaceHover = Color(0xFFE2E8F0);

  // Ink / Text Hierarchy
  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const textMuted = Color(0xFF94A3B8);
  static const textOnPrimary = Color(0xFFFFFFFF);

  // Borders & Dividers
  static const border = Color(0xFFE2E8F0);
  static const borderStrong = Color(0xFFCBD5E1);
  static const divider = Color(0xFFF1F5F9);

  // Semantic Colors
  static const success = Color(0xFF059669);
  static const successSoft = Color(0xFFECFDF5);
  static const warning = Color(0xFFD97706);
  static const warningSoft = Color(0xFFFEF3C7);
  static const error = Color(0xFFDC2626);
  static const errorSoft = Color(0xFFFEF2F2);
  static const info = Color(0xFF2563EB);
  static const infoSoft = Color(0xFFEFF6FF);

  // Consignment Status Palette (Foreground + Soft Tint)
  static const pending = Color(0xFFB45309);
  static const pendingBg = Color(0xFFFEF3C7);

  static const approved = Color(0xFF4338CA);
  static const approvedBg = Color(0xFFE0E7FF);

  static const selling = Color(0xFF047857);
  static const sellingBg = Color(0xFFD1FAE5);

  static const sold = Color(0xFF6D28D9);
  static const soldBg = Color(0xFFEDE9FE);

  static const rejected = Color(0xFFB91C1C);
  static const rejectedBg = Color(0xFFFEE2E2);

  static const cancelled = Color(0xFFB91C1C);
  static const cancelledBg = Color(0xFFFEE2E2);

  static const deactivated = Color(0xFFC2410C);
  static const deactivatedBg = Color(0xFFFFEDD5);

  // Gradients
  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF059669), Color(0xFF10B981)],
  );

  static const walletGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF047857), Color(0xFF059669), Color(0xFF0D9488)],
  );

  // Subtle Light Shadows
  static List<BoxShadow> get cardShadow => const [
        BoxShadow(
          color: Color(0x0A0F172A),
          blurRadius: 16,
          offset: Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get softShadow => const [
        BoxShadow(
          color: Color(0x080F172A),
          blurRadius: 10,
          offset: Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get primaryShadow => const [
        BoxShadow(
          color: Color(0x33059669),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ];
}
