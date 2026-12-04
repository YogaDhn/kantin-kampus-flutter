import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/state_feedback_card.dart';

// TODO: Implementasi halaman Menu (daftar menu, kategori, toggle ketersediaan).
class MenuPage extends StatelessWidget {
  final VoidCallback? onBackToDashboard;

  const MenuPage({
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
            Text('Daftar Menu', style: textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pengelolaan item makanan, minuman, dan snack',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppEmptyView(
              icon: Icons.restaurant_menu_rounded,
              title: 'Modul Menu Segera Hadir',
              message:
                  'Halaman ini disiapkan untuk menambah, mengubah harga, dan mengatur status ketersediaan menu kantin.',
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
