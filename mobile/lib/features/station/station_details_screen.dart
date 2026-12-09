import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/station.dart';

class StationDetailsScreen extends ConsumerWidget {
  final String stationId;

  const StationDetailsScreen({super.key, required this.stationId});

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stationsAsync = ref.watch(stationsProvider);
    final showExtraAsync = ref.watch(showExtraDetailsProvider);
    final showExtra = showExtraAsync.value ?? false;
    final isFavorite = ref.watch(favoritesProvider).contains(stationId);
    final lang = ref.watch(appLanguageProvider);
    final colors = Theme.of(context).colorScheme;

    return stationsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text('Xatolik: $e'))),
      data: (stations) {
        final match = stations.where((s) => s.id == stationId).toList();
        if (match.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text(_tr(lang, 'Stansiya', 'Станция', 'Station'))),
            body: Center(
              child: Text(_tr(lang, 'Stansiya topilmadi', 'Станция не найдена', 'Station not found')),
            ),
          );
        }
        final station = match.first;
        return Scaffold(
          appBar: AppBar(
            title: Text(station.name),
            actions: [
              IconButton(
                icon: Icon(isFavorite ? Icons.bookmark : Icons.bookmark_border),
                onPressed: () => ref.read(favoritesProvider.notifier).toggle(station.id),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tr(lang, 'Manzil', 'Адрес', 'Address'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 18, color: colors.onSurface.withValues(alpha: 0.7)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(station.address)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _tr(lang, 'Stansiya tipi (Ulagichlar)', 'Тип станции (Разъёмы)', 'Station Type (Connectors)'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      if (station.connectors.isEmpty)
                        Text(
                          _tr(lang, 'Tipi ko\'rsatilmagan', 'Тип не указан', 'Type not specified'),
                          style: TextStyle(color: colors.onSurface.withValues(alpha: 0.6)),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: station.connectors.map((c) {
                            final kw = c.powerKw != null ? ' • ${c.powerKw!.toStringAsFixed(0)} kW' : '';
                            return Chip(
                              avatar: const Icon(Icons.ev_station, size: 16),
                              label: Text('${c.type} (${c.currentType}$kw)'),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              if (station.latitude != null && station.longitude != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () {
                      ref.read(routeTargetProvider.notifier).setTarget(station);
                      context.go('/map');
                    },
                    icon: const Icon(Icons.directions),
                    label: Text(_tr(lang, 'Xaritada marshrut chizish', 'Построить маршрут на карте', 'Show Route on Map')),
                  ),
                ),
              ],
              if (showExtra) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tr(lang, 'Qo\'shimcha ma\'lumotlar', 'Дополнительно', 'Additional Information'),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text('${_tr(lang, 'Ish vaqti', 'Время работы', 'Hours')}: ${station.openingHours}'),
                        const SizedBox(height: 6),
                        Text('AC: ${station.acPriceUzs != null ? '${station.acPriceUzs} UZS/kWh' : _tr(lang, 'Ko\'rsatilmagan', 'Не указано', 'Not specified')}'),
                        Text('DC: ${station.dcPriceUzs != null ? '${station.dcPriceUzs} UZS/kWh' : _tr(lang, 'Ko\'rsatilmagan', 'Не указано', 'Not specified')}'),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
