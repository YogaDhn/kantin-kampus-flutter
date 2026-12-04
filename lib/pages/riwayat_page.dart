import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../models/pesanan_model.dart';
import '../theme/app_theme.dart';
import '../widgets/format_helper.dart';
import '../widgets/state_feedback_card.dart';
import 'detail_pesanan_page.dart';

enum _FilterMode { hariIni, semua, tanggalTertentu }

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => RiwayatPageState();
}

class RiwayatPageState extends State<RiwayatPage> {
  _FilterMode _filterMode = _FilterMode.hariIni;
  DateTime _selectedDate = DateTime.now();

  bool _isLoading = true;
  String? _errorMessage;
  int _totalPenjualanHariIni = 0;
  List<MenuTerlarisItem> _topMenu = const [];
  List<PesananModel> _pesananList = const [];

  @override
  void initState() {
    super.initState();
    reload();
  }

  DateTime? get _activeFilterDate {
    switch (_filterMode) {
      case _FilterMode.hariIni:
        return DateTime.now();
      case _FilterMode.semua:
        return null;
      case _FilterMode.tanggalTertentu:
        return _selectedDate;
    }
  }

  Future<void> reload() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = DbHelper.instance;
      final totalHariIni = await db.getTotalPendapatanHariIni();
      final topMenu = await db.getTopMenuTerlaris(limit: 3);
      final pesanan = await db.getRiwayatPesanan(tanggal: _activeFilterDate);

