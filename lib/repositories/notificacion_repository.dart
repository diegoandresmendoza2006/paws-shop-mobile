import '../models/notificacion.dart';
import '../services/api_service.dart';

/// Notificaciones de la persona que tiene la sesión abierta.
class NotificacionRepository {
  final ApiService _api;

  NotificacionRepository({ApiService? api}) : _api = api ?? ApiService();

  /// GET /notificaciones/  (las más recientes primero)
  Future<List<Notificacion>> lista() async {
    final json = await _api.get('/notificaciones/', query: {
      'pagina': '1',
      'por_pagina': '50',
    }) as List<dynamic>;
    return json.map((e) => Notificacion.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /notificaciones/no-leidas/total
  Future<int> totalNoLeidas() async {
    final json = await _api.get('/notificaciones/no-leidas/total') as Map<String, dynamic>;
    return json['total'] as int;
  }

  /// PATCH /notificaciones/{id}/leida
  Future<void> marcarLeida(int id) => _api.patchJson('/notificaciones/$id/leida', {});

  /// POST /notificaciones/marcar-todas
  Future<void> marcarTodas() => _api.postJson('/notificaciones/marcar-todas', {});
}
