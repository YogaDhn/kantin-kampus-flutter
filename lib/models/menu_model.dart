class MenuModel {
  final int? id;
  final String nama;
  final int harga;
  final int kategoriId;
  final bool isTersedia;

  const MenuModel({
    this.id,
    required this.nama,
    required this.harga,
    required this.kategoriId,
    this.isTersedia = true,
  });

  factory MenuModel.fromMap(Map<String, dynamic> map) {
    final rawTersedia = map['is_tersedia'];
    final tersedia = rawTersedia is bool
        ? rawTersedia
        : (rawTersedia as num? ?? 1).toInt() == 1;

    return MenuModel(
      id: map['id'] as int?,
      nama: map['nama'] as String? ?? '',
      harga: (map['harga'] as num? ?? 0).toInt(),
      kategoriId: (map['kategori_id'] as num? ?? 0).toInt(),
      isTersedia: tersedia,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
      'harga': harga,
      'kategori_id': kategoriId,
      'is_tersedia': isTersedia ? 1 : 0,
    };
  }

  MenuModel copyWith({
    int? id,
    String? nama,
    int? harga,
    int? kategoriId,
    bool? isTersedia,
  }) {
    return MenuModel(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      harga: harga ?? this.harga,
      kategoriId: kategoriId ?? this.kategoriId,
      isTersedia: isTersedia ?? this.isTersedia,
    );
  }
}
