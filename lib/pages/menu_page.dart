import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../models/kategori_model.dart';
import '../models/menu_model.dart';
import '../theme/app_theme.dart';
import '../widgets/format_helper.dart';
import '../widgets/state_feedback_card.dart';
import 'form_menu_page.dart';
import 'kategori_page.dart';

class _MenuItemView {
  final MenuModel menu;
  final String namaKategori;

  const _MenuItemView({
    required this.menu,
    required this.namaKategori,
  });
}

class MenuPage extends StatefulWidget {
  final VoidCallback? onBackToDashboard;

  const MenuPage({
    super.key,
    this.onBackToDashboard,
  });

  @override
  State<MenuPage> createState() => MenuPageState();
}

class MenuPageState extends State<MenuPage> {
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  List<KategoriModel> _categories = const [];
  List<_MenuItemView> _allMenus = const [];
  int? _selectedKategoriId;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> reload() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = await DbHelper.instance.database;
      final kategoriRows = await db.query('kategori', orderBy: 'nama ASC');
      final menuRows = await db.rawQuery('''
        SELECT
          m.id,
          m.nama,
          m.harga,
          m.kategori_id,
          m.is_tersedia,
          k.nama AS nama_kategori
        FROM menu m
        INNER JOIN kategori k ON m.kategori_id = k.id
        ORDER BY m.is_tersedia DESC, m.nama ASC
      ''');

      final categories = kategoriRows.map(KategoriModel.fromMap).toList();
      final menus = menuRows
          .map(
            (row) => _MenuItemView(
              menu: MenuModel.fromMap(row),
              namaKategori: row['nama_kategori'] as String? ?? '',
            ),
          )
          .toList();

      int? validKategoriFilter = _selectedKategoriId;
      if (validKategoriFilter != null &&
          !categories.any((item) => item.id == validKategoriFilter)) {
        validKategoriFilter = null;
      }

