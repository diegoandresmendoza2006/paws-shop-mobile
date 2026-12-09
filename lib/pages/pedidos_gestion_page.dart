import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/orden_gestion.dart';
import '../repositories/compra_repository.dart';
import '../services/api_service.dart';
import '../utils/formato.dart';
import '../widgets/confirmar.dart';
import '../widgets/etiqueta_estado.dart';
import '../widgets/filtro_chips.dart';
import '../widgets/mostrar_aviso.dart';

/// Pedidos de todos los clientes para el personal (encargados y administradores).
/// Flujo: el cliente compra -> Pendiente -> alguien del personal lo confirma (Pagada)
/// -> Enviada -> Entregada. El cliente recibe un aviso en cada cambio.
class PedidosGestionPage extends StatefulWidget {
  const PedidosGestionPage({super.key});

  @override
  State<PedidosGestionPage> createState() => _PedidosGestionPageState();
}

class _PedidosGestionPageState extends State<PedidosGestionPage> {
  static const _filtros = {
    'Pendientes': 'Pendiente',
    'Pagados': 'Pagada',
    'Enviados': 'Enviada',
    'Entregados': 'Entregada',
    'Cancelados': 'Cancelada',
    'Todos': '',
  };

  late final CompraRepository _repo = context.read<CompraRepository>();
  List<OrdenGestion>? _pedidos;
  String _filtro = 'Pendiente';
  String? _error;
  int? _procesando; // pedido que se está actualizando (bloquea sus botones)
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _cargar();
    // Los pedidos nuevos aparecen solos (cada 20 s), sin tener que salir y volver a entrar
    _reloj = Timer.periodic(const Duration(seconds: 20), (_) => _cargar());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final datos = await _repo.paraGestionar(estado: _filtro);
      if (!mounted) return;
      setState(() {
        _pedidos = datos;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted && _pedidos == null) setState(() => _error = e.mensaje);
    } catch (_) {
      if (mounted && _pedidos == null) setState(() => _error = 'No se pudieron cargar los pedidos.');
    }
  }

  Future<void> _cambiar(OrdenGestion o, String nuevo, {required String verbo}) async {
    if (nuevo == 'Cancelada') {
      final ok = await confirmar(context,
          titulo: 'Rechazar pedido',
          mensaje: 'El pedido #${o.id} de ${o.clienteNombre} se cancelará y los productos '
              'volverán al inventario.',
          textoConfirmar: 'Rechazar',
          peligroso: true);
      if (!ok || !mounted) return;
    }
    setState(() => _procesando = o.id);
    try {
      await _repo.cambiarEstado(o.id, nuevo);
      if (mounted) mostrarTexto(context, 'Pedido #${o.id}: $verbo');
      await _cargar();
    } on ApiException catch (e) {
      if (mounted) mostrarTexto(context, e.mensaje, esError: true);
      await _cargar(); // quizá otro encargado ya lo atendió
    } catch (_) {
      if (mounted) mostrarTexto(context, 'No se pudo actualizar el pedido.', esError: true);
    } finally {
      if (mounted) setState(() => _procesando = null);
    }
  }

  List<Widget> _acciones(OrdenGestion o) {
    final ocupado = _procesando == o.id;
    switch (o.estadoPedido) {
      case 'Pendiente':
        return [
          TextButton(
            onPressed: ocupado ? null : () => _cambiar(o, 'Cancelada', verbo: 'rechazado'),
            child: const Text('Rechazar'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: const Text('Confirmar pedido'),
            onPressed: ocupado ? null : () => _cambiar(o, 'Pagada', verbo: 'confirmado'),
          ),
        ];
      case 'Pagada':
        return [
          FilledButton.icon(
            icon: const Icon(Icons.local_shipping_outlined),
            label: const Text('Marcar enviado'),
            onPressed: ocupado ? null : () => _cambiar(o, 'Enviada', verbo: 'enviado'),
          ),
        ];
      case 'Enviada':
        return [
          FilledButton.icon(
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Marcar entregado'),
            onPressed: ocupado ? null : () => _cambiar(o, 'Entregada', verbo: 'entregado'),
          ),
        ];
      default:
        return const [];
    }
  }

  Widget _tarjeta(OrdenGestion o) {
    final acciones = _acciones(o);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Pedido #${o.id} · ${o.clienteNombre}',
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                EtiquetaEstado(estado: o.estadoPedido),
              ],
            ),
            if (o.fecha != null)
              Text(fechaHoraLegible(o.fecha!), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            for (final i in o.items)
              Text('${i.cantidad} × ${i.productoNombre}  (${moneda(i.precioUnitario)})'),
            const Divider(height: 18),
            Row(
              children: [
                Text('Total ${moneda(o.total)}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                if (o.metodoPago != null) Text('  ·  ${o.metodoPago}'),
              ],
            ),
            if (acciones.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(spacing: 8, children: acciones),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pedidos = _pedidos;
    Widget cuerpo;
    if (_error != null && pedidos == null) {
      cuerpo = Center(
          child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)));
    } else if (pedidos == null) {
      cuerpo = const Center(child: CircularProgressIndicator());
    } else if (pedidos.isEmpty) {
      cuerpo = ListView(children: const [
        SizedBox(height: 120),
        Center(child: Text('No hay pedidos en este estado')),
      ]);
    } else {
      cuerpo = ListView.builder(
        padding: const EdgeInsets.only(top: 4, bottom: 16),
        itemCount: pedidos.length,
        itemBuilder: (_, i) => _tarjeta(pedidos[i]),
      );
    }
    return Column(
      children: [
        FiltroChips(
          opciones: _filtros,
          seleccion: _filtro,
          alElegir: (v) {
            setState(() {
              _filtro = v;
              _pedidos = null;
            });
            _cargar();
          },
        ),
        Expanded(child: RefreshIndicator(onRefresh: _cargar, child: cuerpo)),
      ],
    );
  }
}
