import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_gimnasio/features/physical_progress/data/models/physical_progress_model.dart';
import 'package:proyecto_gimnasio/features/physical_progress/domain/entities/physical_progress_entity.dart';
import 'package:proyecto_gimnasio/features/physical_progress/domain/repositories/physical_progress_repository.dart';
import 'package:proyecto_gimnasio/features/physical_progress/domain/usecases/create_physical_progress_usecase.dart';
import 'package:proyecto_gimnasio/features/physical_progress/domain/usecases/update_physical_progress_usecase.dart';
import 'package:proyecto_gimnasio/features/physical_progress/presentation/pages/my_progress_page.dart';
import 'package:proyecto_gimnasio/features/physical_progress/presentation/pages/physical_progress_page.dart';
import 'package:proyecto_gimnasio/features/physical_progress/presentation/pages/physical_review_form_page.dart';
import 'package:proyecto_gimnasio/features/physical_progress/presentation/pages/progress_chart_page.dart';
import 'package:proyecto_gimnasio/features/physical_progress/presentation/widgets/physical_progress_card.dart';
import 'package:proyecto_gimnasio/features/physical_progress/presentation/widgets/progress_line_chart.dart';

// Repositorio simulado que guarda lo que recibe
class _RepositorioFalso implements PhysicalProgressRepository {
  Map<String, dynamic>? datosCreados;
  ProgressHistory? historial;
  ProgressChartData? grafica;

  // Búsqueda de clientes
  List<ProgressClientSummary> clientes = const [];
  List<ProgressClientSummary> recientes = const [];
  final List<String> busquedas = [];
  String? historialPedido;

  @override
  Future<List<ProgressClientSummary>> buscarClientes(String texto) async {
    busquedas.add(texto);
    final t = texto.toLowerCase();
    return clientes
        .where(
          (c) =>
              c.codigoCliente.startsWith(t) ||
              c.nombreCompleto.toLowerCase().contains(t),
        )
        .toList();
  }

  bool recientesFalla = false;

  @override
  Future<List<ProgressClientSummary>> clientesRecientes() async {
    if (recientesFalla) throw Exception('Sin conexión');
    return recientes;
  }

  @override
  Future<ProgressChartData> obtenerGrafica(String clienteId) async => grafica!;

  @override
  Future<void> eliminarRevision(String id) async {}

  @override
  Future<PhysicalProgressEntity> crearRevision(
    String clienteId,
    Map<String, dynamic> datos,
  ) async {
    datosCreados = datos;
    return PhysicalProgressEntity(
      id: '1',
      clienteId: clienteId,
      fechaRevision: DateTime.now(),
    );
  }

  @override
  Future<PhysicalProgressEntity> actualizarRevision(
    String id,
    Map<String, dynamic> datos,
  ) => throw UnimplementedError();

  @override
  Future<ProgressHistory> obtenerHistorial(String clienteId) async {
    historialPedido = clienteId;
    return historial!;
  }

  @override
  Future<PhysicalProgressEntity> obtenerRevision(String id) =>
      throw UnimplementedError();
}

const _cliente = ProgressClientSummary(
  id: 'c1',
  codigoCliente: '30000001',
  nombre: 'Cliente',
  apellidos: 'Demo',
  estado: 'activo',
);

// Pantalla de escritorio para que todo el formulario sea visible
void _pantallaGrande(WidgetTester tester) => _pantalla(tester, 1400, 1400);

