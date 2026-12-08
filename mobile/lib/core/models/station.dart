import 'package:flutter_riverpod/flutter_riverpod.dart';

enum StationAvailability { available, busy, offline, temporarilyUnavailable, unknown }

class StationConnector {
  final String type; // GB/T, CCS2, Type 2, CHAdeMO
  final String currentType; // AC or DC
  final double? powerKw;
  final int count;

  const StationConnector({
    required this.type,
    required this.currentType,
    this.powerKw,
    required this.count,
  });
}

class Station {
  final String id;
  final String name;
  final String operatorName;
  final String address;
  final double? latitude;
  final double? longitude;
  final String openingHours;
  final String verificationStatus; // Verified / Not verified (UI Preview)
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
}

// Stage 3 UI Preview items only (real verified stations load from PostgreSQL in Stage 4/5)
const previewStations = <Station>[
  Station(
    id: 'preview-1',
    name: 'UI Preview Station A',
    operatorName: 'Not verified',
    address: 'Tashkent (Preview placeholder — connect backend)',
    latitude: null,
    longitude: null,
    openingHours: 'Unknown',
    verificationStatus: 'Not verified (UI Preview)',
    lastUpdated: 'Pending verification',
    availability: StationAvailability.unknown,
    connectors: [
      StationConnector(type: 'GB/T', currentType: 'DC', powerKw: 60, count: 2),
      StationConnector(type: 'CCS2', currentType: 'DC', powerKw: 60, count: 1),
    ],
    acPriceUzs: null,
    dcPriceUzs: null,
    paymentMethods: ['Operator app', 'QR payment'],
    paymentNotes: 'Pay directly at the physical station. EV TASHKENT does not process payments.',
  ),
  Station(
    id: 'preview-2',
    name: 'UI Preview Station B',
    operatorName: 'Not verified',
    address: 'Tashkent (Preview placeholder — connect backend)',
    latitude: null,
    longitude: null,
    openingHours: 'Unknown',
    verificationStatus: 'Not verified (UI Preview)',
    lastUpdated: 'Pending verification',
    availability: StationAvailability.unknown,
    connectors: [
      StationConnector(type: 'Type 2', currentType: 'AC', powerKw: 22, count: 2),
    ],
    acPriceUzs: null,
    dcPriceUzs: null,
    paymentMethods: ['Uzcard', 'Humo', 'Payme'],
    paymentNotes: 'Informational only. Payment is made directly at the charging station.',
  ),
];

class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void toggle(String stationId) {
    if (state.contains(stationId)) {
      state = {...state}..remove(stationId);
    } else {
      state = {...state, stationId};
    }
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);
