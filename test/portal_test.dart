import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_gimnasio/core/errors/auth_exception.dart';
import 'package:proyecto_gimnasio/core/errors/validation_exception.dart';
import 'package:proyecto_gimnasio/features/auth/presentation/widgets/role_menu.dart';
import 'package:proyecto_gimnasio/features/class_schedule/domain/entities/class_schedule_entity.dart';
import 'package:proyecto_gimnasio/features/class_schedule/presentation/widgets/weekly_schedule_view.dart';
import 'package:proyecto_gimnasio/features/portal/data/models/portal_model.dart';
import 'package:proyecto_gimnasio/features/portal/domain/entities/portal_entity.dart';
import 'package:proyecto_gimnasio/features/portal/domain/repositories/portal_repository.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/my_membership_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/my_profile_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/my_receipts_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/my_requests_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/my_schedule_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/portal_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/request_membership_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/pages/review_requests_page.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/portal_format.dart';
import 'package:proyecto_gimnasio/features/portal/presentation/widgets/portal_card.dart';

const _cliente = PortalClientSummary(
  id: 'c1',
  codigoCliente: '30000001',
  nombre: 'Cliente',
  apellidos: 'Demo',
  estado: 'activo',
);

const _plan = PortalPlan(nombre: 'Plan Trimestral', duracionMeses: 3);

MembershipStatus _vigente({int dias = 20}) => MembershipStatus(
  estado: EstadoMembresia.vigente,
  fechaInicio: DateTime(2026, 11, 6),
  fechaVencimiento: DateTime(2026, 12, 6),
  diasRestantes: dias,
  plan: _plan,
);

final _vencida = MembershipStatus(
  estado: EstadoMembresia.vencida,
  fechaInicio: DateTime(2026, 10, 12),
  fechaVencimiento: DateTime(2026, 11, 11),
  diasVencida: 5,
  plan: const PortalPlan(nombre: 'Plan Mensual', duracionMeses: 1),
);

// Repositorio simulado del portal
const _datosPago = DatosPagoGimnasio(
  sinpeNumero: '8888-0000',
  sinpeTitular: 'Gimnasio Demo S.A.',
  banco: 'Banco de prueba',
  cuentaIban: 'CR00 0000 0000 0000 0000 00',
  cuentaTitular: 'Gimnasio Demo S.A.',
  cedulaJuridica: '3-101-000000',
);

OpcionesSolicitud _opciones({
  TipoSolicitud tipo = TipoSolicitud.renovacion,
  DateTime? pendienteDesde,
  List<PlanSolicitud>? planes,
  EstadoMembresia estado = EstadoMembresia.vencida,
  DateTime? vence,
}) => OpcionesSolicitud(
  tipo: tipo,
  estadoMembresia: estado,
  fechaVencimiento: vence,
  planes:
      planes ??
      const [
        PlanSolicitud(
          id: 'p1',
          nombre: 'Plan Mensual',
          duracionMeses: 1,
          precio: 20000,
        ),
        PlanSolicitud(
          id: 'p3',
          nombre: 'Plan Trimestral',
          duracionMeses: 3,
          precio: 55000,
          descripcion: 'Acceso completo',
        ),
      ],
  formatos: const ['jpg', 'png', 'pdf'],
  tamanoMaximoMB: 5,
  datosPago: _datosPago,
  pendienteDesde: pendienteDesde,
  pendientePlan: pendienteDesde == null
      ? null
      : const PortalPlan(nombre: 'Plan Mensual', duracionMeses: 1),
);

// Envío registrado por el repositorio simulado
typedef _Envio = ({
  String clienteId,
  String planId,
  String metodoPago,
  ArchivoComprobante archivo,
});

SolicitudRevision _revision(
  String id, {
  String nombre = 'Ana',
  String apellidos = 'Mora',
  EstadoSolicitud estado = EstadoSolicitud.pendiente,
  String metodo = 'sinpe',
  double monto = 20000,
}) => SolicitudRevision(
  id: id,
  tipo: TipoSolicitud.renovacion,
  estado: estado,
  fechaSolicitud: DateTime(2026, 11, 20, 9, 30),
  cliente: PortalClientSummary(
    id: 'c-$id',
    codigoCliente: '4000$id',
    nombre: nombre,
    apellidos: apellidos,
    estado: 'activo',
  ),
  plan: const PortalPlan(nombre: 'Plan Mensual', duracionMeses: 1),
  monto: monto,
  metodoPago: metodo,
  estadoMembresia: EstadoMembresia.vencida,
  vencimientoMembresia: DateTime(2026, 11, 1),
  revisadoPor: estado == EstadoSolicitud.pendiente ? null : 'Rosa Recepción',
  fechaRevision: estado == EstadoSolicitud.pendiente
      ? null
      : DateTime(2026, 11, 21, 8),
  motivoRechazo: estado == EstadoSolicitud.rechazada
      ? 'El monto no coincide con el plan'
      : null,
  numeroComprobante: estado == EstadoSolicitud.aprobada
      ? 'CI-20261121-AAA111'
      : null,
  inicioAprobado: estado == EstadoSolicitud.aprobada
      ? DateTime(2026, 11, 21)
      : null,
  vencimientoAprobado: estado == EstadoSolicitud.aprobada
      ? DateTime(2026, 12, 21)
      : null,
);

class _RepositorioFalso implements PortalRepository {
  // HU-11: revisión de solicitudes
  List<SolicitudRevision> revision = [
    _revision('1'),
    _revision('2', nombre: 'Luis', apellidos: 'Solís', metodo: 'transferencia'),
    _revision('3', nombre: 'Marta', estado: EstadoSolicitud.aprobada),
    _revision('4', nombre: 'Pedro', estado: EstadoSolicitud.rechazada),
  ];
  final List<String> estadosConsultados = [];
  final List<String> aprobadas = [];
  final List<(String, String)> rechazos = [];
  String? errorRevision;

  void _revisar(String id, EstadoSolicitud estado) {
    revision = [
      for (final s in revision)
        s.id == id
            ? _revision(
                id,
                nombre: s.cliente.nombre,
                apellidos: s.cliente.apellidos,
                estado: estado,
              )
            : s,
    ];
  }

  @override
  Future<ListaRevision> obtenerSolicitudesRevision(String estado) async {
    estadosConsultados.add(estado);
    return ListaRevision(
      conteo: {
        for (final e in EstadoSolicitud.values)
          e: revision.where((s) => s.estado == e).length,
      },
      solicitudes: estado == 'todas'
          ? revision
          : revision.where((s) => s.estado.name == estado).toList(),
    );
  }

