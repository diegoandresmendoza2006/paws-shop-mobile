import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/lista_bloc.dart';
import '../bloc/lista_event.dart';
import '../models/orden.dart';
import '../models/solicitud_adopcion.dart';
import '../repositories/compra_repository.dart';
import '../repositories/solicitud_repository.dart';
import '../services/api_service.dart';
import '../utils/formato.dart';
import '../widgets/confirmar.dart';
import '../widgets/mostrar_aviso.dart';
import '../widgets/boton_certificado.dart';
import '../widgets/etiqueta_estado.dart';
import '../widgets/lista_paginada.dart';
import 'seguimientos_page.dart';
import '../utils/colores.dart';

/// Los trámites del cliente: sus solicitudes de adopción, sus compras y el seguimiento.
class TramitesPage extends StatelessWidget {
  const TramitesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: const [
          TabBar(tabs: [
            Tab(text: 'Adopciones'),
            Tab(text: 'Compras'),
            Tab(text: 'Seguimiento'),
          ]),
          Expanded(
            child: TabBarView(children: [
              _MisSolicitudes(),
              _MisCompras(),
              SeguimientosPage(delPersonal: false),
            ]),
          ),
        ],
      ),
    );
  }
}

class _MisSolicitudes extends StatelessWidget {
  const _MisSolicitudes();

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ListaBloc<SolicitudAdopcion>>(
      create: (ctx) {
        final repo = ctx.read<SolicitudRepository>();
        return ListaBloc<SolicitudAdopcion>(
            (pagina, busqueda, filtros) => repo.mias(pagina: pagina))
          ..add(const ListaIniciada());
      },
      child: ListaPaginada<SolicitudAdopcion>(
        textoVacio: 'Aún no has enviado solicitudes de adopción',
        construirItem: (context, s) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Adopción de ${s.mascotaNombre ?? 'mascota'}',
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    EtiquetaEstado(estado: s.estado),
                  ],
                ),
                if (s.fechaSolicitud != null)
                  Text('Enviada el ${fechaLegible(s.fechaSolicitud!)}',
                      style: Theme.of(context).textTheme.bodySmall),
                if ((s.comentarioEncargado ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.verdeSuave,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Mensaje del refugio: ${s.comentarioEncargado}'),
                  ),
                ],
                if (s.estado == 'Aprobada') ...[
                  const SizedBox(height: 10),
                  BotonCertificado(solicitudId: s.id),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MisCompras extends StatelessWidget {
  const _MisCompras();

  Future<void> _cancelar(BuildContext context, Orden o) async {
    final repo = context.read<CompraRepository>();
    final lista = context.read<ListaBloc<Orden>>();
    final ok = await confirmar(context,
        titulo: 'Cancelar pedido',
        mensaje: 'El pedido #${o.id} aún no fue confirmado por la tienda. Se cancelará y los productos volverán al inventario.',
        textoConfirmar: 'Cancelar pedido',
        peligroso: true);
    if (!ok || !context.mounted) return;
    try {
      await repo.cancelar(o.id);
      lista.add(const ListaIniciada(silenciosa: true));
      if (context.mounted) mostrarTexto(context, 'Pedido #${o.id} cancelado');
    } on ApiException catch (e) {
      if (context.mounted) mostrarTexto(context, e.mensaje, esError: true);
    } catch (_) {
      if (context.mounted) mostrarTexto(context, 'No se pudo cancelar el pedido.', esError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ListaBloc<Orden>>(
      create: (ctx) {
        final repo = ctx.read<CompraRepository>();
        return ListaBloc<Orden>((pagina, busqueda, filtros) => repo.mias(pagina: pagina))
          ..add(const ListaIniciada());
      },
      child: ListaPaginada<Orden>(
        textoVacio: 'Aún no has hecho compras',
        construirItem: (context, o) => Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined),
                title: Text('Pedido #${o.id}'),
                subtitle: Text(o.fecha == null ? '' : fechaHoraLegible(o.fecha!)),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(moneda(o.total),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    EtiquetaEstado(estado: o.estadoPedido),
                  ],
                ),
              ),
              if (o.estadoPedido == 'Pendiente')
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Esperando que la tienda confirme tu pedido',
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                ),
              // Solo se puede cancelar mientras la tienda no lo haya confirmado
              if (o.estadoPedido == 'Pendiente')
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancelar pedido'),
                    onPressed: () => _cancelar(context, o),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
