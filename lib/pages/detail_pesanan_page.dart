import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/format_helper.dart';
import '../widgets/state_feedback_card.dart';

class DetailPesananPage extends StatefulWidget {
  final int pesananId;

  const DetailPesananPage({
    super.key,
    required this.pesananId,
  });

  @override
  State<DetailPesananPage> createState() => _DetailPesananPageState();
}

class _DetailPesananPageState extends State<DetailPesananPage> {
  bool _isLoading = true;
  String? _errorMessage;
  DetailPesananLengkap? _detail;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result =
          await DbHelper.instance.getDetailPesananLengkap(widget.pesananId);
      if (!mounted) return;
      setState(() {
        _detail = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal membaca detail transaksi dari database.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final nota = FormatHelper.nomorNota(widget.pesananId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Struk $nota'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const AppLoadingView(
        message: 'Memuat rincian struk pesanan...',
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: AppErrorView(
            title: 'Gagal Memuat Detail',
            message: _errorMessage!,
            onRetry: _loadDetail,
          ),
        ),
      );
    }

    final detail = _detail;
    if (detail == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: AppEmptyView(
            icon: Icons.receipt_long_rounded,
            title: 'Transaksi Tidak Ditemukan',
            message:
                'Data nota ${FormatHelper.nomorNota(widget.pesananId)} tidak tersedia di database.',
            actionLabel: 'Kembali ke Riwayat',
            onAction: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final pesanan = detail.pesanan;
    final parsedDate = FormatHelper.tryParseTanggal(pesanan.tanggal);
    final tanggalLabel = parsedDate != null
        ? '${FormatHelper.tanggalLengkap(parsedDate)}, ${FormatHelper.jamMenit(parsedDate)}'
        : pesanan.tanggal;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReceiptHeaderCard(
                  nota: FormatHelper.nomorNota(pesanan.id),
                  waktuLabel: tanggalLabel,
                  totalItems: detail.items.fold<int>(
                    0,
                    (sum, item) => sum + item.jumlah,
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
                        'Daftar Item Dibeli',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (detail.items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Text(
                            'Tidak ada rincian menu pada nota ini.',
                            style: textTheme.bodyMedium,
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (var i = 0; i < detail.items.length; i++) ...[
                              _ReceiptItemRow(item: detail.items[i]),
                              if (i < detail.items.length - 1)
                                const Divider(height: 1),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _PaymentSummaryCard(
                  totalHarga: pesanan.totalHarga,
                  uangTunai: pesanan.uangTunai,
                  kembalian: pesanan.kembalian,
                ),
              ],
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
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali ke Riwayat'),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiptHeaderCard extends StatelessWidget {
  final String nota;
  final String waktuLabel;
  final int totalItems;

  const _ReceiptHeaderCard({
    required this.nota,
    required this.waktuLabel,
    required this.totalItems,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.navBarBg,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nota $nota',
                style: AppTheme.tabular(
                  textTheme.headlineMedium?.copyWith(
                    color: AppColors.background,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  'Lunas',
                  style: textTheme.labelMedium?.copyWith(
                    color: AppColors.primaryDeep,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            waktuLabel,
            style: AppTheme.tabular(
              textTheme.bodyMedium?.copyWith(
                color: AppColors.navBarInactive,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$totalItems item dibeli',
            style: AppTheme.tabular(
              textTheme.bodyMedium?.copyWith(
                color: AppColors.background,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptItemRow extends StatelessWidget {
  final DetailItemLaporan item;

  const _ReceiptItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaMenu,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${FormatHelper.rupiah(item.hargaSatuan)} x ${item.jumlah}',
                  style: AppTheme.tabular(textTheme.bodyMedium),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            FormatHelper.rupiah(item.subtotal),
            style: AppTheme.tabular(
              textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentSummaryCard extends StatelessWidget {
  final int totalHarga;
  final int uangTunai;
  final int kembalian;

  const _PaymentSummaryCard({
    required this.totalHarga,
    required this.uangTunai,
    required this.kembalian,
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
          Text(
            'Rincian Pembayaran',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          _SummaryRow(
            label: 'Total Harga',
            value: FormatHelper.rupiah(totalHarga),
            valueStyle: AppTheme.tabular(
              textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryRow(
            label: 'Uang Tunai',
            value: FormatHelper.rupiah(uangTunai),
            valueStyle: AppTheme.tabular(textTheme.bodyLarge),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(height: 1),
          ),
          _SummaryRow(
            label: 'Kembalian',
            value: FormatHelper.rupiah(kembalian),
            valueStyle: AppTheme.tabular(
              textTheme.titleLarge?.copyWith(color: AppColors.primaryDeep),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final TextStyle? valueStyle;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueStyle,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: textTheme.bodyLarge),
        Text(value, style: valueStyle ?? textTheme.bodyLarge),
      ],
    );
  }
}
