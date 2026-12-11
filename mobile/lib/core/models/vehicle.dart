import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VehicleProfile {
  final String id;
  final String brand;
  final String model;
  final String year;
  final String connectorType;
  final double? maxPowerKw;
  final String? imagePath;

  const VehicleProfile({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.connectorType,
    this.maxPowerKw,
    this.imagePath,
  });

  String get displayName => year.isEmpty ? '$brand $model' : '$brand $model ($year)';

  Map<String, dynamic> toJson() => {
        'id': id,
        'brand': brand,
        'model': model,
        'year': year,
        'connectorType': connectorType,
        'maxPowerKw': maxPowerKw,
        'imagePath': imagePath,
      };

  factory VehicleProfile.fromJson(Map<String, dynamic> json) => VehicleProfile(
        id: json['id'] as String,
        brand: json['brand'] as String,
        model: json['model'] as String,
        year: (json['year'] as String?) ?? '',
        connectorType: json['connectorType'] as String,
        maxPowerKw: (json['maxPowerKw'] as num?)?.toDouble(),
        imagePath: json['imagePath'] as String?,
      );
}

class VehiclesNotifier extends Notifier<List<VehicleProfile>> {
  static const _storageKey = 'saved_vehicles_v1';

  @override
  List<VehicleProfile> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => VehicleProfile.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      state = list;
    } catch (_) {}
  }

  Future<void> _save(List<VehicleProfile> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(list.map((v) => v.toJson()).toList()));
  }

  void addVehicle(VehicleProfile vehicle) {
    final next = [...state, vehicle];
    state = next;
    _save(next);
  }

  void removeVehicle(String id) {
    final next = state.where((v) => v.id != id).toList();
    state = next;
    _save(next);
  }
}

final vehiclesProvider = NotifierProvider<VehiclesNotifier, List<VehicleProfile>>(
  VehiclesNotifier.new,
);

class ActiveVehicleIdNotifier extends Notifier<String?> {
  static const _storageKey = 'active_vehicle_id_v1';

  @override
  String? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    if (saved != null && saved.isNotEmpty) {
      state = saved;
    }
  }

  Future<void> select(String? id) async {
    state = id;
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_storageKey);
    } else {
      await prefs.setString(_storageKey, id);
    }
  }
}

final activeVehicleIdProvider = NotifierProvider<ActiveVehicleIdNotifier, String?>(
  ActiveVehicleIdNotifier.new,
);