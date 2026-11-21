import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_gimnasio/features/auth/domain/entities/auth_entity.dart';
import 'package:proyecto_gimnasio/features/auth/presentation/pages/home_page.dart';

// Integración del módulo 3 con la pantalla principal del módulo 1.
// Sin servidor, las pantallas muestran su mensaje de error de conexión;
// aquí solo se comprueba que cada rol abra la pantalla correcta.
AuthUser _usuario(String rol) => AuthUser(
  id: 'u1',
  nombre: 'Prueba',
  apellidos: rol,
  correo: '$rol@prueba.local',
  rol: rol,
);

Future<void> _abrir(WidgetTester tester, String rol) async {
  tester.view.physicalSize = const Size(1366, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(home: HomePage(user: _usuario(rol))));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el cliente inicia en el portal y navega por sus secciones', (
    tester,
  ) async {
    await _abrir(tester, 'cliente');
    expect(find.text('Mi portal'), findsOneWidget);

    for (final (opcion, titulo) in [
      ('Mi perfil', 'Mi perfil'),
      ('Mi membresía', 'Mi membresía'),
      ('Mis solicitudes', 'Mis solicitudes'),
      ('Mis comprobantes', 'Mis comprobantes'),
      ('Mis horarios', 'Mis horarios'),
      ('Mi progreso', 'Mi progreso'),
    ]) {
      await tester.tap(find.widgetWithText(ListTile, opcion));
      await tester.pumpAndSettle();
      // El título aparece en el menú y en el encabezado de la pantalla
      expect(find.text(titulo), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    }

    // Dentro de HomePage no se muestra el botón "Volver"
    expect(find.byTooltip('Volver'), findsNothing);
  });

  testWidgets('el entrenador abre el historial de revisiones físicas', (
    tester,
  ) async {
    await _abrir(tester, 'entrenador');
    await tester.tap(find.widgetWithText(ListTile, 'Progreso'));
    await tester.pumpAndSettle();

    expect(find.text('Historial de revisiones físicas'), findsOneWidget);
    expect(find.text('Nueva revisión'), findsOneWidget);
  });
}
