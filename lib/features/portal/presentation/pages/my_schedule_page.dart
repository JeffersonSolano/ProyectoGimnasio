import 'package:flutter/material.dart';

import '../../../../core/errors/auth_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../class_schedule/domain/entities/class_schedule_entity.dart';
import '../../../class_schedule/presentation/widgets/weekly_schedule_view.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/repositories/portal_repository.dart';
import '../portal_session.dart';
import '../widgets/portal_loader.dart';
import 'my_membership_page.dart';

// Resultado de la consulta: los horarios o el motivo por el que el
// servidor no los entrega (membresía no vigente)
typedef _Consulta = ({List<ClassScheduleEntity> horarios, String? bloqueo});

// Pantalla: Mis horarios (HU-16). El cliente solo consulta la programación
// semanal que publica el módulo de clases (HU-13), con membresía vigente.
class MySchedulePage extends StatefulWidget {
  final PortalRepository? repositorio;

  const MySchedulePage({super.key, this.repositorio});

  @override
  State<MySchedulePage> createState() => _MySchedulePageState();
}

class _MySchedulePageState extends State<MySchedulePage>
    with PortalSessionMixin {
  @override
  void initState() {
    super.initState();
    iniciarPortal(repositorio: widget.repositorio);
  }

  Future<_Consulta> _cargar() async {
    try {
      return (horarios: await portal.horarios(), bloqueo: null);
    } on AuthException catch (e) {
      // 403: el servidor no permite verlos sin membresía vigente
      if (e.statusCode == 403) {
        return (horarios: const <ClassScheduleEntity>[], bloqueo: e.message);
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Mis horarios',
      subtitulo: 'Programación semanal de clases por día y hora.',
      child: PortalLoader<_Consulta>(
        cargar: _cargar,
        mensajeError: 'No se pudieron cargar los horarios.',
        builder: (context, datos) {
          if (datos.bloqueo != null) return _sinAcceso(datos.bloqueo!);
          if (datos.horarios.isEmpty) {
            return const Center(
              child: Text(
                'Todavía no hay clases programadas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }
          return WeeklyScheduleView(schedules: datos.horarios);
        },
      ),
    );
  }

  Widget _sinAcceso(String mensaje) {
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.lock_clock_outlined,
                    color: AppColors.error,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Horarios no disponibles',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(mensaje, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            MyMembershipPage(repositorio: widget.repositorio),
                      ),
                    ),
                    icon: const Icon(Icons.card_membership_outlined),
                    label: const Text('Ver mi membresía'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
