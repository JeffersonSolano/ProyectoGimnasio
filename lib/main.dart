
import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/inventory/presentation/pages/product_category_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sistema de Gimnasio',

      // Ocultar la etiqueta DEBUG
      debugShowCheckedModeBanner: false,

      // Tema visual del gimnasio
      theme: AppTheme.lightTheme,

      // Pantalla inicial temporal
      home: const ProductCategoryPage(),
    );
  }
}