      if (!mounted) return;
      setState(() {
        _totalPenjualanHariIni = totalHariIni;
        _topMenu = topMenu;
        _pesananList = pesanan;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal mengambil riwayat transaksi dan laporan penjualan.';
        _isLoading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _filterMode == _FilterMode.tanggalTertentu
        ? _selectedDate
        : now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Pilih Tanggal Transaksi',
      cancelText: 'Batal',
      confirmText: 'Terapkan',
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = picked;
      _filterMode = _FilterMode.tanggalTertentu;
    });
    await reload();
  }

  void _selectFilterMode(_FilterMode mode) {
    if (_filterMode == mode) return;
    setState(() {
      _filterMode = mode;
      if (mode == _FilterMode.hariIni) {
        _selectedDate = DateTime.now();
      }
    });
    reload();
  }

  Future<void> _openDetail(PesananModel pesanan) async {
    if (pesanan.id == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DetailPesananPage(pesananId: pesanan.id!),
      ),
    );
    if (mounted) {
      await reload();
    }
  }

  String _activeFilterLabel() {
    switch (_filterMode) {
      case _FilterMode.hariIni:
        return 'Hari Ini (${FormatHelper.tanggalSingkat(DateTime.now())})';
      case _FilterMode.semua:
        return 'Semua Tanggal';
      case _FilterMode.tanggalTertentu:
        return FormatHelper.tanggalSingkat(_selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
                  _buildHeader(textTheme),
                  const SizedBox(height: AppSpacing.md),
                  if (_isLoading)
                    const AppLoadingView(
                      message: 'Memuat laporan penjualan dan riwayat transaksi...',
                    )
                  else if (_errorMessage != null)
                    AppErrorView(
                      title: 'Gagal Memuat Riwayat',
                      message: _errorMessage!,
                      onRetry: reload,
                    )
                  else ...[
                    _buildReportSummary(textTheme),
                    const SizedBox(height: AppSpacing.lg),
                    _buildFilterBar(textTheme),
                    const SizedBox(height: AppSpacing.md),
                    _buildOrderList(textTheme),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Riwayat & Laporan',
                style: textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Filter aktif: ${_activeFilterLabel()}',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Muat ulang riwayat transaksi',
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

  Widget _buildReportSummary(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.navBarBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Total Penjualan Hari Ini',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  FormatHelper.rupiah(_totalPenjualanHariIni),
                  style: AppTheme.tabular(
                    textTheme.headlineLarge?.copyWith(
                      fontSize: 30,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '3 Menu Paling Laku',
                style: textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              if (_topMenu.isEmpty)
                Text(
                  'Belum ada menu terjual untuk diringkas.',
                  style: textTheme.bodyMedium,
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < _topMenu.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: i == 0
                                    ? AppColors.navBarBg
                                    : AppColors.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${i + 1}',
                                style: AppTheme.tabular(
                                  textTheme.labelMedium?.copyWith(
                                    color: i == 0
                                        ? AppColors.background
                                        : AppColors.primaryDeep,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                _topMenu[i].namaMenu,
                                style: textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              '${_topMenu[i].totalTerjual}x',
                              style: AppTheme.tabular(
                                textTheme.titleMedium?.copyWith(
                                  color: AppColors.primaryDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < _topMenu.length - 1) const Divider(height: 1),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBar(TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daftar Transaksi',
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _FilterChipButton(
              label: 'Hari Ini',
              isSelected: _filterMode == _FilterMode.hariIni,
              onTap: () => _selectFilterMode(_FilterMode.hariIni),
            ),
            _FilterChipButton(
              label: 'Semua',
              isSelected: _filterMode == _FilterMode.semua,
              onTap: () => _selectFilterMode(_FilterMode.semua),
            ),
            _FilterChipButton(
              icon: Icons.calendar_today_rounded,
              label: _filterMode == _FilterMode.tanggalTertentu
                  ? FormatHelper.tanggalSingkat(_selectedDate)
                  : 'Pilih Tanggal',
              isSelected: _filterMode == _FilterMode.tanggalTertentu,
              onTap: _pickDate,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOrderList(TextTheme textTheme) {
    if (_pesananList.isEmpty) {
      final isFiltered = _filterMode != _FilterMode.semua;
      final emptyTitle = isFiltered
          ? 'Tidak Ada Transaksi pada ${_activeFilterLabel()}'
          : 'Belum Ada Riwayat Transaksi';
      final emptyMessage = isFiltered
          ? 'Coba pilih tanggal lain atau tampilkan semua transaksi yang tersimpan.'
          : 'Transaksi yang diselesaikan di kasir akan langsung muncul di daftar ini.';

      return AppEmptyView(
        icon: Icons.receipt_long_rounded,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: isFiltered ? 'Tampilkan Semua' : 'Muat Ulang',
        onAction: () {
          if (isFiltered) {
            _selectFilterMode(_FilterMode.semua);
          } else {
            reload();
          }
        },
      );
    }

    return Column(
      children: [
        for (var i = 0; i < _pesananList.length; i++) ...[
          _PesananListItem(
            pesanan: _pesananList[i],
            onTap: () => _openDetail(_pesananList[i]),
          ),
          if (i < _pesananList.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bgColor = isSelected ? AppColors.navBarBg : AppColors.surfaceCard;
    final fgColor = isSelected ? AppColors.background : AppColors.textPrimary;

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Filter $label',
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: fgColor),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: fgColor,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PesananListItem extends StatelessWidget {
  final PesananModel pesanan;
  final VoidCallback onTap;

  const _PesananListItem({
    required this.pesanan,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final nota = FormatHelper.nomorNota(pesanan.id);
    final waktu = FormatHelper.formatWaktuTransaksi(pesanan.tanggal);
    final total = FormatHelper.rupiah(pesanan.totalHarga);
    final kembalian = FormatHelper.rupiah(pesanan.kembalian);

    return Semantics(
      button: true,
      label: 'Nota $nota, $waktu, total $total, ketuk untuk lihat detail',
      child: Material(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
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
                  child: const Icon(
                    Icons.receipt_outlined,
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
                        'Nota $nota',
                        style: AppTheme.tabular(textTheme.titleMedium),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        waktu,
                        style: AppTheme.tabular(textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      total,
                      style: AppTheme.tabular(
                        textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kembali $kembalian',
                      style: AppTheme.tabular(
                        textTheme.bodyMedium?.copyWith(
                          color: AppColors.primaryDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
