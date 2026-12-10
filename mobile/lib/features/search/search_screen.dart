import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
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
  String? _selectedCurrent;
  bool _onlyCompatible = false;

  static const _connectors = ['GB/T', 'CCS2', 'Type 2', 'CHAdeMO'];

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = ref.watch(vehiclesProvider);
    final activeVehicleId = ref.watch(activeVehicleIdProvider);
    final stationsAsync = ref.watch(stationsProvider);
    final lang = ref.watch(appLanguageProvider);
    final colors = Theme.of(context).colorScheme;

    VehicleProfile? activeVehicle;
    for (final v in vehicles) {
      if (v.id == activeVehicleId) activeVehicle = v;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_tr(lang, 'Qidiruv va filtrlar', 'Поиск и фильтры', 'Search & Filters')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _queryController,
              onChanged: (val) => setState(() => _query = val),
              decoration: InputDecoration(
                hintText: _tr(
                  lang,
                  'Stansiya nomi yoki manzili...',
                  'Название или адрес станции...',
                  'Station name or address...',
                ),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _queryController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
                      label: Text('${_tr(lang, 'Mos', 'Совм.', 'Match')}: ${activeVehicle.connectorType}'),
                      selected: _onlyCompatible,
                      onSelected: (v) => setState(() => _onlyCompatible = v),
                    ),
                  ),
                ...['DC', 'AC'].map((curr) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(curr),
                        selected: _selectedCurrent == curr,
                        onSelected: (sel) => setState(() => _selectedCurrent = sel ? curr : null),
                      ),
                    )),
                ..._connectors.map((conn) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(conn),
                        selected: _selectedConnector == conn,
                        onSelected: (sel) => setState(() => _selectedConnector = sel ? conn : null),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: stationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Xatolik: $e')),
              data: (allStations) {
                final filtered = allStations.where((station) {
                  if (_query.isNotEmpty) {
                    final q = _query.toLowerCase();
                    if (!station.name.toLowerCase().contains(q) &&
                        !station.address.toLowerCase().contains(q)) {
                      return false;
                    }
                  }
                  if (_selectedConnector != null &&
                      !station.connectors.any(
                        (c) => c.type.toUpperCase().contains(_selectedConnector!.toUpperCase()),
                      )) {
                    return false;
                  }
                  if (_selectedCurrent != null &&
                      !station.connectors.any((c) => c.currentType.toUpperCase() == _selectedCurrent)) {
                    return false;
                  }
                  if (_onlyCompatible && activeVehicle != null) {
                    if (activeVehicle.connectorType == 'Unknown') return false;
                    if (!station.connectors.any(
                      (c) => c.type.toUpperCase().contains(activeVehicle!.connectorType.toUpperCase()),
                    )) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded, size: 48, color: colors.onSurface.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text(
                          _tr(lang, 'Stansiyalar topilmadi', 'Станции не найдены', 'No stations found'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final station = filtered[index];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colors.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.ev_station, color: Color(0xFF10B981)),
                        ),
                        title: Text(station.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(station.address),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (station.latitude != null && station.longitude != null)
                              IconButton(
                                tooltip: _tr(lang, 'Marshrut', 'Маршрут', 'Route'),
                                icon: const Icon(Icons.directions_outlined),
                                onPressed: () {
                                  ref.read(routeTargetProvider.notifier).setTarget(station);
                                  context.go('/map');
                                },
                              ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () => context.push('/station/${station.id}'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
