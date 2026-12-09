/// Una forma de pagar (GET /compras/metodos-pago).
class MetodoPago {
  final int id;
  final String nombre;

  const MetodoPago({required this.id, required this.nombre});

  factory MetodoPago.fromJson(Map<String, dynamic> json) =>
      MetodoPago(id: json['id'] as int, nombre: json['nombre'] as String);
}
