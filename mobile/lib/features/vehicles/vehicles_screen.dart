import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/vehicle.dart';

class VehiclesScreen extends ConsumerWidget {
  const VehiclesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehiclesProvider);
    final activeId = ref.watch(activeVehicleIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Vehicles')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddVehicleSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add Vehicle'),
      ),
      body: vehicles.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_car_outlined, size: 48),
                    SizedBox(height: 12),
                    Text(
                      'No vehicles added yet',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add your EV to filter compatible charging stations locally—no account required.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: vehicles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final v = vehicles[index];
                final isSelected = v.id == activeId;
                return Card(
                  child: ListTile(
                    leading: Icon(
                      isSelected
                          ? Icons.check_circle
                          : Icons.directions_car_outlined,
                    ),
                    title: Text(v.displayName),
                    subtitle: Text(
                      'Connector: ${v.connectorType} · Max: ${v.maxPowerKw != null ? '${v.maxPowerKw!.toInt()} kW' : 'Unknown'}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        ref.read(vehiclesProvider.notifier).removeVehicle(v.id);
                        if (isSelected) {
                          ref.read(activeVehicleIdProvider.notifier).select(null);
                        }
                      },
                    ),
                    onTap: () {
                      ref
                          .read(activeVehicleIdProvider.notifier)
                          .select(isSelected ? null : v.id);
                    },
                  ),
                );
              },
            ),
    );
  }

  void _showAddVehicleSheet(BuildContext context, WidgetRef ref) {
    const brands = [
      'BYD',
      'Tesla',
      'Zeekr',
      'Volkswagen',
      'Hyundai',
      'Kia',
      'BMW',
      'Mercedes-Benz',
      'Audi',
      'Other',
    ];
    const connectors = ['GB/T', 'CCS2', 'Type 2', 'CHAdeMO', 'Unknown'];

    String selectedBrand = brands.first;
    String selectedConnector = connectors.first;
    final modelController = TextEditingController();
    final yearController = TextEditingController(text: '2024');
    final powerController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add Electric Vehicle',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    const Text('Brand', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: brands.map((b) {
                        return ChoiceChip(
                          label: Text(b),
                          selected: selectedBrand == b,
                          onSelected: (_) => setModalState(() => selectedBrand = b),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: modelController,
                      decoration: const InputDecoration(
                        labelText: 'Model (e.g. Song Plus, Model 3, 001)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: yearController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Year',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: powerController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Max kW (optional)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Connector Type',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: connectors.map((c) {
                        return ChoiceChip(
                          label: Text(c),
                          selected: selectedConnector == c,
                          onSelected: (_) =>
                              setModalState(() => selectedConnector = c),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () {
                        final model = modelController.text.trim();
                        if (model.isEmpty) return;
                        final id =
                            DateTime.now().millisecondsSinceEpoch.toString();
                        final kw = double.tryParse(powerController.text.trim());
                        ref.read(vehiclesProvider.notifier).addVehicle(
                              VehicleProfile(
                                id: id,
                                brand: selectedBrand,
                                model: model,
                                year: yearController.text.trim().isEmpty
                                    ? 'Unknown'
                                    : yearController.text.trim(),
                                connectorType: selectedConnector,
                                maxPowerKw: kw,
                              ),
                            );
                        ref.read(activeVehicleIdProvider.notifier).select(id);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Save Vehicle'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
