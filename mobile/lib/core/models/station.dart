import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_provider.dart';
import '../network/api_client.dart';
import '../storage/local_storage.dart';

enum StationAvailability { available, busy, offline, temporarilyUnavailable, unknown }

class StationConnector {
  final String type;
  final String currentType;
  final double? powerKw;
  final int count;

  const StationConnector({
    required this.type,
    required this.currentType,
    this.powerKw,
    required this.count,
  });

  factory StationConnector.fromJson(Map<String, dynamic> json) {
    return StationConnector(
      type: (json['name'] ?? 'Unknown') as String,
      currentType: (json['current_type'] ?? 'DC') as String,
      powerKw: (json['power_kw'] as num?)?.toDouble(),
      count: (json['quantity'] as int?) ?? 1,
    );
  }
}

class Station {
  final String id;
  final String name;
  final String operatorName;
  final String address;
  final double? latitude;
  final double? longitude;
  final String openingHours;
  final String verificationStatus;
  final String lastUpdated;
  final StationAvailability availability;
  final List<StationConnector> connectors;
  final int? acPriceUzs;
  final int? dcPriceUzs;
  final List<String> paymentMethods;
  final String paymentNotes;

  const Station({
    required this.id,
    required this.name,
    required this.operatorName,
    required this.address,
    this.latitude,
    this.longitude,
    required this.openingHours,
    required this.verificationStatus,
    required this.lastUpdated,
    required this.availability,
    required this.connectors,
    this.acPriceUzs,
    this.dcPriceUzs,
    required this.paymentMethods,
    required this.paymentNotes,
  });

  factory Station.fromJson(Map<String, dynamic> json) {
    final prices = (json['prices'] as List<dynamic>? ?? []);
    int? acPrice;
    int? dcPrice;
    for (final p in prices) {
      final map = p as Map<String, dynamic>;
      if (map['current_type'] == 'AC') acPrice = map['price_per_kwh_uzs'] as int?;
      if (map['current_type'] == 'DC') dcPrice = map['price_per_kwh_uzs'] as int?;
    }

    final availMap = json['availability'] as Map<String, dynamic>? ?? {};
    final statusStr = (availMap['status'] ?? 'unknown') as String;
    final avail = switch (statusStr) {
      'available' => StationAvailability.available,
      'busy' => StationAvailability.busy,
      'offline' => StationAvailability.offline,
      'temporarily_unavailable' => StationAvailability.temporarilyUnavailable,
      _ => StationAvailability.unknown,
    };

    return Station(
      id: json['id'].toString(),
      name: (json['name'] ?? 'Unknown') as String,
      operatorName: (json['operator'] ?? 'Unknown') as String,
      address: (json['address'] ?? 'Unknown') as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      openingHours: (json['opening_hours'] ?? 'Unknown') as String,
      verificationStatus: (json['verification_status'] ?? 'not_verified') as String,
      lastUpdated: (json['updated_at'] ?? 'Unknown').toString(),
      availability: avail,
      connectors: (json['connectors'] as List<dynamic>? ?? [])
          .map((e) => StationConnector.fromJson(e as Map<String, dynamic>))
          .toList(),
      acPriceUzs: acPrice,
      dcPriceUzs: dcPrice,
      paymentMethods: (json['payment_methods'] as List<dynamic>? ?? [])
          .map((e) => (e as Map<String, dynamic>)['name'].toString())
          .toList(),
      paymentNotes: 'Pay directly at the physical station. EV TASHKENT does not process payments.',
    );
  }
}

final showExtraDetailsProvider = FutureProvider<bool>((ref) async {
  try {
    final data = await apiClient.getJson('/stations/config');
    return data['show_extra_station_details'] == true;
  } catch (_) {
    return false;
  }
});

class RouteTargetNotifier extends Notifier<Station?> {
  @override
  Station? build() => null;

  void setTarget(Station? station) => state = station;
}

final routeTargetProvider = NotifierProvider<RouteTargetNotifier, Station?>(
  RouteTargetNotifier.new,
);

final stationsProvider = FutureProvider<List<Station>>((ref) async {
  try {
    final data = await apiClient.getJson('/stations');
    final items = data['items'] as List<dynamic>? ?? [];
    return items.map((e) => Station.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return const [];
  }
});

class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    _load();
    return {};
  }

  Future<void> _load() async {
    final saved = await localStorage.loadFavorites();
    state = saved.toSet();
  }

  Future<void> toggle(String stationId) async {
    final next = {...state};
    final added = !next.contains(stationId);
    if (added) {
      next.add(stationId);
    } else {
      next.remove(stationId);
    }
    state = next;
    await localStorage.saveFavorites(next.toList());

    final token = ref.read(authProvider).token;
    if (token != null) {
      try {
        if (added) {
          await apiClient.postJson('/favorites/$stationId', {}, token: token);
        } else {
          await apiClient.delete('/favorites/$stationId', token: token);
        }
      } catch (_) {}
    }
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);
