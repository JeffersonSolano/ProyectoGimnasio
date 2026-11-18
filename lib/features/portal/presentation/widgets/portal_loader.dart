import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

// Carga datos y muestra: indicador de carga, error con "Reintentar"
// o el contenido construido con los datos recibidos.
class PortalLoader<T> extends StatefulWidget {
  final Future<T> Function() cargar;
  final String mensajeError;
  final Widget Function(BuildContext context, T datos) builder;

  const PortalLoader({
    super.key,
    required this.cargar,
    required this.mensajeError,
    required this.builder,
  });

  @override
  State<PortalLoader<T>> createState() => _PortalLoaderState<T>();
}

class _PortalLoaderState<T> extends State<PortalLoader<T>> {
  T? _datos;
  String? _error;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await widget.cargar();
      if (!mounted) return;
      setState(() {
        _datos = datos;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 45),
              const SizedBox(height: 12),
              Text(widget.mensajeError, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _cargar,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    return widget.builder(context, _datos as T);
  }
}
