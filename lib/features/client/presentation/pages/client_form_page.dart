import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/client_repository_impl.dart';
import '../../data/sources/client_remote_data_source.dart';
import '../../domain/entities/client_entity.dart';
import '../../domain/usecases/create_client_usecase.dart';
import '../../domain/usecases/delete_client_usecase.dart';
import '../../domain/usecases/get_client_usecase.dart';
import '../../domain/usecases/update_client_usecase.dart';
import '../bloc/client_bloc.dart';
import '../bloc/client_event.dart';
import '../bloc/client_state.dart';

// Formulario de registro/edición de cliente.
// Devuelve true al padre cuando el guardado fue exitoso.
class ClientFormPage extends StatefulWidget {
  final ClientEntity? cliente;

  const ClientFormPage({super.key, this.cliente});

  bool get esEdicion => cliente != null;

  @override
  State<ClientFormPage> createState() => _ClientFormPageState();
}

class _ClientFormPageState extends State<ClientFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _objetivosController = TextEditingController();
  final _lesionesController = TextEditingController();
  final _fechaController = TextEditingController();

  DateTime? _fechaNacimiento;
  String _estado = 'activo';

  late final ApiClient _apiClient;
  late final ClientBloc _bloc;

  bool get _esEdicion => widget.esEdicion;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();
    final remoteDataSource = ClientRemoteDataSource(_apiClient);
    final repository = ClientRepositoryImpl(remoteDataSource);

    _bloc = ClientBloc(
      getClients: GetClientUseCase(repository),
      createClient: CreateClientUseCase(repository),
      updateClient: UpdateClientUseCase(repository),
      deleteClient: DeleteClientUseCase(repository),
    );

    final cliente = widget.cliente;
    if (cliente != null) {
      _nombreController.text = cliente.nombre;
      _apellidosController.text = cliente.apellidos;
      _correoController.text = cliente.correo;
      _telefonoController.text = cliente.telefono;
      _objetivosController.text = cliente.objetivos;
      _lesionesController.text = cliente.lesionesAfecciones;
      _estado = cliente.estado;
      _fechaNacimiento = cliente.fechaNacimiento;
      _fechaController.text = _fechaIso;
    }
  }

  @override
  void dispose() {
    _bloc.close();
    _apiClient.dispose();
    _nombreController.dispose();
    _apellidosController.dispose();
    _correoController.dispose();
    _passwordController.dispose();
    _telefonoController.dispose();
    _objetivosController.dispose();
    _lesionesController.dispose();
    _fechaController.dispose();
    super.dispose();
  }

  String get _fechaIso => _fechaNacimiento == null
      ? ''
      : '${_fechaNacimiento!.year.toString().padLeft(4, '0')}-'
          '${_fechaNacimiento!.month.toString().padLeft(2, '0')}-'
          '${_fechaNacimiento!.day.toString().padLeft(2, '0')}';

  Future<void> _seleccionarFecha() async {
    final ahora = DateTime.now();
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(1995),
      firstDate: DateTime(1920),
      lastDate: ahora,
      locale: const Locale('es'),
    );

    if (seleccionada != null) {
      setState(() {
        _fechaNacimiento = seleccionada;
        _fechaController.text = _fechaIso;
      });
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_fechaNacimiento == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione la fecha de nacimiento.')),
      );
      return;
    }

    if (_esEdicion) {
      _bloc.add(
        UpdateClientEvent(
          id: widget.cliente!.id!,
          nombre: _nombreController.text.trim(),
          apellidos: _apellidosController.text.trim(),
          correo: _correoController.text.trim(),
          fechaNacimiento: _fechaIso,
          telefono: _telefonoController.text.trim(),
          objetivos: _objetivosController.text.trim(),
          lesionesAfecciones: _lesionesController.text.trim(),
          estado: _estado,
        ),
      );
    } else {
      _bloc.add(
        CreateClientEvent(
          nombre: _nombreController.text.trim(),
          apellidos: _apellidosController.text.trim(),
          correo: _correoController.text.trim(),
          password: _passwordController.text,
          fechaNacimiento: _fechaIso,
          telefono: _telefonoController.text.trim(),
          objetivos: _objetivosController.text.trim(),
          lesionesAfecciones: _lesionesController.text.trim(),
        ),
      );
    }
  }

  Future<void> _mostrarPasswordInicial(String password) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cuenta de acceso creada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Se generó una contraseña inicial. Anótela y entréguesela '
              'al cliente:',
            ),
            const SizedBox(height: 12),
            SelectableText(
              password,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _guardarYSalir(ClientState state) async {
    if (state is ClientSuccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message)),
      );
      if (state.passwordInicial != null) {
        // Esperar a que el usuario cierre el diálogo antes de salir
        await _mostrarPasswordInicial(state.passwordInicial!);
      }
      if (mounted) Navigator.of(context).pop(true);
    } else if (state is ClientError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClientBloc, ClientState>(
      bloc: _bloc,
      listener: (context, state) => _guardarYSalir(state),
      builder: (context, state) {
        final cargando = state is ClientLoading;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(_esEdicion ? 'Editar cliente' : 'Registrar cliente'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Datos personales',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _campo(
                            _nombreController,
                            'Nombre',
                            Icons.person_outline,
                            validator: (v) => _vacio(v, 'Ingrese el nombre'),
                          ),
                          const SizedBox(height: 12),
                          _campo(
                            _apellidosController,
                            'Apellidos',
                            Icons.badge_outlined,
                            validator: (v) =>
                                _vacio(v, 'Ingrese los apellidos'),
                          ),
                          const SizedBox(height: 12),
                          _campo(
                            _correoController,
                            'Correo electrónico',
                            Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              final correo = v?.trim() ?? '';
                              if (correo.isEmpty) return 'Ingrese el correo';
                              if (!correo.contains('@') ||
                                  !correo.contains('.')) {
                                return 'Ingrese un correo válido';
                              }
                              return null;
                            },
                          ),
                          if (!_esEdicion) ...[
                            const SizedBox(height: 12),
                            _campo(
                              _passwordController,
                              'Contraseña inicial (opcional)',
                              Icons.lock_outline,
                              obscureText: true,
                              hint: 'Vacío = se genera automáticamente',
                              validator: (v) {
                                if (v == null || v.isEmpty) return null;
                                if (v.length < 8) {
                                  return 'Mínimo 8 caracteres';
                                }
                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 12),
                          _campo(
                            _telefonoController,
                            'Teléfono',
                            Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 12),
                          _campoFecha(),
                          const SizedBox(height: 12),
                          _campo(
                            _objetivosController,
                            'Objetivos del cliente',
                            Icons.flag_outlined,
                            maxLines: 2,
                          ),
                          const SizedBox(height: 12),
                          _campo(
                            _lesionesController,
                            'Lesiones o afecciones (opcional)',
                            Icons.favorite_border,
                            maxLines: 2,
                          ),
                          if (_esEdicion) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _estado,
                              decoration: const InputDecoration(
                                labelText: 'Estado',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'activo',
                                  child: Text('Activo'),
                                ),
                                DropdownMenuItem(
                                  value: 'inactivo',
                                  child: Text('Inactivo'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _estado = v);
                              },
                            ),
                          ],
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: cargando ? null : _submit,
                                  icon: Icon(
                                    _esEdicion
                                        ? Icons.save_outlined
                                        : Icons.person_add_alt_1,
                                  ),
                                  label: Text(
                                    _esEdicion
                                        ? 'Guardar cambios'
                                        : 'Registrar cliente',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TextButton(
                                onPressed:
                                    cargando ? null : () => Navigator.pop(context),
                                child: const Text('Cancelar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _campo(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboardType,
    bool obscureText = false,
    int maxLines = 1,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: obscureText ? 1 : maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }

  Widget _campoFecha() {
    return TextFormField(
      controller: _fechaController,
      readOnly: true,
      onTap: _seleccionarFecha,
      decoration: InputDecoration(
        labelText: 'Fecha de nacimiento',
        prefixIcon: const Icon(Icons.cake_outlined),
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: const Icon(Icons.calendar_month),
          onPressed: _seleccionarFecha,
        ),
      ),
      validator: (v) =>
          (_fechaNacimiento == null) ? 'Seleccione la fecha' : null,
    );
  }

  String? _vacio(String? value, String mensaje) {
    return (value == null || value.trim().isEmpty) ? mensaje : null;
  }
}
