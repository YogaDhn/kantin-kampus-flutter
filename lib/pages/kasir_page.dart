import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../models/kategori_model.dart';
import '../models/menu_model.dart';
import '../theme/app_theme.dart';
import '../widgets/format_helper.dart';
import '../widgets/state_feedback_card.dart';
import 'pembayaran_page.dart';

class KasirPage extends StatefulWidget {
  final VoidCallback? onBackToDashboard;
  final VoidCallback? onOrderCompleted;

  const KasirPage({
    super.key,
    this.onBackToDashboard,
    this.onOrderCompleted,
  });

  @override
  State<KasirPage> createState() => KasirPageState();
}

class KasirPageState extends State<KasirPage> {
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  List<KategoriModel> _categories = const [];
  List<MenuModel> _menus = const [];
  Map<int, String> _categoryNames = const {};

  int? _selectedCategoryId;
  String _searchQuery = '';
  final Map<int, int> _cart = {};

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
      final categoryRows = await db.query('kategori', orderBy: 'nama ASC');
      final menuRows = await db.query(
        'menu',
        orderBy: 'is_tersedia DESC, nama ASC',
      );

      final categories = categoryRows.map(KategoriModel.fromMap).toList();
      final menus = menuRows.map(MenuModel.fromMap).toList();
      final categoryNames = <int, String>{
        for (final cat in categories)
          if (cat.id != null) cat.id!: cat.nama,
      };

      // Drop cart items whose menu was removed or marked unavailable.
      final availableMenuIds = <int>{
        for (final menu in menus)
          if (menu.id != null && menu.isTersedia) menu.id!,
      };
      _cart.removeWhere((menuId, _) => !availableMenuIds.contains(menuId));

