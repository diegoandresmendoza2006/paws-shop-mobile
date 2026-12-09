import '../utils/formato.dart';

/// Un aviso para la persona (GET /notificaciones/). Lo crea un trigger de la base de datos
/// cuando cambia el estado de una solicitud de adopción o de un pedido.
class Notificacion {
  final int id;
  final String titulo;
  final String mensaje;
  final bool leida;
  final DateTime? fecha;

  const Notificacion({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.leida,
    this.fecha,
  });

  factory Notificacion.fromJson(Map<String, dynamic> json) => Notificacion(
        id: json['id'] as int,
        titulo: json['titulo'] as String,
        mensaje: (json['mensaje'] as String?) ?? '',
        leida: json['leida'] as bool,
        fecha: fechaDeApi(json['fecha_creacion']),
      );
}
