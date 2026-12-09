import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../pages/notificaciones_page.dart';
import '../repositories/notificacion_repository.dart';
import '../services/api_service.dart';

/// Campanita de la barra superior con el número de avisos sin leer.
class CampanaNotificaciones extends StatefulWidget {
  const CampanaNotificaciones({super.key});

  @override
  State<CampanaNotificaciones> createState() => _CampanaNotificacionesState();
}

class _CampanaNotificacionesState extends State<CampanaNotificaciones> with WidgetsBindingObserver {
  late final NotificacionRepository _repo = context.read<NotificacionRepository>();
  int _sinLeer = 0;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _actualizar();
    // 1) Cada 20 segundos: avisos que llegan de OTRAS personas (nuevo pedido, nueva solicitud...).
    _reloj = Timer.periodic(const Duration(seconds: 20), (_) => _actualizar());
    // 2) Apenas esta persona hace cualquier acción (comprar, cancelar, aprobar...): al instante.
    ApiService.cambios.addListener(_actualizar);
    // 3) Cuando la app o la pestaña vuelve a primer plano.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) _actualizar();
  }

  @override
  void dispose() {
    _reloj?.cancel();
    ApiService.cambios.removeListener(_actualizar);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _actualizar() async {
    try {
      final total = await _repo.totalNoLeidas();
      if (mounted) setState(() => _sinLeer = total);
    } catch (_) {
      // Si falla (sin internet, servidor dormido) simplemente no se muestra el número.
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notificaciones',
      icon: Badge(
        isLabelVisible: _sinLeer > 0,
        label: Text('$_sinLeer'),
        child: const Icon(Icons.notifications_none),
      ),
      onPressed: () async {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const NotificacionesPage()));
        _actualizar(); // al volver, el número puede haber cambiado
      },
    );
  }
}
