import 'package:flutter/material.dart';

import '../../domain/entities/user_entity.dart';

class UserCard extends StatelessWidget {
  final UserEntity user;

  const UserCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: const Icon(Icons.badge_outlined),
        title: Text('${user.nombre} ${user.apellidos}'),
        subtitle: Text(user.correo),
        trailing: Chip(
          label: Text(user.rol),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}
