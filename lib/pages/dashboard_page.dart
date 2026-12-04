import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/format_helper.dart';
import '../widgets/state_feedback_card.dart';

class DashboardPage extends StatefulWidget {
  final VoidCallback? onOpenKasir;
  final VoidCallback? onOpenRiwayat;

  const DashboardPage({
    super.key,
    this.onOpenKasir,
    this.onOpenRiwayat,
  });

  @override
  State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage> {
  bool _isLoading = true;
  String? _errorMessage;
  DashboardSummary? _summary;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final summary = await DbHelper.instance.getDashboardSummary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Data ringkasan kantin gagal dibaca dari database lokal.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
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
                  _buildHeader(now, textTheme),
                  const SizedBox(height: AppSpacing.lg),
                  if (_isLoading)
                    const AppLoadingView(
                      message: 'Memuat ringkasan penjualan hari ini...',
                    )
                  else if (_errorMessage != null)
                    AppErrorView(
                      title: 'Gagal Memuat Dashboard',
                      message: _errorMessage!,
                      onRetry: reload,
                    )
                  else if (_summary != null)
                    ..._buildContent(_summary!, textTheme),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(DateTime now, TextTheme textTheme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                FormatHelper.sapaanKasir(now),
                style: textTheme.headlineLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                FormatHelper.tanggalLengkap(now),
                style: textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Semantics(
          button: true,
          label: 'Muat ulang dashboard',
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

  List<Widget> _buildContent(DashboardSummary summary, TextTheme textTheme) {
    return [
      _RevenueHeroCard(
        totalPendapatan: summary.totalPendapatanHariIni,
        jumlahPesanan: summary.jumlahPesananHariIni,
      ),
      const SizedBox(height: AppSpacing.md),
      _buildStatPair(summary, textTheme),
      if (widget.onOpenKasir != null) ...[
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: widget.onOpenKasir,
            icon: const Icon(Icons.point_of_sale_rounded, size: 22),
            label: const Text('Catat Pesanan Baru'),
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.lg),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Menu Paling Laku',
            style: textTheme.headlineMedium,
          ),
          if (widget.onOpenRiwayat != null)
            TextButton(
              onPressed: widget.onOpenRiwayat,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: AppColors.primaryDeep,
              ),
              child: const Text('Lihat Riwayat'),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      if (summary.topMenu.isEmpty)
        AppEmptyView(
          icon: Icons.bar_chart_rounded,
          title: 'Belum Ada Transaksi Penjualan',
          message:
              'Ringkasan 3 menu paling laku akan tampil di sini setelah ada pesanan yang tersimpan.',
          actionLabel: widget.onOpenKasir != null ? 'Buka Kasir' : null,
          onAction: widget.onOpenKasir,
        )
      else
        _TopSellerListCard(items: summary.topMenu),
    ];
  }

  Widget _buildStatPair(DashboardSummary summary, TextTheme textTheme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          _StatCard(
            icon: Icons.receipt_long_rounded,
            label: 'Pesanan Hari Ini',
            value: summary.jumlahPesananHariIni.toString(),
          ),
          _StatCard(
            icon: Icons.restaurant_menu_rounded,
            label: 'Menu Tersedia',
            value: summary.jumlahMenuTersedia.toString(),
          ),
        ];

        if (constraints.maxWidth < 300) {
          return Column(
            children: [
              cards[0],
              const SizedBox(height: AppSpacing.sm),
              cards[1],
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: cards[1]),
          ],
        );
      },
    );
  }
}

class _RevenueHeroCard extends StatelessWidget {
  final int totalPendapatan;
  final int jumlahPesanan;

  const _RevenueHeroCard({
    required this.totalPendapatan,
    required this.jumlahPesanan,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.navBarBg,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              'Total Pendapatan Hari Ini',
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
              FormatHelper.rupiah(totalPendapatan),
              style: AppTheme.tabular(
                textTheme.headlineLarge?.copyWith(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            jumlahPesanan == 0
                ? 'Belum ada pesanan tercatat hari ini.'
                : 'Dari $jumlahPesanan transaksi selesai hari ini.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: AppColors.primaryDeep,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            label,
            style: textTheme.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: AppTheme.tabular(
                textTheme.headlineMedium?.copyWith(
                  fontSize: 26,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopSellerListCard extends StatelessWidget {
  final List<MenuTerlarisItem> items;

  const _TopSellerListCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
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
                        textTheme.titleMedium?.copyWith(
                          color: i == 0
                              ? AppColors.background
                              : AppColors.primaryDeep,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].namaMenu,
                          style: textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].namaKategori,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${items[i].totalTerjual} terjual',
                        style: AppTheme.tabular(
                          textTheme.titleMedium?.copyWith(
                            color: AppColors.primaryDeep,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        FormatHelper.rupiah(items[i].totalOmzet),
                        style: AppTheme.tabular(textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (i < items.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}
