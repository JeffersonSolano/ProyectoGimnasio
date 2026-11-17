import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../../data/sources/user_remote_data_source.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/create_user_usecase.dart';
import '../../domain/usecases/get_users_usecase.dart';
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
        } else if (state is UserError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(32),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final esAncha = constraints.maxWidth >= 1000;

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

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    encabezado,
                    _buildForm(),
                    const SizedBox(height: 16),
                    SizedBox(height: 400, child: _buildBody(state)),
                  ],
                ),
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
      itemBuilder: (context, index) => UserCard(user: users[index]),
    );
  }
}
