import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'dart:convert';

import 'database.dart';
import 'models.dart';

String bamMatKhau(String raw) => sha256.convert(utf8.encode(raw)).toString();

class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AppState extends ChangeNotifier {
  AppState({required this.helper});

  final DatabaseHelper helper;
  NguoiDung? currentUser;
  String? error;

  Future<Database> get _db => helper.database;

  Future<void> dangNhap(String email, String matKhau) async {
    error = null;
    final rows = await (await _db).query(
      'nguoi_dung',
      where: 'email = ? AND mat_khau = ?',
      whereArgs: [email.trim().toLowerCase(), bamMatKhau(matKhau)],
    );
    if (rows.isEmpty) {
      error = 'Email hoặc mật khẩu không đúng.';
      notifyListeners();
      throw AppException(error!);
    }
    final user = NguoiDung.fromMap(rows.first);
    if (user.biKhoa) {
      error = 'Tài khoản đã bị khóa. Liên hệ thủ thư.';
      notifyListeners();
      throw AppException(error!);
    }
    currentUser = user;
    notifyListeners();
  }

  Future<void> dangKy({
    required String hoTen,
    required String email,
    required String matKhau,
  }) async {
    error = null;
    final ten = hoTen.trim();
    final mail = email.trim().toLowerCase();
    if (ten.isEmpty || mail.isEmpty || matKhau.length < 6) {
      error = 'Họ tên, email bắt buộc; mật khẩu tối thiểu 6 ký tự.';
      notifyListeners();
      throw AppException(error!);
    }
    try {
      await (await _db).insert('nguoi_dung', {
        'ho_ten': ten,
        'email': mail,
        'mat_khau': bamMatKhau(matKhau),
        'vai_tro': 'doc_gia',
        'bi_khoa': 0,
      });
    } on DatabaseException catch (e) {
      error = e.isUniqueConstraintError()
          ? 'Email đã được đăng ký.'
          : 'Không đăng ký được.';
      notifyListeners();
      throw AppException(error!);
    }
    await dangNhap(mail, matKhau);
  }

  void dangXuat() {
    currentUser = null;
    error = null;
    notifyListeners();
  }

  Future<List<TheLoai>> theLoai() async {
    final rows = await (await _db).query('the_loai', orderBy: 'ten');
    return rows.map(TheLoai.fromMap).toList();
  }

  Future<void> themTheLoai(String ten) async {
    final t = ten.trim();
    if (t.isEmpty) throw AppException('Tên thể loại không được trống.');
    try {
      await (await _db).insert('the_loai', {'ten': t});
    } on DatabaseException {
      throw AppException('Thể loại đã tồn tại.');
    }
    notifyListeners();
  }