  @override
  Future<ResultadoAprobacion> aprobarSolicitud(String solicitudId) async {
    aprobadas.add(solicitudId);
    if (errorRevision != null) {
      throw ValidationException(errorRevision!, statusCode: 409);
    }
    _revisar(solicitudId, EstadoSolicitud.aprobada);
    return ResultadoAprobacion(
      solicitud: revision.firstWhere((s) => s.id == solicitudId),
      numeroComprobante: 'CI-20261126-BBB222',
      fechaInicio: DateTime(2026, 11, 26),
      fechaVencimiento: DateTime(2026, 12, 26),
    );
  }

  @override
  Future<SolicitudRevision> rechazarSolicitud(
    String solicitudId,
    String motivo,
  ) async {
    rechazos.add((solicitudId, motivo));
    if (errorRevision != null) {
      throw ValidationException(errorRevision!, statusCode: 409);
    }
    _revisar(solicitudId, EstadoSolicitud.rechazada);
    return revision.firstWhere((s) => s.id == solicitudId);
  }

  OpcionesSolicitud opcionesSolicitud = _opciones();
  final List<_Envio> envios = [];
  String? errorEnvio;
  Completer<void>? esperaEnvio;

  @override
  Future<OpcionesSolicitud> obtenerOpcionesSolicitud(String clienteId) async =>
      opcionesSolicitud;

  @override
  Future<RenewalRequest> crearSolicitud(
    String clienteId, {
    required String planId,
    required String metodoPago,
    required ArchivoComprobante archivo,
  }) async {
    envios.add((
      clienteId: clienteId,
      planId: planId,
      metodoPago: metodoPago,
      archivo: archivo,
    ));
    await esperaEnvio?.future;
    if (errorEnvio != null) {
      throw ValidationException(errorEnvio!, statusCode: 409);
    }
    return RenewalRequest(
      id: 'nueva',
      fechaSolicitud: DateTime(2026, 11, 20),
      monto: 20000,
      metodoPago: metodoPago,
      estado: EstadoSolicitud.pendiente,
    );
  }

  MembershipStatus membresia;
  bool comprobanteFalla = false;
  String formatoComprobante = 'png';
  String? errorComprobante;
  String? clienteConsultado;
  List<ClassScheduleEntity> horarios = const [];
  bool horariosFalla = false;
  String? bloqueoHorarios;

  @override
  Future<List<ClassScheduleEntity>> obtenerHorarios() async {
    if (bloqueoHorarios != null) {
      throw AuthException(bloqueoHorarios!, statusCode: 403);
    }
    if (horariosFalla) {
      throw Exception('No tienes permiso para consultar horarios');
    }
    return horarios;
  }

  _RepositorioFalso({MembershipStatus? membresia})
    : membresia = membresia ?? _vigente();

  // Sin login en las pruebas: si la pantalla no recibe el cliente,
  // no se puede identificar
  @override
  Future<String> obtenerMiClienteId() async => throw Exception(
    'No se pudo identificar tu perfil de cliente. Inicia sesión nuevamente.',
  );

  @override
  Future<ClientProfile> obtenerPerfil(String clienteId) async {
    clienteConsultado = clienteId;
    return ClientProfile(
      id: clienteId,
      codigoCliente: '30000001',
      nombre: 'Cliente',
      apellidos: 'Demo',
      correo: 'cliente.demo@gimnasio.local',
      estado: 'activo',
      fechaNacimiento: DateTime(1998, 3, 20),
      fechaRegistro: DateTime(2026, 11, 14),
      objetivos: 'Reducir grasa corporal',
    );
  }

  @override
  Future<MembershipInfo> obtenerMembresia(String clienteId) async =>
      MembershipInfo(
        cliente: _cliente,
        membresia: membresia,
        suscripciones: [
          SubscriptionRecord(
            id: 's2',
            plan: _plan,
            fechaInicio: DateTime(2026, 11, 6),
            fechaVencimiento: DateTime(2026, 12, 6),
            montoPagado: 55000,
            metodoPago: 'sinpe',
          ),
          SubscriptionRecord(
            id: 's1',
            plan: const PortalPlan(nombre: 'Plan Mensual', duracionMeses: 1),
            fechaInicio: DateTime(2026, 7, 19),
            fechaVencimiento: DateTime(2026, 8, 18),
            montoPagado: 20000,
            metodoPago: 'efectivo',
          ),
        ],
      );

  @override
  Future<PaymentsInfo> obtenerPagos(String clienteId) async => PaymentsInfo(
    cliente: _cliente,
    pagos: [
      PaymentReceipt(
        id: 'p1',
        numeroComprobante: 'CI-20261106-ABC123',
        fechaPago: DateTime(2026, 11, 6, 10, 30),
        monto: 55000,
        metodoPago: 'sinpe',
        plan: _plan,
        fechaInicio: DateTime(2026, 11, 6),
        fechaVencimiento: DateTime(2026, 12, 6),
      ),
    ],
  );

  @override
  Future<RequestsInfo> obtenerSolicitudes(String clienteId) async =>
      RequestsInfo(
        cliente: _cliente,
        solicitudes: [
          RenewalRequest(
            id: 'r3',
            fechaSolicitud: DateTime(2026, 11, 15, 10),
            plan: const PortalPlan(nombre: 'Plan Mensual', duracionMeses: 1),
            monto: 20000,
            metodoPago: 'sinpe',
            estado: EstadoSolicitud.pendiente,
            tieneComprobante: true,
          ),
          RenewalRequest(
            id: 'r2',
            fechaSolicitud: DateTime(2026, 11, 5, 10),
            plan: _plan,
            monto: 55000,
            metodoPago: 'sinpe',
            estado: EstadoSolicitud.aprobada,
            fechaRevision: DateTime(2026, 11, 6, 9),
            tieneComprobante: true,
          ),
          RenewalRequest(
            id: 'r1',
            fechaSolicitud: DateTime(2026, 11, 2, 10),
            plan: _plan,
            monto: 55000,
            metodoPago: 'transferencia',
            estado: EstadoSolicitud.rechazada,
            fechaRevision: DateTime(2026, 11, 3, 9),
            motivoRechazo: 'El comprobante no es legible',
            tieneComprobante: true,
          ),
        ],
      );

  @override
  Future<ComprobanteAdjunto> obtenerComprobanteSolicitud(
    String solicitudId,
  ) async {
    if (comprobanteFalla) {
      throw Exception('No tienes permiso para consultar este cliente');
    }
    if (errorComprobante != null) throw Exception(errorComprobante);
    return ComprobanteAdjunto(
      url:
          'https://api.cloudinary.com/v1_1/demo/image/download?id=$solicitudId',
      formato: formatoComprobante,
      expiraEn: DateTime(2026, 11, 17, 10, 5),
    );
  }
}

