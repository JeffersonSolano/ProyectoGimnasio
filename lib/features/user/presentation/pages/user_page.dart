import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../../data/sources/user_remote_data_source.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/create_user_usecase.dart';
import '../../domain/usecases/get_users_usecase.dart';
import '../../domain/usecases/reset_user_password_usecase.dart';
import '../../domain/usecases/update_user_status_usecase.dart';
import '../bloc/user_bloc.dart';
import '../bloc/user_event.dart';
import '../bloc/user_state.dart';
import '../widgets/user_card.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _correoController = TextEditingController();
  final _passwordController = TextEditingController();

  final List<String> _roles = [
    'administrador',
    'recepcionista',
    'entrenador',
  ];

  String _rol = 'recepcionista';

  late final ApiClient _apiClient;
  late final UserBloc _bloc;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();
    final remoteDataSource = UserRemoteDataSource(_apiClient);
    final repository = UserRepositoryImpl(remoteDataSource);

    _bloc = UserBloc(
      getUsers: GetUsersUseCase(repository),
      createUser: CreateUserUseCase(repository),
      updateUserStatus: UpdateUserStatusUseCase(repository),
      resetUserPassword: ResetUserPasswordUseCase(repository),
    );

    _bloc.add(const LoadUsersEvent());
  }

  @override
  void dispose() {
    _bloc.close();
    _apiClient.dispose();
    _nombreController.dispose();
    _apellidosController.dispose();
    _correoController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _confirmarCambioEstado(UserEntity usuario) async {
    final activar = !usuario.activo;
    final nombre = '${usuario.nombre} ${usuario.apellidos}'.trim();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(activar ? 'Reactivar cuenta' : 'Desactivar cuenta'),
        content: Text(
          activar
              ? '¿Deseas reactivar la cuenta de $nombre? '
                    'Podrá iniciar sesión nuevamente.'
              : '¿Deseas desactivar la cuenta de $nombre? '
                    'No podrá iniciar sesión ni usar la aplicación, '
                    'pero sus datos se conservarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(activar ? 'Reactivar' : 'Desactivar'),
          ),
        ],
      ),
    );

    if (confirmar == true && mounted) {
      _bloc.add(
        UpdateUserStatusEvent(
          userId: usuario.id!,
          activo: activar,
        ),
      );
    }
  }

  Future<void> _confirmarRestablecerPassword(UserEntity usuario) async {
    final nombre = '${usuario.nombre} ${usuario.apellidos}'.trim();

    final resultado = await showDialog<String>(
      context: context,
      builder: (_) => _RestablecerPasswordDialog(nombre: nombre),
    );

    if (resultado != null && resultado.isNotEmpty && mounted) {
      _bloc.add(
        ResetUserPasswordEvent(userId: usuario.id!, password: resultado),
      );
    }
  }

  void _mostrarPasswordRestablecida(String password) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contraseña restablecida'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nueva contraseña temporal. Entréguela al usuario; '
              'no se volverá a mostrar:',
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

  // En pantallas angostas el formulario va en una hoja inferior
  // para que el listado tenga todo el ancho disponible.
  Future<void> _mostrarFormulario() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
        ),
        child: BlocListener<UserBloc, UserState>(
          bloc: _bloc,
          listener: (context, state) {
            if (state is UserSuccess) {
              Navigator.of(context).pop();
            }
          },
          child: SingleChildScrollView(child: _buildForm()),
        ),
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    _bloc.add(
      CreateUserEvent(
        nombre: _nombreController.text.trim(),
        apellidos: _apellidosController.text.trim(),
        correo: _correoController.text.trim(),
        password: _passwordController.text,
        rol: _rol,
      ),
    );
  }

  void _clearForm() {
    _nombreController.clear();
    _apellidosController.clear();
    _correoController.clear();
    _passwordController.clear();
    setState(() => _rol = 'recepcionista');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UserBloc, UserState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is UserSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
          _clearForm();
          final password = state.passwordRestablecida;
          if (password != null) {
            _mostrarPasswordRestablecida(password);
          }
        } else if (state is UserError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      builder: (context, state) {
        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width < 700 ? 16 : 32,
            vertical: 24,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final ancho = constraints.maxWidth;
              final esAncha = ancho >= 900;

              final encabezado = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Administración de usuarios',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Crea cuentas de empleados y asigna su rol de acceso.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                ],
              );

              if (esAncha) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    encabezado,
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 400,
                            child: SingleChildScrollView(child: _buildForm()),
                          ),
                          const SizedBox(width: 24),
                          Expanded(child: _buildBody(state)),
                        ],
                      ),
                    ),
                  ],
                );
              }

              // Pantalla angosta: lista completa + formulario en hoja
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  encabezado,
                  ElevatedButton.icon(
                    onPressed: _mostrarFormulario,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Nueva cuenta'),
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: _buildBody(state)),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildForm() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Ingrese el nombre'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _apellidosController,
                decoration: const InputDecoration(
                  labelText: 'Apellidos',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty)
                        ? 'Ingrese los apellidos'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _correoController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final correo = value?.trim() ?? '';
                  if (correo.isEmpty) return 'Ingrese el correo';
                  if (!correo.contains('@') || !correo.contains('.')) {
                    return 'Ingrese un correo válido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Contraseña',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    (value == null || value.length < 8)
                        ? 'Mínimo 8 caracteres'
                        : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _rol,
                decoration: const InputDecoration(
                  labelText: 'Rol',
                  border: OutlineInputBorder(),
                ),
                items: _roles
                    .map(
                      (rol) => DropdownMenuItem<String>(
                        value: rol,
                        child: Text(rol),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _rol = value);
                  }
                },
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Crear cuenta'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(UserState state) {
    if (state is UserLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is UserError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(state.message),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _bloc.add(const LoadUsersEvent()),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final List<UserEntity> users;
    if (state is UsersLoaded) {
      users = state.users;
    } else if (state is UserSuccess) {
      users = state.users;
    } else {
      users = const [];
    }

    if (users.isEmpty && state is! UserInitial) {
      return const Center(child: Text('No hay empleados registrados.'));
    }

    if (state is UserInitial) {
      return const Center(child: Text('No hay información para mostrar.'));
    }

    return ListView.builder(
      itemCount: users.length,
      itemBuilder: (context, index) => UserCard(
        user: users[index],
        onToggleEstado: () => _confirmarCambioEstado(users[index]),
        onRestablecerPassword: () =>
            _confirmarRestablecerPassword(users[index]),
      ),
    );
  }
}

// Diálogo con formulario para escribir la nueva contraseña.
// Es un StatefulWidget propio para que sus controladores se
// liberen en dispose() real, no mientras el diálogo se cierra.
class _RestablecerPasswordDialog extends StatefulWidget {
  final String nombre;

  const _RestablecerPasswordDialog({required this.nombre});

  @override
  State<_RestablecerPasswordDialog> createState() =>
      _RestablecerPasswordDialogState();
}

class _RestablecerPasswordDialogState
    extends State<_RestablecerPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmarController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmarController.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_passwordController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Restablecer contraseña'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Escribe la nueva contraseña para ${widget.nombre}. '
              'La actual dejará de funcionar.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Nueva contraseña',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().length < 8) {
                  return 'Mínimo 8 caracteres';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmarController,
              obscureText: _obscure,
              decoration: const InputDecoration(
                labelText: 'Confirmar contraseña',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v != _passwordController.text) {
                  return 'Las contraseñas no coinciden';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _enviar,
          child: const Text('Restablecer'),
        ),
      ],
    );
  }
}

