import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/station.dart';

class StationDetailsScreen extends ConsumerWidget {
  final String stationId;

  const StationDetailsScreen({super.key, required this.stationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stationsAsync = ref.watch(stationsProvider);
    final isFavorite = ref.watch(favoritesProvider).contains(stationId);
    final colors = Theme.of(context).colorScheme;

    return stationsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text('Error: $e'))),
      data: (stations) {
        final match = stations.where((s) => s.id == stationId).toList();
        if (match.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Station')),
            body: const Center(child: Text('Station not found')),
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
                      const Text('General Information', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text('Operator: ${station.operatorName}'),
                      Text('Address: ${station.address}'),
                      Text('Opening hours: ${station.openingHours}'),
                      Text('Verification: ${station.verificationStatus}'),
                      Text('Last updated: ${station.lastUpdated}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Prices (Informational Only)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      Text('AC: ${station.acPriceUzs != null ? '${station.acPriceUzs} UZS/kWh' : 'Not verified'}'),
                      Text('DC: ${station.dcPriceUzs != null ? '${station.dcPriceUzs} UZS/kWh' : 'Not verified'}'),
                      const SizedBox(height: 8),
                      Text(station.paymentNotes, style: TextStyle(fontSize: 12, color: colors.onSurface.withValues(alpha: 0.7))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
