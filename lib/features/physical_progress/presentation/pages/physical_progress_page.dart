import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/physical_progress_entity.dart';
import '../../domain/repositories/physical_progress_repository.dart';
import '../../domain/usecases/create_physical_progress_usecase.dart';
import '../../domain/usecases/get_physical_progress_usecase.dart';
import '../../domain/usecases/search_progress_clients_usecase.dart';
import '../../domain/usecases/delete_physical_progress_usecase.dart';
import '../../domain/usecases/update_physical_progress_usecase.dart';
import '../widgets/physical_progress_card.dart';
import '../widgets/progress_layout.dart';
import '../progress_session.dart';
import 'physical_review_form_page.dart';

// Pantalla: Historial de revisiones físicas de un cliente
class PhysicalProgressPage extends StatefulWidget {
  // Cliente a consultar. Si no se envía, la pantalla muestra el
  // buscador de clientes (por nombre o código).
  final String? clienteId;

  // Permite inyectar un repositorio (pruebas)
  final PhysicalProgressRepository? repositorio;

  const PhysicalProgressPage({super.key, this.clienteId, this.repositorio});

  @override
  State<PhysicalProgressPage> createState() => _PhysicalProgressPageState();
}

class _PhysicalProgressPageState extends State<PhysicalProgressPage> {
  ApiClient? _apiClient;
  late final PhysicalProgressRepository _repositorio;
  late final _buscarClientes = SearchProgressClientsUseCase(_repositorio);
  late final _obtener = GetPhysicalProgressUseCase(_repositorio);
  late final _crear = CreatePhysicalProgressUseCase(_repositorio);
  late final _actualizar = UpdatePhysicalProgressUseCase(_repositorio);
  late final _eliminar = DeletePhysicalProgressUseCase(_repositorio);

  final _busquedaController = TextEditingController();
  Timer? _esperaBusqueda;

  String? _clienteId;
  ProgressHistory? _historial;
  bool _cargando = false;
  String? _error;

  // Búsqueda de clientes
  static const int _minimoBusqueda = 2;
  List<ProgressClientSummary>? _resultados;
  bool _buscando = false;
  String? _errorBusqueda;

  // Todos los clientes, para elegir a quién registrar una revisión
  List<ProgressClientSummary>? _todos;
  bool _cargandoClientes = false;
  String? _errorClientes;

  // Atajo: clientes a los que quien inició sesión les registró revisiones
  List<ProgressClientSummary> _recientes = const [];

  bool get _mostrandoBusqueda =>
      _busquedaController.text.trim().length >= _minimoBusqueda;

  @override
  void initState() {
    super.initState();

    if (widget.repositorio != null) {
      _repositorio = widget.repositorio!;
    } else {
      _apiClient = ProgressSession.crearApiClient();
      _repositorio = ProgressSession.crearRepositorio(_apiClient!);
    }

    _clienteId = widget.clienteId;

    if (_clienteId != null) {
      _cargarHistorial();
    } else {
      _cargarTodos();
    }
  }

  @override
  void dispose() {
    _esperaBusqueda?.cancel();
    _busquedaController.dispose();
    _apiClient?.dispose();
    super.dispose();
  }

