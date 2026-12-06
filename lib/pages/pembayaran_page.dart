import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../database/db_helper.dart';
import '../models/detail_pesanan_model.dart';
import '../models/menu_model.dart';
import '../models/pesanan_model.dart';
import '../theme/app_theme.dart';
import '../widgets/format_helper.dart';
import '../widgets/state_feedback_card.dart';

class PembayaranItem {
  final MenuModel menu;
  final int jumlah;

  const PembayaranItem({
    required this.menu,
    required this.jumlah,
  });

  int get subtotal => menu.harga * jumlah;

  PembayaranItem copyWith({
    MenuModel? menu,
    int? jumlah,
  }) {
    return PembayaranItem(
      menu: menu ?? this.menu,
      jumlah: jumlah ?? this.jumlah,
    );
  }
}

class PembayaranPage extends StatefulWidget {
  final List<PembayaranItem> items;

  const PembayaranPage({
    super.key,
    required this.items,
  });

  @override
  State<PembayaranPage> createState() => _PembayaranPageState();
}

class _PembayaranPageState extends State<PembayaranPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _tunaiController = TextEditingController();

  bool _isSaving = false;
  bool _hasSavedTransaction = false;
  String? _saveErrorMessage;

  int get _totalHarga =>
      widget.items.fold<int>(0, (sum, item) => sum + item.subtotal);

  int get _totalPorsi =>
      widget.items.fold<int>(0, (sum, item) => sum + item.jumlah);

  int? get _parsedUangTunai {
    final raw = _tunaiController.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  List<int> get _quickNominals {
    final total = _totalHarga;
    if (total <= 0) return const [];

    final candidates = <int>{
      total,
      10000,
      20000,
      50000,
      100000,
    }.where((amount) => amount >= total).toList()
      ..sort();

    return candidates.take(4).toList();
  }

  @override
  void dispose() {
    _tunaiController.dispose();
    super.dispose();
  }

  String? _validateUangTunai(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) {
      return 'Masukkan nominal uang tunai terlebih dahulu.';
    }

    final parsed = int.tryParse(raw);
    if (parsed == null || parsed <= 0) {
      return 'Nominal tunai harus berupa angka bulat yang valid.';
    }

    if (parsed < _totalHarga) {
      final kurang = FormatHelper.rupiah(_totalHarga - parsed);
      return 'Uang tunai masih kurang $kurang dari total tagihan.';
    }

    return null;
  }

  void _applyNominal(int amount) {
    if (_isSaving || _hasSavedTransaction) return;
    _tunaiController.text = amount.toString();
    _tunaiController.selection = TextSelection.collapsed(
      offset: _tunaiController.text.length,
    );
    setState(() {
      _saveErrorMessage = null;
    });
    _formKey.currentState?.validate();
  }

  Future<void> _simpanPembayaran() async {
    if (_isSaving || _hasSavedTransaction) return;

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final uangTunai = _parsedUangTunai;
    if (uangTunai == null || uangTunai < _totalHarga) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _saveErrorMessage = null;
    });

    try {
      final kembalian = uangTunai - _totalHarga;
      final db = await DbHelper.instance.database;

      final savedPesananId = await db.transaction<int>((txn) async {
        final pesanan = PesananModel(
          tanggal: DateTime.now().toIso8601String(),
          totalHarga: _totalHarga,
          uangTunai: uangTunai,
          kembalian: kembalian,
        );
        final pesananId = await txn.insert('pesanan', pesanan.toMap());

        for (final item in widget.items) {
          final menuId = item.menu.id;
          if (menuId == null) {
            throw StateError('Menu "${item.menu.nama}" tidak memiliki ID.');
          }
          final detail = DetailPesananModel(
            pesananId: pesananId,
            menuId: menuId,
            jumlah: item.jumlah,
            subtotal: item.subtotal,
          );
          await txn.insert('detail_pesanan', detail.toMap());
        }

        return pesananId;
      });

      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _hasSavedTransaction = true;
      });

      await _showSuccessDialog(
        pesananId: savedPesananId,
        uangTunai: uangTunai,
        kembalian: kembalian,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _saveErrorMessage =
            'Transaksi gagal disimpan ke database lokal. Periksa data lalu coba lagi.';
      });
    }
  }

  Future<void> _showSuccessDialog({
    required int pesananId,
    required int uangTunai,
    required int kembalian,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final nota = FormatHelper.nomorNota(pesananId);

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.border),
          ),
          title: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryDeep,
                  size: 26,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Pembayaran Berhasil',
                  style: textTheme.headlineMedium,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Nota $nota sudah tersimpan di riwayat transaksi.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _DialogAmountRow(
                      label: 'Total Harga',
                      value: FormatHelper.rupiah(_totalHarga),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _DialogAmountRow(
                      label: 'Uang Tunai',
                      value: FormatHelper.rupiah(uangTunai),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Divider(height: 1),
                    ),
                    _DialogAmountRow(
                      label: 'Kembalian',
                      value: FormatHelper.rupiah(kembalian),
                      emphasize: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('Kembali ke Kasir'),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && _hasSavedTransaction && result != true && mounted) {
          // Ensure callers still receive true if the system back gesture runs after saving.
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pembayaran Tunai'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Kembali ke Kasir',
            onPressed: _isSaving
                ? null
                : () => Navigator.of(context).pop(_hasSavedTransaction),
          ),
        ),
        body: SafeArea(
          child: widget.items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Center(
                    child: AppEmptyView(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Keranjang Masih Kosong',
                      message:
                          'Pilih minimal satu menu di halaman kasir sebelum melanjutkan pembayaran.',
                      actionLabel: 'Kembali ke Kasir',
                      onAction: () => Navigator.of(context).pop(false),
                    ),
                  ),
                )
              : _buildPaymentBody(context),
        ),
      ),
    );
  }

  Widget _buildPaymentBody(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final parsedCash = _parsedUangTunai;
    final hasEnoughCash = parsedCash != null && parsedCash >= _totalHarga;
    final kembalian = hasEnoughCash ? parsedCash - _totalHarga : 0;
    final kurang = parsedCash != null && parsedCash < _totalHarga
        ? _totalHarga - parsedCash
        : 0;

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
                  _TotalAndChangeCard(
                    totalHarga: _totalHarga,
                    totalPorsi: _totalPorsi,
                    hasInput: parsedCash != null,
                    hasEnoughCash: hasEnoughCash,
                    kembalian: kembalian,
                    kurang: kurang,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_saveErrorMessage != null) ...[
                    AppErrorView(
                      title: 'Gagal Menyimpan Transaksi',
                      message: _saveErrorMessage!,
                      retryLabel: 'Coba Simpan Lagi',
                      onRetry: _simpanPembayaran,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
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
                          'Pembayaran Uang Tunai',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Isi nominal tunai yang diterima dari pembeli atau pilih nominal cepat.',
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _tunaiController,
                          enabled: !_isSaving && !_hasSavedTransaction,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          style: AppTheme.tabular(
                            textTheme.headlineMedium?.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          decoration: InputDecoration(
                            labelText: 'Uang Tunai Diterima',
                            hintText: 'Contoh: 20000',
                            prefixText: 'Rp ',
                            prefixStyle: AppTheme.tabular(
                              textTheme.titleLarge?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.md,
                            ),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              borderSide:
                                  const BorderSide(color: AppColors.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              borderSide: const BorderSide(
                                color: AppColors.primaryDeep,
                                width: 2,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              borderSide: const BorderSide(
                                color: AppColors.error,
                                width: 1.5,
                              ),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.control),
                              borderSide: const BorderSide(
                                color: AppColors.error,
                                width: 2,
                              ),
                            ),
                            suffixIcon: _tunaiController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close_rounded),
                                    tooltip: 'Kosongkan nominal',
                                    onPressed: _isSaving
                                        ? null
                                        : () {
                                            _tunaiController.clear();
                                            setState(() {
                                              _saveErrorMessage = null;
                                            });
                                          },
                                  )
                                : null,
                          ),
                          validator: _validateUangTunai,
                          onChanged: (_) {
                            setState(() {
                              _saveErrorMessage = null;
                            });
                          },
                          onFieldSubmitted: (_) => _simpanPembayaran(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Pilihan Nominal Cepat',
                          style: textTheme.labelMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final nominal in _quickNominals)
                              _QuickNominalButton(
                                label: nominal == _totalHarga
                                    ? 'Uang Pas (${FormatHelper.rupiah(nominal)})'
                                    : FormatHelper.rupiah(nominal),
                                isSelected: parsedCash == nominal,
                                onTap: () => _applyNominal(nominal),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _OrderItemsCard(items: widget.items, totalHarga: _totalHarga),
                ],
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: AppColors.background,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _simpanPembayaran,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDeep,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor: AppColors.surfaceCardMuted,
                disabledForegroundColor: AppColors.textSecondary,
              ),
              child: _isSaving
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primaryDeep,
                          ),
                        ),
                        SizedBox(width: AppSpacing.sm),
                        Text('Menyimpan Transaksi...'),
                      ],
                    )
                  : const Text('Selesaikan & Simpan Transaksi'),
            ),
          ),
        ),
      ],
    );
  }
}

