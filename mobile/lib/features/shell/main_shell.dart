import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/glass_box.dart';

class MainShell extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings(ref.watch(appLanguageProvider));

    return Scaffold(
      extendBody: false,
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: GlassBox(
          borderRadius: 26,
          blur: 20,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.transparent,
              elevation: 0,
              height: 58,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              indicatorColor: const Color(0xFF10B981).withValues(alpha: 0.18),
              labelTextStyle: WidgetStateProperty.all(
                const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
            child: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.map_outlined, size: 22),
                  selectedIcon: const Icon(Icons.map, size: 22, color: Color(0xFF10B981)),
                  label: s.navMap,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.search_outlined, size: 22),
                  selectedIcon: const Icon(Icons.search, size: 22, color: Color(0xFF10B981)),
                  label: s.navSearch,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.bookmark_border, size: 22),
                  selectedIcon: const Icon(Icons.bookmark, size: 22, color: Color(0xFF10B981)),
                  label: s.navFavorites,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline, size: 22),
                  selectedIcon: const Icon(Icons.person, size: 22, color: Color(0xFF10B981)),
                  label: s.navProfile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}