import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/usecases/create_user_usecase.dart';
import '../../domain/usecases/get_users_usecase.dart';
import 'user_event.dart';
import 'user_state.dart';

class UserBloc extends Bloc<UserEvent, UserState> {
  final GetUsersUseCase getUsers;
  final CreateUserUseCase createUser;

  UserBloc({
    required this.getUsers,
    required this.createUser,
  }) : super(const UserInitial()) {
    on<LoadUsersEvent>(_onLoadUsers);
    on<CreateUserEvent>(_onCreateUser);
  }

  Future<void> _onLoadUsers(
    LoadUsersEvent event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());

    try {
      final users = await getUsers();
      emit(UsersLoaded(users));
    } on AppException catch (error) {
      emit(UserError(error.message));
    } catch (_) {
      emit(const UserError('No se pudieron cargar los empleados.'));
    }
  }

  Future<void> _onCreateUser(
    CreateUserEvent event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());

    try {
      await createUser(
        nombre: event.nombre,
        apellidos: event.apellidos,
        correo: event.correo,
        password: event.password,
        rol: event.rol,
      );

      final users = await getUsers();
      emit(UserSuccess('Cuenta de empleado creada correctamente.', users));
    } on AppException catch (error) {
      emit(UserError(error.message));
    } catch (_) {
      emit(const UserError('No se pudo crear la cuenta del empleado.'));
    }
  }
}
