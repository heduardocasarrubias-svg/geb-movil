import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../modelos/caso.dart';

/// Interfaz c) Bandeja de casos: READ con filtro por estatus.
class Bandeja extends StatefulWidget {
  const Bandeja({super.key});

  @override
  State<Bandeja> createState() => _BandejaState();
}

class _BandejaState extends State<Bandeja> {
  String? _filtro; // null = todos
  Stream<List<Caso>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= Servicios.de(context).casos.misCasos();
  }

  @override
  Widget build(BuildContext context) {
    final servicios = Servicios.de(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis casos'),
        actions: [
          IconButton(
            key: const Key('botonSalir'),
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () => servicios.sesion.salir(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('botonNuevo'),
        onPressed: () => context.push('/casos/nuevo'),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo caso'),
      ),
      body: StreamBuilder<List<Caso>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('No se pudieron cargar los casos.'));
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final todos = snap.data!;
          final visibles = _filtro == null ? todos : todos.where((c) => c.estatus == _filtro).toList();
          return Column(
            children: [
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  children: [
                    _chip('Todos', null, todos.length),
                    for (final e in estatusCaso)
                      _chip(e, e, todos.where((c) => c.estatus == e).length),
                  ],
                ),
              ),
              Expanded(
                child: visibles.isEmpty
                    ? const Center(child: Text('No hay casos con este filtro.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                        itemCount: visibles.length,
                        itemBuilder: (c, i) => _Tarjeta(caso: visibles[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _chip(String etiqueta, String? valor, int n) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text('$etiqueta ($n)'),
          selected: _filtro == valor,
          onSelected: (_) => setState(() => _filtro = valor),
        ),
      );
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.caso});

  final Caso caso;

  @override
  Widget build(BuildContext context) {
    final f = caso.creadoEn;
    final fecha = '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';
    return Card(
      child: ListTile(
        key: Key('caso-${caso.folio}'),
        onTap: () => context.push('/casos/${caso.id}'),
        leading: CircleAvatar(
          backgroundColor: colorEstatus(caso.estatus),
          child: const Icon(Icons.fingerprint, color: Colors.white),
        ),
        title: Text(caso.folio),
        subtitle: Text('${caso.tipo}\nTrámite ${caso.folioTramite} · $fecha'),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(caso.estatus, style: TextStyle(color: colorEstatus(caso.estatus), fontWeight: FontWeight.bold)),
            Text('Prioridad ${caso.prioridad}', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
