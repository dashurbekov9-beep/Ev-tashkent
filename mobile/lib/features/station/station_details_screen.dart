import '../../core/network/api_client.dart';
import '../../core/auth/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/station.dart';

class StationDetailsScreen extends ConsumerWidget {
  final String stationId;

  const StationDetailsScreen({super.key, required this.stationId});

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stationsAsync = ref.watch(stationsProvider);
    final showExtraAsync = ref.watch(showExtraDetailsProvider);
    final showExtra = showExtraAsync.value ?? false;
    final isFavorite = ref.watch(favoritesProvider).contains(stationId);
    final lang = ref.watch(appLanguageProvider);
    final colors = Theme.of(context).colorScheme;

    return stationsAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(appBar: AppBar(), body: Center(child: Text('Xatolik: $e'))),
      data: (stations) {
        final match = stations.where((s) => s.id == stationId).toList();
        if (match.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: Text(_tr(lang, 'Stansiya', 'Станция', 'Station'))),
            body: Center(
              child: Text(_tr(lang, 'Stansiya topilmadi', 'Станция не найдена', 'Station not found')),
            ),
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
                      Text(
                        _tr(lang, 'Manzil', 'Адрес', 'Address'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 18, color: colors.onSurface.withValues(alpha: 0.7)),
                          const SizedBox(width: 8),
                          Expanded(child: Text(station.address)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _tr(lang, 'Stansiya tipi (Ulagichlar)', 'Тип станции (Разъёмы)', 'Station Type (Connectors)'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      if (station.connectors.isEmpty)
                        Text(
                          _tr(lang, 'Tipi ko\'rsatilmagan', 'Тип не указан', 'Type not specified'),
                          style: TextStyle(color: colors.onSurface.withValues(alpha: 0.6)),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: station.connectors.map((c) {
                            final kw = c.powerKw != null ? ' • ${c.powerKw!.toStringAsFixed(0)} kW' : '';
                            return Chip(
                              avatar: const Icon(Icons.ev_station, size: 16),
                              label: Text('${c.type} (${c.currentType}$kw)'),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
              if (station.latitude != null && station.longitude != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: () {
                      ref.read(routeTargetProvider.notifier).setTarget(station);
                      context.go('/map');
                    },
                    icon: const Icon(Icons.directions),
                    label: Text(_tr(lang, 'Xaritada marshrut chizish', 'Построить маршрут на карте', 'Show Route on Map')),
                  ),
                ),
              ],
              if (showExtra) ...[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tr(lang, 'Qo\'shimcha ma\'lumotlar', 'Дополнительно', 'Additional Information'),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Text('${_tr(lang, 'Ish vaqti', 'Время работы', 'Hours')}: ${station.openingHours}'),
                        const SizedBox(height: 6),
                        Text('AC: ${station.acPriceUzs != null ? '${station.acPriceUzs} UZS/kWh' : _tr(lang, 'Ko\'rsatilmagan', 'Не указано', 'Not specified')}'),
                        Text('DC: ${station.dcPriceUzs != null ? '${station.dcPriceUzs} UZS/kWh' : _tr(lang, 'Ko\'rsatilmagan', 'Не указано', 'Not specified')}'),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _showReportSheet(context, ref, station.id, lang),
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(_tr(
                    lang,
                    'Shikoyat / xato yuborish',
                    'Сообщить о проблеме',
                    'Report an Issue',
                  )),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showTopCloudToast(BuildContext context, String message) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 12,
        left: 16,
        right: 16,
        child: Dismissible(
          key: UniqueKey(),
          direction: DismissDirection.up,
          onDismissed: (_) {
            if (entry.mounted) entry.remove();
          },
          child: Material(
            color: Colors.transparent,
            child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_done_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 3), () {
      if (entry.mounted) entry.remove();
    });
  }
  void _showReportSheet(BuildContext context, WidgetRef ref, String stationId, AppLanguage lang) {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tr(
            lang,
            'Shikoyat yuborish uchun avval tizimga kiring.',
            'Войдите в аккаунт, чтобы отправить жалобу.',
            'Please sign in to submit a report.',
          )),
          action: SnackBarAction(
            label: _tr(lang, 'Kirish', 'Войти', 'Sign In'),
            onPressed: () => context.push('/sign-in'),
          ),
        ),
      );
      return;
    }

    String reportType = 'incorrect_info';
    final descCtrl = TextEditingController();
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _tr(lang, 'Shikoyat yuborish', 'Отправить жалобу', 'Submit Report'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ('incorrect_info', _tr(lang, 'Ma\'lumot noto\'g\'ri', 'Неверные данные', 'Incorrect info')),
                  ('broken', _tr(lang, 'Ishlamayapti', 'Не работает', 'Broken')),
                  ('unavailable', _tr(lang, 'Mavjud emas', 'Недоступна', 'Unavailable')),
                ].map((item) => ChoiceChip(
                  label: Text(item.$2),
                  selected: reportType == item.$1,
                  onSelected: (_) => setModalState(() => reportType = item.$1),
                )).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _tr(lang, 'Muammo tavsifi (kamida 5 belgi)', 'Описание проблемы (мин. 5 символов)', 'Description (min 5 chars)'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final text = descCtrl.text.trim();
                          if (text.length < 5) return;
                          setModalState(() => submitting = true);
                          try {
                            await apiClient.postJson('/reports', {
                              'station_id': int.tryParse(stationId) ?? stationId,
                              'report_type': reportType,
                              'description': text,
                            }, token: auth.token);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              _showTopCloudToast(
                                context,
                                _tr(
                                  lang,
                                  'Shikoyatingiz yuborildi. Rahmat!',
                                  'Жалоба отправлена. Спасибо!',
                                  'Report submitted. Thank you!',
                                ),
                              );
                            }
                          } catch (e) {
                            setModalState(() => submitting = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                              );
                            }
                          }
                        },
                  child: Text(_tr(lang, 'Yuborish', 'Отправить', 'Submit')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
