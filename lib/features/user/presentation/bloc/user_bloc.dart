import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/usecases/create_user_usecase.dart';
import '../../domain/usecases/get_users_usecase.dart';
import '../../domain/usecases/reset_user_password_usecase.dart';
import '../../domain/usecases/update_user_status_usecase.dart';
import 'user_event.dart';
import 'user_state.dart';

class UserBloc extends Bloc<UserEvent, UserState> {
  final GetUsersUseCase getUsers;
  final CreateUserUseCase createUser;
  final UpdateUserStatusUseCase updateUserStatus;
  final ResetUserPasswordUseCase resetUserPassword;

  UserBloc({
    required this.getUsers,
    required this.createUser,
    required this.updateUserStatus,
    required this.resetUserPassword,
  }) : super(const UserInitial()) {
    on<LoadUsersEvent>(_onLoadUsers);
    on<CreateUserEvent>(_onCreateUser);
    on<UpdateUserStatusEvent>(_onUpdateUserStatus);
    on<ResetUserPasswordEvent>(_onResetUserPassword);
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

  Future<void> _onUpdateUserStatus(
    UpdateUserStatusEvent event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());

    try {
      await updateUserStatus(id: event.userId, activo: event.activo);
      final users = await getUsers();
      emit(
        UserSuccess(
          event.activo
              ? 'Cuenta activada correctamente.'
              : 'Cuenta desactivada correctamente.',
          users,
        ),
      );
    } on AppException catch (error) {
      emit(UserError(error.message));
    } catch (_) {
      emit(const UserError('No se pudo cambiar el estado de la cuenta.'));
    }
  }

  Future<void> _onResetUserPassword(
    ResetUserPasswordEvent event,
    Emitter<UserState> emit,
  ) async {
    emit(const UserLoading());

    try {
      final password = await resetUserPassword(
        id: event.userId,
        password: event.password,
      );
      final users = await getUsers();
      emit(
        UserSuccess(
          'Contraseña restablecida correctamente.',
          users,
          passwordRestablecida: password,
        ),
      );
    } on AppException catch (error) {
      emit(UserError(error.message));
    } catch (_) {
      emit(const UserError('No se pudo restablecer la contraseña.'));
    }
  }
}
