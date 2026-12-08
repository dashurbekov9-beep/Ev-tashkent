import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/station.dart';
import '../../core/theme/app_theme.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  bool _showList = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final favorites = ref.watch(favoritesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'EV TASHKENT',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.0),
        ),
        actions: [
          IconButton(
            tooltip: _showList ? 'Show Map' : 'Show List',
            icon: Icon(_showList ? Icons.map_outlined : Icons.list_alt_outlined),
            onPressed: () => setState(() => _showList = !_showList),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: InkWell(
              onTap: () => context.go('/search'),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outline),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: colors.onSurface.withValues(alpha: 0.6)),
                    const SizedBox(width: 10),
                    Text(
                      'Search stations, connectors, operators...',
                      style: TextStyle(color: colors.onSurface.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _showList
                ? ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: previewStations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final station = previewStations[index];
                      return _StationCard(
                        station: station,
                        isFavorite: favorites.contains(station.id),
                        onFavoriteTap: () =>
                            ref.read(favoritesProvider.notifier).toggle(station.id),
                        onTap: () => context.push('/station/${station.id}'),
                      );
                    },
                  )
                : Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        color: colors.surfaceContainerHighest,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.map_outlined,
                                  size: 56,
                                  color: colors.onSurface.withValues(alpha: 0.45),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Yandex Maps Canvas (Tashkent)',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Native Yandex Maps SDK connects in Stage 5.\nTap a preview card below to inspect Station Details.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.onSurface.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 16,
                        right: 16,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: const [
                            _StatusChip(label: 'Available', color: AppColors.statusAvailable),
                            _StatusChip(label: 'Busy', color: AppColors.statusBusy),
                            _StatusChip(label: 'Offline', color: AppColors.statusOffline),
                            _StatusChip(label: 'Unknown', color: AppColors.statusUnknown),
                          ],
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: _StationCard(
                          station: previewStations.first,
                          isFavorite: favorites.contains(previewStations.first.id),
                          onFavoriteTap: () => ref
                              .read(favoritesProvider.notifier)
                              .toggle(previewStations.first.id),
                          onTap: () =>
                              context.push('/station/${previewStations.first.id}'),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _StationCard extends StatelessWidget {
  final Station station;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  final VoidCallback onTap;

  const _StationCard({
    required this.station,
    required this.isFavorite,
    required this.onFavoriteTap,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      station.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isFavorite ? Icons.bookmark : Icons.bookmark_border,
                    ),
                    onPressed: onFavoriteTap,
                  ),
                ],
              ),
              Text(
                station.address,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: station.connectors.map((c) {
                  final kw = c.powerKw != null ? '${c.powerKw!.toInt()} kW' : 'Unknown kW';
                  return Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('${c.type} · ${c.currentType} · $kw'),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
