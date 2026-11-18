import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/physical_progress_model.dart';
import '../../domain/entities/physical_progress_entity.dart';
import '../../domain/usecases/create_physical_progress_usecase.dart';
import '../../domain/usecases/update_physical_progress_usecase.dart';
import '../widgets/physical_progress_card.dart';
import '../widgets/progress_layout.dart';

// Pantalla: Registro de revisión física (también permite editar)
class PhysicalReviewFormPage extends StatefulWidget {
  final ProgressClientSummary cliente;
  final CreatePhysicalProgressUseCase crearRevision;
  final UpdatePhysicalProgressUseCase actualizarRevision;

  // Si se envía, la pantalla edita esta revisión
  final PhysicalProgressEntity? revision;

  const PhysicalReviewFormPage({
    super.key,
    required this.cliente,
    required this.crearRevision,
    required this.actualizarRevision,
    this.revision,
  });

  @override
  State<PhysicalReviewFormPage> createState() => _PhysicalReviewFormPageState();
}

// Fila editable de una medida corporal adicional
class _MedidaFila {
  final TextEditingController nombre;
  final TextEditingController valor;

  _MedidaFila({String nombre = '', String valor = ''})
    : nombre = TextEditingController(text: nombre),
      valor = TextEditingController(text: valor);

  void dispose() {
    nombre.dispose();
    valor.dispose();
  }
}

class _PhysicalReviewFormPageState extends State<PhysicalReviewFormPage> {
  final _formKey = GlobalKey<FormState>();

  late DateTime _fecha;
  late final TextEditingController _pesoController;
  late final TextEditingController _alturaController;
  late final TextEditingController _grasaController;
  late final TextEditingController _observacionesController;
  final List<_MedidaFila> _medidas = [];

  bool _guardando = false;

  static const _medidasSugeridas = [
    'Cintura',
    'Cadera',
    'Pecho',
    'Cuello',
    'Brazo',
    'Muslo',
    'Pantorrilla',
  ];

  bool get _editando => widget.revision != null;

  @override
  void initState() {
    super.initState();

    final revision = widget.revision;
    String texto(double? v) =>
        v == null ? '' : PhysicalProgressCard.formatearNumero(v);

    _fecha = revision?.fechaRevision ?? DateTime.now();
    _pesoController = TextEditingController(text: texto(revision?.peso));
    _alturaController = TextEditingController(text: texto(revision?.altura));
    _grasaController = TextEditingController(
      text: texto(revision?.grasaCorporal),
    );
    _observacionesController = TextEditingController(
      text: revision?.observaciones ?? '',
    );

    revision?.medidasCorporales.forEach((nombre, valor) {
      _medidas.add(_MedidaFila(nombre: nombre, valor: texto(valor)));
    });
  }

  @override
  void dispose() {
    _pesoController.dispose();
    _alturaController.dispose();
    _grasaController.dispose();
    _observacionesController.dispose();
    for (final medida in _medidas) {
      medida.dispose();
    }
    super.dispose();
  }

  // ===== Validaciones (mismas reglas que el backend) =====

  static double? _leerNumero(String texto) =>
      double.tryParse(texto.trim().replaceAll(',', '.'));

  static FormFieldValidator<String> _validarRango(
    double min,
    double max,
    String mensaje,
  ) {
    return (valor) {
      final texto = valor?.trim() ?? '';
      if (texto.isEmpty) return null; // Medición opcional

      final numero = _leerNumero(texto);
      if (numero == null) return 'Ingresa un número válido';
      if (numero < min || numero > max) return mensaje;
      return null;
    };
  }

  String? _validarNombreMedida(String? valor, int indice) {
    final nombre = valor?.trim().toLowerCase() ?? '';

    if (nombre.isEmpty) return 'Escribe el nombre de la medida';

    if (!RegExp(r'^[a-záéíóúüñ][a-záéíóúüñ0-9 _-]{0,39}$').hasMatch(nombre)) {
      return 'Usa solo letras, números y espacios';
    }

    final repetida = _medidas.indexWhere(
      (m) => m.nombre.text.trim().toLowerCase() == nombre,
    );
    if (repetida != indice) return 'Esta medida está repetida';

    return null;
  }

  // ===== Acciones =====

  Future<void> _seleccionarFecha() async {
    final hoy = DateTime.now();
    final seleccion = await showDatePicker(
      context: context,
      initialDate: _fecha.isAfter(hoy) ? hoy : _fecha,
      firstDate: DateTime(2000),
      lastDate: hoy,
      helpText: 'Fecha de la revisión',
    );

    if (seleccion == null) return;

    setState(() {
      // Conservar la hora original (o la actual si es una revisión nueva)
      final hora = _editando ? _fecha : DateTime.now();
      _fecha = DateTime(
        seleccion.year,
        seleccion.month,
        seleccion.day,
        hora.hour,
        hora.minute,
      );
    });
  }

  void _agregarMedida([String nombre = '']) {
    setState(() => _medidas.add(_MedidaFila(nombre: nombre)));
  }

  void _quitarMedida(int indice) {
    setState(() => _medidas.removeAt(indice).dispose());
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      _mostrarMensaje('Revisa los campos marcados en rojo', error: true);
      return;
    }

