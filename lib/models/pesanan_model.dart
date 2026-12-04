class PesananModel {
  final int? id;
  final String tanggal;
  final int totalHarga;
  final int uangTunai;
  final int kembalian;

  const PesananModel({
    this.id,
    required this.tanggal,
    required this.totalHarga,
    required this.uangTunai,
    required this.kembalian,
  });

  factory PesananModel.fromMap(Map<String, dynamic> map) {
    return PesananModel(
      id: map['id'] as int?,
      tanggal: map['tanggal'] as String? ?? '',
      totalHarga: (map['total_harga'] as num? ?? 0).toInt(),
      uangTunai: (map['uang_tunai'] as num? ?? 0).toInt(),
      kembalian: (map['kembalian'] as num? ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'tanggal': tanggal,
      'total_harga': totalHarga,
      'uang_tunai': uangTunai,
      'kembalian': kembalian,
    };
  }

  PesananModel copyWith({
    int? id,
    String? tanggal,
    int? totalHarga,
    int? uangTunai,
    int? kembalian,
  }) {
    return PesananModel(
      id: id ?? this.id,
      tanggal: tanggal ?? this.tanggal,
      totalHarga: totalHarga ?? this.totalHarga,
      uangTunai: uangTunai ?? this.uangTunai,
      kembalian: kembalian ?? this.kembalian,
    );
  }
}
