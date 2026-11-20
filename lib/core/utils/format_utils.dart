
class FormatUtils {

  // ==========================================
  // FORMATEAR PRECIOS EN COLONES
  // ==========================================

  static String formatearColones(dynamic valor) {

    if (valor == null) {
      return '₡0,00';
    }

    final texto = valor.toString().trim();

    // Aceptar únicamente números decimales positivos
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(texto)) {
      return '₡0,00';
    }

    final partes = texto.split('.');

    // Separar la parte entera y decimal
    final entero = partes[0];
    final decimal = partes.length > 1
        ? partes[1].padRight(2, '0')
        : '00';

    // Añadir separadores de miles
    final resultado = entero.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (coincidencia) => '.',
    );

    return '₡$resultado,$decimal';
  }

}