  // Sin texto de búsqueda el endpoint devuelve todos los clientes
  Future<void> _cargarTodos() async {
    setState(() {
      _cargandoClientes = true;
      _errorClientes = null;
    });

    // Los recientes son solo un atajo: si fallan, se muestra la lista igual
    final recientes = _buscarClientes.recientes().catchError(
      (_) => const <ProgressClientSummary>[],
    );

    try {
      final todos = await _buscarClientes('');
      final atajo = await recientes;
      if (!mounted) return;
      setState(() {
        _todos = todos;
        _recientes = atajo;
        _cargandoClientes = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _todos = null;
        _cargandoClientes = false;
        _errorClientes = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  // Se espera a que deje de escribir para no consultar en cada tecla
  void _alEscribir(String texto) {
    _esperaBusqueda?.cancel();

    if (texto.trim().length < _minimoBusqueda) {
      setState(() {
        _resultados = null;
        _errorBusqueda = null;
        _buscando = false;
      });
      return;
    }

    setState(() => _buscando = true);
    _esperaBusqueda = Timer(
      const Duration(milliseconds: 300),
      () => _buscar(texto.trim()),
    );
  }

  Future<void> _buscar(String texto) async {
    _esperaBusqueda?.cancel();
    if (texto.length < _minimoBusqueda) return;

    setState(() {
      _buscando = true;
      _errorBusqueda = null;
    });

    try {
      final resultados = await _buscarClientes(texto);
      // Ignorar respuestas de una búsqueda anterior
      if (!mounted || _busquedaController.text.trim() != texto) return;
      setState(() {
        _resultados = resultados;
        _buscando = false;
      });
    } catch (error) {
      if (!mounted || _busquedaController.text.trim() != texto) return;
      setState(() {
        _resultados = null;
        _buscando = false;
        _errorBusqueda = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _limpiarBusqueda() {
    _esperaBusqueda?.cancel();
    _busquedaController.clear();
    setState(() {
      _resultados = null;
      _errorBusqueda = null;
      _buscando = false;
    });
  }

  void _seleccionarCliente(ProgressClientSummary cliente) {
    _limpiarBusqueda();
    FocusScope.of(context).unfocus();
    setState(() => _clienteId = cliente.id);
    _cargarHistorial();
  }

  // Vuelve al listado de clientes sin salir de la pantalla
  void _deseleccionarCliente() {
    _limpiarBusqueda();
    FocusScope.of(context).unfocus();
    setState(() {
      _clienteId = null;
      _historial = null;
      _error = null;
      _resultados = null;
      _errorBusqueda = null;
    });
    _cargarTodos();
  }

  Future<void> _cargarHistorial() async {
    final clienteId = _clienteId;
    if (clienteId == null) return;

    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final historial = await _obtener.historial(clienteId);
      if (!mounted) return;
      setState(() {
        _historial = historial;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _historial = null;
        _cargando = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _abrirFormulario([PhysicalProgressEntity? revision]) async {
    final historial = _historial;
    if (historial == null) return;

    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PhysicalReviewFormPage(
          cliente: historial.cliente,
          revision: revision,
          crearRevision: _crear,
          actualizarRevision: _actualizar,
        ),
      ),
    );

    if (guardado != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          revision == null
              ? 'Revisión física registrada correctamente'
              : 'Revisión física actualizada correctamente',
        ),
        backgroundColor: AppColors.success,
      ),
    );

    await _cargarHistorial();
  }

  // Eliminar una revisión con confirmación
  Future<void> _eliminarRevision(PhysicalProgressEntity revision) async {
    final fecha = PhysicalProgressCard.formatearFecha(revision.fechaRevision);

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar revisión física'),
        content: Text(
          '¿Estás segura de que deseas eliminar la revisión del $fecha?\n\n'
          'Esta acción no se puede deshacer y la revisión dejará de '
          'aparecer en el historial y en las gráficas del cliente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    try {
      await _eliminar(revision.id);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Revisión física eliminada correctamente'),
          backgroundColor: AppColors.success,
        ),
      );

      await _cargarHistorial();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final historial = _historial;

    return ProgressLayout(
      titulo: 'Historial de revisiones físicas',
      subtitulo: 'Registra y consulta el progreso físico de los clientes.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Barra de acciones, igual que "Nueva categoría"
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.clienteId == null && _clienteId != null)
                IconButton.filledTonal(
                  tooltip: 'Volver a la lista de clientes',
                  onPressed: _deseleccionarCliente,
                  icon: const Icon(Icons.arrow_back),
                ),
              if (widget.clienteId == null && _clienteId == null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: TextField(
                    controller: _busquedaController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: 'Buscar cliente por nombre o código',
                      prefixIcon: const Icon(Icons.person_search_outlined),
                      suffixIcon: _busquedaController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpiar búsqueda',
                              onPressed: _limpiarBusqueda,
                              icon: const Icon(Icons.close),
                            ),
                    ),
                    onChanged: _alEscribir,
                    onSubmitted: (texto) => _buscar(texto.trim()),
                  ),
                ),
              ElevatedButton.icon(
                onPressed: historial == null ||
                        _cargando ||
                        !historial.cliente.activo
                    ? null
                    : () => _abrirFormulario(),
                icon: const Icon(Icons.add),
                label: const Text('Nueva revisión'),
              ),
              if (historial != null && !historial.cliente.activo)
                const Text(
                  'Los clientes inactivos no pueden tener revisiones nuevas.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
            ],
          ),

          const SizedBox(height: 30),

          if (historial != null && !_cargando && !_mostrandoBusqueda) ...[
            _encabezadoCliente(historial),
            const SizedBox(height: 15),
          ],

          // RESULTADOS DE BÚSQUEDA O LISTADO DE REVISIONES
          Expanded(
            child: _mostrandoBusqueda ? _resultadosBusqueda() : _contenido(),
          ),
        ],
      ),
    );
  }

