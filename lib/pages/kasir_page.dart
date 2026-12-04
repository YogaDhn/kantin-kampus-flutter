import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/state_feedback_card.dart';

// TODO: Implementasi halaman Kasir (keranjang, hitung kembalian, simpan transaksi).
class KasirPage extends StatelessWidget {
  final VoidCallback? onBackToDashboard;

  const KasirPage({
    super.key,
    this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.bottomNavClearance,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kasir Kantin', style: textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pencatatan pesanan dan pembayaran tunai',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppEmptyView(
              icon: Icons.point_of_sale_rounded,
              title: 'Modul Kasir Segera Hadir',
              message:
                  'Halaman ini disiapkan untuk memilih menu, mengatur jumlah porsi, dan menghitung kembalian tunai.',
              actionLabel:
                  onBackToDashboard != null ? 'Kembali ke Dashboard' : null,
              onAction: onBackToDashboard,
            ),
          ],
        ),
      ),
    );
  }
}
