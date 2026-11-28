import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../../domain/usecases/create_portal_usecase.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/portal_loader.dart';
import 'my_requests_page.dart';

typedef ElegirArchivo = Future<ArchivoComprobante?> Function();

Future<ArchivoComprobante?> _elegirConFilePicker() async {
  final archivo = await FilePicker.pickFile(
    dialogTitle: 'Comprobante de pago',
    type: FileType.custom,
    allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
  );
  if (archivo == null) return null;
  return ArchivoComprobante(
    nombre: archivo.name,
    bytes: await archivo.readAsBytes(),
  );
}

// Pantalla: Solicitar o renovar la membresía (HU-09).
// El cliente elige el plan, paga fuera del sistema (SINPE o transferencia)
// y adjunta el comprobante. La solicitud queda pendiente hasta que el
// personal la revise.
class RequestMembershipPage extends StatefulWidget {
  final String? clienteId;
  final PortalRepository? repositorio;
  // Solo para pruebas: cómo se elige el archivo
  final ElegirArchivo? elegirArchivo;

  const RequestMembershipPage({
    super.key,
    this.clienteId,
    this.repositorio,
    this.elegirArchivo,
  });

  @override
  State<RequestMembershipPage> createState() => _RequestMembershipPageState();
}

class _RequestMembershipPageState extends State<RequestMembershipPage>
    with PortalSessionMixin {
  late final CreatePortalUseCase _solicitudes;

  String _titulo = 'Solicitar membresía';
  String? _planId;
  String _metodoPago = 'sinpe';
  ArchivoComprobante? _archivo;
  String? _errorArchivo;
  bool _enviando = false;
  // Evita un segundo envío mientras se cierra la pantalla
  bool _enviada = false;

  @override
  void initState() {
    super.initState();
    iniciarPortal(clienteId: widget.clienteId, repositorio: widget.repositorio);
    _solicitudes = CreatePortalUseCase(repositorioPortal);
  }

  Future<OpcionesSolicitud> _cargar() async {
    await verificarSesion();
    final opciones = await _solicitudes.opciones(clienteId);
    if (mounted && opciones.tipo == TipoSolicitud.renovacion) {
      setState(() => _titulo = 'Renovar membresía');
    }
    return opciones;
  }

  // ---------------- Archivo ----------------

  Future<void> _adjuntar(OpcionesSolicitud opciones) async {
    ArchivoComprobante? archivo;
    try {
      archivo = await (widget.elegirArchivo ?? _elegirConFilePicker)();
    } catch (_) {
      setState(() => _errorArchivo = 'No se pudo leer el archivo elegido.');
      return;
    }
    if (archivo == null || !mounted) return;

    final error = _validarArchivo(archivo, opciones);
    setState(() {
      _errorArchivo = error;
      _archivo = error == null ? archivo : null;
    });
  }

  String? _validarArchivo(ArchivoComprobante a, OpcionesSolicitud opciones) {
    final permitidos = {
      ...opciones.formatos,
      if (opciones.formatos.contains('jpg')) 'jpeg',
    };
    if (!permitidos.contains(a.extension)) {
      return 'El comprobante debe ser una imagen JPG o PNG, o un archivo PDF.';
    }
    if (a.tamano == 0) return 'El archivo está vacío.';
    if (a.tamano > opciones.tamanoMaximoBytes) {
      return 'El archivo pesa ${_megas(a.tamano)}; '
          'el máximo es ${opciones.tamanoMaximoMB} MB.';
    }
    return null;
  }

  String _megas(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';

  String _tamano(int bytes) =>
      bytes < 1024 * 1024 ? '${(bytes / 1024).ceil()} KB' : _megas(bytes);

  // ---------------- Envío ----------------

  Future<void> _enviar() async {
    final planId = _planId;
    final archivo = _archivo;
    if (planId == null || archivo == null || _enviando || _enviada) return;

    setState(() => _enviando = true);
    try {
      await _solicitudes.enviar(
        clienteId,
        planId: planId,
        metodoPago: _metodoPago,
        archivo: archivo,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _enviando = false;
      _enviada = true;
    });
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline,
          color: AppColors.success,
          size: 48,
        ),
        title: const Text('Solicitud enviada'),
        content: const Text(
          'Recepción revisará tu pago. Puedes ver el estado en '
          '"Mis solicitudes".',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  // ---------------- Interfaz ----------------

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: _titulo,
      subtitulo:
          'Elige tu plan, paga por SINPE Móvil o transferencia y '
          'adjunta el comprobante.',
      volverDeshabilitado: _enviando,
      child: PortalLoader<OpcionesSolicitud>(
        cargar: _cargar,
        mensajeError: 'No se pudo cargar el formulario.',
        // Desplazamiento a todo el ancho para que la rueda funcione en PC
        builder: (context, opciones) => SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 24),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: opciones.tienePendiente ? 760 : 1280,
              ),
              child: opciones.tienePendiente
                  ? _pendiente(opciones)
                  : _formulario(opciones),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pendiente(OpcionesSolicitud opciones) {
    final plan = opciones.pendientePlan?.nombre;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _aviso(
          icono: Icons.hourglass_top,
          color: const Color(0xFFB45309),
          titulo: 'Ya tienes una solicitud pendiente',
          texto:
              'La enviaste el ${PortalFormato.fecha(opciones.pendienteDesde)}'
              '${plan == null ? '' : ' para el $plan'}. Espera a que recepción la '
              'revise antes de enviar otra.',
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => MyRequestsPage(
                  clienteId: clienteId,
                  repositorio: widget.repositorio,
                ),
              ),
            ),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('Ver mis solicitudes'),
          ),
        ),
      ],
    );
  }

  Widget _formulario(OpcionesSolicitud opciones) {
    if (opciones.planes.isEmpty) {
      return const Center(
        child: Text(
          'No hay planes disponibles en este momento. '
          'Comunícate con recepción.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    PlanSolicitud? plan;
    for (final p in opciones.planes) {
      if (p.id == _planId) plan = p;
    }

    final listo = plan != null && _archivo != null && !_enviando && !_enviada;

    final eleccion = [
      _titulo1('1. Elige tu plan'),
      ...opciones.planes.map(_tarjetaPlan),
      const SizedBox(height: 20),
      _titulo1('2. Método de pago'),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(
            value: 'sinpe',
            label: Text('SINPE Móvil'),
            icon: Icon(Icons.phone_iphone),
          ),
          ButtonSegment(
            value: 'transferencia',
            label: Text('Transferencia'),
            icon: Icon(Icons.account_balance),
          ),
        ],
        selected: {_metodoPago},
        onSelectionChanged: _enviando
            ? null
            : (valor) => setState(() => _metodoPago = valor.first),
      ),
    ];

    final pago = [
      _titulo1('3. Realiza el pago'),
      _datosPago(opciones.datosPago, plan),
      const SizedBox(height: 20),
      _titulo1('4. Adjunta el comprobante'),
      _adjunto(opciones),
      const SizedBox(height: 20),
      _avisoFechas(opciones, plan),
      const SizedBox(height: 20),
      Align(
        alignment: Alignment.centerLeft,
        child: ElevatedButton.icon(
          onPressed: listo ? _enviar : null,
          icon: _enviando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send),
          label: Text(
            _enviando
                ? 'Enviando...'
                : _enviada
                ? 'Solicitud enviada'
                : 'Enviar solicitud',
          ),
        ),
      ),
      if (!listo && !_enviando && !_enviada) ...[
        const SizedBox(height: 8),
        Text(
          plan == null
              ? 'Elige un plan para continuar.'
              : 'Adjunta el comprobante para continuar.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ];

    Widget columna(List<Widget> hijos) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: hijos);

    // En pantallas anchas se divide en dos columnas
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 1000) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: columna([
                ...eleccion,
                const SizedBox(height: 20),
                ...pago,
              ]),
            ),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: columna(eleccion)),
            const SizedBox(width: 32),
            Expanded(child: columna(pago)),
          ],
        );
      },
    );
  }

  Widget _titulo1(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      texto,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
    ),
  );

  Widget _tarjetaPlan(PlanSolicitud plan) {
    final elegido = plan.id == _planId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: elegido ? AppColors.primary : AppColors.border,
            width: elegido ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: _enviando ? null : () => setState(() => _planId = plan.id),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  elegido ? Icons.check_circle : Icons.circle_outlined,
                  color: elegido ? AppColors.primary : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.nombre,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        plan.descripcion == null
                            ? plan.duracion
                            : '${plan.duracion} · ${plan.descripcion}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  PortalFormato.moneda(plan.precio),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _datosPago(DatosPagoGimnasio datos, PlanSolicitud? plan) {
    final filas = _metodoPago == 'sinpe'
        ? [
            ('Número SINPE Móvil', datos.sinpeNumero, true),
            ('A nombre de', datos.sinpeTitular, false),
          ]
        : [
            ('Banco', datos.banco, false),
            ('Cuenta IBAN', datos.cuentaIban, true),
            ('A nombre de', datos.cuentaTitular, false),
            ('Cédula jurídica', datos.cedulaJuridica, false),
          ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Monto a pagar',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            Text(
              plan == null
                  ? 'Elige un plan para ver el monto'
                  : PortalFormato.moneda(plan.precio),
              style: TextStyle(
                fontSize: plan == null ? 15 : 24,
                fontWeight: FontWeight.bold,
                color: plan == null
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
            ),
            const Divider(height: 24),
            for (final (etiqueta, valor, copiable) in filas)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            etiqueta,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SelectableText(
                            valor,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    if (copiable)
                      IconButton(
                        tooltip: 'Copiar $etiqueta',
                        icon: const Icon(Icons.copy, size: 20),
                        onPressed: () => _copiar(etiqueta, valor),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            const Text(
              'Haz el pago desde tu banco o aplicación. '
              'El pago se realiza fuera de esta app.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copiar(String etiqueta, String valor) async {
    await Clipboard.setData(ClipboardData(text: valor));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$etiqueta copiado')));
  }

  Widget _adjunto(OpcionesSolicitud opciones) {
    final archivo = _archivo;
    final formatos = opciones.formatos.map((f) => f.toUpperCase()).join(', ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Foto o captura del comprobante. '
              'Formatos: $formatos · máximo ${opciones.tamanoMaximoMB} MB.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            if (archivo != null) ...[
              Row(
                children: [
                  Icon(
                    archivo.esPdf ? Icons.picture_as_pdf : Icons.image_outlined,
                    color: archivo.esPdf ? AppColors.error : AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${archivo.nombre} (${_tamano(archivo.tamano)})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Quitar archivo',
                    icon: const Icon(Icons.close),
                    onPressed: _enviando
                        ? null
                        : () => setState(() => _archivo = null),
                  ),
                ],
              ),
              if (!archivo.esPdf)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220),
                      child: Image.memory(
                        archivo.bytes,
                        fit: BoxFit.contain,
                        semanticLabel: 'Vista previa del comprobante',
                        errorBuilder: (_, _, _) =>
                            const Text('No se puede mostrar la vista previa.'),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: _enviando ? null : () => _adjuntar(opciones),
              icon: const Icon(Icons.attach_file),
              label: Text(
                archivo == null ? 'Adjuntar comprobante' : 'Cambiar archivo',
              ),
            ),
            if (_errorArchivo != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorArchivo!,
                style: const TextStyle(color: AppColors.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Suma meses como el servidor: 31/01 + 1 mes = 28/02
  static DateTime _sumarMeses(DateTime f, int meses) {
    final ultimoDia = DateTime(f.year, f.month + meses + 1, 0).day;
    return DateTime(
      f.year,
      f.month + meses,
      f.day > ultimoDia ? ultimoDia : f.day,
    );
  }

  // Con membresía vigente la nueva se suma al final; si no, empieza al aprobar
  Widget _avisoFechas(OpcionesSolicitud opciones, PlanSolicitud? plan) {
    final vence = opciones.fechaVencimiento;
    final vigente =
        opciones.estadoMembresia == EstadoMembresia.vigente && vence != null;

    if (!vigente) {
      final duracion = plan == null ? '' : ' y durará ${plan.duracion}';
      return _aviso(
        icono: Icons.info_outline,
        color: AppColors.primary,
        titulo: 'Tu membresía no cambia todavía',
        texto:
            'Se activa cuando recepción revise y apruebe el pago. '
            'Empezará el día de la aprobación$duracion.',
      );
    }

    final fin = plan == null ? null : _sumarMeses(vence, plan.duracionMeses);
    return _aviso(
      icono: Icons.event_repeat,
      color: AppColors.primary,
      titulo: 'Se suma a tu membresía actual',
      texto:
          'Tu membresía vence el ${PortalFormato.fecha(vence)}. Si recepción '
          'aprueba esta solicitud, la nueva empezará ese día'
          '${fin == null ? '' : ' y vencerá el ${PortalFormato.fecha(fin)}'}. '
          'No pierdes los días que te quedan.',
    );
  }

  Widget _aviso({
    required IconData icono,
    required Color color,
    required String titulo,
    required String texto,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
                const SizedBox(height: 2),
                Text(texto),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
