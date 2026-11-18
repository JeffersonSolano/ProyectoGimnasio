// Formatos de texto usados en el portal del cliente
class PortalFormato {
  PortalFormato._();

  static const _meses = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  static String _dos(int n) => n.toString().padLeft(2, '0');

  // 16/11/2026
  static String fecha(DateTime? f) =>
      f == null ? 'Sin dato' : '${_dos(f.day)}/${_dos(f.month)}/${f.year}';

  // 16 de noviembre de 2026
  static String fechaLarga(DateTime f) =>
      '${f.day} de ${_meses[f.month - 1]} de ${f.year}';

  // 16/11/2026, 10:30
  static String fechaHora(DateTime f) =>
      '${fecha(f)}, ${_dos(f.hour)}:${_dos(f.minute)}';

  // ₡55 000,00
  static String moneda(double valor) {
    final partes = valor.abs().toStringAsFixed(2).split('.');
    final entero = partes[0];
    final grupos = StringBuffer();

    for (var i = 0; i < entero.length; i++) {
      if (i > 0 && (entero.length - i) % 3 == 0) grupos.write(' ');
      grupos.write(entero[i]);
    }

    return '${valor < 0 ? '-' : ''}₡$grupos,${partes[1]}';
  }

  static String metodoPago(String metodo) {
    switch (metodo) {
      case 'sinpe':
        return 'SINPE Móvil';
      case 'transferencia':
        return 'Transferencia';
      case 'efectivo':
        return 'Efectivo';
      case 'tarjeta':
        return 'Tarjeta';
      default:
        return metodo;
    }
  }

  static String dias(int n) => '$n ${n == 1 ? 'día' : 'días'}';
}
