import 'package:flutter_riverpod/flutter_riverpod.dart';

class VehicleProfile {
  final String id;
  final String brand;
  final String model;
  final String year;
  final String connectorType; // GB/T, CCS2, Type 2, CHAdeMO, Unknown
  final double? maxPowerKw;

  const VehicleProfile({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.connectorType,
    this.maxPowerKw,
  });

  String get displayName => '$brand $model ($year)';
}

class VehiclesNotifier extends Notifier<List<VehicleProfile>> {
  @override
  List<VehicleProfile> build() => const [];

  void addVehicle(VehicleProfile vehicle) {
    state = [...state, vehicle];
  }

  void removeVehicle(String id) {
    state = state.where((v) => v.id != id).toList();
  }
}

final vehiclesProvider = NotifierProvider<VehiclesNotifier, List<VehicleProfile>>(
  VehiclesNotifier.new,
);

class ActiveVehicleIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final activeVehicleIdProvider = NotifierProvider<ActiveVehicleIdNotifier, String?>(
  ActiveVehicleIdNotifier.new,
);
