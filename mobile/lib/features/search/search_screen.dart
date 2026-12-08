import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/station.dart';
import '../../core/models/vehicle.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryController = TextEditingController();
  String _query = '';
  String? _selectedConnector;
  String? _selectedCurrent; // AC or DC
  bool _onlyCompatible = false;

  static const _connectors = ['GB/T', 'CCS2', 'Type 2', 'CHAdeMO'];

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = ref.watch(vehiclesProvider);
    final activeVehicleId = ref.watch(activeVehicleIdProvider);
    VehicleProfile? activeVehicle;
    for (final v in vehicles) {
      if (v.id == activeVehicleId) activeVehicle = v;
    }

    final filtered = previewStations.where((station) {
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final matchName = station.name.toLowerCase().contains(q);
        final matchAddr = station.address.toLowerCase().contains(q);
        final matchOp = station.operatorName.toLowerCase().contains(q);
        if (!matchName && !matchAddr && !matchOp) return false;
      }
      if (_selectedConnector != null) {
        final hasConn = station.connectors.any((c) => c.type == _selectedConnector);
        if (!hasConn) return false;
      }
      if (_selectedCurrent != null) {
        final hasCurr =
            station.connectors.any((c) => c.currentType == _selectedCurrent);
        if (!hasCurr) return false;
      }
      if (_onlyCompatible && activeVehicle != null) {
        if (activeVehicle.connectorType == 'Unknown') return false;
        final matchesEv = station.connectors
            .any((c) => c.type == activeVehicle!.connectorType);
        if (!matchesEv) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search & Filters'),
        actions: [
          if (_selectedConnector != null ||
              _selectedCurrent != null ||
              _onlyCompatible ||
              _query.isNotEmpty)
            TextButton(
              onPressed: () {
                _queryController.clear();
                setState(() {
                  _query = '';
                  _selectedConnector = null;
                  _selectedCurrent = null;
                  _onlyCompatible = false;
                });
              },
              child: const Text('Clear'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _queryController,
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: 'Station name, address, or operator',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                if (activeVehicle != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text('Compatible: ${activeVehicle.connectorType}'),
                      selected: _onlyCompatible,
                      onSelected: (v) => setState(() => _onlyCompatible = v),
                    ),
                  ),
                ...['AC', 'DC'].map((curr) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(curr),
                        selected: _selectedCurrent == curr,
                        onSelected: (sel) =>
                            setState(() => _selectedCurrent = sel ? curr : null),
                      ),
                    )),
                ..._connectors.map((conn) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(conn),
                        selected: _selectedConnector == conn,
                        onSelected: (sel) =>
                            setState(() => _selectedConnector = sel ? conn : null),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('No stations match your selected filters.'),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final station = filtered[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            station.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${station.address}\n${station.connectors.map((c) => '${c.type} (${c.currentType})').join(', ')}',
                          ),
                          isThreeLine: true,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/station/${station.id}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
