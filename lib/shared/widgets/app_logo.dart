import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

// Logo del gimnasio. Usa la imagen en assets/images/logo.jpg
// y, si la imagen no está disponible, muestra el ícono de respaldo.
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/LogotipoGimnasio.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Icon(
        Icons.fitness_center,
        size: size,
        color: AppColors.primary,
      ),
    );
  }
}
