class DetailPesananModel {
  final int? id;
  final int pesananId;
  final int menuId;
  final int jumlah;
  final int subtotal;

  const DetailPesananModel({
    this.id,
    required this.pesananId,
    required this.menuId,
    required this.jumlah,
    required this.subtotal,
  });

  factory DetailPesananModel.fromMap(Map<String, dynamic> map) {
    return DetailPesananModel(
      id: map['id'] as int?,
      pesananId: (map['pesanan_id'] as num? ?? 0).toInt(),
      menuId: (map['menu_id'] as num? ?? 0).toInt(),
      jumlah: (map['jumlah'] as num? ?? 0).toInt(),
      subtotal: (map['subtotal'] as num? ?? 0).toInt(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'pesanan_id': pesananId,
      'menu_id': menuId,
      'jumlah': jumlah,
      'subtotal': subtotal,
    };
  }

  DetailPesananModel copyWith({
    int? id,
    int? pesananId,
    int? menuId,
    int? jumlah,
    int? subtotal,
  }) {
    return DetailPesananModel(
      id: id ?? this.id,
      pesananId: pesananId ?? this.pesananId,
      menuId: menuId ?? this.menuId,
      jumlah: jumlah ?? this.jumlah,
      subtotal: subtotal ?? this.subtotal,
    );
  }
}
