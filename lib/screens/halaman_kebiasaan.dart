import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/habit.dart';
import '../providers/habit_provider.dart';
import '../utils/app_colors.dart';
import '../utils/format_helper.dart';
import '../widgets/app_brand_header.dart';
import '../widgets/sehatku_drawer.dart';

class HalamanKebiasaan extends StatefulWidget {
  const HalamanKebiasaan({super.key});

  @override
  State<HalamanKebiasaan> createState() => _HalamanKebiasaanState();
}

class _HalamanKebiasaanState extends State<HalamanKebiasaan> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHabits());
  }

  Future<void> _loadHabits() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      await context.read<HabitProvider>().loadHabits(uid);
    } catch (error) {
      if (mounted) _showError('Gagal memuat target: $error');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showHabitForm([Habit? habit]) async {
    final result = await Navigator.pushNamed(
      context,
      '/habit-form',
      arguments: habit,
    );

    if (result is! Map<String, Object> || !mounted) return;
    final name = result['name'] as String;
    final target = result['target'] as double;
    final unit = result['unit'] as String;

    try {
      final provider = context.read<HabitProvider>();
      if (habit == null) {
        await provider.addHabit(name: name, target: target, unit: unit);
        if (mounted) _showError('Target "$name" berhasil ditambahkan.');
      } else {
        await provider.editHabit(
          Habit(
            id: habit.id,
            name: name,
            target: target,
            unit: unit,
            progress: habit.progress,
            progressDate: Habit.dateKey(),
          ),
        );
        if (mounted) _showError('Target "$name" berhasil diperbarui.');
      }
    } catch (error) {
      if (mounted) _showError('Gagal menyimpan target: $error');
    }
  }

  Future<void> _addProgress(Habit habit) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => ProgressDialog(habit: habit),
    );

    if (amount == null || !mounted || habit.id == null) return;
    try {
      await context.read<HabitProvider>().addProgress(habit.id!, amount);
    } catch (error) {
      if (mounted) _showError('Gagal memperbarui progres: $error');
    }
  }

  Future<void> _deleteHabit(Habit habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus target?'),
        content: Text('Target "${habit.name}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || habit.id == null) return;

    try {
      await context.read<HabitProvider>().removeHabit(habit.id!);
    } catch (error) {
      if (mounted) _showError('Gagal menghapus target: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HabitProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const AppBrandHeader(compact: true),
      ),
      drawer: const SehatkuDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: provider.isLoading ? null : () => _showHabitForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah target'),
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(HabitProvider provider) {
    if (provider.isLoading && provider.habits.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.error != null && provider.habits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Target kebiasaan gagal dimuat.'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _loadHabits,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (provider.habits.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadHabits,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 160),
            Icon(Icons.track_changes_outlined, size: 56),
            SizedBox(height: 16),
            Center(child: Text('Belum ada target kebiasaan.')),
            Center(child: Text('Tekan “Tambah target” untuk memulai.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHabits,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [for (final habit in provider.habits) _buildHabitCard(habit)],
      ),
    );
  }

  Widget _buildHabitCard(Habit habit) {
    final fraction = (habit.progress / habit.target).clamp(0.0, 1.0);
    final progressText = formatProgresTarget(
      habit.progress,
      habit.target,
      habit.unit,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    habit.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Ubah target',
                  onPressed: () => _showHabitForm(habit),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Hapus target',
                  onPressed: () => _deleteHabit(habit),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Text(progressText),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: fraction),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _addProgress(habit),
                icon: const Icon(Icons.add),
                label: const Text('Catat progres'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitDraft {
  const _HabitDraft({
    required this.name,
    required this.target,
    required this.unit,
  });

  final String name;
  final double target;
  final String unit;
}

class HabitFormDialog extends StatefulWidget {
  const HabitFormDialog({super.key, this.habit});

  final Habit? habit;

  @override
  State<HabitFormDialog> createState() => _HabitFormDialogState();
}

class _HabitFormDialogState extends State<HabitFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.habit?.name ?? '');
    _targetController = TextEditingController(
      text: widget.habit?.target.toString() ?? '',
    );
    _unitController = TextEditingController(text: widget.habit?.unit ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _HabitDraft(
        name: _nameController.text.trim(),
        target: double.parse(
          _targetController.text.trim().replaceAll(',', '.'),
        ),
        unit: _unitController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.habit == null ? 'Tambah target' : 'Ubah target'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nama kebiasaan'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama kebiasaan wajib diisi.'
                  : null,
            ),
            TextFormField(
              controller: _targetController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Target harian'),
              validator: (value) {
                final target = double.tryParse(
                  (value ?? '').trim().replaceAll(',', '.'),
                );
                return target == null || target <= 0
                    ? 'Masukkan target lebih besar dari 0.'
                    : null;
              },
            ),
            TextFormField(
              controller: _unitController,
              decoration: const InputDecoration(
                labelText: 'Satuan (mis. gelas, ml, menit)',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Satuan wajib diisi.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

class ProgressDialog extends StatefulWidget {
  const ProgressDialog({super.key, required this.habit});

  final Habit habit;

  @override
  State<ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<ProgressDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      double.parse(_controller.text.trim().replaceAll(',', '.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Tambah progres: ${widget.habit.name}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Jumlah (${widget.habit.unit})',
          ),
          validator: (value) {
            final parsed = double.tryParse(
              (value ?? '').trim().replaceAll(',', '.'),
            );
            return parsed == null || parsed <= 0
                ? 'Masukkan jumlah lebih besar dari 0.'
                : null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _add, child: const Text('Tambah')),
      ],
    );
  }
}