  Future<void> suaTheLoai(int id, String ten) async {
    final t = ten.trim();
    if (t.isEmpty) throw AppException('Tên thể loại không được trống.');
    await (await _db).update(
      'the_loai',
      {'ten': t},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> xoaTheLoai(int id) async {
    final n = Sqflite.firstIntValue(
          await (await _db).rawQuery(
            'SELECT COUNT(*) FROM sach WHERE the_loai_id = ?',
            [id],
          ),
        ) ??
        0;
    if (n > 0) {
      throw AppException('Không xóa được: còn $n sách thuộc thể loại này.');
    }
    await (await _db).delete('the_loai', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<List<Sach>> sach({String? tuKhoa, int? theLoaiId}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (tuKhoa != null && tuKhoa.trim().isNotEmpty) {
      where.add('(s.tieu_de LIKE ? OR s.tac_gia LIKE ?)');
      final q = '%${tuKhoa.trim()}%';
      args.addAll([q, q]);
    }
    if (theLoaiId != null) {
      where.add('s.the_loai_id = ?');
      args.add(theLoaiId);
    }
    final sql = '''
      SELECT s.*, t.ten AS ten_the_loai
      FROM sach s JOIN the_loai t ON t.id = s.the_loai_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY s.tieu_de
    ''';
    final rows = await (await _db).rawQuery(sql, args);
    return rows.map(Sach.fromMap).toList();
  }

  Future<Sach?> sachTheoId(int id) async {
    final rows = await (await _db).rawQuery(
      '''
      SELECT s.*, t.ten AS ten_the_loai
      FROM sach s JOIN the_loai t ON t.id = s.the_loai_id
      WHERE s.id = ?
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return Sach.fromMap(rows.first);
  }

  Future<void> themSach({
    required String tieuDe,
    required String tacGia,
    required int theLoaiId,
    required int soLuong,
  }) async {
    _kiemTraSach(tieuDe, tacGia, soLuong);
    await (await _db).insert('sach', {
      'tieu_de': tieuDe.trim(),
      'tac_gia': tacGia.trim(),
      'the_loai_id': theLoaiId,
      'so_luong': soLuong,
    });
    notifyListeners();
  }

  Future<void> suaSach({
    required int id,
    required String tieuDe,
    required String tacGia,
    required int theLoaiId,
    required int soLuong,
  }) async {
    _kiemTraSach(tieuDe, tacGia, soLuong);
    await (await _db).update(
      'sach',
      {
        'tieu_de': tieuDe.trim(),
        'tac_gia': tacGia.trim(),
        'the_loai_id': theLoaiId,
        'so_luong': soLuong,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  void _kiemTraSach(String tieuDe, String tacGia, int soLuong) {
    if (tieuDe.trim().isEmpty || tacGia.trim().isEmpty) {
      throw AppException('Tiêu đề và tác giả bắt buộc.');
    }
    if (soLuong < 0) throw AppException('Số lượng không được âm.');
  }

  Future<void> xoaSach(int id) async {
    final n = Sqflite.firstIntValue(
          await (await _db).rawQuery(
            'SELECT COUNT(*) FROM phieu_muon WHERE sach_id = ?',
            [id],
          ),
        ) ??
        0;
    if (n > 0) {
      throw AppException('Không xóa được: sách đã có phiếu mượn.');
    }
    await (await _db).delete('sach', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<List<NguoiDung>> docGia() async {
    final rows = await (await _db).query(
      'nguoi_dung',
      where: "vai_tro = 'doc_gia'",
      orderBy: 'ho_ten',
    );
    return mapUsers(rows);
  }

  Future<void> khoaDocGia(int id, bool khoa) async {
    await (await _db).update(
      'nguoi_dung',
      {'bi_khoa': khoa ? 1 : 0},
      where: 'id = ? AND vai_tro = ?',
      whereArgs: [id, 'doc_gia'],
    );
    notifyListeners();
  }

  Future<List<PhieuMuon>> phieuMuon({int? nguoiDungId, bool? dangMuon}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (nguoiDungId != null) {
      where.add('p.nguoi_dung_id = ?');
      args.add(nguoiDungId);
    }
    if (dangMuon == true) {
      where.add('p.ngay_tra IS NULL');
    } else if (dangMuon == false) {
      where.add('p.ngay_tra IS NOT NULL');
    }
    final sql = '''
      SELECT p.*, s.tieu_de, s.tac_gia, u.ho_ten, u.email
      FROM phieu_muon p
      JOIN sach s ON s.id = p.sach_id
      JOIN nguoi_dung u ON u.id = p.nguoi_dung_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY p.ngay_muon DESC
    ''';
    final rows = await (await _db).rawQuery(sql, args);
    return rows.map(PhieuMuon.fromMap).toList();
  }

  Future<Map<String, int>> thongKe() async {
    final db = await _db;
    Future<int> count(String sql) async =>
        Sqflite.firstIntValue(await db.rawQuery(sql)) ?? 0;
    return {
      'sach': await count('SELECT COUNT(*) FROM sach'),
      'the_loai': await count('SELECT COUNT(*) FROM the_loai'),
      'doc_gia': await count(
        "SELECT COUNT(*) FROM nguoi_dung WHERE vai_tro = 'doc_gia'",
      ),
      'dang_muon': await count(
        'SELECT COUNT(*) FROM phieu_muon WHERE ngay_tra IS NULL',
      ),
      'qua_han': await count(
        "SELECT COUNT(*) FROM phieu_muon WHERE ngay_tra IS NULL AND han_tra < '${todayIso()}'",
      ),
    };
  }

  /// Mượn sách. Trả về thông báo lỗi hoặc null nếu thành công.
  Future<String?> muonSach(int sachId, {int? choNguoiDungId}) async {
    final user = currentUser;
    if (user == null) return 'Chưa đăng nhập.';
    final targetId = choNguoiDungId ?? user.id;
    if (!user.laThuThu && choNguoiDungId != null && choNguoiDungId != user.id) {
      return 'Không mượn hộ người khác.';
    }

    final db = await _db;
    return db.transaction((txn) async {
      final uRows = await txn.query(
        'nguoi_dung',
        where: 'id = ?',
        whereArgs: [targetId],
      );
      if (uRows.isEmpty) return 'Không tìm thấy độc giả.';
      final u = NguoiDung.fromMap(uRows.first);
      if (u.biKhoa) return 'Tài khoản độc giả đang bị khóa.';
      if (u.laThuThu) return 'Thủ thư không mượn sách trên tài khoản này.';

      final dangMuon =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM phieu_muon WHERE nguoi_dung_id = ? AND ngay_tra IS NULL',
              [targetId],
            ),
          ) ??
          0;
      if (dangMuon >= 3) return 'Đã mượn tối đa 3 cuốn.';

      final quaHan =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM phieu_muon WHERE nguoi_dung_id = ? AND ngay_tra IS NULL AND han_tra < ?',
              [targetId, todayIso()],
            ),
          ) ??
          0;
      if (quaHan > 0) {
        return 'Còn sách quá hạn. Trả sách trước khi mượn tiếp.';
      }

      final dangMuonSachNay =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM phieu_muon WHERE nguoi_dung_id = ? AND sach_id = ? AND ngay_tra IS NULL',
              [targetId, sachId],
            ),
          ) ??
          0;
      if (dangMuonSachNay > 0) return 'Đang mượn cuốn này.';

      final sRows = await txn.query(
        'sach',
        where: 'id = ?',
        whereArgs: [sachId],
      );
      if (sRows.isEmpty) return 'Không tìm thấy sách.';
      final sl = sRows.first['so_luong'] as int;
      if (sl <= 0) return 'Sách đã hết.';

      await txn.insert('phieu_muon', {
        'nguoi_dung_id': targetId,
        'sach_id': sachId,
        'ngay_muon': todayIso(),
        'han_tra': hanTraIso(),
      });
      await txn.rawUpdate(
        'UPDATE sach SET so_luong = so_luong - 1 WHERE id = ?',
        [sachId],
      );
      return null;
    }).then((msg) {
      notifyListeners();
      return msg;
    });
  }

  Future<String?> traSach(int phieuId) async {
    final db = await _db;
    return db.transaction((txn) async {
      final rows = await txn.query(
        'phieu_muon',
        where: 'id = ?',
        whereArgs: [phieuId],
      );
      if (rows.isEmpty) return 'Không tìm thấy phiếu.';
      if (rows.first['ngay_tra'] != null) return 'Phiếu đã trả.';
      await txn.update(
        'phieu_muon',
        {'ngay_tra': todayIso()},
        where: 'id = ?',
        whereArgs: [phieuId],
      );
      await txn.rawUpdate(
        'UPDATE sach SET so_luong = so_luong + 1 WHERE id = ?',
        [rows.first['sach_id']],
      );
      return null;
    }).then((msg) {
      notifyListeners();
      return msg;
    });
  }
}
