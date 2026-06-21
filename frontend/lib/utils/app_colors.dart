import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF0057FF);
  static const Color secondary = Color(0xFF1A1A2E);
  static const Color background = Color(0xFFF8F9FA);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color grey = Color(0xFF9E9E9E);
  static const Color lightGrey = Color(0xFFEEEEEE);
  static const Color darkGrey = Color(0xFF424242);
  static const Color red = Color(0xFFE53935);
  static const Color green = Color(0xFF43A047);
  static const Color cardBg = Color(0xFFF0F4FF);
  static const Color orange = Color(0xFFFF6B35);

  static String getColorName(String hex) {
    if (hex.isEmpty) return 'Unknown';
    String cleanHex = hex.trim().replaceAll('#', '').toUpperCase();
    if (cleanHex.length == 3) {
      cleanHex = cleanHex[0] * 2 + cleanHex[1] * 2 + cleanHex[2] * 2;
    }

    final colorMap = {
      '000000': 'Black',
      'FFFFFF': 'White',
      'E53935': 'Red',
      '1E88E5': 'Blue',
      '4CAF50': 'Green',
      '757575': 'Grey',
      'FF9800': 'Orange',
      'CCCCCC': 'Grey',
      'FF4400': 'Orange',
      '00FF00': 'Green',
      '0000FF': 'Blue',
      'E5A93C': 'Yellow',
      'FF0055': 'Pink',
      'FF00FF': 'Pink',
      '004C8F': 'Dark Blue',
      'FF0000': 'Red',
      '808080': 'Grey',
    };

    return colorMap[cleanHex] ?? hex;
  }
}