import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// SHA-256 of "123456" — seed accounts only.
const kMatKhauMau =
    '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92';

class DatabaseHelper {
  DatabaseHelper({this.path});

  final String? path;
  Database? _db;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    final dbPath = path ?? join(await getDatabasesPath(), 'thu_vien.db');
    final opened = await openDatabase(
      dbPath,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
    _db = opened;
    return opened;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE nguoi_dung (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ho_ten TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        mat_khau TEXT NOT NULL,
        vai_tro TEXT NOT NULL,
        bi_khoa INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE the_loai (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ten TEXT NOT NULL UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE sach (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tieu_de TEXT NOT NULL,
        tac_gia TEXT NOT NULL,
        the_loai_id INTEGER NOT NULL,
        so_luong INTEGER NOT NULL,
        FOREIGN KEY (the_loai_id) REFERENCES the_loai(id)
      )
    ''');
    await db.execute('''
      CREATE TABLE phieu_muon (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nguoi_dung_id INTEGER NOT NULL,
        sach_id INTEGER NOT NULL,
        ngay_muon TEXT NOT NULL,
        han_tra TEXT NOT NULL,
        ngay_tra TEXT,
        FOREIGN KEY (nguoi_dung_id) REFERENCES nguoi_dung(id),
        FOREIGN KEY (sach_id) REFERENCES sach(id)
      )
    ''');
    await _seed(db);
  }

  Future<void> _seed(Database db) async {
    Future<int> user(String ten, String email, String vaiTro, {int khoa = 0}) {
      return db.insert('nguoi_dung', {
        'ho_ten': ten,
        'email': email,
        'mat_khau': kMatKhauMau,
        'vai_tro': vaiTro,
        'bi_khoa': khoa,
      });
    }

    final thuThu = await user('Nguyễn Thủ Thư', 'thuthu@thuvien.vn', 'thu_thu');
    final an = await user('Trần Văn An', 'an@gmail.com', 'doc_gia');
    final binh = await user('Lê Thị Bình', 'binh@gmail.com', 'doc_gia');
    await user('Phạm Văn Cường', 'cuong@gmail.com', 'doc_gia', khoa: 1);
    assert(thuThu == 1);

    Future<int> cat(String ten) => db.insert('the_loai', {'ten': ten});
    final vanHoc = await cat('Văn học');
    final khoaHoc = await cat('Khoa học');
    final congNghe = await cat('Công nghệ');
    final lichSu = await cat('Lịch sử');
    final thieuNhi = await cat('Thiếu nhi');

    Future<int> book(String tieuDe, String tacGia, int theLoai, int sl) {
      return db.insert('sach', {
        'tieu_de': tieuDe,
        'tac_gia': tacGia,
        'the_loai_id': theLoai,
        'so_luong': sl,
      });
    }

    final soDo = await book('Số đỏ', 'Vũ Trọng Phụng', vanHoc, 3);
    final chiPheo = await book('Chí Phèo', 'Nam Cao', vanHoc, 2);
    final luocSu = await book('Lược sử thời gian', 'Stephen Hawking', khoaHoc, 2);
    await book('Vũ trụ trong vỏ hạt dẻ', 'Stephen Hawking', khoaHoc, 1);
    final flutter = await book('Flutter in Action', 'Eric Windmill', congNghe, 4);
    final clean = await book('Clean Code', 'Robert C. Martin', congNghe, 2);
    await book('Việt Nam sử lược', 'Trần Trọng Kim', lichSu, 3);
    final deMen = await book('Dế Mèn phiêu lưu ký', 'Tô Hoài', thieuNhi, 5);
    await book('Đắc nhân tâm', 'Dale Carnegie', vanHoc, 0);

    String day(int offset) => DateTime.now()
        .add(Duration(days: offset))
        .toIso8601String()
        .substring(0, 10);

    Future<void> loan({
      required int userId,
      required int sachId,
      required int muonCachDay,
      String? traCachDay,
    }) async {
      final ngayMuon = day(muonCachDay);
      await db.insert('phieu_muon', {
        'nguoi_dung_id': userId,
        'sach_id': sachId,
        'ngay_muon': ngayMuon,
        'han_tra': DateTime.parse(ngayMuon)
            .add(const Duration(days: 14))
            .toIso8601String()
            .substring(0, 10),
        'ngay_tra': traCachDay == null ? null : day(int.parse(traCachDay)),
      });
      if (traCachDay == null) {
        await db.rawUpdate(
          'UPDATE sach SET so_luong = so_luong - 1 WHERE id = ? AND so_luong > 0',
          [sachId],
        );
      }
    }

    // An: 1 phiếu quá hạn (Chí Phèo) + 1 phiếu đã trả (lịch sử).
    await loan(userId: an, sachId: chiPheo, muonCachDay: -16);
    await loan(userId: an, sachId: deMen, muonCachDay: -20, traCachDay: '-10');
    // Bình: 2 phiếu đang mượn (còn slot 1 cuốn).
    await loan(userId: binh, sachId: flutter, muonCachDay: -3);
    await loan(userId: binh, sachId: clean, muonCachDay: -1);
    // Số đỏ / Lược sử còn hàng để demo mượn.
    assert(soDo > 0 && luocSu > 0);
  }
}

String todayIso() => DateTime.now().toIso8601String().substring(0, 10);

String hanTraIso({int days = 14}) =>
    DateTime.now().add(Duration(days: days)).toIso8601String().substring(0, 10);

List<NguoiDung> mapUsers(List<Map<String, Object?>> rows) =>
    rows.map(NguoiDung.fromMap).toList();
