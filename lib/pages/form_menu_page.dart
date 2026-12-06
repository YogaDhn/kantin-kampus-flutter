import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../models/kategori_model.dart';
import '../models/menu_model.dart';
import '../theme/app_theme.dart';
import '../widgets/state_feedback_card.dart';
import 'kategori_page.dart';

class FormMenuPage extends StatefulWidget {
  final MenuModel? menu;

  const FormMenuPage({
    super.key,
    this.menu,
  });

  @override
  State<FormMenuPage> createState() => _FormMenuPageState();
}

class _FormMenuPageState extends State<FormMenuPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _hargaController;

  bool _isLoadingKategori = true;
  bool _isSaving = false;
  String? _errorMessage;
  List<KategoriModel> _categories = const [];
  int? _selectedKategoriId;
  late bool _isTersedia;

  bool get _isEdit => widget.menu != null;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.menu?.nama ?? '');
    _hargaController = TextEditingController(
      text: widget.menu != null ? widget.menu!.harga.toString() : '',
    );
    _selectedKategoriId = widget.menu?.kategoriId;
    _isTersedia = widget.menu?.isTersedia ?? true;
    _loadKategori();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaController.dispose();
    super.dispose();
  }

  Future<void> _loadKategori() async {
    if (!mounted) return;
    setState(() {
      _isLoadingKategori = true;
      _errorMessage = null;
    });

    try {
      final db = await DbHelper.instance.database;
      final rows = await db.query('kategori', orderBy: 'nama ASC');
      final categories = rows.map(KategoriModel.fromMap).toList();

      int? validSelectedId = _selectedKategoriId;
      if (validSelectedId != null &&
          !categories.any((item) => item.id == validSelectedId)) {
        validSelectedId = null;
      }

      if (!mounted) return;
      setState(() {
        _categories = categories;
        _selectedKategoriId = validSelectedId;
        _isLoadingKategori = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Pilihan kategori gagal dimuat dari database.';
        _isLoadingKategori = false;
      });
    }
  }

  Future<void> _openKategoriPage() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const KategoriPage(),
      ),
    );
    if (mounted) {
      await _loadKategori();
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final kategoriId = _selectedKategoriId;
    if (kategoriId == null) return;

    final nama = _namaController.text.trim();
    final harga = int.parse(_hargaController.text.trim());

    setState(() {
      _isSaving = true;
    });

    try {
      final db = await DbHelper.instance.database;
      final payload = MenuModel(
        id: widget.menu?.id,
        nama: nama,
        harga: harga,
        kategoriId: kategoriId,
        isTersedia: _isTersedia,
      );

      if (_isEdit) {
        await db.update(
          'menu',
          payload.toMap(),
          where: 'id = ?',
          whereArgs: [widget.menu!.id],
        );
      } else {
        await db.insert('menu', payload.toMap());
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal menyimpan data menu. Coba lagi.'),
            backgroundColor: AppColors.error,
          ),
        );
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      filled: true,
      fillColor: AppColors.surfaceCard,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.primaryDeep, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Menu' : 'Tambah Menu'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoadingKategori) {
      return const AppLoadingView(
        message: 'Memuat pilihan kategori menu...',
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: AppErrorView(
            title: 'Gagal Memuat Form Menu',
            message: _errorMessage!,
            onRetry: _loadKategori,
          ),
        ),
      );
    }

    if (_categories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: AppEmptyView(
            icon: Icons.category_rounded,
            title: 'Kategori Belum Tersedia',
            message:
                'Tambahkan minimal satu kategori terlebih dahulu sebelum membuat menu baru.',
            actionLabel: 'Kelola Kategori',
            onAction: _openKategoriPage,
          ),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _namaController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: _fieldDecoration(
                      label: 'Nama Menu',
                      hint: 'Contoh: Nasi Goreng Kampus',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama menu tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _hargaController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: AppTheme.tabular(textTheme.bodyLarge),
                    decoration: _fieldDecoration(
                      label: 'Harga',
                      hint: 'Contoh: 15000',
                      prefixText: 'Rp ',
                    ),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return 'Harga menu wajib diisi';
                      }
                      final parsed = int.tryParse(trimmed);
                      if (parsed == null || parsed <= 0) {
                        return 'Harga harus berupa angka valid lebih dari 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedKategoriId,
                    decoration: _fieldDecoration(
                      label: 'Kategori',
                      hint: 'Pilih kategori menu',
                    ),
                    dropdownColor: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    items: _categories
                        .where((item) => item.id != null)
                        .map(
                          (kategori) => DropdownMenuItem<int>(
                            value: kategori.id,
                            child: Text(kategori.nama),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedKategoriId = value;
                      });
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Kategori wajib dipilih';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _AvailabilityToggleCard(
                    isTersedia: _isTersedia,
                    onChanged: (value) {
                      setState(() {
                        _isTersedia = value;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _submit,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.onPrimary,
                      ),
                    )
                  : Text(_isEdit ? 'Simpan Perubahan' : 'Simpan Menu'),
            ),
          ),
        ),
      ],
    );
  }
}

class _AvailabilityToggleCard extends StatelessWidget {
  final bool isTersedia;
  final ValueChanged<bool> onChanged;

  const _AvailabilityToggleCard({
    required this.isTersedia,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusLabel = isTersedia ? 'Tersedia' : 'Habis';
    final statusBg = isTersedia ? AppColors.primarySoft : AppColors.errorSoft;
    final statusFg = isTersedia ? AppColors.primaryDeep : AppColors.error;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: SwitchListTile(
        value: isTersedia,
        onChanged: onChanged,
        activeThumbColor: AppColors.onPrimary,
        activeTrackColor: AppColors.primaryDeep,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Status Ketersediaan',
                style: textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(
                statusLabel,
                style: textTheme.labelMedium?.copyWith(
                  color: statusFg,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            isTersedia
                ? 'Menu ditampilkan dan bisa dipesan di kasir.'
                : 'Menu ditandai habis dan tidak bisa dipesan sementara.',
            style: textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}
