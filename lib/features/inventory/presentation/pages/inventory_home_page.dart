
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'product_page.dart';
import 'product_category_page.dart';

class InventoryHomePage extends StatefulWidget {
  const InventoryHomePage({super.key});

  @override
  State<InventoryHomePage> createState() =>
      _InventoryHomePageState();
}

class _InventoryHomePageState extends State<InventoryHomePage> {

  // Pantalla seleccionada dentro del inventario
  String _seccion = 'inicio';

  @override
  Widget build(BuildContext context) {

    if (_seccion == 'productos') {
      return _construirSeccion(
        const ProductPage(),
      );
    }

    if (_seccion == 'categorias') {
      return _construirSeccion(
        const ProductCategoryPage(),
      );
    }

    return _construirInicio();
  }


  // ==========================================
  // REGRESAR AL MENÚ DE INVENTARIO
  // ==========================================

  Widget _construirSeccion(Widget contenido) {

    return Column(
      children: [

        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _seccion = 'inicio';
                });
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Volver a Inventario'),
            ),
          ),
        ),

        Expanded(child: contenido),

      ],
    );
  }


  // ==========================================
  // PANTALLA PRINCIPAL
  // ==========================================

  Widget _construirInicio() {

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            'Inventario',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Administra los productos y existencias del gimnasio.',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 30),

          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {

                final columnas =
                    constraints.maxWidth >= 700 ? 2 : 1;

                return GridView.count(
                  crossAxisCount: columnas,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: columnas == 2 ? 2.5 : 3.5,
                  children: [

                    _tarjetaModulo(
                      titulo: 'Productos',
                      descripcion:
                          'Crear, editar y administrar productos.',
                      icono: Icons.inventory_2_outlined,
                      onTap: () {
                        setState(() {
                          _seccion = 'productos';
                        });
                      },
                    ),

                    _tarjetaModulo(
                      titulo: 'Categorías',
                      descripcion:
                          'Organizar las categorías del gimnasio.',
                      icono: Icons.category_outlined,
                      onTap: () {
                        setState(() {
                          _seccion = 'categorias';
                        });
                      },
                    ),

                    _tarjetaModulo(
                      titulo: 'Existencias',
                      descripcion:
                          'Consulta de stock disponible (próximamente).',
                      icono: Icons.storage_outlined,
                      onTap: null,
                    ),

                    _tarjetaModulo(
                      titulo: 'Stock bajo',
                      descripcion:
                          'Alertas de existencias (próximamente).',
                      icono: Icons.warning_amber_outlined,
                      onTap: null,
                    ),

                  ],
                );
              },
            ),
          ),

        ],
      ),
    );
  }


  // ==========================================
  // TARJETAS DE NAVEGACIÓN
  // ==========================================

  Widget _tarjetaModulo({
    required String titulo,
    required String descripcion,
    required IconData icono,
    required VoidCallback? onTap,
  }) {

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [

              Icon(
                icono,
                color: onTap == null
                    ? AppColors.textSecondary
                    : AppColors.primary,
                size: 32,
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      descripcion,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),

                  ],
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