void _pantalla(WidgetTester tester, double ancho, double alto) {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _formulario(_RepositorioFalso repo) => MaterialApp(
  home: PhysicalReviewFormPage(
    cliente: _cliente,
    crearRevision: CreatePhysicalProgressUseCase(repo),
    actualizarRevision: UpdatePhysicalProgressUseCase(repo),
  ),
);

void main() {
  test('el modelo interpreta una revisión completa de la API', () {
    final revision = PhysicalProgressModel.fromJson({
      '_id': 'r1',
      'clienteId': 'c1',
      'entrenadorId': {'_id': 'e1', 'nombre': 'Ana', 'apellidos': 'Mora'},
      'fechaRevision': '2026-01-10T10:00:00.000Z',
      'peso': 80,
      'altura': 175,
      'grasaCorporal': 22.5,
      'medidasCorporales': {'cintura': 90},
      'observaciones': 'Inicial',
    });

    expect(revision.entrenadorNombre, 'Ana Mora');
    expect(revision.peso, 80.0);
    expect(revision.medidasCorporales['cintura'], 90.0);
    expect(revision.esCompleta, isTrue);
    expect(revision.imc!.toStringAsFixed(1), '26.1');
  });

  test('el modelo acepta revisiones parciales', () {
    final revision = PhysicalProgressModel.fromJson({
      '_id': 'r2',
      'clienteId': 'c1',
      'entrenadorId': 'e1',
      'fechaRevision': '2026-01-10T10:00:00.000Z',
      'peso': 79,
    });

    expect(revision.altura, isNull);
    expect(revision.imc, isNull);
    expect(revision.esCompleta, isFalse);
    expect(revision.medidasCorporales, isEmpty);
  });

  testWidgets('la tarjeta muestra "Sin dato" en mediciones faltantes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PhysicalProgressCard(
              revision: PhysicalProgressEntity(
                id: 'r',
                clienteId: 'c',
                fechaRevision: DateTime(2026, 1, 10),
                peso: 79,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('10/01/2026'), findsOneWidget);
    expect(find.text('79 kg'), findsOneWidget);
    expect(find.text('Sin dato'), findsNWidgets(3));
    expect(find.text('Mediciones parciales'), findsOneWidget);
  });

  testWidgets('el formulario no envía una revisión vacía', (tester) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso();
    await tester.pumpWidget(_formulario(repo));

    await tester.tap(find.text('Registrar revisión'));
    await tester.pump();

    expect(
      find.text('Registra al menos una medición o una observación'),
      findsOneWidget,
    );
    expect(repo.datosCreados, isNull);
  });

  testWidgets('el formulario valida rangos con mensajes claros', (
    tester,
  ) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso();
    await tester.pumpWidget(_formulario(repo));

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Estatura'),
      '1.75',
    );
    await tester.tap(find.text('Registrar revisión'));
    await tester.pump();

    expect(find.text('En centímetros, entre 50 y 260'), findsOneWidget);
    expect(repo.datosCreados, isNull);
  });

  testWidgets('el formulario envía una revisión parcial', (tester) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso();
    await tester.pumpWidget(_formulario(repo));

    await tester.enterText(find.widgetWithText(TextFormField, 'Peso'), '72,5');
    await tester.tap(find.text('Registrar revisión'));
    await tester.pumpAndSettle();

    expect(repo.datosCreados!['peso'], 72.5);
    expect(repo.datosCreados!['altura'], isNull);
    expect(repo.datosCreados!['medidasCorporales'], isNull);
  });

  testWidgets('la tarjeta del personal permite editar y eliminar', (
    tester,
  ) async {
    var eliminada = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhysicalProgressCard(
            revision: PhysicalProgressEntity(
              id: 'r',
              clienteId: 'c',
              fechaRevision: DateTime(2026, 1, 10),
              peso: 79,
            ),
            onEditar: () {},
            onEliminar: () => eliminada = true,
          ),
        ),
      ),
    );

    expect(find.byTooltip('Editar revisión'), findsOneWidget);
    await tester.tap(find.byTooltip('Eliminar revisión'));
    expect(eliminada, isTrue);
  });

  // ======================= HU-17 =======================

  PhysicalProgressEntity revision(String id, int dia, double? peso) =>
      PhysicalProgressEntity(
        id: id,
        clienteId: 'c1',
        entrenadorNombre: 'Entrenador Demo',
        fechaRevision: DateTime(2026, 1, dia),
        peso: peso,
        altura: 175,
        grasaCorporal: 20,
      );

  ProgressSeries serie(
    String clave,
    String nombre,
    String unidad,
    List<double> valores,
  ) => ProgressSeries(
    clave: clave,
    nombre: nombre,
    unidad: unidad,
    puntos: [
      for (var i = 0; i < valores.length; i++)
        ProgressPoint(fecha: DateTime(2026, 1, i + 1), valor: valores[i]),
    ],
  );

  test('el modelo interpreta la respuesta de la gráfica', () {
    final datos = ProgressChartModel.fromJson({
      'cliente': {'_id': 'c1', 'codigoCliente': '30000001'},
      'totalRevisiones': 2,
      'series': [
        {
          'clave': 'peso',
          'nombre': 'Peso',
          'unidad': 'kg',
          'puntos': [
            {'fecha': '2026-01-01T00:00:00.000Z', 'valor': 80},
            {'fecha': '2026-02-01T00:00:00.000Z', 'valor': 78.5},
          ],
        },
        {'clave': 'altura', 'nombre': 'Estatura', 'unidad': 'cm', 'puntos': []},
      ],
    });

    expect(datos.totalRevisiones, 2);
    expect(datos.series.length, 1, reason: 'Se omiten series vacías');
    expect(datos.series.first.cambio, -1.5);
  });

  testWidgets('Mi progreso es de solo lectura (sin edición)', (tester) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso()
      ..historial = ProgressHistory(
        cliente: _cliente,
        revisiones: [revision('2', 10, 78), revision('1', 1, 80)],
      );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyProgressPage(clienteId: 'c1', repositorio: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ver gráficas'), findsOneWidget);
    expect(find.byTooltip('Editar revisión'), findsNothing);
    expect(find.byTooltip('Eliminar revisión'), findsNothing);
    expect(find.text('Nueva revisión'), findsNothing);
    expect(find.text('-2 kg desde 01/01/2026'), findsOneWidget);
  });

  testWidgets('Mi progreso sin revisiones', (tester) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso()
      ..historial = const ProgressHistory(cliente: _cliente, revisiones: []);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyProgressPage(clienteId: 'c1', repositorio: repo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Todavía no tienes revisiones'), findsOneWidget);
  });

  testWidgets('gráfica con una sola revisión muestra aviso', (tester) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso()
      ..grafica = ProgressChartData(
        cliente: _cliente,
        totalRevisiones: 1,
        series: [
          serie('peso', 'Peso', 'kg', [65]),
        ],
      );

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressChartPage(clienteId: 'c1', repositorio: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Peso (kg)'), findsOneWidget);
    expect(find.textContaining('Solo hay una revisión'), findsOneWidget);
    expect(find.text('Sin datos'), findsOneWidget);
  });

  testWidgets('gráfica con varias revisiones y cambio de medición', (
    tester,
  ) async {
    _pantallaGrande(tester);
    final repo = _RepositorioFalso()
      ..grafica = ProgressChartData(
        cliente: _cliente,
        totalRevisiones: 3,
        series: [
          serie('peso', 'Peso', 'kg', [80, 79, 77.5]),
          serie('grasaCorporal', 'Grasa corporal', '%', [22, 21]),
        ],
      );

    await tester.pumpWidget(
      MaterialApp(
        home: ProgressChartPage(clienteId: 'c1', repositorio: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Solo hay una revisión'), findsNothing);
    expect(find.text('-2.5 kg'), findsOneWidget);

    await tester.tap(find.text('Grasa corporal'));
    await tester.pumpAndSettle();
    expect(find.text('Grasa corporal (%)'), findsOneWidget);
    expect(find.text('-1 %'), findsOneWidget);

    // Tocar la gráfica no debe producir errores
    await tester.tap(find.byType(ProgressLineChart));
    await tester.pump();
  });

  for (final (nombre, ancho, alto) in [
    ('teléfono', 390.0, 844.0),
    ('tableta', 820.0, 1180.0),
    ('computadora', 1366.0, 900.0),
  ]) {
    testWidgets('las pantallas del cliente se adaptan a $nombre', (
      tester,
    ) async {
      _pantalla(tester, ancho, alto);
      final repo = _RepositorioFalso()
        ..historial = ProgressHistory(
          cliente: _cliente,
          revisiones: [
            revision('2', 10, 78),
            PhysicalProgressEntity(
              id: '1',
              clienteId: 'c1',
              fechaRevision: DateTime(2026, 1, 1),
              peso: 80,
              medidasCorporales: const {'cintura': 90, 'brazo derecho': 32},
              observaciones:
                  'Revisión inicial con observaciones largas para '
                  'comprobar que el texto se acomoda correctamente.',
            ),
          ],
        )
        ..grafica = ProgressChartData(
          cliente: _cliente,
          totalRevisiones: 6,
          series: [
            serie('peso', 'Peso', 'kg', [80, 79.4, 79, 78.2, 78, 77.5]),
          ],
        );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MyProgressPage(clienteId: 'c1', repositorio: repo),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ver gráficas'));
      await tester.pumpAndSettle();
      expect(find.byType(ProgressLineChart), findsOneWidget);
    });
  }
  group('búsqueda de clientes (entrenador)', () {
    const maria = ProgressClientSummary(
      id: 'm1',
      codigoCliente: '30000009',
      nombre: 'María',
      apellidos: 'Zúñiga',
      estado: 'activo',
    );
    const pedro = ProgressClientSummary(
      id: 'p1',
      codigoCliente: '30000010',
      nombre: 'Pedro',
      apellidos: 'Mora',
      estado: 'inactivo',
    );

    _RepositorioFalso repoConClientes() => _RepositorioFalso()
      ..clientes = const [maria, pedro]
      ..historial = ProgressHistory(cliente: maria, revisiones: const []);

    // Al abrir la pantalla se pide la lista completa (búsqueda vacía)
    const cargaInicial = [''];

    Future<void> abrir(WidgetTester tester, _RepositorioFalso repo) async {
      _pantallaGrande(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PhysicalProgressPage(repositorio: repo)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('ya no pide el identificador de la base de datos', (
      tester,
    ) async {
      await abrir(tester, repoConClientes());

      expect(find.text('Identificador del cliente'), findsNothing);
      expect(find.text('Buscar cliente por nombre o código'), findsOneWidget);
    });

    testWidgets('al abrir muestra la lista de todos los clientes', (
      tester,
    ) async {
      final repo = repoConClientes();
      await abrir(tester, repo);

      expect(repo.busquedas, cargaInicial);
      expect(find.text('2 clientes registrados'), findsOneWidget);
      expect(find.text('María Zúñiga'), findsOneWidget);
      expect(find.text('Pedro Mora'), findsOneWidget);
      expect(find.text('Inactivo'), findsOneWidget);
    });

    testWidgets('muestra arriba los revisados recientemente por ti', (
      tester,
    ) async {
      final repo = repoConClientes()
        ..recientes = [
          ProgressClientSummary(
            id: 'p1',
            codigoCliente: '30000010',
            nombre: 'Pedro',
            apellidos: 'Mora',
            estado: 'inactivo',
            ultimaRevision: DateTime(2026, 11, 10),
          ),
        ];
      await abrir(tester, repo);

      expect(find.text('Revisados recientemente por ti'), findsOneWidget);
      expect(
        find.textContaining('Última revisión: 10/11/2026'),
        findsOneWidget,
      );
      // Aparece en los recientes y también en la lista completa
      expect(find.text('Pedro Mora'), findsNWidgets(2));
      expect(find.text('2 clientes registrados'), findsOneWidget);

      // Los recientes van antes que la lista completa
      final yRecientes = tester
          .getTopLeft(find.text('Revisados recientemente por ti'))
          .dy;
      final yTodos = tester.getTopLeft(find.text('2 clientes registrados')).dy;
      expect(yRecientes, lessThan(yTodos));
    });

    testWidgets('sin recientes no se muestra esa sección', (tester) async {
      await abrir(tester, repoConClientes());

      expect(find.text('Revisados recientemente por ti'), findsNothing);
      expect(find.text('2 clientes registrados'), findsOneWidget);
    });

    testWidgets('si fallan los recientes, la lista se muestra igual', (
      tester,
    ) async {
      final repo = repoConClientes()..recientesFalla = true;
      await abrir(tester, repo);

      expect(find.text('Revisados recientemente por ti'), findsNothing);
      expect(find.text('2 clientes registrados'), findsOneWidget);
      expect(
        find.text('No se pudo cargar la lista de clientes.'),
        findsNothing,
      );
    });

    testWidgets('sin clientes registrados', (tester) async {
      await abrir(tester, _RepositorioFalso());

      expect(find.text('Todavía no hay clientes registrados.'), findsOneWidget);
    });

    testWidgets('elegir un cliente de la lista y volver', (tester) async {
      final repo = repoConClientes();
      await abrir(tester, repo);

      await tester.tap(find.text('María Zúñiga'));
      await tester.pumpAndSettle();

      expect(repo.historialPedido, 'm1');
      expect(find.text('Nueva revisión'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byTooltip('Volver a la lista de clientes'));
      await tester.pumpAndSettle();

      expect(find.text('2 clientes registrados'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('cliente inactivo: no se puede registrar una revisión', (
      tester,
    ) async {
      final repo = repoConClientes()
        ..historial = ProgressHistory(cliente: pedro, revisiones: const []);
      await abrir(tester, repo);

      await tester.tap(find.text('Pedro Mora'));
      await tester.pumpAndSettle();

      final boton = tester.widget<ElevatedButton>(
        find.ancestor(
          of: find.text('Nueva revisión'),
          matching: find.bySubtype<ElevatedButton>(),
        ),
      );
      expect(boton.onPressed, isNull);
      expect(
        find.text('Los clientes inactivos no pueden tener revisiones nuevas.'),
        findsOneWidget,
      );
    });

    testWidgets('buscar por nombre y abrir el historial', (tester) async {
      final repo = repoConClientes();
      await abrir(tester, repo);

      await tester.enterText(find.byType(TextField), 'mar');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(repo.busquedas, [...cargaInicial, 'mar']);
      expect(find.text('1 cliente encontrado'), findsOneWidget);
      expect(find.text('María Zúñiga'), findsOneWidget);

      await tester.tap(find.text('María Zúñiga'));
      await tester.pumpAndSettle();

      // Se consulta por el id interno, sin que el entrenador lo escriba
      expect(repo.historialPedido, 'm1');
      expect(find.textContaining('Código 30000009'), findsOneWidget);
      expect(find.text('Nueva revisión'), findsOneWidget);
    });

    testWidgets('espera a que termine de escribir antes de buscar', (
      tester,
    ) async {
      final repo = repoConClientes();
      await abrir(tester, repo);

      await tester.enterText(find.byType(TextField), 'ma');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'mar');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'mari');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(repo.busquedas, [...cargaInicial, 'mari']);
    });

    testWidgets('un solo carácter no busca', (tester) async {
      final repo = repoConClientes();
      await abrir(tester, repo);

      await tester.enterText(find.byType(TextField), 'm');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(repo.busquedas, cargaInicial);
    });

    testWidgets('búsqueda por código sin resultados', (tester) async {
      final repo = repoConClientes();
      await abrir(tester, repo);

      await tester.enterText(find.byType(TextField), '99999');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(
        find.text('No se encontraron clientes con ese nombre o código.'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Limpiar búsqueda'));
      await tester.pumpAndSettle();
      expect(find.text('2 clientes registrados'), findsOneWidget);
    });
  });
}
