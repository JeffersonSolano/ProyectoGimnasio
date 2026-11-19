import 'package:equatable/equatable.dart';

abstract class ClientEvent extends Equatable {
  const ClientEvent();

  @override
  List<Object?> get props => [];
}

class LoadClientsEvent extends ClientEvent {
  final String? buscar;

  const LoadClientsEvent({this.buscar});

  @override
  List<Object?> get props => [buscar];
}

class CreateClientEvent extends ClientEvent {
  final String nombre;
  final String apellidos;
  final String correo;
  final String password;
  final String fechaNacimiento;
  final String telefono;
  final String objetivos;
  final String lesionesAfecciones;

  const CreateClientEvent({
    required this.nombre,
    required this.apellidos,
    required this.correo,
    this.password = '',
    required this.fechaNacimiento,
    this.telefono = '',
    this.objetivos = '',
    this.lesionesAfecciones = '',
  });

  @override
  List<Object?> get props => [
        nombre,
        apellidos,
        correo,
        password,
        fechaNacimiento,
        telefono,
        objetivos,
        lesionesAfecciones,
      ];
}

class UpdateClientEvent extends ClientEvent {
  final String id;
  final String nombre;
  final String apellidos;
  final String correo;
  final String fechaNacimiento;
  final String telefono;
  final String objetivos;
  final String lesionesAfecciones;
  final String estado;

  const UpdateClientEvent({
    required this.id,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.fechaNacimiento,
    this.telefono = '',
    this.objetivos = '',
    this.lesionesAfecciones = '',
    required this.estado,
  });

  @override
  List<Object?> get props => [
        id,
        nombre,
        apellidos,
        correo,
        fechaNacimiento,
        telefono,
        objetivos,
        lesionesAfecciones,
        estado,
      ];
}

class DeleteClientEvent extends ClientEvent {
  final String id;

  const DeleteClientEvent({required this.id});

  @override
  List<Object?> get props => [id];
}

