import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/station.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteIds = ref.watch(favoritesProvider);
    final savedStations =
        previewStations.where((s) => favoriteIds.contains(s.id)).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: savedStations.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border, size: 48),
                    SizedBox(height: 12),
                    Text(
                      'No favorite stations yet',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Tap the bookmark icon on any station to save it locally on your device.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: savedStations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final station = savedStations[index];
                return Card(
                  child: ListTile(
                    title: Text(station.name),
                    subtitle: Text(station.address),
                    trailing: IconButton(
                      icon: const Icon(Icons.bookmark),
                      onPressed: () =>
                          ref.read(favoritesProvider.notifier).toggle(station.id),
                    ),
                    onTap: () => context.push('/station/${station.id}'),
                  ),
                );
              },
            ),
    );
  }
}
