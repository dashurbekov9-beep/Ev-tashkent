import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/station.dart';

class StationDetailsScreen extends ConsumerWidget {
  final String stationId;

  const StationDetailsScreen({super.key, required this.stationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final station = previewStations.firstWhere(
      (s) => s.id == stationId,
      orElse: () => previewStations.first,
    );
    final isFavorite = ref.watch(favoritesProvider).contains(station.id);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(station.name),
        actions: [
          IconButton(
            icon: Icon(isFavorite ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () =>
                ref.read(favoritesProvider.notifier).toggle(station.id),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: 'General Information',
            children: [
              _InfoRow(label: 'Operator', value: station.operatorName),
              _InfoRow(label: 'Address', value: station.address),
              _InfoRow(label: 'Opening hours', value: station.openingHours),
              _InfoRow(label: 'Verification', value: station.verificationStatus),
              _InfoRow(label: 'Availability', value: 'Unknown (no live feed)'),
              _InfoRow(label: 'Last updated', value: station.lastUpdated),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Connectors & Power',
            children: station.connectors.map((c) {
              final kw = c.powerKw != null ? '${c.powerKw!.toInt()} kW' : 'Unknown';
              return _InfoRow(
                label: '${c.type} (${c.currentType})',
                value: '$kw · ${c.count} port(s)',
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Prices (Informational Only)',
            children: [
              _InfoRow(
                label: 'AC tariff',
                value: station.acPriceUzs != null
                    ? '${station.acPriceUzs} UZS / kWh'
                    : 'Not verified',
              ),
              _InfoRow(
                label: 'DC tariff',
                value: station.dcPriceUzs != null
                    ? '${station.dcPriceUzs} UZS / kWh'
                    : 'Not verified',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SectionCard(
            title: 'Payment Methods',
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: station.paymentMethods
                    .map((m) => Chip(label: Text(m)))
                    .toList(),
              ),
              const SizedBox(height: 10),
              Text(
                station.paymentNotes,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Report submission connects to backend in Stage 4/5.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.report_problem_outlined),
                  label: const Text('Report Issue'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Navigation launches when station GPS is verified.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Navigate'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
