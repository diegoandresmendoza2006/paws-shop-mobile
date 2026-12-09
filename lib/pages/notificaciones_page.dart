import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/notificacion.dart';
import '../repositories/notificacion_repository.dart';
import '../services/api_service.dart';
import '../utils/formato.dart';

/// Los avisos de la persona: «Tu solicitud fue aprobada», «Tu pedido #12 fue enviado»...
/// Los genera la base de datos con triggers; aquí solo se leen y se marcan como leídas.
class NotificacionesPage extends StatefulWidget {
  const NotificacionesPage({super.key});

  @override
  State<NotificacionesPage> createState() => _NotificacionesPageState();
}

class _NotificacionesPageState extends State<NotificacionesPage> {
  late final NotificacionRepository _repo = context.read<NotificacionRepository>();
  List<Notificacion>? _lista;
  String? _error;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _cargar();
    // Mientras la pantalla está abierta, busca avisos nuevos cada 15 segundos.
    _reloj = Timer.periodic(const Duration(seconds: 15), (_) => _cargar());
    ApiService.cambios.addListener(_cargar); // y al instante cuando esta persona hace una acción
  }

  @override
  void dispose() {
    ApiService.cambios.removeListener(_cargar);
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final datos = await _repo.lista();
      if (!mounted) return;
      setState(() {
        _lista = datos;
        _error = null;
      });
    } catch (_) {
      // Si ya había una lista en pantalla se conserva (un fallo momentáneo no la borra)
      if (!mounted || _lista != null) return;
      setState(() => _error = 'No se pudieron cargar las notificaciones.');
    }
  }

  Future<void> _marcar(Notificacion n) async {
    if (n.leida) return;
    try {
      await _repo.marcarLeida(n.id);
      await _cargar();
    } catch (_) {}
  }

  Future<void> _marcarTodas() async {
    try {
      await _repo.marcarTodas();
      await _cargar();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final lista = _lista;
    final hayNoLeidas = lista != null && lista.any((n) => !n.leida);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        actions: [
          if (hayNoLeidas)
            TextButton(onPressed: _marcarTodas, child: const Text('Marcar todas')),
        ],
      ),
      body: Builder(builder: (context) {
        if (_error != null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!),
                const SizedBox(height: 8),
                FilledButton(onPressed: _cargar, child: const Text('Reintentar')),
              ],
            ),
          );
        }
        if (lista == null) return const Center(child: CircularProgressIndicator());
        if (lista.isEmpty) {
          return const Center(child: Text('No tienes notificaciones'));
        }
        return RefreshIndicator(
          onRefresh: _cargar,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: lista.length,
            itemBuilder: (context, i) {
              final n = lista[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: Icon(
                    n.leida ? Icons.notifications_none : Icons.notifications_active,
                    color: n.leida ? Colors.grey : Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(n.titulo,
                      style: TextStyle(
                          fontWeight: n.leida ? FontWeight.w500 : FontWeight.w800)),
                  subtitle: Text([
                    if (n.mensaje.isNotEmpty) n.mensaje,
                    if (n.fecha != null) fechaHoraLegible(n.fecha!),
                  ].join('\n')),
                  isThreeLine: n.mensaje.isNotEmpty && n.fecha != null,
                  onTap: () => _marcar(n),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
