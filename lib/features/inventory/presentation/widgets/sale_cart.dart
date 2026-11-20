
import 'package:flutter/material.dart';

import '../../../../core/utils/format_utils.dart';

class SaleCart extends StatelessWidget {
  final List<Map<String, dynamic>> productos;
  final void Function(int index) onEliminar;

  const SaleCart({
    super.key,
    required this.productos,
    required this.onEliminar,
  });

  BigInt _precioEnCentimos(dynamic precio) {
    final texto = precio.toString();
    final partes = texto.split('.');

    final entero = BigInt.parse(partes[0]);
    final decimal = partes.length > 1
        ? partes[1].padRight(2, '0').substring(0, 2)
        : '00';

    return entero * BigInt.from(100) +
        BigInt.parse(decimal);
  }

  String _formatearCentimos(BigInt centimos) {
    final entero = centimos ~/ BigInt.from(100);
    final decimal = (centimos % BigInt.from(100))
        .toString()
        .padLeft(2, '0');

    return FormatUtils.formatearColones(
      '$entero.$decimal',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (productos.isEmpty) {
      return const Center(
        child: Text('El carrito está vacío.'),
      );
    }

    BigInt total = BigInt.zero;

    for (final producto in productos) {
      final precio = _precioEnCentimos(
        producto['precioUnitario'],
      );

      final cantidad = producto['cantidad'] as int;

      total += precio * BigInt.from(cantidad);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Carrito de ventas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 16),

        Expanded(
          child: ListView.builder(
            itemCount: productos.length,
            itemBuilder: (context, index) {
              final producto = productos[index];

              final precio = _precioEnCentimos(
                producto['precioUnitario'],
              );

              final cantidad = producto['cantidad'] as int;

              final subtotal =
                  precio * BigInt.from(cantidad);

              final sku = producto['varianteSku'];

              return Card(
                child: ListTile(
                  title: Text(
                    producto['nombreProducto'].toString(),
                  ),
                  subtitle: Text(
                    '${sku == null ? '' : 'SKU: $sku · '}'
                    'Cantidad: $cantidad\n'
                    'Subtotal: ${_formatearCentimos(subtotal)}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Eliminar del carrito',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => onEliminar(index),
                  ),
                ),
              );
            },
          ),
        ),

        const Divider(),

        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: 12,
          ),
          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total sin IVA:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _formatearCentimos(total),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
