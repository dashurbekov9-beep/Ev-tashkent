import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/station.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteIds = ref.watch(favoritesProvider);
    final stationsAsync = ref.watch(stationsProvider);
    final lang = ref.watch(appLanguageProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_tr(lang, 'Sevimlilar', 'Избранное', 'Favorites'))),
      body: stationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Xatolik: $e')),
        data: (allStations) {
          final saved = allStations.where((s) => favoriteIds.contains(s.id)).toList();
          if (saved.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border, size: 52, color: colors.onSurface.withValues(alpha: 0.4)),
                    const SizedBox(height: 12),
                    Text(
                      _tr(
                        lang,
                        'Saqlangan stansiyalar yo\'q',
                        'Нет сохранённых станций',
                        'No favorite stations yet',
                      ),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _tr(
                        lang,
                        'Xaritadan kerakli stansiyani tanlab saqlab qo\'yishingiz mumkin.',
                        'Вы можете сохранить нужную станцию с карты.',
                        'You can bookmark stations directly from the map.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: colors.onSurface.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: saved.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final station = saved[index];
              return Card(
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.ev_station, color: Color(0xFF10B981)),
                  ),
                  title: Text(station.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(station.address),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (station.latitude != null && station.longitude != null)
                        IconButton(
                          tooltip: _tr(lang, 'Marshrut', 'Маршрут', 'Route'),
                          icon: const Icon(Icons.directions_outlined),
                          onPressed: () {
                            ref.read(routeTargetProvider.notifier).setTarget(station);
                            context.go('/map');
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.bookmark),
                        onPressed: () => ref.read(favoritesProvider.notifier).toggle(station.id),
                      ),
                    ],
                  ),
                  onTap: () => context.push('/station/${station.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
