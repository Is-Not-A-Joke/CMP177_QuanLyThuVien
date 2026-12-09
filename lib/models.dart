class NguoiDung {
  const NguoiDung({
    required this.id,
    required this.hoTen,
    required this.email,
    required this.vaiTro,
    required this.biKhoa,
  });

  final int id;
  final String hoTen;
  final String email;
  final String vaiTro; // thu_thu | doc_gia
  final bool biKhoa;

  bool get laThuThu => vaiTro == 'thu_thu';

  factory NguoiDung.fromMap(Map<String, Object?> m) => NguoiDung(
    id: m['id'] as int,
    hoTen: m['ho_ten'] as String,
    email: m['email'] as String,
    vaiTro: m['vai_tro'] as String,
    biKhoa: (m['bi_khoa'] as int) == 1,
  );
}

class TheLoai {
  const TheLoai({required this.id, required this.ten});

  final int id;
  final String ten;

  factory TheLoai.fromMap(Map<String, Object?> m) =>
      TheLoai(id: m['id'] as int, ten: m['ten'] as String);
}

class Sach {
  const Sach({
    required this.id,
    required this.tieuDe,
    required this.tacGia,
    required this.theLoaiId,
    required this.soLuong,
    this.tenTheLoai,
  });

  final int id;
  final String tieuDe;
  final String tacGia;
  final int theLoaiId;
  final int soLuong;
  final String? tenTheLoai;

  factory Sach.fromMap(Map<String, Object?> m) => Sach(
    id: m['id'] as int,
    tieuDe: m['tieu_de'] as String,
    tacGia: m['tac_gia'] as String,
    theLoaiId: m['the_loai_id'] as int,
    soLuong: m['so_luong'] as int,
    tenTheLoai: m['ten_the_loai'] as String?,
  );
}

class PhieuMuon {
  const PhieuMuon({
    required this.id,
    required this.nguoiDungId,
    required this.sachId,
    required this.ngayMuon,
    required this.hanTra,
    this.ngayTra,
    this.tieuDe,
    this.tacGia,
    this.tenNguoiMuon,
    this.emailNguoiMuon,
  });

  final int id;
  final int nguoiDungId;
  final int sachId;
  final String ngayMuon;
  final String hanTra;
  final String? ngayTra;
  final String? tieuDe;
  final String? tacGia;
  final String? tenNguoiMuon;
  final String? emailNguoiMuon;

  bool get daTra => ngayTra != null;
  bool get quaHan =>
      !daTra && hanTra.compareTo(DateTime.now().toIso8601String().substring(0, 10)) < 0;

  factory PhieuMuon.fromMap(Map<String, Object?> m) => PhieuMuon(
    id: m['id'] as int,
    nguoiDungId: m['nguoi_dung_id'] as int,
    sachId: m['sach_id'] as int,
    ngayMuon: m['ngay_muon'] as String,
    hanTra: m['han_tra'] as String,
    ngayTra: m['ngay_tra'] as String?,
    tieuDe: m['tieu_de'] as String?,
    tacGia: m['tac_gia'] as String?,
    tenNguoiMuon: m['ho_ten'] as String?,
    emailNguoiMuon: m['email'] as String?,
  );
}
