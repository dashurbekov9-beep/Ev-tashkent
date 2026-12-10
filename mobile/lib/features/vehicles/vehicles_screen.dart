import 'package:flutter/services.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/vehicle.dart';

class VehiclesScreen extends ConsumerWidget {
  const VehiclesScreen({super.key});

  String _tr(AppLanguage lang, String uz, String ru, String en) {
    return switch (lang) {
      AppLanguage.uz => uz,
      AppLanguage.ru => ru,
      AppLanguage.en => en,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehiclesProvider);
    final activeId = ref.watch(activeVehicleIdProvider);
    final lang = ref.watch(appLanguageProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(_tr(lang, 'Mening avtomobillarim', 'Мои автомобили', 'My Vehicles'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddVehicleSheet(context, ref, lang),
        icon: const Icon(Icons.add),
        label: Text(_tr(lang, 'Avtomobil qo\'shish', 'Добавить авто', 'Add Vehicle')),
      ),
      body: vehicles.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_car_outlined, size: 52, color: colors.onSurface.withValues(alpha: 0.4)),
                    const SizedBox(height: 12),
                    Text(
                      _tr(lang, 'Hozircha avtomobil qo\'shilmagan', 'Автомобили ещё не добавлены', 'No vehicles added yet'),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _tr(
                        lang,
                        'Elektromobilingizni qo\'shing — mos keladigan stansiyalarni tez topasiz.',
                        'Добавьте свой электромобиль для быстрого фильтра совместимых станций.',
                        'Add your EV to filter compatible charging stations.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.onSurface.withValues(alpha: 0.65)),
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
                    leading: v.imagePath != null && File(v.imagePath!).existsSync()
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(v.imagePath!),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Icon(
                            isSelected ? Icons.check_circle : Icons.directions_car_outlined,
                            color: isSelected ? const Color(0xFF10B981) : null,
                          ),
                    title: Text(v.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${_tr(lang, 'Ulagich', 'Разъём', 'Connector')}: ${v.connectorType} · ${v.maxPowerKw != null ? '${v.maxPowerKw!.toInt()} kW' : _tr(lang, 'Noma\'lum', 'Неизвестно', 'Unknown')}',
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

  void _showAddVehicleSheet(BuildContext context, WidgetRef ref, AppLanguage lang) {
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
      'Boshqa',
    ];
    const connectors = ['GB/T', 'CCS2', 'Type 2', 'CHAdeMO', 'Noma\'lum'];

    String selectedBrand = brands.first;
    String selectedConnector = connectors.first;
    final customBrandController = TextEditingController();
    final modelController = TextEditingController();
    final yearController = TextEditingController(text: '2024');
    final powerController = TextEditingController();
    String? pickedImagePath;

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
                    Text(
                      _tr(lang, 'Elektromobil qo\'shish', 'Добавить электромобиль', 'Add Electric Vehicle'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(_tr(lang, 'Marka', 'Марка', 'Brand'), style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: brands.map((b) {
                        final label = b == 'Boshqa'
                            ? _tr(lang, 'Boshqa', 'Другое', 'Other')
                            : b;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selectedBrand == b,
                          onSelected: (_) => setModalState(() => selectedBrand = b),
                        );
                      }).toList(),
                    ),
                    if (selectedBrand == 'Boshqa') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: customBrandController,
                        decoration: InputDecoration(
                          labelText: _tr(lang, 'Marka nomini kiriting (masalan: Changan)', 'Введите марку (напр. Changan)', 'Enter brand (e.g. Changan)'),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: modelController,
                      decoration: InputDecoration(
                        labelText: _tr(lang, 'Model (masalan: Song Plus, 001, Model 3)', 'Модель (напр. Song Plus, 001)', 'Model (e.g. Song Plus, Model 3)'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: yearController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                            ],
                            decoration: InputDecoration(
                              labelText: _tr(lang, 'Yil', 'Год', 'Year'),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: powerController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                            ],
                            decoration: InputDecoration(
                              labelText: _tr(lang, 'Maks. kW (ixtiyoriy)', 'Макс. кВт', 'Max kW (optional)'),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _tr(lang, 'Ulagich turi', 'Тип разъёма', 'Connector Type'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: connectors.map((c) {
                        final label = c == 'Noma\'lum'
                            ? _tr(lang, 'Noma\'lum', 'Неизвестно', 'Unknown')
                            : c;
                        return ChoiceChip(
                          label: Text(label),
                          selected: selectedConnector == c,
                          onSelected: (_) =>
                              setModalState(() => selectedConnector = c),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picker = ImagePicker();
                            final file = await picker.pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 1024,
                              imageQuality: 85,
                            );
                            if (file != null) {
                              setModalState(() => pickedImagePath = file.path);
                            }
                          },
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(_tr(lang, 'Rasm qo\'shish (ixtiyoriy)', 'Добавить фото (необяз.)', 'Add photo (optional)')),
                        ),
                        if (pickedImagePath != null) ...[
                          const SizedBox(width: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(pickedImagePath!),
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () => setModalState(() => pickedImagePath = null),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: () {
                          final brand = selectedBrand == 'Boshqa'
                              ? customBrandController.text.trim()
                              : selectedBrand;
                          final model = modelController.text.trim();
                          if (brand.isEmpty || model.isEmpty) return;
                          final id =
                              DateTime.now().millisecondsSinceEpoch.toString();
                          final kw = double.tryParse(powerController.text.trim());
                          ref.read(vehiclesProvider.notifier).addVehicle(
                                VehicleProfile(
                                  id: id,
                                  brand: brand,
                                  model: model,
                                  year: yearController.text.trim(),
                                  connectorType: selectedConnector,
                                  maxPowerKw: kw,
                                  imagePath: pickedImagePath,
                                ),
                              );
                          ref.read(activeVehicleIdProvider.notifier).select(id);
                          Navigator.pop(ctx);
                        },
                        child: Text(_tr(lang, 'Saqlash', 'Сохранить', 'Save Vehicle')),
                      ),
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