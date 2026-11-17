import 'package:flutter/material.dart';

class AppColors {
  // Evita crear instancias de esta clase.
  AppColors._();

  // Colores principales del gimnasio: rojo y negro
  static const Color primary = Color(0xFFC62828);
  static const Color primaryDark = Color(0xFF9B1C1C);
  static const Color primaryLight = Color(0xFFEF5350);

  // Menú lateral y textos oscuros
  static const Color sidebar = Color(0xFF191B20);
  static const Color textPrimary = Color(0xFF17191D);

  // Fondos de la aplicación
  static const Color background = Color(0xFFF4F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF0F1F3);

  // Textos secundarios y bordes
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFE1E4E8);
  static const Color divider = Color(0xFFE1E4E8);

  // Estados
  static const Color success = Color(0xFF198754);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFD32F2F);

  // Colores generales
  static const Color white = Colors.white;
  static const Color black = Colors.black;
}
