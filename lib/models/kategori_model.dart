class KategoriModel {
  final int? id;
  final String nama;

  const KategoriModel({
    this.id,
    required this.nama,
  });

  factory KategoriModel.fromMap(Map<String, dynamic> map) {
    return KategoriModel(
      id: map['id'] as int?,
      nama: map['nama'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'nama': nama,
    };
  }

  KategoriModel copyWith({
    int? id,
    String? nama,
  }) {
    return KategoriModel(
      id: id ?? this.id,
      nama: nama ?? this.nama,
    );
  }
}
