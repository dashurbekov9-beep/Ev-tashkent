import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/glass_box.dart';

class MainShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => p.setBool('seen_onboarding', true));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings(ref.watch(appLanguageProvider));
    final isMapTab = widget.navigationShell.currentIndex == 0;

    return Scaffold(
      extendBody: isMapTab,
      body: widget.navigationShell,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: GlassBox(
          borderRadius: 26,
          blur: 22,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: Colors.transparent,
              elevation: 0,
              height: 58,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              indicatorColor: const Color(0xFF10B981).withValues(alpha: 0.22),
              labelTextStyle: WidgetStateProperty.all(
                const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ),
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              selectedIndex: widget.navigationShell.currentIndex,
              onDestinationSelected: (index) {
                widget.navigationShell.goBranch(
                  index,
                  initialLocation: index == widget.navigationShell.currentIndex,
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