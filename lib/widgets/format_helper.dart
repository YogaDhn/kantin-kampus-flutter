class FormatHelper {
  FormatHelper._();

  static const List<String> _hari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _bulanSingkat = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String rupiah(int nominal) {
    final isNegative = nominal < 0;
    final digits = nominal.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }

    final formatted = 'Rp ${buffer.toString()}';
    return isNegative ? '-$formatted' : formatted;
  }

  static String nomorNota(int? id) {
    if (id == null) {
      return '#----';
    }
    return '#${id.toString().padLeft(4, '0')}';
  }

  static String tanggalLengkap(DateTime date) {
    final namaHari = _hari[date.weekday - 1];
    final namaBulan = _bulan[date.month - 1];
    return '$namaHari, ${date.day} $namaBulan ${date.year}';
  }

  static String tanggalSingkat(DateTime date) {
    final namaBulan = _bulanSingkat[date.month - 1];
    return '${date.day} $namaBulan ${date.year}';
  }

  static String jamMenit(DateTime date) {
    final jam = date.hour.toString().padLeft(2, '0');
    final menit = date.minute.toString().padLeft(2, '0');
    return '$jam:$menit';
  }

  static DateTime? tryParseTanggal(String raw) {
    return DateTime.tryParse(raw);
  }

  static String formatWaktuTransaksi(String raw) {
    final parsed = tryParseTanggal(raw);
    if (parsed == null) {
      return raw;
    }
    return '${tanggalSingkat(parsed)}, ${jamMenit(parsed)}';
  }

  static String sapaanKasir(DateTime now) {
    final hour = now.hour;
    if (hour < 11) {
      return 'Selamat Pagi, Kasir';
    }
    if (hour < 15) {
      return 'Selamat Siang, Kasir';
    }
    if (hour < 18) {
      return 'Selamat Sore, Kasir';
    }
    return 'Selamat Malam, Kasir';
  }
}
