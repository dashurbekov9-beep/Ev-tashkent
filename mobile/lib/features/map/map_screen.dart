import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:yandex_mapkit/yandex_mapkit.dart';
import '../../core/models/station.dart';
import '../../core/theme/app_theme.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  bool _showList = false;
  bool _locating = false;
  YandexMapController? _mapController;

  Future<void> _enableUserLayerIfPermitted() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      await _mapController?.toggleUserLayer(visible: true);
    }
  }

  Future<void> _goToMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('GPS (Location) xizmati yoqilmagan.')),
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Joylashuvga ruxsat berilmadi.')),
          );
        }
        return;
      }

      await _mapController?.toggleUserLayer(visible: true);
      final pos = await Geolocator.getCurrentPosition();

      await _mapController?.moveCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: Point(latitude: pos.latitude, longitude: pos.longitude),
            zoom: 15,
          ),
        ),
        animation: const MapAnimation(
          type: MapAnimationType.smooth,
          duration: 0.7,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Joylashuvni aniqlab bo\'lmadi: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final favorites = ref.watch(favoritesProvider);
    final stationsAsync = ref.watch(stationsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'EV TASHKENT',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.0),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(stationsProvider),
          ),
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
            child: stationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading stations: $err')),
              data: (stations) {
                if (_showList) {
                  if (stations.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No verified stations in database yet.\nAdd verified stations via the Admin Dashboard.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: stations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final station = stations[index];
                      return Card(
                        child: ListTile(
                          title: Text(station.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(station.address),
                          trailing: IconButton(
                            icon: Icon(
                              favorites.contains(station.id)
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                            ),
                            onPressed: () =>
                                ref.read(favoritesProvider.notifier).toggle(station.id),
                          ),
                          onTap: () => context.push('/station/${station.id}'),
                        ),
                      );
                    },
                  );
                }

                return Stack(
                  children: [
                    if (kIsWeb)
                      Center(
                        child: Text(
                          'Yandex MapKit runs natively on Android & iOS.\nLoaded stations: ${stations.length}',
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      YandexMap(
                        nightModeEnabled: Theme.of(context).brightness == Brightness.dark,
                        onMapCreated: (controller) async {
                          _mapController = controller;
                          await controller.moveCamera(
                            CameraUpdate.newCameraPosition(
                              const CameraPosition(
                                target: Point(latitude: 41.311081, longitude: 69.240562),
                                zoom: 12,
                              ),
                            ),
                          );
                          await _enableUserLayerIfPermitted();
                        },
                        mapObjects: stations
                            .where((s) => s.latitude != null && s.longitude != null)
                            .map(
                              (s) => PlacemarkMapObject(
                                mapId: MapObjectId('station_${s.id}'),
                                point: Point(latitude: s.latitude!, longitude: s.longitude!),
                                onTap: (_, _) => context.push('/station/${s.id}'),
                                text: PlacemarkText(
                                  text: s.name,
                                  style: const PlacemarkTextStyle(size: 10),
                                ),
                              ),
                            )
                            .toList(),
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
                    if (!kIsWeb)
                      Positioned(
                        right: 16,
                        bottom: 20,
                        child: FloatingActionButton(
                          backgroundColor: colors.surface,
                          foregroundColor: colors.onSurface,
                          elevation: 3,
                          onPressed: _locating ? null : _goToMyLocation,
                          child: _locating
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.my_location),
                        ),
                      ),
                  ],
                );
              },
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
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