    final medidas = <String, double>{};
    for (final fila in _medidas) {
      medidas[fila.nombre.text.trim().toLowerCase()] = _leerNumero(
        fila.valor.text,
      )!;
    }

    final datos = PhysicalProgressModel.toRequestJson(
      fechaRevision: _fecha,
      peso: _leerNumero(_pesoController.text),
      altura: _leerNumero(_alturaController.text),
      grasaCorporal: _leerNumero(_grasaController.text),
      medidasCorporales: medidas,
      observaciones: _observacionesController.text,
    );

    final tieneDatos = [
      'peso',
      'altura',
      'grasaCorporal',
      'medidasCorporales',
      'observaciones',
    ].any((campo) => datos[campo] != null);

    if (!tieneDatos) {
      _mostrarMensaje(
        'Registra al menos una medición o una observación',
        error: true,
      );
      return;
    }

    setState(() => _guardando = true);

    try {
      if (_editando) {
        await widget.actualizarRevision(widget.revision!.id, datos);
      } else {
        await widget.crearRevision(widget.cliente.id, datos);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _guardando = false);
      _mostrarMensaje(
        error.toString().replaceFirst('Exception: ', ''),
        error: true,
      );
    }
  }

  void _mostrarMensaje(String mensaje, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: error ? AppColors.error : null,
      ),
    );
  }

  // ===== Interfaz =====

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: _editando
          ? 'Editar revisión física'
          : 'Registrar revisión física',
      subtitulo:
          'Cliente: ${widget.cliente.nombreCompleto} '
          '(${widget.cliente.codigoCliente}). Todas las mediciones son '
          'opcionales: registra solo la información disponible.',
      onVolver: () => Navigator.pop(context),
      volverDeshabilitado: _guardando,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _contenido(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenido() {
    return [
      _titulo('Fecha de la revisión'),

      // Fecha
      InkWell(
        onTap: _guardando ? null : _seleccionarFecha,
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 220,
          child: InputDecorator(
            decoration: const InputDecoration(
              suffixIcon: Icon(Icons.calendar_today_outlined),
            ),
            child: Text(PhysicalProgressCard.formatearFecha(_fecha)),
          ),
        ),
      ),

      const Divider(height: 40),
      _titulo('Mediciones principales'),

      Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _campoNumero(
            _pesoController,
            'Peso',
            'kg',
            _validarRango(1, 500, 'Debe estar entre 1 y 500 kg'),
          ),
          _campoNumero(
            _alturaController,
            'Estatura',
            'cm',
            _validarRango(50, 260, 'En centímetros, entre 50 y 260'),
          ),
          _campoNumero(
            _grasaController,
            'Grasa corporal',
            '%',
            _validarRango(1, 80, 'Debe estar entre 1 y 80 %'),
          ),
        ],
      ),

      const Divider(height: 40),
      _titulo('Otras medidas corporales (cm)'),

      ..._medidas.asMap().entries.map(_filaMedida),

      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ..._medidasSugeridas
              .where(
                (s) => !_medidas.any(
                  (m) => m.nombre.text.trim().toLowerCase() == s.toLowerCase(),
                ),
              )
              .map(
                (s) => ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: Text(s),
                  onPressed: () => _agregarMedida(s.toLowerCase()),
                ),
              ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('Otra medida'),
            onPressed: () => _agregarMedida(),
          ),
        ],
      ),

      const Divider(height: 40),
      _titulo('Observaciones'),

      TextFormField(
        controller: _observacionesController,
        maxLines: 4,
        maxLength: 1000,
        decoration: const InputDecoration(
          hintText:
              'Notas sobre el estado físico, avances, '
              'recomendaciones...',
        ),
      ),

      const SizedBox(height: 24),

      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: _guardando ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _guardando ? null : _guardar,
            icon: _guardando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_editando ? 'Guardar cambios' : 'Registrar revisión'),
          ),
        ],
      ),
    ];
  }

  Widget _titulo(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      texto,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
  );

  static final _formatoNumero = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
  ];

  Widget _campoNumero(
    TextEditingController controller,
    String etiqueta,
    String unidad,
    FormFieldValidator<String> validador,
  ) {
    return SizedBox(
      width: 220,
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: _formatoNumero,
        decoration: InputDecoration(
          labelText: etiqueta,
          suffixText: unidad,
          hintText: 'Opcional',
        ),
        validator: validador,
      ),
    );
  }

  Widget _filaMedida(MapEntry<int, _MedidaFila> entrada) {
    final indice = entrada.key;
    final fila = entrada.value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: fila.nombre,
              decoration: const InputDecoration(labelText: 'Medida'),
              onChanged: (_) => setState(() {}),
              validator: (v) => _validarNombreMedida(v, indice),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: TextFormField(
              controller: fila.valor,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: _formatoNumero,
              decoration: const InputDecoration(
                labelText: 'Valor',
                suffixText: 'cm',
              ),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return 'Ingresa el valor';
                return _validarRango(1, 300, 'Entre 1 y 300 cm')(v);
              },
            ),
          ),
          IconButton(
            tooltip: 'Quitar medida',
            onPressed: () => _quitarMedida(indice),
            icon: const Icon(Icons.close, color: AppColors.error),
          ),
        ],
      ),
    );
  }
}
