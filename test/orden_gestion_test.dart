import 'package:flutter_test/flutter_test.dart';
import 'package:paws_shop/models/orden_gestion.dart';

void main() {
  test('OrdenGestion lee el pedido con cliente, método de pago y productos', () {
    final o = OrdenGestion.fromJson({
      'id': 9,
      'total': 45000,
      'estado_pedido': 'Pendiente',
      'fecha_compra': '2026-12-09T10:30:00',
      'cliente_nombre': 'Andrea Mendoza',
      'metodo_pago': 'Tarjeta',
      'items': [
        {'producto_nombre': 'Croquetas', 'cantidad': 2, 'precio_unitario': 22500},
      ],
    });
    expect(o.id, 9);
    expect(o.estadoPedido, 'Pendiente');
    expect(o.clienteNombre, 'Andrea Mendoza');
    expect(o.metodoPago, 'Tarjeta');
    expect(o.items.single.cantidad, 2);
    expect(o.items.single.precioUnitario, 22500);
  });

  test('OrdenGestion acepta pedidos sin productos ni método de pago', () {
    final o = OrdenGestion.fromJson({
      'id': 1,
      'total': 0,
      'estado_pedido': 'Cancelada',
      'cliente_nombre': 'Sofía',
    });
    expect(o.items, isEmpty);
    expect(o.metodoPago, isNull);
  });
}