class _TotalAndChangeCard extends StatelessWidget {
  final int totalHarga;
  final int totalPorsi;
  final bool hasInput;
  final bool hasEnoughCash;
  final int kembalian;
  final int kurang;

  const _TotalAndChangeCard({
    required this.totalHarga,
    required this.totalPorsi,
    required this.hasInput,
    required this.hasEnoughCash,
    required this.kembalian,
    required this.kurang,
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
                'Total Tagihan',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.navBarInactive,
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
                  '$totalPorsi item',
                  style: AppTheme.tabular(
                    textTheme.labelMedium?.copyWith(
                      color: AppColors.primaryDeep,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              FormatHelper.rupiah(totalHarga),
              style: AppTheme.tabular(
                textTheme.headlineLarge?.copyWith(
                  fontSize: 32,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: hasEnoughCash
                  ? AppColors.primarySoft
                  : (hasInput ? AppColors.errorSoft : AppColors.background),
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      hasEnoughCash
                          ? Icons.payments_outlined
                          : (hasInput
                              ? Icons.info_outline_rounded
                              : Icons.account_balance_wallet_outlined),
                      size: 20,
                      color: hasEnoughCash
                          ? AppColors.primaryDeep
                          : (hasInput
                              ? AppColors.error
                              : AppColors.textPrimary),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      hasEnoughCash
                          ? 'Kembalian'
                          : (hasInput ? 'Kurang Bayar' : 'Kembalian'),
                      style: textTheme.titleMedium?.copyWith(
                        color: hasEnoughCash
                            ? AppColors.primaryDeep
                            : (hasInput
                                ? AppColors.error
                                : AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    hasEnoughCash
                        ? FormatHelper.rupiah(kembalian)
                        : (hasInput
                            ? FormatHelper.rupiah(kurang)
                            : 'Menunggu input'),
                    textAlign: TextAlign.right,
                    style: AppTheme.tabular(
                      textTheme.titleLarge?.copyWith(
                        color: hasEnoughCash
                            ? AppColors.primaryDeep
                            : (hasInput
                                ? AppColors.error
                                : AppColors.textSecondary),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickNominalButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _QuickNominalButton({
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
      label: 'Pilih nominal $label',
      child: Material(
        color: isSelected ? AppColors.navBarBg : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: isSelected ? AppColors.navBarBg : AppColors.border,
              ),
            ),
            child: Text(
              label,
              style: AppTheme.tabular(
                textTheme.labelMedium?.copyWith(
                  color:
                      isSelected ? AppColors.background : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderItemsCard extends StatelessWidget {
  final List<PembayaranItem> items;
  final int totalHarga;

  const _OrderItemsCard({
    required this.items,
    required this.totalHarga,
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
            'Daftar Pesanan',
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < items.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].menu.nama,
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${FormatHelper.rupiah(items[i].menu.harga)} x ${items[i].jumlah}',
                          style: AppTheme.tabular(textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    FormatHelper.rupiah(items[i].subtotal),
                    style: AppTheme.tabular(
                      textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1) const Divider(height: 1),
          ],
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Pembayaran', style: textTheme.titleMedium),
              Text(
                FormatHelper.rupiah(totalHarga),
                style: AppTheme.tabular(
                  textTheme.titleLarge?.copyWith(color: AppColors.primaryDeep),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DialogAmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;

  const _DialogAmountRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: emphasize ? textTheme.titleMedium : textTheme.bodyMedium,
        ),
        Text(
          value,
          style: AppTheme.tabular(
            emphasize
                ? textTheme.titleLarge?.copyWith(color: AppColors.primaryDeep)
                : textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}