  // Tarjeta con los datos básicos del cliente consultado
  Widget _encabezadoCliente(ProgressHistory historial) {
    final cliente = historial.cliente;
    final activo = cliente.estado == 'activo';
    final cantidad = historial.revisiones.length;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              child: Icon(Icons.person_outline),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cliente.nombreCompleto,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Código ${cliente.codigoCliente} · '
                    '$cantidad ${cantidad == 1 ? 'revisión registrada' : 'revisiones registradas'}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Chip(
              label: Text(activo ? 'Activo' : 'Inactivo'),
              backgroundColor: activo
                  ? Colors.green.shade100
                  : Colors.grey.shade200,
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenido() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 45),
            const SizedBox(height: 12),
            const Text('No se pudo cargar el historial de revisiones.'),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _cargarHistorial,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final historial = _historial;

    if (historial == null) return _inicioBusqueda();

    if (historial.revisiones.isEmpty) {
      return const Center(
        child: Text(
          'Este cliente todavía no tiene revisiones físicas registradas.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    final revisiones = historial.revisiones;

    // El historial llega ordenado del más reciente al más antiguo
    return ListView.separated(
      itemCount: revisiones.length,
      separatorBuilder: (_, _) => const SizedBox(height: 15),
      itemBuilder: (context, indice) {
        final revision = revisiones[indice];
        return PhysicalProgressCard(
          revision: revision,
          anterior: indice + 1 < revisiones.length
              ? revisiones[indice + 1]
              : null,
          onEditar: () => _abrirFormulario(revision),
          onEliminar: () => _eliminarRevision(revision),
        );
      },
    );
  }

  // Sin cliente elegido: se listan todos los clientes
  Widget _inicioBusqueda() {
    if (_cargandoClientes) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorClientes != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 45),
            const SizedBox(height: 12),
            const Text('No se pudo cargar la lista de clientes.'),
            const SizedBox(height: 8),
            Text(_errorClientes!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _cargarTodos,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final todos = _todos ?? const <ProgressClientSummary>[];

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            todos.isEmpty
                ? 'Todavía no hay clientes registrados.'
                : 'Selecciona un cliente para ver su historial de '
                      'revisiones físicas.',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        if (todos.isNotEmpty && _recientes.isNotEmpty) ...[
          const Text(
            'Revisados recientemente por ti',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ..._recientes.map(_tarjetaCliente),
          const SizedBox(height: 20),
        ],
        if (todos.isNotEmpty) ...[
          Text(
            todos.length == 1
                ? '1 cliente registrado'
                : '${todos.length} clientes registrados',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...todos.map(_tarjetaCliente),
        ],
      ],
    );
  }

  Widget _resultadosBusqueda() {
    if (_buscando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorBusqueda != null) {
      return Center(
        child: Text(
          _errorBusqueda!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.error),
        ),
      );
    }

    final resultados = _resultados ?? const <ProgressClientSummary>[];

    if (resultados.isEmpty) {
      return const Center(
        child: Text(
          'No se encontraron clientes con ese nombre o código.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    final cantidad = resultados.length;

    return ListView(
      children: [
        Text(
          cantidad == 1
              ? '1 cliente encontrado'
              : '$cantidad clientes encontrados',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        ...resultados.map(_tarjetaCliente),
      ],
    );
  }

  Widget _tarjetaCliente(ProgressClientSummary cliente) {
    final iniciales = [
      cliente.nombre,
      cliente.apellidos,
    ].where((t) => t.isNotEmpty).map((t) => t[0].toUpperCase()).join();
    final ultima = cliente.ultimaRevision;
    final detalle = ultima == null
        ? 'Código ${cliente.codigoCliente}'
        : 'Código ${cliente.codigoCliente} · Última revisión: '
              '${PhysicalProgressCard.formatearFecha(ultima)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: CircleAvatar(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.white,
            child: Text(iniciales.isEmpty ? '?' : iniciales),
          ),
          title: Text(
            cliente.nombreCompleto,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(detalle),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!cliente.activo)
                const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Chip(label: Text('Inactivo')),
                ),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: () => _seleccionarCliente(cliente),
        ),
      ),
    );
  }
}
