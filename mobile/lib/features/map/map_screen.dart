import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:yandex_mapkit/yandex_mapkit.dart';
import '../../core/l10n/app_strings.dart';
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
  bool _routing = false;
  YandexMapController? _mapController;
  BitmapDescriptor? _stationIcon;

  List<Point> _routePoints = [];
  Station? _activeRouteStation;
  double? _routeDistanceKm;
  int? _routeDurationMin;

  @override
  void initState() {
    super.initState();
    _buildStationMarkerIcon();
  }

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  Future<void> _buildStationMarkerIcon() async {
    const double size = 84;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(const Offset(size / 2, size / 2 + 2), 30, shadowPaint);

    final bgPaint = Paint()..color = const Color(0xFF111111);
    canvas.drawCircle(const Offset(size / 2, size / 2), 28, bgPaint);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(const Offset(size / 2, size / 2), 28, borderPaint);

    final bolt = Path()
      ..moveTo(45, 22)
      ..lineTo(31, 44)
      ..lineTo(42, 44)
      ..lineTo(38, 62)
      ..lineTo(54, 39)
      ..lineTo(43, 39)
      ..close();
    final boltPaint = Paint()..color = const Color(0xFF10B981);
    canvas.drawPath(bolt, boltPaint);

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null && mounted) {
      setState(() {
        _stationIcon = BitmapDescriptor.fromBytes(byteData.buffer.asUint8List());
      });
    }
  }

  Future<void> _enableUserLayerIfPermitted() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse) {
      await _mapController?.toggleUserLayer(visible: true);
    }
  }

  Future<Position?> _ensurePosition(AppLanguage lang) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr(
              lang,
              'GPS (Location) xizmati yoqilmagan.',
              'Служба геолокации (GPS) отключена.',
              'Location service (GPS) is disabled.',
            )),
          ),
        );
      }
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_tr(
              lang,
              'Joylashuvga ruxsat berilmadi.',
              'Доступ к геолокации не предоставлен.',
              'Location permission denied.',
            )),
          ),
        );
      }
      return null;
    }

    await _mapController?.toggleUserLayer(visible: true);
    return await Geolocator.getCurrentPosition();
  }

  Future<void> _goToMyLocation(AppLanguage lang) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final pos = await _ensurePosition(lang);
      if (pos == null) return;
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
          SnackBar(content: Text('Joylashuv xatosi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _buildInAppRoute(Station station, AppLanguage lang) async {
    if (station.latitude == null || station.longitude == null) return;
    if (_routing) return;
    setState(() {
      _routing = true;
      _showList = false;
    });

    try {
      final pos = await _ensurePosition(lang);
      if (pos == null) return;

      final startLat = pos.latitude;
      final startLng = pos.longitude;
      final endLat = station.latitude!;
      final endLng = station.longitude!;

      List<Point> points = [
        Point(latitude: startLat, longitude: startLng),
        Point(latitude: endLat, longitude: endLng),
      ];
      double? distKm;
      int? durMin;

      try {
        final url = Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/$startLng,$startLat;$endLng,$endLat?overview=full&geometries=geojson',
        );
        final res = await http.get(url).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final jsonMap = jsonDecode(res.body) as Map<String, dynamic>;
          final routes = jsonMap['routes'] as List<dynamic>? ?? [];
          if (routes.isNotEmpty) {
            final route = routes.first as Map<String, dynamic>;
            distKm = ((route['distance'] as num).toDouble()) / 1000.0;
            durMin = ((route['duration'] as num).toDouble() / 60.0).round();
            final coords = (route['geometry']['coordinates'] as List<dynamic>);
            points = coords
                .map((c) => Point(
                      latitude: (c[1] as num).toDouble(),
                      longitude: (c[0] as num).toDouble(),
                    ))
                .toList();
          }
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _routePoints = points;
        _activeRouteStation = station;
        _routeDistanceKm = distKm;
        _routeDurationMin = durMin;
      });

      double minLat = points.first.latitude;
      double maxLat = points.first.latitude;
      double minLng = points.first.longitude;
      double maxLng = points.first.longitude;
      for (final p in points) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLng) minLng = p.longitude;
        if (p.longitude > maxLng) maxLng = p.longitude;
      }

      await _mapController?.moveCamera(
        CameraUpdate.newGeometry(
          Geometry.fromBoundingBox(
            BoundingBox(
              southWest: Point(latitude: minLat - 0.005, longitude: minLng - 0.005),
              northEast: Point(latitude: maxLat + 0.005, longitude: maxLng + 0.005),
            ),
          ),
        ),
        animation: const MapAnimation(type: MapAnimationType.smooth, duration: 0.7),
      );
    } finally {
      if (mounted) setState(() => _routing = false);
    }
  }

  void _clearRoute() {
    setState(() {
      _routePoints = [];
      _activeRouteStation = null;
      _routeDistanceKm = null;
      _routeDurationMin = null;
    });
  }

  void _showStationSheet(Station station, AppLanguage lang) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final favorites = ref.watch(favoritesProvider);
            final isFav = favorites.contains(station.id);
            final colors = Theme.of(context).colorScheme;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.ev_station, size: 26),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              station.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              station.address,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.onSurface.withValues(alpha: 0.7),
                              ),
                            ),
                            if (station.connectors.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: station.connectors.map((c) {
                                  final kw = c.powerKw != null ? ' • ${c.powerKw!.toStringAsFixed(0)} kW' : '';
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: colors.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: colors.outline),
                                    ),
                                    child: Text(
                                      '${c.type} (${c.currentType}$kw)',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isFav ? Icons.bookmark : Icons.bookmark_border,
                        ),
                        onPressed: () => ref
                            .read(favoritesProvider.notifier)
                            .toggle(station.id),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (station.latitude != null && station.longitude != null)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _buildInAppRoute(station, lang);
                            },
                            icon: const Icon(Icons.directions),
                            label: Text(_tr(lang, 'Marshrut', 'Маршрут', 'Route')),
                          ),
                        ),
                      if (station.latitude != null && station.longitude != null)
                        const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(sheetContext).pop();
                            context.push('/station/${station.id}');
                          },
                          icon: const Icon(Icons.info_outline),
                          label: Text(_tr(lang, 'Batafsil', 'Подробнее', 'Details')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final favorites = ref.watch(favoritesProvider);
    final stationsAsync = ref.watch(stationsProvider);
    final lang = ref.watch(appLanguageProvider);

    ref.listen<Station?>(routeTargetProvider, (prev, next) {
      if (next != null) {
        ref.read(routeTargetProvider.notifier).setTarget(null);
        _buildInAppRoute(next, lang);
      }
    });

    final List<MapObject> mapObjects = [
      ...stationsAsync.maybeWhen(
        data: (stations) => stations
            .where((s) => s.latitude != null && s.longitude != null)
            .map(
              (s) => PlacemarkMapObject(
                mapId: MapObjectId('station_${s.id}'),
                point: Point(latitude: s.latitude!, longitude: s.longitude!),
                opacity: 1.0,
                icon: _stationIcon != null
                    ? PlacemarkIcon.single(
                        PlacemarkIconStyle(
                          image: _stationIcon!,
                          scale: 1.0,
                        ),
                      )
                    : null,
                onTap: (_, _) => _showStationSheet(s, lang),
              ),
            )
            .toList(),
        orElse: () => <MapObject>[],
      ),
      if (_routePoints.length >= 2)
        PolylineMapObject(
          mapId: const MapObjectId('active_route'),
          polyline: Polyline(points: _routePoints),
          strokeColor: const Color(0xFF10B981),
          strokeWidth: 5,
          outlineColor: Colors.white,
          outlineWidth: 1.5,
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'EV TASHKENT',
          style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.0),
        ),
        actions: [
          IconButton(
            tooltip: _tr(lang, 'Yangilash', 'Обновить', 'Refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(stationsProvider);
              ref.invalidate(showExtraDetailsProvider);
            },
          ),
          IconButton(
            tooltip: _showList
                ? _tr(lang, 'Xaritani ko\'rsatish', 'Показать карту', 'Show Map')
                : _tr(lang, 'Ro\'yxatni ko\'rsatish', 'Показать список', 'Show List'),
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
                    Expanded(
                      child: Text(
                        _tr(
                          lang,
                          'Stansiya, ulagich qidirish...',
                          'Поиск станций, разъёмов...',
                          'Search stations, connectors...',
                        ),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.onSurface.withValues(alpha: 0.6)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: stationsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Xatolik: $err')),
              data: (stations) {
                if (_showList) {
                  if (stations.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _tr(
                            lang,
                            'Hozircha tasdiqlangan stansiyalar qo\'shilmagan.',
                            'Подтверждённых станций пока нет.',
                            'No verified stations in database yet.',
                          ),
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
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (station.latitude != null && station.longitude != null)
                                IconButton(
                                  tooltip: _tr(lang, 'Marshrut', 'Маршрут', 'Route'),
                                  icon: const Icon(Icons.directions_outlined),
                                  onPressed: () => _buildInAppRoute(station, lang),
                                ),
                              IconButton(
                                icon: Icon(
                                  favorites.contains(station.id)
                                      ? Icons.bookmark
                                      : Icons.bookmark_border,
                                ),
                                onPressed: () => ref
                                    .read(favoritesProvider.notifier)
                                    .toggle(station.id),
                              ),
                            ],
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
                          'Yandex MapKit Android va iOS ilovada ishlaydi.\nYuklangan stansiyalar: ${stations.length}',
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
                        mapObjects: mapObjects,
                      ),
                    Positioned(
                      top: 12,
                      left: 16,
                      right: 16,
                      child: _activeRouteStation != null
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: colors.outline),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.12),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.directions, color: Color(0xFF10B981)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _activeRouteStation!.name,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          _routeDistanceKm != null && _routeDurationMin != null
                                              ? '${_routeDistanceKm!.toStringAsFixed(1)} km • ~$_routeDurationMin ${_tr(lang, 'daq', 'мин', 'min')}'
                                              : _tr(lang, 'Marshrut faol', 'Маршрут активен', 'Route active'),
                                          style: TextStyle(fontSize: 12, color: colors.onSurface.withValues(alpha: 0.7)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 20),
                                    onPressed: _clearRoute,
                                  ),
                                ],
                              ),
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _StatusChip(
                                  label: _tr(lang, 'Bo\'sh', 'Свободно', 'Available'),
                                  color: AppColors.statusAvailable,
                                ),
                                _StatusChip(
                                  label: _tr(lang, 'Band', 'Занято', 'Busy'),
                                  color: AppColors.statusBusy,
                                ),
                                _StatusChip(
                                  label: _tr(lang, 'O\'chiq', 'Офлайн', 'Offline'),
                                  color: AppColors.statusOffline,
                                ),
                                _StatusChip(
                                  label: _tr(lang, 'Noma\'lum', 'Неизвестно', 'Unknown'),
                                  color: AppColors.statusUnknown,
                                ),
                              ],
                            ),
                    ),
                    if (_routing)
                      const Center(child: CircularProgressIndicator()),
                    if (!kIsWeb)
                      Positioned(
                        right: 16,
                        bottom: 20,
                        child: FloatingActionButton(
                          backgroundColor: colors.surface,
                          foregroundColor: colors.onSurface,
                          elevation: 3,
                          onPressed: _locating ? null : () => _goToMyLocation(lang),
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
