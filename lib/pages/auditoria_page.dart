import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/lista_bloc.dart';
import '../bloc/lista_event.dart';
import '../models/registro_auditoria.dart';
import '../repositories/admin_repository.dart';
import '../utils/formato.dart';
import '../widgets/barra_busqueda.dart';
import '../widgets/etiqueta_estado.dart';
import '../widgets/filtro_chips.dart';
import '../widgets/lista_paginada.dart';

/// Auditoría: quién hizo qué y cuándo. Con búsqueda por usuario, filtro por acción y páginas.
class AuditoriaPage extends StatelessWidget {
  const AuditoriaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ListaBloc<RegistroAuditoria>>(
      create: (ctx) {
        final repo = ctx.read<AdminRepository>();
        return ListaBloc<RegistroAuditoria>((pagina, busqueda, filtros) =>
            repo.auditoria(
                pagina: pagina, busqueda: busqueda, accion: filtros['accion'], tabla: filtros['tabla']))
          ..add(const ListaIniciada());
      },
      child: const _Contenido(),
    );
  }
}

class _Contenido extends StatefulWidget {
  const _Contenido();

  @override
  State<_Contenido> createState() => _ContenidoState();
}

class _ContenidoState extends State<_Contenido> {
  String _accion = '';
  String _tabla = '';

  /// Las 16 tablas de auditoría (aud_*) de la base de datos. El servidor filtra por el
  /// nombre de la tabla de negocio, sin el prefijo «aud_».
  static const _tablas = [
    'especie', 'mascota', 'raza', 'refugio', 'seguimiento_adopcion', 'solicitud_adopcion',
    'categoria_producto', 'detalle_orden', 'metodo_pago', 'orden_compra', 'pago',
    'producto', 'seleccion_producto', 'notificacion', 'role', 'usuario',
  ];

  void _aplicarFiltros(BuildContext context) {
    context.read<ListaBloc<RegistroAuditoria>>().add(ListaFiltrada(filtros: {
          if (_accion.isNotEmpty) 'accion': _accion,
          if (_tabla.isNotEmpty) 'tabla': _tabla,
        }));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BarraBusqueda(
          pista: 'Buscar por usuario…',
          alBuscar: (texto) => context
              .read<ListaBloc<RegistroAuditoria>>()
              .add(ListaFiltrada(busqueda: texto)),
        ),
        FiltroChips(
          opciones: const {
            'Todas': '',
            'Creaciones': 'INSERT',
            'Ediciones': 'UPDATE',
            'Eliminaciones': 'DELETE',
          },
          seleccion: _accion,
          alElegir: (v) {
            setState(() => _accion = v);
            _aplicarFiltros(context);
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: DropdownButtonFormField<String>(
            initialValue: _tabla,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Tabla de auditoría',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem(value: '', child: Text('Todas las tablas (16)')),
              for (final t in _tablas) DropdownMenuItem(value: t, child: Text('aud_$t')),
            ],
            onChanged: (v) {
              setState(() => _tabla = v ?? '');
              _aplicarFiltros(context);
            },
          ),
        ),
        Expanded(
          child: ListaPaginada<RegistroAuditoria>(
            textoVacio: 'No hay registros de auditoría con ese filtro',
            construirItem: (context, r) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${r.nombreUsuario} · aud_${r.tablaAfectada}'),
                subtitle: Text(r.fecha == null ? '' : fechaHoraLegible(r.fecha!)),
                trailing: EtiquetaEstado(estado: r.accion),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
