import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/food_log.dart';
import '../models/health_profile.dart';
import '../models/nutrition_check.dart';
import '../models/nutrition_product.dart';
import '../providers/food_log_provider.dart';
import '../providers/nutrition_check_provider.dart';
import '../services/local_nutrition_service.dart';
import '../services/nutrition_service.dart';
import '../services/profile_service.dart';
import '../utils/app_colors.dart';
import '../utils/format_helper.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

class HalamanGizi extends StatefulWidget {
  const HalamanGizi({super.key});

  @override
  State<HalamanGizi> createState() => _HalamanGiziState();
}

class _HalamanGiziState extends State<HalamanGizi> {
  final _formKey = GlobalKey<FormState>();
  final _queryController = TextEditingController();
  late final NutritionService _nutritionService;
  late final Future<HealthProfile?> _futureProfile;
  final _localNutritionService = LocalNutritionService();
  Future<List<NutritionProduct>>? _searchFuture;

  @override
  void initState() {
    super.initState();
    _nutritionService = NutritionService();
    _futureProfile = _loadProfile();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLogs());
  }

  @override
  void dispose() {
    _queryController.dispose();
    _nutritionService.close();
    super.dispose();
  }

  Future<HealthProfile?> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return ProfileService().getCachedProfile(uid);
  }

  Future<void> _loadLogs() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || !mounted) return;
    final foodProvider = context.read<FoodLogProvider>();
    final checkProvider = context.read<NutritionCheckProvider>();
    await Future.wait([foodProvider.load(uid), checkProvider.load(uid)]);
  }

  void _search() {
    if (!_formKey.currentState!.validate()) return;
    final query = _queryController.text.trim();
    setState(() {
      _searchFuture = _searchHybrid(query);
    });
  }

  Future<List<NutritionProduct>> _searchHybrid(String query) async {
    var local = <NutritionProduct>[];
    Object? localError;
    try {
      local = await _localNutritionService.search(query);
    } catch (error) {
      localError = error;
    }
    if (local.isNotEmpty) return local;

    var remote = <NutritionProduct>[];
    Object? remoteError;
    try {
      remote = await _nutritionService.search(query);
    } catch (error) {
      remoteError = error;
    }
    if (local.isEmpty && remote.isEmpty) {
      throw remoteError ?? localError ?? StateError('Data makanan kosong.');
    }
    return [...local, ...remote];
  }

  Future<void> _openProduct(NutritionProduct product) async {
    final input = await showDialog<_ManualFoodInput>(
      context: context,
      builder: (_) => _ManualFoodDialog(product: product),
    );
    if (input == null || !mounted) return;
    await _saveFoodInput(input);
  }

  Future<void> _openCheck(NutritionProduct product) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final grams = product.servingQuantityG ?? 100;
    final scale = grams / 100;
    final provider = context.read<NutritionCheckProvider>();
    final check = NutritionCheck(
      name: product.name,
      source: product.source,
      grams: grams,
      caloriesKcal: (product.energyKcal ?? 0) * scale,
      carbohydratesG: (product.carbohydratesG ?? 0) * scale,
      proteinG: (product.proteinG ?? 0) * scale,
      fatG: (product.fatG ?? 0) * scale,
      checkedAt: DateTime.now(),
    );
    await provider.add(uid, check);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _NutritionCheckResultDialog(check: check),
    );
  }

  Future<void> _saveFoodInput(_ManualFoodInput input) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final provider = context.read<FoodLogProvider>();
    await provider.add(
      uid,
      FoodLog(
        name: input.name,
        source: input.source,
        mealType: input.mealType,
        grams: input.grams,
        caloriesKcal: input.calories,
        carbohydratesG: input.carbohydrates,
        proteinG: input.protein,
        fatG: input.fat,
        loggedAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${input.name} berhasil dicatat ke jurnal.')),
    );
  }

  Future<void> _openManualInput() async {
    final input = await showDialog<_ManualFoodInput>(
      context: context,
      builder: (_) => _ManualFoodDialog(onSearch: _searchHybrid),
    );
    if (input == null || !mounted) return;
    await _saveFoodInput(input);
  }

  Future<void> _removeLog(FoodLog log) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await context.read<FoodLogProvider>().remove(uid, log);
  }

  Future<void> _showCheckDetail(NutritionCheck check) {
    return showDialog<void>(
      context: context,
      builder: (_) => _NutritionCheckResultDialog(check: check),
    );
  }

  Future<void> _showAllChecks() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _NutritionCheckHistoryDialog(uid: uid),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      drawer: const SehatkuDrawer(),
      body: FutureBuilder<HealthProfile?>(
        future: _futureProfile,
        builder: (context, snapshot) {
          final profile = snapshot.data;
          return Consumer2<FoodLogProvider, NutritionCheckProvider>(
            builder: (context, provider, checkProvider, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _NutritionSummary(
                  provider: provider,
                  targetCalories: profile?.targetKaloriKcal ?? 2000,
                ),
                const SizedBox(height: 16),
                _buildSearchSection(),
                const SizedBox(height: 22),
                _buildCheckHistory(checkProvider),
                const SizedBox(height: 22),
                _buildMealLogs(provider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSearchSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Cek Gizi Makanan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: _openManualInput,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.coral,
                foregroundColor: AppColors.surface,
              ),
              icon: const Icon(Icons.edit_note, size: 18),
              label: const Text('Catat Makanan'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Form(
          key: _formKey,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _queryController,
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Ketik makanan yang ingin dicek',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Masukkan nama makanan.'
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _search,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.aqua,
                  foregroundColor: AppColors.surface,
                  minimumSize: const Size(0, 56),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Cek Gizi'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Pilih “Cek Gizi” untuk melihat dan menyimpan riwayat saja. '
          'Gunakan “Catat ke Jurnal” jika ingin masuk ke catatan makan.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        if (_searchFuture != null) ...[
          const SizedBox(height: 12),
          FutureBuilder<List<NutritionProduct>>(
            future: _searchFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                );
              }
              if (snapshot.hasError) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Pencarian belum berhasil. Periksa koneksi atau coba '
                      'kata kunci lain.',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                );
              }
              final products = snapshot.data ?? const <NutritionProduct>[];
              if (products.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Makanan belum ditemukan di sumber data.'),
                  ),
                );
              }
              return Column(
                children: [
                  for (final product in products)
                    _NutritionCard(
                      product: product,
                      onCheck: () => _openCheck(product),
                      onAdd: () => _openProduct(product),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildCheckHistory(NutritionCheckProvider provider) {
    final checks = provider.checks.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Riwayat Pengecekan Gizi',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (provider.checks.length > 5)
              TextButton(
                onPressed: _showAllChecks,
                child: Text('Lihat semua (${provider.checks.length})'),
              ),
            if (provider.isLoading)
              const SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (checks.isEmpty)
          const Card(
            elevation: 0,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Belum ada makanan yang dicek. Hasil “Cek Gizi” akan muncul di sini.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          )
        else
          for (final check in checks)
            _NutritionCheckTile(
              check: check,
              onTap: () => _showCheckDetail(check),
            ),
      ],
    );
  }

  Widget _buildMealLogs(FoodLogProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Catatan Makan Hari Ini',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        for (final meal in MealType.values)
          _MealLogCard(
            mealType: meal,
            logs: provider.logs.where((log) => log.mealType == meal).toList(),
            onRemove: _removeLog,
          ),
      ],
    );
  }
}

