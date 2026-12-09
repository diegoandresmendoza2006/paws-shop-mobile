import 'package:flutter/material.dart';

import '../models/metodo_pago.dart';
import '../repositories/compra_repository.dart';

/// Ventana para elegir cómo pagar. Carga las formas de pago de la base de datos
/// (tabla metodo_pago) y devuelve la elegida, o null si la persona cancela.
Future<MetodoPago?> elegirMetodoPago(BuildContext context, CompraRepository repositorio,
    {required String total}) {
  return showDialog<MetodoPago>(
    context: context,
    builder: (_) => _DialogoMetodoPago(repositorio: repositorio, total: total),
  );
}

class _DialogoMetodoPago extends StatefulWidget {
  final CompraRepository repositorio;
  final String total;
  const _DialogoMetodoPago({required this.repositorio, required this.total});

  @override
  State<_DialogoMetodoPago> createState() => _DialogoMetodoPagoState();
}

class _DialogoMetodoPagoState extends State<_DialogoMetodoPago> {
  late final Future<List<MetodoPago>> _futuro = widget.repositorio.metodosDePago();
  MetodoPago? _elegido;

  IconData _icono(String nombre) {
    final n = nombre.toLowerCase();
    if (n.contains('efectivo')) return Icons.payments_outlined;
    if (n.contains('tarjeta')) return Icons.credit_card;
    return Icons.account_balance_wallet_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Método de pago'),
      content: SizedBox(
        width: double.maxFinite,
        child: FutureBuilder<List<MetodoPago>>(
          future: _futuro,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(
                  height: 80, child: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError || snap.data == null || snap.data!.isEmpty) {
              return const Text('No se pudieron cargar los métodos de pago. Intenta de nuevo.');
            }
            final metodos = snap.data!;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Vas a pagar ${widget.total}. Elige cómo:'),
                const SizedBox(height: 8),
                for (final m in metodos)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(_icono(m.nombre)),
                    title: Text(m.nombre),
                    trailing: Icon(_elegido?.id == m.id
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked),
                    onTap: () => setState(() => _elegido = m),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _elegido == null ? null : () => Navigator.pop(context, _elegido),
          child: const Text('Pagar'),
        ),
      ],
    );
  }
}
