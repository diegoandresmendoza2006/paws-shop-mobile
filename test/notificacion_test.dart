import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:paws_shop/models/metodo_pago.dart';
import 'package:paws_shop/models/notificacion.dart';
import 'package:paws_shop/repositories/compra_repository.dart';
import 'package:paws_shop/repositories/notificacion_repository.dart';
import 'package:paws_shop/services/api_service.dart';

http.Response _json(Object cuerpo, [int codigo = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(cuerpo)),
      codigo,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  test('Notificacion.fromJson lee los campos y tolera mensaje vacío', () {
    final n = Notificacion.fromJson({
      'id': 3,
      'titulo': 'Solicitud aprobada',
      'mensaje': null,
      'leida': false,
      'fecha_creacion': '2026-12-01T10:30:00',
    });
    expect(n.id, 3);
    expect(n.mensaje, '');
    expect(n.leida, isFalse);
    expect(n.fecha!.hour, 10);
  });

  test('el repositorio pide la lista y el total de no leídas', () async {
    final rutas = <String>[];
    final repo = NotificacionRepository(
      api: ApiService(client: MockClient((r) async {
        rutas.add(r.url.path);
        if (r.url.path == '/notificaciones/no-leidas/total') return _json({'total': 4});
        return _json([
          {'id': 1, 'titulo': 'Hola', 'mensaje': 'x', 'leida': true, 'fecha_creacion': null}
        ]);
      })),
    );
    expect((await repo.lista()).single.titulo, 'Hola');
    expect(await repo.totalNoLeidas(), 4);
    expect(rutas, ['/notificaciones/', '/notificaciones/no-leidas/total']);
  });

  test('los métodos de pago vienen del servidor', () async {
    final repo = CompraRepository(
      api: ApiService(client: MockClient((_) async => _json([
            {'id': 1, 'nombre': 'Efectivo'},
            {'id': 2, 'nombre': 'Tarjeta de Credito y Debito'},
          ]))),
    );
    final lista = await repo.metodosDePago();
    expect(lista.map((MetodoPago m) => m.nombre), ['Efectivo', 'Tarjeta de Credito y Debito']);
  });
}
