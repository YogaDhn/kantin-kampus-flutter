import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../models/kategori_model.dart';
import '../theme/app_theme.dart';
import '../widgets/state_feedback_card.dart';

class _KategoriItemData {
  final KategoriModel kategori;
  final int jumlahMenu;

  const _KategoriItemData({
    required this.kategori,
    required this.jumlahMenu,
  });
}

class KategoriPage extends StatefulWidget {
  const KategoriPage({super.key});

  @override
  State<KategoriPage> createState() => _KategoriPageState();
}

class _KategoriPageState extends State<KategoriPage> {
  bool _isLoading = true;
  String? _errorMessage;
  List<_KategoriItemData> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadKategori();
  }

  Future<void> _loadKategori() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await DbHelper.instance.database;
      final rows = await db.rawQuery('''
        SELECT
          k.id AS id,
          k.nama AS nama,
          COUNT(m.id) AS jumlah_menu
        FROM kategori k
        LEFT JOIN menu m ON m.kategori_id = k.id
        GROUP BY k.id, k.nama
        ORDER BY k.nama ASC, k.id ASC
      ''');

      final items = rows
          .map(
            (row) => _KategoriItemData(
              kategori: KategoriModel.fromMap(row),
              jumlahMenu: (row['jumlah_menu'] as num? ?? 0).toInt(),
            ),
          )
          .toList();

      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Data kategori gagal dibaca dari database lokal.';
        _isLoading = false;
      });
    }
  }

  Future<void> _showKategoriForm({KategoriModel? initial}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _KategoriFormDialog(
        initial: initial,
        existingItems: _items,
      ),
    );

    if (saved == true && mounted) {
      _showSnackBar(
        initial == null
            ? 'Kategori baru berhasil ditambahkan.'
            : 'Kategori berhasil diperbarui.',
      );
      await _loadKategori();
    }
  }

  Future<void> _confirmDelete(_KategoriItemData item) async {
    final kategori = item.kategori;
    final kategoriId = kategori.id;
    if (kategoriId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.border),
          ),
          title: Text('Hapus Kategori?', style: textTheme.headlineMedium),
          content: Text(
            'Kategori "${kategori.nama}" akan dihapus dari daftar kategori kantin.',
            style: textTheme.bodyLarge,
          ),
          actionsPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.textSecondary,
              ),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(100, 48),
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onPrimary,
                textStyle: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      // Periksa keterkaitan dengan tabel menu sebelum menghapus agar FK tidak dilanggar.
      final canDelete = await DbHelper.instance.canDeleteKategori(kategoriId);
      if (!mounted) return;

      if (!canDelete) {
        await _showBlockedDeleteDialog(
          title: 'Kategori Tidak Dapat Dihapus',
          message:
              'Kategori "${kategori.nama}" masih dipakai oleh ${item.jumlahMenu} menu. Ubah kategori menu terkait atau hapus menu tersebut terlebih dahulu.',
        );
        return;
      }

      final db = await DbHelper.instance.database;
      await db.delete(
        'kategori',
        where: 'id = ?',
        whereArgs: [kategoriId],
      );

      if (!mounted) return;
      _showSnackBar('Kategori "${kategori.nama}" berhasil dihapus.');
      await _loadKategori();
    } catch (_) {
      if (!mounted) return;
      _showSnackBar(
        'Gagal menghapus kategori "${kategori.nama}".',
        isError: true,
      );
    }
  }

  Future<void> _showBlockedDeleteDialog({
    required String title,
    required String message,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final textTheme = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.border),
          ),
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.error,
            size: 36,
          ),
          title: Text(title, style: textTheme.headlineMedium),
          content: Text(message, style: textTheme.bodyLarge),
          actionsPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(120, 48),
                backgroundColor: AppColors.navBarBg,
                foregroundColor: AppColors.background,
                textStyle: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.navBarBg,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  IconData _iconForKategori(String nama) {
    final lower = nama.toLowerCase();
    if (lower.contains('minum') ||
        lower.contains('kopi') ||
        lower.contains('teh')) {
      return Icons.local_cafe_rounded;
    }
    if (lower.contains('snack') ||
        lower.contains('cemil') ||
        lower.contains('kue')) {
      return Icons.bakery_dining_rounded;
    }
    if (lower.contains('makan') || lower.contains('nasi')) {
      return Icons.restaurant_rounded;
    }
    return Icons.category_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kategori'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang kategori',
            onPressed: _loadKategori,
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryDeep,
          backgroundColor: AppColors.background,
          onRefresh: _loadKategori,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.md),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildTopSection(textTheme),
                    const SizedBox(height: AppSpacing.lg),
                    if (_isLoading)
                      const AppLoadingView(
                        message: 'Memuat daftar kategori menu...',
                      )
                    else if (_errorMessage != null)
                      AppErrorView(
                        title: 'Gagal Memuat Kategori',
                        message: _errorMessage!,
                        onRetry: _loadKategori,
                      )
                    else if (_items.isEmpty)
                      AppEmptyView(
                        icon: Icons.category_rounded,
                        title: 'Belum Ada Kategori',
                        message:
                            'Tambahkan kategori seperti Makanan, Minuman, atau Snack untuk mengelompokkan menu kantin.',
                        actionLabel: 'Tambah Kategori',
                        onAction: () => _showKategoriForm(),
                      )
                    else
                      _buildKategoriList(textTheme),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopSection(TextTheme textTheme) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pengelompokan Menu Kantin',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kategori membantu kasir mencari menu lebih cepat saat transaksi.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          ElevatedButton.icon(
            onPressed: () => _showKategoriForm(),
            icon: const Icon(Icons.add_rounded, size: 22),
            label: const Text('Tambah Kategori'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDeep,
              foregroundColor: AppColors.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKategoriList(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daftar Kategori (${_items.length})',
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < _items.length; i++) ...[
          _KategoriCard(
            item: _items[i],
            icon: _iconForKategori(_items[i].kategori.nama),
            onEdit: () => _showKategoriForm(initial: _items[i].kategori),
            onDelete: () => _confirmDelete(_items[i]),
          ),
          if (i < _items.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _KategoriCard extends StatelessWidget {
  final _KategoriItemData item;
  final IconData icon;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _KategoriCard({
    required this.item,
    required this.icon,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nama = item.kategori.nama;
    final menuLabel = item.jumlahMenu == 0
        ? 'Belum ada menu'
        : '${item.jumlahMenu} menu terdaftar';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 22,
              color: AppColors.primaryDeep,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nama,
                  style: textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  menuLabel,
                  style: AppTheme.tabular(textTheme.bodyMedium),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            button: true,
            label: 'Ubah kategori $nama',
            child: IconButton(
              onPressed: onEdit,
              tooltip: 'Ubah kategori',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.background,
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
              icon: const Icon(Icons.edit_outlined, size: 20),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            button: true,
            label: 'Hapus kategori $nama',
            child: IconButton(
              onPressed: onDelete,
              tooltip: 'Hapus kategori',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: AppColors.errorSoft,
                foregroundColor: AppColors.error,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  side: BorderSide(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _KategoriFormDialog extends StatefulWidget {
  final KategoriModel? initial;
  final List<_KategoriItemData> existingItems;

  const _KategoriFormDialog({
    required this.initial,
    required this.existingItems,
  });

  @override
  State<_KategoriFormDialog> createState() => _KategoriFormDialogState();
}

class _KategoriFormDialogState extends State<_KategoriFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  bool _isSaving = false;
  bool _isClosing = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial?.nama ?? '');
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _closeDialog(bool result) {
    if (_isClosing) return;
    _isClosing = true;

    _focusNode.unfocus();
    FocusScope.of(context).unfocus();

    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  Future<void> _submit() async {
    if (_isSaving || _isClosing) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    final trimmedName = _controller.text.trim();
    try {
      final db = await DbHelper.instance.database;
      final initial = widget.initial;
      if (initial == null) {
        await db.insert(
          'kategori',
          KategoriModel(nama: trimmedName).toMap(),
        );
      } else {
        await db.update(
          'kategori',
          initial.copyWith(nama: trimmedName).toMap(),
          where: 'id = ?',
          whereArgs: [initial.id],
        );
      }

      if (!mounted) return;
      _closeDialog(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _submitError = 'Gagal menyimpan kategori ke database.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isEdit = widget.initial != null;

    return PopScope(
      canPop: !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _isClosing = true;
          _focusNode.unfocus();
        }
      },
      child: AlertDialog(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border),
        ),
        titlePadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                isEdit ? 'Ubah Kategori' : 'Tambah Kategori Baru',
                style: textTheme.headlineMedium,
              ),
            ),
            IconButton(
              onPressed: _isSaving ? null : () => _closeDialog(false),
              tooltip: 'Tutup',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.textSecondary,
              ),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _controller,
                  focusNode: _focusNode,
                  autofocus: true,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Nama Kategori',
                    hintText: 'Contoh: Makanan Berat',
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
                      borderSide: const BorderSide(
                        color: AppColors.primaryDeep,
                        width: 2,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 1.5,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: const BorderSide(
                        color: AppColors.error,
                        width: 2,
                      ),
                    ),
                  ),
                  validator: (value) {
                    final trimmed = value?.trim() ?? '';
                    if (trimmed.isEmpty) {
                      return 'Nama kategori tidak boleh kosong.';
                    }
                    final duplicate = widget.existingItems.any(
                      (item) =>
                          item.kategori.id != widget.initial?.id &&
                          item.kategori.nama.toLowerCase() ==
                              trimmed.toLowerCase(),
                    );
                    if (duplicate) {
                      return 'Kategori "$trimmed" sudah terdaftar.';
                    }
                    return null;
                  },
                ),
                if (_submitError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.errorSoft,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _submitError!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => _closeDialog(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.textSecondary,
            ),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(112, 48),
              backgroundColor: AppColors.primaryDeep,
              foregroundColor: AppColors.onPrimary,
              textStyle: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(_isSaving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      ),
    );
  }
}
