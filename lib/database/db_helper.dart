import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/pesanan_model.dart';

class MenuTerlarisItem {
  final int menuId;
  final String namaMenu;
  final String namaKategori;
  final int hargaSatuan;
  final int totalTerjual;
  final int totalOmzet;

  const MenuTerlarisItem({
    required this.menuId,
    required this.namaMenu,
    required this.namaKategori,
    required this.hargaSatuan,
    required this.totalTerjual,
    required this.totalOmzet,
  });

  factory MenuTerlarisItem.fromMap(Map<String, dynamic> map) {
    return MenuTerlarisItem(
      menuId: (map['menu_id'] as num).toInt(),
      namaMenu: map['nama_menu'] as String? ?? '',
      namaKategori: map['nama_kategori'] as String? ?? '',
      hargaSatuan: (map['harga_satuan'] as num? ?? 0).toInt(),
      totalTerjual: (map['total_terjual'] as num? ?? 0).toInt(),
      totalOmzet: (map['total_omzet'] as num? ?? 0).toInt(),
    );
  }
}

class DetailItemLaporan {
  final int detailId;
  final int menuId;
  final String namaMenu;
  final int hargaSatuan;
  final int jumlah;
  final int subtotal;

  const DetailItemLaporan({
    required this.detailId,
    required this.menuId,
    required this.namaMenu,
    required this.hargaSatuan,
    required this.jumlah,
    required this.subtotal,
  });

  factory DetailItemLaporan.fromMap(Map<String, dynamic> map) {
    return DetailItemLaporan(
      detailId: (map['detail_id'] as num).toInt(),
      menuId: (map['menu_id'] as num).toInt(),
      namaMenu: map['nama_menu'] as String? ?? '',
      hargaSatuan: (map['harga_satuan'] as num? ?? 0).toInt(),
      jumlah: (map['jumlah'] as num? ?? 0).toInt(),
      subtotal: (map['subtotal'] as num? ?? 0).toInt(),
    );
  }
}

class DetailPesananLengkap {
  final PesananModel pesanan;
  final List<DetailItemLaporan> items;

  const DetailPesananLengkap({
    required this.pesanan,
    required this.items,
  });
}

class DashboardSummary {
  final int totalPendapatanHariIni;
  final int jumlahPesananHariIni;
  final int jumlahMenuTersedia;
  final List<MenuTerlarisItem> topMenu;

  const DashboardSummary({
    required this.totalPendapatanHariIni,
    required this.jumlahPesananHariIni,
    required this.jumlahMenuTersedia,
    required this.topMenu,
  });
}

class DbHelper {
  DbHelper._();

  static final DbHelper instance = DbHelper._();