      if (!mounted) return;
      setState(() {
        _categories = categories;
        _menus = menus;
        _categoryNames = categoryNames;
        if (_selectedCategoryId != null &&
            !categoryNames.containsKey(_selectedCategoryId)) {
          _selectedCategoryId = null;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Daftar menu gagal dimuat dari database lokal.';
        _isLoading = false;
      });
    }
  }

  List<MenuModel> get _filteredMenus {
    final query = _searchQuery.trim().toLowerCase();
    return _menus.where((menu) {
      if (_selectedCategoryId != null &&
          menu.kategoriId != _selectedCategoryId) {
        return false;
      }
      if (query.isNotEmpty && !menu.nama.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();
  }

  List<PembayaranItem> get _selectedItems {
    final menuById = <int, MenuModel>{
      for (final menu in _menus)
        if (menu.id != null) menu.id!: menu,
    };

    final items = <PembayaranItem>[];
    for (final entry in _cart.entries) {
      final menu = menuById[entry.key];
      if (menu != null && menu.isTersedia && entry.value > 0) {
        items.add(PembayaranItem(menu: menu, jumlah: entry.value));
      }
    }
    return items;
  }

  int get _totalItems =>
      _selectedItems.fold<int>(0, (sum, item) => sum + item.jumlah);

  int get _totalHarga =>
      _selectedItems.fold<int>(0, (sum, item) => sum + item.subtotal);

  void _incrementMenu(MenuModel menu) {
    final id = menu.id;
    if (id == null || !menu.isTersedia) return;
    setState(() {
      _cart[id] = (_cart[id] ?? 0) + 1;
    });
  }

  void _decrementMenu(MenuModel menu) {
    final id = menu.id;
    if (id == null) return;
    final current = _cart[id] ?? 0;
    if (current <= 0) return;

    setState(() {
      if (current == 1) {
        _cart.remove(id);
      } else {
        _cart[id] = current - 1;
      }
    });
  }

  void _clearCart() {
    if (_cart.isEmpty) return;
    setState(() {
      _cart.clear();
    });
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategoryId = null;
    });
  }

  Future<void> _goToPembayaran() async {
    final items = _selectedItems;
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu menu yang tersedia terlebih dahulu.'),
        ),
      );
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PembayaranPage(items: items),
      ),
    );

    if (saved == true && mounted) {
      setState(() {
        _cart.clear();
      });
      await reload();
      widget.onOrderCompleted?.call();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi berhasil disimpan. Keranjang sudah dikosongkan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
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
                      AppSpacing.md,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _buildHeader(textTheme),
                        const SizedBox(height: AppSpacing.md),
                        if (_isLoading)
                          const AppLoadingView(
                            message: 'Memuat daftar menu kantin...',
                          )
                        else if (_errorMessage != null)
                          AppErrorView(
                            title: 'Gagal Memuat Menu',
                            message: _errorMessage!,
                            onRetry: reload,
                          )
                        else if (_menus.isEmpty)
                          AppEmptyView(
                            icon: Icons.restaurant_menu_rounded,
                            title: 'Belum Ada Menu Tersedia',
                            message:
                                'Tambahkan data menu kantin terlebih dahulu agar kasir dapat mencatat pesanan.',
                            actionLabel: widget.onBackToDashboard != null
                                ? 'Kembali ke Dashboard'
                                : 'Muat Ulang',
                            onAction: widget.onBackToDashboard ?? reload,
                          )
                        else ...[
                          _buildSearchAndCategoryFilters(textTheme),
                          const SizedBox(height: AppSpacing.md),
                          _buildMenuList(textTheme),
                        ],
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!_isLoading && _errorMessage == null && _menus.isNotEmpty)
            _buildCartSummaryBar(textTheme),
        ],
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    final availableCount = _menus.where((m) => m.isTersedia).length;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kasir Kantin', style: textTheme.headlineLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                _menus.isEmpty
                    ? 'Pencatatan pesanan dan pembayaran tunai'
                    : '$availableCount dari ${_menus.length} menu siap dipesan',
                style: AppTheme.tabular(textTheme.bodyMedium),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Muat ulang daftar menu kasir',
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

  Widget _buildSearchAndCategoryFilters(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
          },
          decoration: InputDecoration(
            labelText: 'Cari Menu',
            hintText: 'Ketik nama makanan atau minuman...',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.textSecondary,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                      });
                    },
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
              _CategoryFilterChip(
                label: 'Semua',
                isSelected: _selectedCategoryId == null,
                onTap: () {
                  setState(() {
                    _selectedCategoryId = null;
                  });
                },
              ),
              for (final category in _categories)
                if (category.id != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  _CategoryFilterChip(
                    label: category.nama,
                    isSelected: _selectedCategoryId == category.id,
                    onTap: () {
                      setState(() {
                        _selectedCategoryId = category.id;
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

  Widget _buildMenuList(TextTheme textTheme) {
    final filtered = _filteredMenus;

    if (filtered.isEmpty) {
      return AppEmptyView(
        icon: Icons.search_off_rounded,
        title: 'Menu Tidak Ditemukan',
        message: _searchQuery.trim().isNotEmpty
            ? 'Tidak ada menu yang cocok dengan "${_searchQuery.trim()}".'
            : 'Belum ada menu pada kategori yang dipilih.',
        actionLabel: 'Reset Pencarian',
        onAction: _resetFilters,
      );
    }

    return Column(
      children: [
        for (var i = 0; i < filtered.length; i++) ...[
          _MenuOrderCard(
            menu: filtered[i],
            categoryName:
                _categoryNames[filtered[i].kategoriId] ?? 'Kategori Lain',
            quantity: _cart[filtered[i].id] ?? 0,
            onIncrement: () => _incrementMenu(filtered[i]),
            onDecrement: () => _decrementMenu(filtered[i]),
          ),
          if (i < filtered.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _buildCartSummaryBar(TextTheme textTheme) {
    final totalItems = _totalItems;
    final totalHarga = _totalHarga;
    final hasItems = totalItems > 0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: hasItems ? AppColors.primarySoft : AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: hasItems ? AppColors.primaryDeep : AppColors.border,
              width: hasItems ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.textPrimary.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      hasItems ? '$totalItems porsi dipilih' : 'Belum ada pesanan',
                      style: AppTheme.tabular(
                        textTheme.labelMedium?.copyWith(
                          color: hasItems
                              ? AppColors.primaryDeep
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      FormatHelper.rupiah(totalHarga),
                      style: AppTheme.tabular(
                        textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasItems) ...[
                IconButton(
                  onPressed: _clearCart,
                  tooltip: 'Kosongkan keranjang',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    backgroundColor: AppColors.background,
                    foregroundColor: AppColors.error,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              FilledButton(
                onPressed: hasItems ? _goToPembayaran : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryDeep,
                  foregroundColor: AppColors.onPrimary,
                  disabledBackgroundColor: AppColors.surfaceCardMuted,
                  disabledForegroundColor: AppColors.textSecondary,
                  minimumSize: const Size(124, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  textStyle: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(hasItems ? 'Lanjut Bayar' : 'Pilih Menu'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryFilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Filter kategori $label',
      child: Material(
        color: isSelected ? AppColors.navBarBg : AppColors.surfaceCard,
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
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                fontSize: 14,
                color:
                    isSelected ? AppColors.background : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuOrderCard extends StatelessWidget {
  final MenuModel menu;
  final String categoryName;
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  const _MenuOrderCard({
    required this.menu,
    required this.categoryName,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isAvailable = menu.isTersedia;
    final isSelected = isAvailable && quantity > 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isAvailable ? AppColors.surfaceCard : AppColors.surfaceCardMuted,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isSelected ? AppColors.primaryDeep : AppColors.border,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      menu.nama,
                      style: textTheme.titleMedium?.copyWith(
                        color: isAvailable
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            categoryName,
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (!isAvailable)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.errorSoft,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.block_rounded,
                                  size: 14,
                                  color: AppColors.error,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Habis',
                                  style: textTheme.labelMedium?.copyWith(
                                    fontSize: 12,
                                    color: AppColors.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    FormatHelper.rupiah(menu.harga),
                    style: AppTheme.tabular(
                      textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isAvailable
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Subtotal ${FormatHelper.rupiah(menu.harga * quantity)}',
                      style: AppTheme.tabular(
                        textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDeep,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isAvailable
                      ? (isSelected
                          ? '$quantity porsi di keranjang'
                          : 'Tersedia untuk dipesan')
                      : 'Tidak tersedia sementara',
                  style: AppTheme.tabular(
                    textTheme.bodyMedium?.copyWith(
                      color: isAvailable
                          ? (isSelected
                              ? AppColors.primaryDeep
                              : AppColors.textSecondary)
                          : AppColors.error,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (!isAvailable)
                OutlinedButton(
                  onPressed: null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(110, 44),
                    backgroundColor: AppColors.surfaceCardMuted,
                    disabledForegroundColor: AppColors.textSecondary,
                  ),
                  child: const Text('Tidak Tersedia'),
                )
              else if (quantity == 0)
                FilledButton.icon(
                  onPressed: onIncrement,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDeep,
                    foregroundColor: AppColors.onPrimary,
                    minimumSize: const Size(110, 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    textStyle: textTheme.labelMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah'),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepperIconButton(
                      icon: Icons.remove_rounded,
                      semanticLabel: 'Kurangi jumlah ${menu.nama}',
                      onTap: onDecrement,
                      filled: false,
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 40),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '$quantity',
                        style: AppTheme.tabular(
                          textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    _StepperIconButton(
                      icon: Icons.add_rounded,
                      semanticLabel: 'Tambah jumlah ${menu.nama}',
                      onTap: onIncrement,
                      filled: true,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperIconButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool filled;

  const _StepperIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: filled ? AppColors.primaryDeep : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: filled ? AppColors.primaryDeep : AppColors.border,
              ),
            ),
            child: Icon(
              icon,
              size: 20,
              color: filled ? AppColors.onPrimary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