class _NutritionSummary extends StatelessWidget {
  const _NutritionSummary({
    required this.provider,
    required this.targetCalories,
  });

  final FoodLogProvider provider;
  final int targetCalories;

  @override
  Widget build(BuildContext context) {
    final total = provider.totalCalories;
    final target = targetCalories <= 0 ? 2000 : targetCalories;
    final progress = (total / target).clamp(0.0, 1.0);
    final status = total < target * 0.8
        ? _NutritionStatus.hungry
        : total <= target * 1.1
        ? _NutritionStatus.ideal
        : _NutritionStatus.full;
    final mascot = switch (status) {
      _NutritionStatus.hungry => 'assets/images/minti lapar.png',
      _NutritionStatus.ideal => 'assets/images/minti_kenyangpas.png',
      _NutritionStatus.full => 'assets/images/minti_kekenyangan.png',
    };
    final message = switch (status) {
      _NutritionStatus.hungry =>
        'Asupan yang tercatat masih di bawah target referensi. '
            'Pilih makanan yang membuatmu nyaman dan cukup energi.',
      _NutritionStatus.ideal =>
        'Asupan ${total.round()} kkal berada di kisaran target referensi. '
            'Tetap dengarkan rasa lapar dan kenyangmu.',
      _NutritionStatus.full =>
        'Asupan ${total.round()} kkal berada di atas target referensi. '
            'Tidak apa-apa—jadikan ini informasi dan dengarkan tubuhmu.',
    };

    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Image.asset(
                  mascot,
                  width: 92,
                  height: 105,
                  fit: BoxFit.contain,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.softMint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${total.round()} / $target kkal',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${(total / target * 100).round()}%',
                  style: const TextStyle(
                    color: AppColors.coral,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                color: AppColors.coral,
                backgroundColor: AppColors.coral.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _MacroValue(
                  label: 'Karbo',
                  value: provider.totalCarbohydrates,
                  color: AppColors.aqua,
                ),
                _MacroValue(
                  label: 'Protein',
                  value: provider.totalProtein,
                  color: AppColors.primaryMint,
                ),
                _MacroValue(
                  label: 'Lemak',
                  value: provider.totalFat,
                  color: AppColors.coral,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final item in [
                  (_NutritionStatus.hungry, 'Lapar'),
                  (_NutritionStatus.ideal, 'Kenyang Pas'),
                  (_NutritionStatus.full, 'Kekenyangan'),
                ])
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: status == item.$1
                            ? AppColors.coral.withValues(alpha: 0.12)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: status == item.$1
                              ? AppColors.coral
                              : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        item.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: status == item.$1
                              ? AppColors.coral
                              : AppColors.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroValue extends StatelessWidget {
  const _MacroValue({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '${value.round()} g',
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard({
    required this.product,
    required this.onCheck,
    required this.onAdd,
  });

  final NutritionProduct product;
  final VoidCallback onCheck;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onCheck,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (product.imageUrl != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Image.network(
                        product.imageUrl!,
                        width: 58,
                        height: 58,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.restaurant,
                          size: 44,
                          color: AppColors.primaryMint,
                        ),
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: CircleAvatar(
                        backgroundColor: AppColors.softMint,
                        child: Icon(
                          Icons.rice_bowl_outlined,
                          color: AppColors.primaryMint,
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          product.source == 'TKPI Indonesia'
                              ? 'Makanan lokal • TKPI Indonesia'
                              : '${product.brands.isEmpty ? 'Produk kemasan' : product.brands} • Open Food Facts',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _NutritionChip(
                    label: 'Energi',
                    value: formatNilaiDenganSatuan(product.energyKcal, 'kcal'),
                  ),
                  _NutritionChip(
                    label: 'Protein',
                    value: formatNilaiDenganSatuan(product.proteinG, 'g'),
                  ),
                  _NutritionChip(
                    label: 'Karbo',
                    value: formatNilaiDenganSatuan(product.carbohydratesG, 'g'),
                  ),
                  _NutritionChip(
                    label: 'Lemak',
                    value: formatNilaiDenganSatuan(product.fatG, 'g'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Ketuk kartu untuk cek gizi dan menyimpan riwayat.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Catat ke Jurnal'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryMint,
                    foregroundColor: AppColors.surface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NutritionCheckTile extends StatelessWidget {
  const _NutritionCheckTile({required this.check, this.onTap});

  final NutritionCheck check;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date =
        '${check.checkedAt.day.toString().padLeft(2, '0')}/'
        '${check.checkedAt.month.toString().padLeft(2, '0')} '
        '${check.checkedAt.hour.toString().padLeft(2, '0')}:'
        '${check.checkedAt.minute.toString().padLeft(2, '0')}';
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        leading: const CircleAvatar(
          backgroundColor: AppColors.softMint,
          child: Icon(Icons.fact_check_outlined, color: AppColors.primaryMint),
        ),
        title: Text(
          check.name,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${check.grams.round()} g • ${check.caloriesKcal.round()} kkal • $date',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
        trailing: onTap == null
            ? null
            : const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      ),
    );
  }
}

class _NutritionCheckHistoryDialog extends StatelessWidget {
  const _NutritionCheckHistoryDialog({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Semua Riwayat Cek Gizi'),
      content: SizedBox(
        width: double.maxFinite,
        child: Consumer<NutritionCheckProvider>(
          builder: (context, provider, _) {
            if (provider.checks.isEmpty) {
              return const Text('Belum ada riwayat pengecekan.');
            }
            return ListView.separated(
              shrinkWrap: true,
              itemCount: provider.checks.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final check = provider.checks[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    check.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${check.grams.round()} g • '
                    '${check.caloriesKcal.round()} kkal',
                  ),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => _NutritionCheckResultDialog(check: check),
                  ),
                  trailing: IconButton(
                    tooltip: 'Hapus riwayat',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Hapus riwayat?'),
                          content: Text(
                            'Riwayat pengecekan "${check.name}" akan dihapus.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, false),
                              child: const Text('Batal'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, true),
                              child: const Text('Hapus'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        await provider.remove(uid, check);
                      }
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Selesai'),
        ),
      ],
    );
  }
}

class _NutritionChip extends StatelessWidget {
  const _NutritionChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $value'),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _MealLogCard extends StatelessWidget {
  const _MealLogCard({
    required this.mealType,
    required this.logs,
    required this.onRemove,
  });

  final MealType mealType;
  final List<FoodLog> logs;
  final ValueChanged<FoodLog> onRemove;

  @override
  Widget build(BuildContext context) {
    final subtotal = logs.fold<double>(
      0,
      (sum, item) => sum + item.caloriesKcal,
    );
    return Card(
      elevation: 0,
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ExpansionTile(
        initiallyExpanded: logs.isNotEmpty,
        leading: Icon(_mealIcon(mealType), color: AppColors.primaryMint),
        title: Text(
          _mealLabel(mealType),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          '${subtotal.round()} kkal • ${logs.length} item',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        children: [
          if (logs.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Belum ada catatan di waktu makan ini.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            for (final log in logs)
              ListTile(
                dense: true,
                title: Text(log.name),
                subtitle: Text(
                  '${log.grams.round()} g • ${log.caloriesKcal.round()} kkal',
                ),
                trailing: IconButton(
                  tooltip: 'Hapus',
                  onPressed: () => onRemove(log),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

enum _NutritionStatus { hungry, ideal, full }

List<(String, double)> _portionOptions(NutritionProduct product) => [
  if (product.servingQuantityG != null) ('1 Sajian', product.servingQuantityG!),
  ('1 Piring', 250),
  ('1 Mangkok', 150),
  ('1 Gelas', 250),
  ('1 Sdm', 15),
  ('100 g', 100),
];

class _ManualFoodInput {
  const _ManualFoodInput({
    required this.name,
    this.source = 'Input manual',
    required this.grams,
    required this.calories,
    required this.carbohydrates,
    required this.protein,
    required this.fat,
    required this.mealType,
  });

  final String name;
  final String source;
  final double grams;
  final double calories;
  final double carbohydrates;
  final double protein;
  final double fat;
  final MealType mealType;
}

class _ManualFoodDialog extends StatefulWidget {
  const _ManualFoodDialog({this.product, this.onSearch});

  final NutritionProduct? product;
  final Future<List<NutritionProduct>> Function(String)? onSearch;

  @override
  State<_ManualFoodDialog> createState() => _ManualFoodDialogState();
}

class _ManualFoodDialogState extends State<_ManualFoodDialog> {
  NutritionProduct? _product;
  late final TextEditingController _name;
  late final TextEditingController _grams;
  late final TextEditingController _calories;
  final _carbs = TextEditingController(text: '0');
  final _protein = TextEditingController(text: '0');
  final _fat = TextEditingController(text: '0');
  MealType _mealType = _mealTypeNow();
  String? _error;
  String? _searchMessage;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    final product = _product;
    final grams = product?.servingQuantityG ?? 100;
    _name = TextEditingController(text: product?.name ?? '');
    _grams = TextEditingController(text: _formatNumber(grams));
    _calories = TextEditingController();
    if (product != null) _fillNutrition(grams);
  }

  String _formatNumber(double value) {
    return value == value.roundToDouble()
        ? value.round().toString()
        : value.toStringAsFixed(1);
  }

  void _fillNutrition(double grams) {
    final product = _product;
    if (product == null) return;
    final scale = grams / 100;
    _calories.text = _formatNumber((product.energyKcal ?? 0) * scale);
    _carbs.text = _formatNumber((product.carbohydratesG ?? 0) * scale);
    _protein.text = _formatNumber((product.proteinG ?? 0) * scale);
    _fat.text = _formatNumber((product.fatG ?? 0) * scale);
  }

  void _changeGrams(String value) {
    if (_product == null) return;
    final grams = double.tryParse(value.trim().replaceAll(',', '.'));
    if (grams == null || grams <= 0) return;
    setState(() => _fillNutrition(grams));
  }

  Future<void> _searchNutrition() async {
    final query = _name.text.trim();
    final onSearch = widget.onSearch;
    if (query.isEmpty || onSearch == null) {
      setState(() => _searchMessage = 'Masukkan nama makanan terlebih dahulu.');
      return;
    }

    setState(() {
      _isSearching = true;
      _searchMessage = null;
    });
    try {
      final products = await onSearch(query);
      if (!mounted) return;
      if (products.isEmpty) {
        setState(() => _searchMessage = 'Makanan belum ditemukan.');
        return;
      }
      final product = products.first;
      final grams = _parseNumber(_grams.text);
      setState(() {
        _product = product;
        _name.text = product.name;
        _fillNutrition(grams > 0 ? grams : product.servingQuantityG ?? 100);
        _searchMessage =
            'Data gizi ditemukan dari ${product.source}. '
            'Silakan periksa porsinya.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _searchMessage =
            'Data belum ditemukan. Coba nama lain atau isi manual.',
      );
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  double _parseNumber(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.')) ?? 0;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _grams,
      _calories,
      _carbs,
      _protein,
      _fat,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    final grams = _parseNumber(_grams.text);
    final calories = _parseNumber(_calories.text);
    final carbs = _parseNumber(_carbs.text);
    final protein = _parseNumber(_protein.text);
    final fat = _parseNumber(_fat.text);
    if (name.isEmpty ||
        grams <= 0 ||
        _calories.text.trim().isEmpty ||
        calories < 0) {
      setState(
        () => _error = 'Nama, gram, dan kalori harus diisi dengan benar.',
      );
      return;
    }
    Navigator.pop(
      context,
      _ManualFoodInput(
        name: name,
        source: _product?.source ?? 'Input manual',
        grams: grams,
        calories: calories,
        carbohydrates: carbs,
        protein: protein,
        fat: fat,
        mealType: _mealType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _product == null
            ? 'Input makanan manual'
            : 'Catat makanan dari hasil pencarian',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: InputDecoration(
                labelText: 'Nama makanan',
                errorText: _error,
              ),
            ),
            if (_product == null && widget.onSearch != null) ...[
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: _isSearching ? null : _searchNutrition,
                  icon: _isSearching
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search, size: 17),
                  label: const Text('Cari & Isi Gizi'),
                ),
              ),
            ],
            if (_product != null) ...[
              const SizedBox(height: 4),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Data gizi terisi otomatis dari sumber makanan. '
                  'Kamu masih bisa menyesuaikan porsinya.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  children: [
                    for (final option in _portionOptions(_product!))
                      ActionChip(
                        label: Text(option.$1),
                        onPressed: () {
                          _grams.text = _formatNumber(option.$2);
                          _changeGrams(_grams.text);
                        },
                      ),
                  ],
                ),
              ),
            ],
            TextField(
              controller: _grams,
              keyboardType: TextInputType.number,
              onChanged: _changeGrams,
              decoration: const InputDecoration(labelText: 'Berat (gram)'),
            ),
            TextField(
              controller: _calories,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total kalori (kkal)',
              ),
            ),
            TextField(
              controller: _carbs,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Karbohidrat (g)'),
            ),
            TextField(
              controller: _protein,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Protein (g)'),
            ),
            TextField(
              controller: _fat,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Lemak (g)'),
            ),
            if (_searchMessage != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _searchMessage!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            DropdownButtonFormField<MealType>(
              initialValue: _mealType,
              decoration: const InputDecoration(labelText: 'Waktu makan'),
              items: [
                for (final meal in MealType.values)
                  DropdownMenuItem(value: meal, child: Text(_mealLabel(meal))),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _mealType = value);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(_product == null ? 'Simpan' : 'Catat ke Jurnal'),
        ),
      ],
    );
  }
}

class _NutritionCheckResultDialog extends StatelessWidget {
  const _NutritionCheckResultDialog({required this.check});

  final NutritionCheck check;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Gizi ${check.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Untuk porsi ${check.grams.round()} g',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            'Sumber: ${check.source}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          Text(
            'Dicek: ${_formatCheckDate(check.checkedAt)}',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          _CheckValue(
            label: 'Kalori',
            value: '${check.caloriesKcal.round()} kkal',
          ),
          _CheckValue(
            label: 'Karbohidrat',
            value: '${check.carbohydratesG.round()} g',
          ),
          _CheckValue(label: 'Protein', value: '${check.proteinG.round()} g'),
          _CheckValue(label: 'Lemak', value: '${check.fatG.round()} g'),
          const SizedBox(height: 10),
          const Text(
            'Hasil ini hanya masuk riwayat pengecekan, bukan jurnal makan.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Selesai'),
        ),
      ],
    );
  }
}

class _CheckValue extends StatelessWidget {
  const _CheckValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

MealType _mealTypeNow() {
  final hour = DateTime.now().hour;
  if (hour < 11) return MealType.breakfast;
  if (hour < 15) return MealType.lunch;
  if (hour < 20) return MealType.dinner;
  return MealType.snack;
}

String _mealLabel(MealType meal) => switch (meal) {
  MealType.breakfast => 'Sarapan',
  MealType.lunch => 'Makan Siang',
  MealType.dinner => 'Makan Malam',
  MealType.snack => 'Camilan',
};

String _formatCheckDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/'
    '${value.year} ${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

IconData _mealIcon(MealType meal) => switch (meal) {
  MealType.breakfast => Icons.free_breakfast_outlined,
  MealType.lunch => Icons.wb_sunny_outlined,
  MealType.dinner => Icons.nightlight_outlined,
  MealType.snack => Icons.cookie_outlined,
};