  static const String _databaseName = 'kantin_kampus.db';
  static const int _databaseVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _databaseName);

    return openDatabase(
      path,
      version: _databaseVersion,
      onConfigure: (db) async {
        // SQLite disables foreign key constraints by default per connection.
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE kategori (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE menu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        harga INTEGER NOT NULL,
        kategori_id INTEGER NOT NULL,
        is_tersedia INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (kategori_id) REFERENCES kategori(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE pesanan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        total_harga INTEGER NOT NULL,
        uang_tunai INTEGER NOT NULL,
        kembalian INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE detail_pesanan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pesanan_id INTEGER NOT NULL,
        menu_id INTEGER NOT NULL,
        jumlah INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
        FOREIGN KEY (menu_id) REFERENCES menu(id) ON DELETE RESTRICT
      )
    ''');

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    await db.transaction((txn) async {
      final makananId = await txn.insert('kategori', {'nama': 'Makanan'});
      final minumanId = await txn.insert('kategori', {'nama': 'Minuman'});
      final snackId = await txn.insert('kategori', {'nama': 'Snack'});

      final initialMenus = [
        {
          'nama': 'Nasi Goreng Kampus',
          'harga': 15000,
          'kategori_id': makananId,
          'is_tersedia': 1,
        },
        {
          'nama': 'Mie Ayam Bakso',
          'harga': 14000,
          'kategori_id': makananId,
          'is_tersedia': 1,
        },
        {
          'nama': 'Es Teh Manis',
          'harga': 5000,
          'kategori_id': minumanId,
          'is_tersedia': 1,
        },
        {
          'nama': 'Kopi Susu Gula Aren',
          'harga': 12000,
          'kategori_id': minumanId,
          'is_tersedia': 1,
        },
        {
          'nama': 'Risoles Mayo',
          'harga': 4000,
          'kategori_id': snackId,
          'is_tersedia': 1,
        },
      ];

      for (final menu in initialMenus) {
        await txn.insert('menu', menu);
      }
    });
  }

  String _datePrefix(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  Future<int> getJumlahPesananHariIni() async {
    final db = await database;
    final todayPrefix = _datePrefix(DateTime.now());
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM pesanan WHERE substr(tanggal, 1, 10) = ?',
      [todayPrefix],
    );
    return (rows.first['total'] as num? ?? 0).toInt();
  }

  Future<int> getTotalPendapatanHariIni() async {
    return getTotalPendapatanByTanggal(DateTime.now());
  }

  Future<int> getTotalPendapatanByTanggal(DateTime tanggal) async {
    final db = await database;
    final prefix = _datePrefix(tanggal);
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(total_harga), 0) AS total FROM pesanan WHERE substr(tanggal, 1, 10) = ?',
      [prefix],
    );
    return (rows.first['total'] as num? ?? 0).toInt();
  }

  Future<int> getJumlahMenuTersedia() async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM menu WHERE is_tersedia = 1',
    );
    return (rows.first['total'] as num? ?? 0).toInt();
  }

  Future<bool> canDeleteKategori(int kategoriId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM menu WHERE kategori_id = ?',
      [kategoriId],
    );
    final count = (rows.first['total'] as num? ?? 0).toInt();
    return count == 0;
  }

  Future<bool> canDeleteMenu(int menuId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM detail_pesanan WHERE menu_id = ?',
      [menuId],
    );
    final count = (rows.first['total'] as num? ?? 0).toInt();
    return count == 0;
  }

  Future<List<MenuTerlarisItem>> getTopMenuTerlaris({
    int limit = 3,
    DateTime? tanggal,
  }) async {
    final db = await database;
    final whereClause =
        tanggal != null ? 'WHERE substr(p.tanggal, 1, 10) = ?' : '';
    final args = <Object?>[
      if (tanggal != null) _datePrefix(tanggal),
      limit,
    ];

    final rows = await db.rawQuery('''
      SELECT
        m.id AS menu_id,
        m.nama AS nama_menu,
        k.nama AS nama_kategori,
        m.harga AS harga_satuan,
        SUM(dp.jumlah) AS total_terjual,
        SUM(dp.subtotal) AS total_omzet
      FROM detail_pesanan dp
      INNER JOIN menu m ON dp.menu_id = m.id
      INNER JOIN kategori k ON m.kategori_id = k.id
      INNER JOIN pesanan p ON dp.pesanan_id = p.id
      $whereClause
      GROUP BY m.id, m.nama, k.nama, m.harga
      ORDER BY total_terjual DESC, total_omzet DESC, m.nama ASC
      LIMIT ?
    ''', args);

    return rows.map(MenuTerlarisItem.fromMap).toList();
  }

  Future<DashboardSummary> getDashboardSummary() async {
    final pendapatan = await getTotalPendapatanHariIni();
    final jumlahPesanan = await getJumlahPesananHariIni();
    final menuTersedia = await getJumlahMenuTersedia();
    final topMenu = await getTopMenuTerlaris(limit: 3);

    return DashboardSummary(
      totalPendapatanHariIni: pendapatan,
      jumlahPesananHariIni: jumlahPesanan,
      jumlahMenuTersedia: menuTersedia,
      topMenu: topMenu,
    );
  }

  Future<List<PesananModel>> getRiwayatPesanan({DateTime? tanggal}) async {
    final db = await database;
    final rows = await db.query(
      'pesanan',
      where: tanggal != null ? 'substr(tanggal, 1, 10) = ?' : null,
      whereArgs: tanggal != null ? [_datePrefix(tanggal)] : null,
      orderBy: 'tanggal DESC, id DESC',
    );
    return rows.map(PesananModel.fromMap).toList();
  }

  Future<DetailPesananLengkap?> getDetailPesananLengkap(int pesananId) async {
    final db = await database;
    final pesananRows = await db.query(
      'pesanan',
      where: 'id = ?',
      whereArgs: [pesananId],
      limit: 1,
    );

    if (pesananRows.isEmpty) {
      return null;
    }

    final pesanan = PesananModel.fromMap(pesananRows.first);

    final itemRows = await db.rawQuery('''
      SELECT
        dp.id AS detail_id,
        dp.menu_id AS menu_id,
        m.nama AS nama_menu,
        m.harga AS harga_satuan,
        dp.jumlah AS jumlah,
        dp.subtotal AS subtotal
      FROM detail_pesanan dp
      INNER JOIN menu m ON dp.menu_id = m.id
      WHERE dp.pesanan_id = ?
      ORDER BY dp.id ASC
    ''', [pesananId]);

    final items = itemRows.map(DetailItemLaporan.fromMap).toList();
    return DetailPesananLengkap(pesanan: pesanan, items: items);
  }
}