      if (!mounted) return;
      setState(() {
        _categories = categories;
        _allMenus = menus;
        _selectedKategoriId = validKategoriFilter;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Daftar menu dan kategori gagal dibaca dari database.';
        _isLoading = false;
      });
    }
  }

  List<_MenuItemView> get _filteredMenus {
    final query = _searchQuery.trim().toLowerCase();
    return _allMenus.where((item) {
      final matchesCategory = _selectedKategoriId == null ||
          item.menu.kategoriId == _selectedKategoriId;
      final matchesQuery =
          query.isEmpty || item.menu.nama.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.navBarBg,
        ),
      );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedKategoriId = null;
    });
  }

  Future<void> _openKategoriPage() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const KategoriPage(),
      ),
    );
    if (mounted) {
      await reload();
    }
  }

  Future<void> _openFormMenu({MenuModel? menu}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FormMenuPage(menu: menu),
      ),
    );

    if (saved == true && mounted) {
      _showSnackBar(
        menu == null
            ? 'Menu baru berhasil ditambahkan.'
            : 'Perubahan menu "${menu.nama}" berhasil disimpan.',
      );
      await reload();
    }
  }

  Future<void> _toggleAvailability(_MenuItemView item, bool nextValue) async {
    final id = item.menu.id;
    if (id == null) return;

    try {
      final db = await DbHelper.instance.database;
      await db.update(
        'menu',
        {'is_tersedia': nextValue ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );
      await reload();
      _showSnackBar(
        nextValue
            ? '"${item.menu.nama}" ditandai tersedia.'
            : '"${item.menu.nama}" ditandai habis.',
      );
    } catch (e) {
      _showSnackBar(
        'Gagal memperbarui status ketersediaan menu.',
        isError: true,
      );
    }
  }

  Future<void> _confirmAndDeleteMenu(_MenuItemView item) async {
    final id = item.menu.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        title: const Text('Hapus Menu?'),
        content: Text(
          'Menu "${item.menu.nama}" akan dihapus permanen dari daftar menu kantin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.textPrimary,
            ),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onPrimary,
              minimumSize: const Size(48, 48),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final canDelete = await DbHelper.instance.canDeleteMenu(id);
      if (!mounted) return;

      if (!canDelete) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: AppColors.background,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            title: const Text('Menu Tidak Bisa Dihapus'),
            content: Text(
              'Menu "${item.menu.nama}" sudah pernah dipakai pada detail pesanan. Jika tidak dijual lagi, nonaktifkan statusnya menjadi Habis.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
        return;
      }

      final db = await DbHelper.instance.database;
      await db.delete(
        'menu',
        where: 'id = ?',
        whereArgs: [id],
      );
      _showSnackBar('Menu "${item.menu.nama}" berhasil dihapus.');
      await reload();
    } catch (e) {
      _showSnackBar(
        'Gagal menghapus menu dari database.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final filtered = _filteredMenus;
    final availableCount =
        _allMenus.where((item) => item.menu.isTersedia).length;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.primaryDeep,
        backgroundColor: AppColors.background,
        onRefresh: reload,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.bottomNavClearance,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildHeader(textTheme, availableCount),
                  const SizedBox(height: AppSpacing.md),
                  _buildActionBar(),
                  const SizedBox(height: AppSpacing.md),
                  if (_isLoading)
                    const AppLoadingView(
                      message: 'Memuat daftar menu dan kategori...',
                    )
                  else if (_errorMessage != null)
                    AppErrorView(
                      title: 'Gagal Memuat Menu',
                      message: _errorMessage!,
                      onRetry: reload,
                    )
                  else if (_allMenus.isEmpty)
                    AppEmptyView(
                      icon: Icons.restaurant_menu_rounded,
                      title: 'Belum Ada Menu',
                      message:
                          'Tambahkan menu makanan, minuman, atau snack agar dapat dijual di halaman kasir.',
                      actionLabel: 'Tambah Menu',
                      onAction: () => _openFormMenu(),
                    )
                  else ...[
                    _buildSearchAndFilter(textTheme),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Menampilkan ${filtered.length} dari ${_allMenus.length} menu',
                      style: AppTheme.tabular(textTheme.bodyMedium),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (filtered.isEmpty)
                      AppEmptyView(
                        icon: Icons.search_off_rounded,
                        title: 'Menu Tidak Ditemukan',
                        message:
                            'Tidak ada menu yang cocok dengan kata kunci atau kategori yang dipilih.',
                        actionLabel: 'Reset Filter',
                        onAction: _resetFilters,
                      )
                    else
                      for (var i = 0; i < filtered.length; i++) ...[
                        _MenuCard(
                          item: filtered[i],
                          onToggleAvailability: (nextValue) =>
                              _toggleAvailability(filtered[i], nextValue),
                          onEdit: () => _openFormMenu(menu: filtered[i].menu),
                          onDelete: () => _confirmAndDeleteMenu(filtered[i]),
                        ),
                        if (i < filtered.length - 1)
                          const SizedBox(height: AppSpacing.sm),
                      ],
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme, int availableCount) {
    final subtitle = _isLoading
        ? 'Pengelolaan menu dan kategori kantin'
        : '${_allMenus.length} menu terdaftar, $availableCount tersedia';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Daftar Menu', style: textTheme.headlineLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: AppTheme.tabular(textTheme.bodyMedium),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Muat ulang daftar menu',
          child: Material(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: InkWell(
              onTap: reload,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.refresh_rounded,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final addButton = ElevatedButton.icon(
          onPressed: () => _openFormMenu(),
          icon: const Icon(Icons.add_rounded, size: 22),
          label: const Text('Tambah Menu'),
        );

        final categoryButton = OutlinedButton.icon(
          onPressed: _openKategoriPage,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          icon: const Icon(Icons.category_outlined, size: 20),
          label: const Text('Kategori'),
        );

        if (constraints.maxWidth < 330) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              addButton,
              const SizedBox(height: AppSpacing.sm),
              categoryButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(flex: 3, child: addButton),
            const SizedBox(width: AppSpacing.sm),
            Expanded(flex: 2, child: categoryButton),
          ],
        );
      },
    );
  }

  Widget _buildSearchAndFilter(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Cari nama menu...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.textSecondary,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                    tooltip: 'Hapus pencarian',
                    icon: const Icon(Icons.close_rounded),
                  )
                : null,
            filled: true,
            fillColor: AppColors.surfaceCard,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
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
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChipButton(
                label: 'Semua',
                isSelected: _selectedKategoriId == null,
                onTap: () {
                  setState(() {
                    _selectedKategoriId = null;
                  });
                },
              ),
              for (final kategori in _categories)
                if (kategori.id != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _FilterChipButton(
                    label: kategori.nama,
                    isSelected: _selectedKategoriId == kategori.id,
                    onTap: () {
                      setState(() {
                        _selectedKategoriId = kategori.id;
                      });
                    },
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bgColor = isSelected ? AppColors.navBarBg : AppColors.surfaceCard;
    final fgColor = isSelected ? AppColors.background : AppColors.textPrimary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Filter kategori $label',
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: isSelected ? AppColors.navBarBg : AppColors.border,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: fgColor,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final _MenuItemView item;
  final ValueChanged<bool> onToggleAvailability;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MenuCard({
    required this.item,
    required this.onToggleAvailability,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final menu = item.menu;
    final tersedia = menu.isTersedia;

    final cardColor =
        tersedia ? AppColors.surfaceCard : AppColors.surfaceCardMuted;
    final badgeBg = tersedia ? AppColors.primarySoft : AppColors.errorSoft;
    final badgeFg = tersedia ? AppColors.primaryDeep : AppColors.error;
    final badgeIcon = tersedia
        ? Icons.check_circle_outline_rounded
        : Icons.remove_circle_outline_rounded;
    final badgeLabel = tersedia ? 'Tersedia' : 'Habis';

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        menu.nama,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          const Icon(
                            Icons.sell_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.namaKategori,
                              style: textTheme.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(badgeIcon, size: 15, color: badgeFg),
                      const SizedBox(width: 4),
                      Text(
                        badgeLabel,
                        style: textTheme.labelMedium?.copyWith(
                          color: badgeFg,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Padding(
            padding: EdgeInsets.only(right: AppSpacing.sm),
            child: Divider(height: 1),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    FormatHelper.rupiah(menu.harga),
                    style: AppTheme.tabular(
                      textTheme.titleLarge?.copyWith(
                        color: tersedia
                            ? AppColors.primaryDeep
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              Semantics(
                label: 'Ubah status tersedia untuk ${menu.nama}',
                toggled: tersedia,
                child: SizedBox(
                  height: 48,
                  child: Switch(
                    value: tersedia,
                    onChanged: onToggleAvailability,
                    activeThumbColor: AppColors.onPrimary,
                    activeTrackColor: AppColors.primaryDeep,
                  ),
                ),
              ),
              IconButton(
                onPressed: onEdit,
                tooltip: 'Ubah ${menu.nama}',
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Hapus ${menu.nama}',
                color: AppColors.error,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