void _pantalla(WidgetTester tester, double ancho, double alto) {
  tester.view.physicalSize = Size(ancho, alto);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _abrir(WidgetTester tester, Widget pagina) async {
  // Igual que dentro de HomePage, que aporta el Scaffold
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: pagina)));
  await tester.pumpAndSettle();
}

Widget _tarjetaEstado(MembershipStatus m) => MaterialApp(
  home: Scaffold(body: MembershipStatusCard(membresia: m)),
);

void main() {
  test('el modelo interpreta la membresía de la API', () {
    final info = PortalModel.membresia({
      'cliente': {
        '_id': 'c1',
        'codigoCliente': '30000001',
        'nombre': 'Cliente',
        'apellidos': 'Demo',
        'estado': 'activo',
      },
      'membresia': {
        'estado': 'vigente',
        'vigente': true,
        'fechaInicio': '2026-11-06T00:00:00.000Z',
        'fechaVencimiento': '2026-12-06T00:00:00.000Z',
        'diasRestantes': 20,
        'plan': {'nombre': 'Plan Trimestral', 'duracionMeses': 3},
      },
      'suscripciones': [
        {
          '_id': 's1',
          'plan': {'nombre': 'Plan Trimestral', 'duracionMeses': 3},
          'fechaInicio': '2026-11-06T00:00:00.000Z',
          'fechaVencimiento': '2026-12-06T00:00:00.000Z',
          'fechaPago': '2026-11-06T16:30:00.000Z',
          'montoPagado': '55000.00',
          'metodoPago': 'sinpe',
        },
      ],
    });

    expect(info.membresia.estado, EstadoMembresia.vigente);
    // La fecha de calendario no se corre un día por la zona horaria
    expect(info.membresia.fechaVencimiento, DateTime(2026, 12, 6));
    expect(info.suscripciones.single.montoPagado, 55000);
    expect(info.membresia.plan!.descripcion, 'Plan Trimestral (3 meses)');
  });

  test('el modelo interpreta los estados de las solicitudes', () {
    expect(PortalModel.estadoSolicitud('aprobada'), EstadoSolicitud.aprobada);
    expect(PortalModel.estadoSolicitud('rechazada'), EstadoSolicitud.rechazada);
    expect(PortalModel.estadoSolicitud('pendiente'), EstadoSolicitud.pendiente);
    expect(
      PortalModel.estadoMembresia('sin_membresia'),
      EstadoMembresia.sinMembresia,
    );
  });

  test('formato de montos y métodos de pago', () {
    expect(PortalFormato.moneda(55000), '₡55 000,00');
    expect(PortalFormato.moneda(1234567.5), '₡1 234 567,50');
    expect(PortalFormato.moneda(500), '₡500,00');
    expect(PortalFormato.metodoPago('sinpe'), 'SINPE Móvil');
  });

  group('tarjeta de estado de la membresía', () {
    testWidgets('vigente', (tester) async {
      await tester.pumpWidget(_tarjetaEstado(_vigente()));
      expect(find.text('Membresía vigente'), findsOneWidget);
      expect(find.text('Vence el 6 de diciembre de 2026'), findsOneWidget);
      expect(find.textContaining('Te quedan 20 días'), findsOneWidget);
    });

    testWidgets('último día de vigencia', (tester) async {
      await tester.pumpWidget(_tarjetaEstado(_vigente(dias: 0)));
      expect(find.text('Membresía vigente'), findsOneWidget);
      expect(find.textContaining('Hoy es tu último día'), findsOneWidget);
    });

    testWidgets('vencida: la cuenta sigue activa', (tester) async {
      await tester.pumpWidget(_tarjetaEstado(_vencida));
      expect(find.text('Membresía vencida'), findsOneWidget);
      expect(
        find.text('Venció el 11 de noviembre de 2026 (hace 5 días)'),
        findsOneWidget,
      );
      expect(find.textContaining('Tu cuenta sigue activa'), findsOneWidget);
    });

    testWidgets('sin membresía', (tester) async {
      await tester.pumpWidget(
        _tarjetaEstado(
          const MembershipStatus(estado: EstadoMembresia.sinMembresia),
        ),
      );
      expect(find.text('Sin membresía'), findsOneWidget);
    });
  });

  testWidgets('Inicio del portal con membresía vencida', (tester) async {
    _pantalla(tester, 1366, 1000);
    await _abrir(
      tester,
      PortalPage(
        clienteId: 'c1',
        repositorio: _RepositorioFalso(membresia: _vencida),
      ),
    );

    expect(find.text('Hola, Cliente Demo'), findsOneWidget);
    expect(find.text('Membresía vencida'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.textContaining('CI-20261106-ABC123'), findsOneWidget);
    expect(find.text('Mis comprobantes'), findsWidgets);
  });

  testWidgets('Mi perfil muestra los datos del cliente', (tester) async {
    _pantalla(tester, 1366, 1000);
    final repo = _RepositorioFalso();
    await _abrir(tester, MyProfilePage(clienteId: 'c1', repositorio: repo));

    expect(repo.clienteConsultado, 'c1');
    expect(find.text('Cliente Demo'), findsOneWidget);
    expect(find.text('cliente.demo@gimnasio.local'), findsOneWidget);
    expect(find.text('20/03/1998'), findsOneWidget);
    expect(find.text('Cuenta activa'), findsOneWidget);
  });

  testWidgets('sin cliente en la sesión se muestra un error claro', (
    tester,
  ) async {
    _pantalla(tester, 1366, 1000);
    await _abrir(tester, MyProfilePage(repositorio: _RepositorioFalso()));

    expect(
      find.textContaining('No se pudo identificar tu perfil'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('Mi membresía muestra estado e historial', (tester) async {
    _pantalla(tester, 1366, 1000);
    await _abrir(
      tester,
      MyMembershipPage(clienteId: 'c1', repositorio: _RepositorioFalso()),
    );

    expect(find.text('Membresía vigente'), findsOneWidget);
    expect(find.text('Plan Mensual (1 mes)'), findsOneWidget);
    expect(find.text('₡55 000,00'), findsOneWidget);
    expect(find.text('Finalizada'), findsOneWidget);
  });

  testWidgets('Mis solicitudes: estados, filtros y motivo de rechazo', (
    tester,
  ) async {
    _pantalla(tester, 1366, 1000);
    await _abrir(
      tester,
      MyRequestsPage(clienteId: 'c1', repositorio: _RepositorioFalso()),
    );

    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.text('Aprobada'), findsOneWidget);
    expect(find.text('Rechazada'), findsOneWidget);
    expect(
      find.text('Motivo del rechazo: El comprobante no es legible'),
      findsOneWidget,
    );

    await tester.tap(find.text('Rechazadas (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Pendiente'), findsNothing);
    expect(find.text('Rechazada'), findsOneWidget);
  });

  testWidgets('Mis solicitudes: ver el comprobante adjunto', (tester) async {
    _pantalla(tester, 1366, 1000);
    await _abrir(
      tester,
      MyRequestsPage(clienteId: 'c1', repositorio: _RepositorioFalso()),
    );

    await tester.tap(find.text('Ver comprobante adjunto').first);
    await tester.pumpAndSettle();

    expect(find.text('Comprobante adjunto'), findsOneWidget);
    // Imagen: se muestra dentro de la app
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Abrir en el navegador'), findsOneWidget);
    expect(
      find.text('Por seguridad, este enlace vence en 5 minutos.'),
      findsOneWidget,
    );
    // Nunca se muestra la dirección como texto
    expect(find.textContaining('cloudinary'), findsNothing);
  });

  testWidgets('Mis solicitudes: comprobante PDF se abre en el navegador', (
    tester,
  ) async {
    _pantalla(tester, 1366, 1000);
    final abiertos = <Uri>[];
    final repo = _RepositorioFalso()..formatoComprobante = 'pdf';
    await _abrir(
      tester,
      MyRequestsPage(
        clienteId: 'c1',
        repositorio: repo,
        abrirEnlace: (enlace) async {
          abiertos.add(enlace);
          return true;
        },
      ),
    );

    await tester.tap(find.text('Ver comprobante adjunto').first);
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);

    await tester.tap(find.text('Abrir PDF'));
    await tester.pumpAndSettle();

    expect(abiertos, hasLength(1));
    expect(abiertos.single.host, 'api.cloudinary.com');
  });

  testWidgets('Mis solicitudes: si no se puede abrir, avisa', (tester) async {
    _pantalla(tester, 1366, 1000);
    final repo = _RepositorioFalso()..formatoComprobante = 'pdf';
    await _abrir(
      tester,
      MyRequestsPage(
        clienteId: 'c1',
        repositorio: repo,
        abrirEnlace: (_) async => false,
      ),
    );

    await tester.tap(find.text('Ver comprobante adjunto').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir PDF'));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo abrir el comprobante.'), findsOneWidget);
  });

  testWidgets('Mis solicitudes: comprobante sin archivo muestra el aviso', (
    tester,
  ) async {
    _pantalla(tester, 1366, 1000);
    final repo = _RepositorioFalso()
      ..errorComprobante = 'El archivo del comprobante no está disponible';
    await _abrir(tester, MyRequestsPage(clienteId: 'c1', repositorio: repo));

    await tester.tap(find.text('Ver comprobante adjunto').first);
    await tester.pumpAndSettle();

    expect(find.text('Comprobante adjunto'), findsNothing);
    expect(
      find.text('El archivo del comprobante no está disponible'),
      findsOneWidget,
    );
  });

  testWidgets('Mis solicitudes: comprobante sin permiso muestra error', (
    tester,
  ) async {
    _pantalla(tester, 1366, 1000);
    final repo = _RepositorioFalso()..comprobanteFalla = true;
    await _abrir(tester, MyRequestsPage(clienteId: 'c1', repositorio: repo));

    await tester.tap(find.text('Ver comprobante adjunto').first);
    await tester.pumpAndSettle();

    expect(find.text('Comprobante adjunto'), findsNothing);
    expect(
      find.text('No tienes permiso para consultar este cliente'),
      findsOneWidget,
    );
  });

  testWidgets('Mis comprobantes abre el comprobante interno', (tester) async {
    _pantalla(tester, 1366, 1000);
    await _abrir(
      tester,
      MyReceiptsPage(clienteId: 'c1', repositorio: _RepositorioFalso()),
    );

    await tester.tap(find.text('Ver comprobante'));
    await tester.pumpAndSettle();

    expect(find.text('Comprobante interno de pago'), findsOneWidget);
    expect(find.text('Total pagado'), findsOneWidget);
    expect(find.text('06/11/2026 al 06/12/2026'), findsWidgets);
    expect(find.text('30000001'), findsOneWidget);
  });

  for (final (nombre, ancho, alto) in [
    ('teléfono', 390.0, 844.0),
    ('tableta', 800.0, 1100.0),
    ('computadora', 1366.0, 900.0),
  ]) {
    testWidgets('las pantallas del portal se adaptan a $nombre', (
      tester,
    ) async {
      _pantalla(tester, ancho, alto);
      final repo = _RepositorioFalso();

      for (final pagina in <Widget>[
        PortalPage(clienteId: 'c1', repositorio: repo),
        MyProfilePage(clienteId: 'c1', repositorio: repo),
        MyMembershipPage(clienteId: 'c1', repositorio: repo),
        MyRequestsPage(clienteId: 'c1', repositorio: repo),
        MyReceiptsPage(clienteId: 'c1', repositorio: repo),
      ]) {
        await _abrir(tester, pagina);
        expect(tester.takeException(), isNull);
      }

      // Comprobante interno también en pantallas pequeñas
      await tester.tap(find.text('Ver comprobante'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Total pagado'), findsOneWidget);
    });
  }

  test('el menú del cliente incluye el portal e inicia en Inicio', () {
    final opciones = menuItemsForRole('cliente').map((i) => i.label).toList();

    expect(opciones.first, 'Inicio');
    expect(
      opciones,
      containsAll([
        'Mi perfil',
        'Mi membresía',
        'Mis solicitudes',
        'Mis comprobantes',
        'Mi progreso',
      ]),
    );
  });
  group('Mis horarios (HU-16)', () {
    const yoga = ClassScheduleEntity(
      id: 'h1',
      tipoClaseId: 't1',
      tipoClaseNombre: 'Yoga',
      entrenadorId: '',
      entrenadorNombre: 'Laura Mora',
      diaSemana: 1,
      horaInicio: '07:00',
      horaFin: '08:00',
      observaciones: 'Traer mat',
    );
    const spinning = ClassScheduleEntity(
      id: 'h2',
      tipoClaseId: 't2',
      tipoClaseNombre: 'Spinning',
      entrenadorId: '',
      entrenadorNombre: 'Pedro Rojas',
      diaSemana: 3,
      horaInicio: '18:00',
      horaFin: '19:00',
    );

    testWidgets('muestra la semana con el tipo de clase de cada horario', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()..horarios = const [yoga, spinning];
      await _abrir(tester, MySchedulePage(repositorio: repo));

      expect(find.text('Mis horarios'), findsOneWidget);
      expect(find.byType(WeeklyScheduleView), findsOneWidget);
      for (final dia in ['Lunes', 'Miércoles', 'Domingo']) {
        expect(find.text(dia), findsOneWidget);
      }
      expect(find.text('07:00 AM – 08:00 AM'), findsOneWidget);
      expect(find.text('Yoga'), findsOneWidget);
      expect(find.text('Laura Mora'), findsOneWidget);
      expect(find.text('Traer mat'), findsOneWidget);
      expect(find.text('Spinning'), findsOneWidget);
    });

    testWidgets('oculta horarios activos de tipos de clase inactivos', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      const zumba = ClassScheduleEntity(
        id: 'h3',
        tipoClaseId: 't3',
        tipoClaseNombre: 'Zumba',
        tipoClaseActivo: false,
        entrenadorId: '',
        entrenadorNombre: 'Laura Mora',
        diaSemana: 1,
        horaInicio: '09:00',
        horaFin: '10:00',
      );
      final repo = _RepositorioFalso()..horarios = const [yoga, zumba];
      await _abrir(tester, MySchedulePage(repositorio: repo));

      expect(find.text('Yoga'), findsOneWidget);
      expect(find.text('Zumba'), findsNothing);
    });

    testWidgets('el cliente solo consulta: no hay botones para modificar', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()..horarios = const [yoga];
      await _abrir(tester, MySchedulePage(repositorio: repo));

      expect(find.text('Nuevo horario'), findsNothing);
      expect(find.byIcon(Icons.edit), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('en teléfono se elige el día', (tester) async {
      _pantalla(tester, 390, 844);
      final repo = _RepositorioFalso()..horarios = const [yoga, spinning];
      await _abrir(tester, MySchedulePage(repositorio: repo));

      await tester.tap(find.text('Lun'));
      await tester.pumpAndSettle();
      expect(find.text('Lunes'), findsOneWidget);
      expect(find.text('Yoga'), findsOneWidget);
      expect(find.text('Spinning'), findsNothing);

      await tester.tap(find.text('Mié'));
      await tester.pumpAndSettle();
      expect(find.text('Spinning'), findsOneWidget);
      expect(find.text('Yoga'), findsNothing);

      await tester.tap(find.text('Dom'));
      await tester.pumpAndSettle();
      expect(find.text('No hay clases programadas este día.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('membresía vencida: no muestra los horarios', (tester) async {
      _pantalla(tester, 1366, 1000);
      const mensaje =
          'Tu membresía venció el 12/11/2026. '
          'Renuévala para consultar los horarios de clases.';
      final repo = _RepositorioFalso()
        ..horarios = const [yoga]
        ..bloqueoHorarios = mensaje;
      await _abrir(tester, MySchedulePage(repositorio: repo));

      expect(find.text('Horarios no disponibles'), findsOneWidget);
      expect(find.text(mensaje), findsOneWidget);
      expect(find.byType(WeeklyScheduleView), findsNothing);
      expect(find.text('Yoga'), findsNothing);
      expect(find.text('Reintentar'), findsNothing);

      await tester.tap(find.text('Ver mi membresía'));
      await tester.pumpAndSettle();
      expect(find.text('Mi membresía'), findsOneWidget);
    });

    testWidgets('membresía vencida en teléfono', (tester) async {
      _pantalla(tester, 390, 844);
      final repo = _RepositorioFalso()
        ..bloqueoHorarios =
            'Necesitas una membresía vigente para consultar los horarios de clases.';
      await _abrir(tester, MySchedulePage(repositorio: repo));

      expect(find.text('Horarios no disponibles'), findsOneWidget);
      expect(find.text('Ver mi membresía'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sin horarios publicados', (tester) async {
      _pantalla(tester, 1366, 1000);
      await _abrir(tester, MySchedulePage(repositorio: _RepositorioFalso()));

      expect(find.text('Todavía no hay clases programadas.'), findsOneWidget);
    });

    testWidgets('si el servidor lo rechaza muestra el error', (tester) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()..horariosFalla = true;
      await _abrir(tester, MySchedulePage(repositorio: repo));

      expect(find.text('No se pudieron cargar los horarios.'), findsOneWidget);
      expect(
        find.text('No tienes permiso para consultar horarios'),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
    });
  });
  group('Solicitar o renovar la membresía (HU-09)', () {
    // PNG de 1 x 1
    final png = Uint8List.fromList(const [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0xDA,
      0x63,
      0xFC,
      0xCF,
      0xC0,
      0x50,
      0x0F,
      0x00,
      0x04,
      0x85,
      0x01,
      0x80,
      0x84,
      0xA9,
      0x8C,
      0x21,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ]);

    ArchivoComprobante? siguienteArchivo;

    Widget formulario(_RepositorioFalso repo) => RequestMembershipPage(
      clienteId: 'c1',
      repositorio: repo,
      elegirArchivo: () async => siguienteArchivo,
    );

    // Abre el formulario encima de otra pantalla para ver qué devuelve
    Future<List<bool?>> abrirEncima(
      WidgetTester tester,
      _RepositorioFalso repo,
    ) async {
      final resultados = <bool?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => resultados.add(
                  await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(builder: (_) => formulario(repo)),
                  ),
                ),
                child: const Text('Abrir formulario'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir formulario'));
      await tester.pumpAndSettle();
      return resultados;
    }

    Future<void> adjuntar(WidgetTester tester, ArchivoComprobante a) async {
      siguienteArchivo = a;
      await tester.ensureVisible(find.textContaining('comprobante').last);
      final boton = find.ancestor(
        of: find.textContaining(
          RegExp(r'^(Adjuntar comprobante|Cambiar archivo)$'),
        ),
        matching: find.bySubtype<OutlinedButton>(),
      );
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
      await tester.pumpAndSettle();
    }

    ElevatedButton botonEnviar(WidgetTester tester) =>
        tester.widget<ElevatedButton>(
          find.ancestor(
            of: find.textContaining(
              RegExp(r'^(Enviar solicitud|Enviando...)$'),
            ),
            matching: find.bySubtype<ElevatedButton>(),
          ),
        );

    Future<void> tocarEnviar(WidgetTester tester) async {
      final boton = find.text('Enviar solicitud');
      await tester.ensureVisible(boton);
      await tester.pumpAndSettle();
      await tester.tap(boton);
    }

    setUp(() => siguienteArchivo = null);

    testWidgets(
      'muestra los planes activos con su precio y los datos de pago',
      (tester) async {
        _pantalla(tester, 1366, 1400);
        await _abrir(tester, formulario(_RepositorioFalso()));

        expect(find.text('Renovar membresía'), findsOneWidget);
        expect(find.text('Plan Mensual'), findsOneWidget);
        expect(find.text('Plan Trimestral'), findsOneWidget);
        expect(find.text('₡55 000,00'), findsOneWidget);
        expect(find.text('3 meses · Acceso completo'), findsOneWidget);

        // Antes de elegir el plan no hay monto
        expect(find.text('Elige un plan para ver el monto'), findsOneWidget);
        expect(find.text('8888-0000'), findsOneWidget);
        expect(find.text('CR00 0000 0000 0000 0000 00'), findsNothing);

        await tester.tap(find.text('Plan Trimestral'));
        await tester.pumpAndSettle();
        expect(find.text('₡55 000,00'), findsNWidgets(2));

        await tester.tap(find.text('Transferencia'));
        await tester.pumpAndSettle();
        expect(find.text('CR00 0000 0000 0000 0000 00'), findsOneWidget);
        expect(find.text('Banco de prueba'), findsOneWidget);
        expect(find.text('8888-0000'), findsNothing);

        expect(find.text('Tu membresía no cambia todavía'), findsOneWidget);
        expect(
          find.text(
            'Se activa cuando recepción revise y apruebe el pago. '
            'Empezará el día de la aprobación y durará 3 meses.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('con membresía vigente avisa que la nueva se suma', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()
        ..opcionesSolicitud = _opciones(
          estado: EstadoMembresia.vigente,
          vence: DateTime(2027, 1, 31),
        );
      await _abrir(tester, formulario(repo));

      expect(find.text('Se suma a tu membresía actual'), findsOneWidget);
      expect(find.text('Tu membresía no cambia todavía'), findsNothing);
      expect(
        find.text(
          'Tu membresía vence el 31/01/2027. Si recepción aprueba esta '
          'solicitud, la nueva empezará ese día. No pierdes los días que '
          'te quedan.',
        ),
        findsOneWidget,
      );

      // Igual que el servidor: 31/01 + 1 mes = 28/02
      await tester.tap(find.text('Plan Mensual'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('empezará ese día y vencerá el 28/02/2027'),
        findsOneWidget,
      );

      await tester.tap(find.text('Plan Trimestral'));
      await tester.pumpAndSettle();
      expect(find.textContaining('vencerá el 30/04/2027'), findsOneWidget);
    });

    testWidgets('sin membresías previas dice "Solicitar membresía"', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()
        ..opcionesSolicitud = _opciones(tipo: TipoSolicitud.inicio);
      await _abrir(tester, formulario(repo));

      expect(find.text('Solicitar membresía'), findsOneWidget);
    });

    testWidgets('no deja enviar sin plan ni comprobante', (tester) async {
      _pantalla(tester, 1366, 1400);
      await _abrir(tester, formulario(_RepositorioFalso()));

      expect(botonEnviar(tester).onPressed, isNull);
      expect(find.text('Elige un plan para continuar.'), findsOneWidget);

      await tester.tap(find.text('Plan Mensual'));
      await tester.pumpAndSettle();
      expect(botonEnviar(tester).onPressed, isNull);
      expect(
        find.text('Adjunta el comprobante para continuar.'),
        findsOneWidget,
      );
    });

    testWidgets('rechaza formatos y tamaños no permitidos', (tester) async {
      _pantalla(tester, 1366, 1400);
      await _abrir(tester, formulario(_RepositorioFalso()));
      await tester.tap(find.text('Plan Mensual'));
      await tester.pumpAndSettle();

      await adjuntar(
        tester,
        ArchivoComprobante(nombre: 'virus.exe', bytes: png),
      );
      expect(
        find.text(
          'El comprobante debe ser una imagen JPG o PNG, o un archivo PDF.',
        ),
        findsOneWidget,
      );
      expect(botonEnviar(tester).onPressed, isNull);

      await adjuntar(
        tester,
        ArchivoComprobante(
          nombre: 'grande.jpg',
          bytes: Uint8List(6 * 1024 * 1024),
        ),
      );
      expect(
        find.text('El archivo pesa 6,0 MB; el máximo es 5 MB.'),
        findsOneWidget,
      );

      await adjuntar(
        tester,
        ArchivoComprobante(nombre: 'vacio.png', bytes: Uint8List(0)),
      );
      expect(find.text('El archivo está vacío.'), findsOneWidget);
      expect(botonEnviar(tester).onPressed, isNull);
    });

    testWidgets('envía la solicitud y vuelve indicando que se envió', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1400);
      final repo = _RepositorioFalso();
      final resultados = await abrirEncima(tester, repo);

      await tester.tap(find.text('Plan Trimestral'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transferencia'));
      await tester.pumpAndSettle();
      await adjuntar(
        tester,
        ArchivoComprobante(nombre: 'Captura.PNG', bytes: png),
      );

      expect(find.text('Captura.PNG (1 KB)'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      await tocarEnviar(tester);
      await tester.pumpAndSettle();

      expect(repo.envios, hasLength(1));
      final envio = repo.envios.single;
      expect(envio.clienteId, 'c1');
      expect(envio.planId, 'p3');
      expect(envio.metodoPago, 'transferencia');
      expect(envio.archivo.nombre, 'Captura.PNG');

      expect(
        find.widgetWithText(AlertDialog, 'Solicitud enviada'),
        findsOneWidget,
      );
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      expect(resultados, [true]);
      expect(find.text('Abrir formulario'), findsOneWidget);
    });

    testWidgets('un doble toque no envía dos solicitudes', (tester) async {
      _pantalla(tester, 1366, 1400);
      final repo = _RepositorioFalso()..esperaEnvio = Completer<void>();
      await _abrir(tester, formulario(repo));

      await tester.tap(find.text('Plan Mensual'));
      await tester.pumpAndSettle();
      await adjuntar(
        tester,
        ArchivoComprobante(nombre: 'pago.pdf', bytes: Uint8List(10)),
      );
      expect(find.byIcon(Icons.picture_as_pdf), findsOneWidget);

      await tocarEnviar(tester);
      await tester.pump();

      // Mientras se envía, el botón queda deshabilitado
      expect(find.text('Enviando...'), findsOneWidget);
      expect(botonEnviar(tester).onPressed, isNull);
      await tester.tap(find.text('Enviando...'), warnIfMissed: false);
      await tester.pump();

      repo.esperaEnvio!.complete();
      await tester.pumpAndSettle();
      expect(repo.envios, hasLength(1));
    });

    testWidgets(
      'si el servidor la rechaza muestra el motivo y se puede reintentar',
      (tester) async {
        _pantalla(tester, 1366, 1400);
        final repo = _RepositorioFalso()
          ..errorEnvio =
              'Ya tienes una solicitud pendiente. Espera a que recepción la revise.';
        await _abrir(tester, formulario(repo));

        await tester.tap(find.text('Plan Mensual'));
        await tester.pumpAndSettle();
        await adjuntar(
          tester,
          ArchivoComprobante(nombre: 'pago.jpg', bytes: png),
        );
        await tocarEnviar(tester);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Ya tienes una solicitud pendiente. Espera a que recepción la revise.',
          ),
          findsOneWidget,
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(botonEnviar(tester).onPressed, isNotNull);
      },
    );

    testWidgets('con una solicitud pendiente no muestra el formulario', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()
        ..opcionesSolicitud = _opciones(
          pendienteDesde: DateTime(2026, 11, 18, 10),
        );
      await _abrir(tester, formulario(repo));

      expect(find.text('Ya tienes una solicitud pendiente'), findsOneWidget);
      expect(find.textContaining('18/11/2026'), findsOneWidget);
      expect(find.text('Enviar solicitud'), findsNothing);
      expect(find.text('Ver mis solicitudes'), findsOneWidget);
    });

    testWidgets('sin planes activos', (tester) async {
      _pantalla(tester, 1366, 1000);
      final repo = _RepositorioFalso()
        ..opcionesSolicitud = _opciones(planes: const []);
      await _abrir(tester, formulario(repo));

      expect(
        find.text(
          'No hay planes disponibles en este momento. '
          'Comunícate con recepción.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('en teléfono se completa sin desbordes', (tester) async {
      _pantalla(tester, 390, 844);
      final repo = _RepositorioFalso();
      await _abrir(tester, formulario(repo));

      await tester.tap(find.text('Plan Mensual'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Transferencia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transferencia'));
      await tester.pumpAndSettle();
      await adjuntar(
        tester,
        ArchivoComprobante(
          nombre: 'comprobante-de-transferencia-bancaria-noviembre.png',
          bytes: png,
        ),
      );
      await tocarEnviar(tester);
      await tester.pumpAndSettle();

      expect(repo.envios, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('Mis solicitudes: "Nueva solicitud" abre el formulario', (
      tester,
    ) async {
      _pantalla(tester, 1366, 1000);
      await _abrir(
        tester,
        MyRequestsPage(clienteId: 'c1', repositorio: _RepositorioFalso()),
      );

      expect(find.text('Renovación'), findsWidgets);
      await tester.tap(find.text('Nueva solicitud'));
      await tester.pumpAndSettle();
      expect(find.text('Renovar membresía'), findsOneWidget);
      expect(find.byTooltip('Volver'), findsOneWidget);
    });

    testWidgets('Mi membresía tiene el botón para renovar', (tester) async {
      _pantalla(tester, 1366, 1000);
      await _abrir(
        tester,
        MyMembershipPage(clienteId: 'c1', repositorio: _RepositorioFalso()),
      );

      await tester.tap(find.text('Renovar membresía'));
      await tester.pumpAndSettle();
      expect(find.text('1. Elige tu plan'), findsOneWidget);
    });

    test('el modelo interpreta las opciones de la API', () {
      final o = PortalModel.opcionesSolicitud({
        'tipo': 'inicio',
        'membresia': {'estado': 'sin_membresia', 'fechaVencimiento': null},
        'planes': [
          {
            '_id': 'p1',
            'nombre': 'Plan Mensual',
            'duracionMeses': 1,
            'precio': '20000.00',
          },
        ],
        'solicitudPendiente': null,
        'formatos': ['jpg', 'png', 'pdf'],
        'tamanoMaximoMB': 5,
        'datosPago': {
          'sinpe': {'numero': '8888-0000', 'titular': 'Gimnasio'},
          'transferencia': {
            'banco': 'Banco',
            'cuentaIban': 'CR00',
            'titular': 'Gimnasio',
            'cedulaJuridica': '3-101',
          },
        },
      });

      expect(o.tipo, TipoSolicitud.inicio);
      expect(o.estadoMembresia, EstadoMembresia.sinMembresia);
      expect(o.planes.single.precio, 20000);
      expect(o.tienePendiente, isFalse);
      expect(o.tamanoMaximoBytes, 5 * 1024 * 1024);
      expect(o.datosPago.sinpeNumero, '8888-0000');
      expect(o.datosPago.cuentaIban, 'CR00');
    });
  });

  group('Revisión de solicitudes (HU-11)', () {
    Future<_RepositorioFalso> abrirRevision(
      WidgetTester tester, {
      double ancho = 1400,
      double alto = 1000,
    }) async {
      _pantalla(tester, ancho, alto);
      final repo = _RepositorioFalso();
      await _abrir(tester, ReviewRequestsPage(repositorio: repo));
      return repo;
    }

    Finder enDialogo(Finder f) =>
        find.descendant(of: find.byType(AlertDialog), matching: f);

    testWidgets('lista las pendientes con sus datos', (tester) async {
      final repo = await abrirRevision(tester);

      expect(repo.estadosConsultados, ['pendiente']);
      expect(find.text('Solicitudes de membresía'), findsOneWidget);
      expect(find.text('Pendientes (2)'), findsOneWidget);
      expect(find.text('Aprobadas (1)'), findsOneWidget);
      expect(find.text('Rechazadas (1)'), findsOneWidget);
      expect(find.text('Ana Mora'), findsOneWidget);
      expect(find.text('Luis Solís'), findsOneWidget);
      expect(find.text('Marta Mora'), findsNothing);
      expect(find.text('Vencida el 01/11/2026'), findsNWidgets(2));
      expect(find.text('Transferencia'), findsOneWidget);
      expect(find.text('Aprobar'), findsNWidgets(2));
      expect(find.text('Rechazar'), findsNWidgets(2));
      expect(find.text('Ver comprobante'), findsNWidgets(2));
    });

    testWidgets('aprobar exige confirmar el ingreso del pago', (tester) async {
      final repo = await abrirRevision(tester);

      await tester.tap(find.text('Aprobar').first);
      await tester.pumpAndSettle();

      expect(find.text('Aprobar solicitud'), findsOneWidget);
      expect(find.textContaining('ingresó ₡20 000,00'), findsOneWidget);
      final boton = find.widgetWithText(ElevatedButton, 'Aprobar y renovar');
      expect(tester.widget<ElevatedButton>(boton).onPressed, isNull);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(tester.widget<ElevatedButton>(boton).onPressed, isNotNull);

      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(repo.aprobadas, ['1']);
      expect(find.text('Membresía renovada'), findsOneWidget);
      expect(find.text('CI-20261126-BBB222'), findsOneWidget);
      expect(find.text('26/11/2026 al 26/12/2026'), findsOneWidget);

      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();

      expect(find.text('Ana Mora'), findsNothing);
      expect(find.text('Pendientes (1)'), findsOneWidget);
      expect(repo.estadosConsultados, ['pendiente', 'pendiente']);
    });

    testWidgets('cancelar no aprueba', (tester) async {
      final repo = await abrirRevision(tester);

      await tester.tap(find.text('Aprobar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repo.aprobadas, isEmpty);
      expect(find.text('Ana Mora'), findsOneWidget);
    });

    testWidgets('si ya fue revisada muestra el aviso y recarga', (
      tester,
    ) async {
      final repo = await abrirRevision(tester);
      repo.errorRevision = 'Esta solicitud ya fue aprobada el 26/11/2026.';

      await tester.tap(find.text('Aprobar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Aprobar y renovar'));
      await tester.pumpAndSettle();

      expect(
        enDialogo(find.text('Esta solicitud ya fue aprobada el 26/11/2026.')),
        findsOneWidget,
      );
      expect(find.text('Aprobar y renovar'), findsNothing);

      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();

      expect(repo.estadosConsultados, ['pendiente', 'pendiente']);
    });

    testWidgets('rechazar exige un motivo', (tester) async {
      final repo = await abrirRevision(tester);

      await tester.tap(find.text('Rechazar').last);
      await tester.pumpAndSettle();

      expect(find.text('Rechazar solicitud'), findsOneWidget);
      final boton = enDialogo(find.widgetWithText(ElevatedButton, 'Rechazar'));
      expect(tester.widget<ElevatedButton>(boton).onPressed, isNull);

      await tester.enterText(enDialogo(find.byType(TextField)), 'no');
      await tester.pump();
      expect(tester.widget<ElevatedButton>(boton).onPressed, isNull);

      await tester.tap(find.text('El pago no ingresó a la cuenta'));
      await tester.pump();
      expect(tester.widget<ElevatedButton>(boton).onPressed, isNotNull);

      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(repo.rechazos, [('2', 'El pago no ingresó a la cuenta')]);
      expect(
        find.text('Solicitud rechazada. El cliente verá el motivo.'),
        findsOneWidget,
      );
      expect(find.text('Luis Solís'), findsNothing);
    });

    testWidgets('aprobadas y rechazadas muestran el resultado', (tester) async {
      final repo = await abrirRevision(tester);

      await tester.tap(find.text('Aprobadas (1)'));
      await tester.pumpAndSettle();

      expect(repo.estadosConsultados.last, 'aprobada');
      expect(find.text('Marta Mora'), findsOneWidget);
      expect(
        find.text('Aprobada 21/11/2026, 08:00 por Rosa Recepción'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Comprobante CI-20261121-AAA111 · vigencia 21/11/2026 al 21/12/2026',
        ),
        findsOneWidget,
      );
      expect(find.text('Aprobar'), findsNothing);

      await tester.tap(find.text('Rechazadas (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Pedro Mora'), findsOneWidget);
      expect(
        find.text('Motivo: El monto no coincide con el plan'),
        findsOneWidget,
      );
    });

    testWidgets('busca por nombre o código', (tester) async {
      await abrirRevision(tester);

      await tester.enterText(find.byType(TextField), 'luis');
      await tester.pump();
      expect(find.text('Luis Solís'), findsOneWidget);
      expect(find.text('Ana Mora'), findsNothing);

      await tester.enterText(find.byType(TextField), '40001');
      await tester.pump();
      expect(find.text('Ana Mora'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'nadie');
      await tester.pump();
      expect(
        find.text('Ninguna solicitud coincide con la búsqueda.'),
        findsOneWidget,
      );
    });

    testWidgets('ver comprobante abre el archivo adjunto', (tester) async {
      await abrirRevision(tester);

      await tester.tap(find.text('Ver comprobante').first);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Ana Mora · ₡20 000,00 · SINPE Móvil'),
        findsOneWidget,
      );
    });

    testWidgets('en teléfono se ve sin desbordes', (tester) async {
      await abrirRevision(tester, ancho: 390, alto: 844);

      expect(tester.takeException(), isNull);
      expect(find.text('Ana Mora'), findsOneWidget);

      await tester.ensureVisible(find.text('Aprobar').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aprobar').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Aprobar y renovar'), findsOneWidget);
    });

    test('solo administración y recepción tienen el menú', () {
      bool tiene(String rol) =>
          menuItemsForRole(rol).any((i) => i.key == 'review_requests');
      expect(tiene('administrador'), isTrue);
      expect(tiene('recepcionista'), isTrue);
      expect(tiene('entrenador'), isFalse);
      expect(tiene('cliente'), isFalse);
    });

    test('el modelo interpreta el listado y la aprobación', () {
      final item = {
        '_id': 's1',
        'tipo': 'inicio',
        'estado': 'aprobada',
        'fechaSolicitud': '2026-11-20T15:30:00.000Z',
        'cliente': {
          '_id': 'c1',
          'codigoCliente': '123',
          'nombre': 'Ana',
          'apellidos': 'Mora',
          'estado': 'activo',
        },
        'plan': {'nombre': 'Plan Mensual', 'duracionMeses': 1},
        'monto': '20000.00',
        'metodoPago': 'sinpe',
        'membresiaActual': {
          'estado': 'vigente',
          'fechaVencimiento': '2026-12-26T00:00:00.000Z',
        },
        'revisadoPor': {'nombre': 'Rosa', 'apellidos': 'Recepción'},
        'fechaRevision': '2026-11-26T15:00:00.000Z',
        'motivoRechazo': null,
        'aprobacion': {
          'numeroComprobante': 'CI-20261126-ABC123',
          'fechaInicio': '2026-11-26T00:00:00.000Z',
          'fechaVencimiento': '2026-12-26T00:00:00.000Z',
        },
      };

      final lista = PortalModel.listaRevision({
        'estado': 'aprobada',
        'conteo': {'pendiente': 2, 'aprobada': 1, 'rechazada': 0},
        'solicitudes': [item],
      });
      expect(lista.total(EstadoSolicitud.pendiente), 2);
      final s = lista.solicitudes.single;
      expect(s.tipo, TipoSolicitud.inicio);
      expect(s.cliente.nombreCompleto, 'Ana Mora');
      expect(s.monto, 20000);
      expect(s.estadoMembresia, EstadoMembresia.vigente);
      expect(s.vencimientoMembresia, DateTime(2026, 12, 26));
      expect(s.revisadoPor, 'Rosa Recepción');
      expect(s.numeroComprobante, 'CI-20261126-ABC123');
      expect(s.inicioAprobado, DateTime(2026, 11, 26));

      final r = PortalModel.aprobacion({
        'solicitud': item,
        'suscripcion': {
          'numeroComprobante': 'CI-20261126-ABC123',
          'fechaInicio': '2026-11-26T00:00:00.000Z',
          'fechaVencimiento': '2026-12-26T00:00:00.000Z',
        },
      });
      expect(r.numeroComprobante, 'CI-20261126-ABC123');
      expect(r.fechaVencimiento, DateTime(2026, 12, 26));
    });
  });
}
