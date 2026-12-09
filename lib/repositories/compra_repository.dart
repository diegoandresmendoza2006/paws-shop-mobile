import '../models/item_carrito.dart';
import '../models/metodo_pago.dart';
import '../models/orden.dart';
import '../models/orden_gestion.dart';
import '../models/pagina.dart';
import '../services/api_service.dart';
import '../utils/api_config.dart';

/// Compras de la tienda. El carrito vive en la app; solo la COMPRA llega al servidor.
class CompraRepository {
  final ApiService _api;

  CompraRepository({ApiService? api}) : _api = api ?? ApiService();

  /// POST /compras/  -> el servidor llama al procedimiento almacenado: crea la orden, el pago y
  /// descuenta el stock en una sola transacción (si algo falla no queda nada a medias).
  Future<Orden> comprar(List<ItemCarrito> items, {int metodoPagoId = 1}) async {
    final json = await _api.postJson('/compras/', {
      'items': items
          .map((i) => {'producto_id': i.producto.id, 'cantidad': i.cantidad})
          .toList(),
      'metodo_pago_id': metodoPagoId,
    }) as Map<String, dynamic>;
    return Orden.fromJson(json);
  }

  /// GET /compras/metodos-pago
  Future<List<MetodoPago>> metodosDePago() async {
    final json = await _api.get('/compras/metodos-pago') as List<dynamic>;
    return json.map((e) => MetodoPago.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /compras/{id}/cancelar  -> el pedido pasa a "Cancelada" y el stock vuelve a la tienda.
  Future<Orden> cancelar(int ordenId) async {
    final json = await _api.postJson('/compras/$ordenId/cancelar', {}) as Map<String, dynamic>;
    return Orden.fromJson(json);
  }

  /// GET /compras/gestion  (personal: pedidos de todos los clientes; [estado] vacío = todos)
  Future<List<OrdenGestion>> paraGestionar({String estado = ''}) async {
    final json = await _api.get('/compras/gestion',
        query: estado.isEmpty ? null : {'estado': estado}) as List<dynamic>;
    return json.map((e) => OrdenGestion.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// PATCH /compras/{id}/estado  (Pagada = confirmar, Enviada, Entregada, o Cancelada = rechazar)
  Future<OrdenGestion> cambiarEstado(int ordenId, String estado) async {
    final json = await _api.patchJson('/compras/$ordenId/estado', {'estado': estado})
        as Map<String, dynamic>;
    return OrdenGestion.fromJson(json);
  }

  /// GET /compras/mis
  Future<Pagina<Orden>> mias({required int pagina}) async {
    final r = await _api.getConTotal('/compras/mis', query: {
      'pagina': '$pagina',
      'por_pagina': '${ApiConfig.porPagina}',
    });
    return Pagina.deLista(r.datos, r.total, pagina, ApiConfig.porPagina, Orden.fromJson);
  }
}
