import '../utils/formato.dart';

/// Un producto dentro de un pedido que ve el personal.
class ItemOrdenGestion {
  final String productoNombre;
  final int cantidad;
  final double precioUnitario;

  const ItemOrdenGestion(
      {required this.productoNombre, required this.cantidad, required this.precioUnitario});

  factory ItemOrdenGestion.fromJson(Map<String, dynamic> json) => ItemOrdenGestion(
        productoNombre: json['producto_nombre'] as String,
        cantidad: json['cantidad'] as int,
        precioUnitario: (json['precio_unitario'] as num).toDouble(),
      );
}

/// Un pedido de cualquier cliente, para que el personal lo confirme, envíe o entregue
/// (GET /compras/gestion).
class OrdenGestion {
  final int id;
  final double total;
  final String estadoPedido;
  final DateTime? fecha;
  final String clienteNombre;
  final String? metodoPago;
  final List<ItemOrdenGestion> items;

  const OrdenGestion({
    required this.id,
    required this.total,
    required this.estadoPedido,
    required this.clienteNombre,
    this.fecha,
    this.metodoPago,
    this.items = const [],
  });

  factory OrdenGestion.fromJson(Map<String, dynamic> json) => OrdenGestion(
        id: json['id'] as int,
        total: (json['total'] as num).toDouble(),
        estadoPedido: json['estado_pedido'] as String,
        fecha: fechaDeApi(json['fecha_compra']),
        clienteNombre: json['cliente_nombre'] as String,
        metodoPago: json['metodo_pago'] as String?,
        items: ((json['items'] as List<dynamic>?) ?? const [])
            .map((e) => ItemOrdenGestion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
