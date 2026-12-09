import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_thu_vien/app_state.dart';
import 'package:quan_ly_thu_vien/database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

int _n = 0;

AppState fileState() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  _n++;
  final path =
      '/tmp/opencode/thuvien_test_$_n.db';
  final f = File(path);
  if (f.existsSync()) f.deleteSync();
  return AppState(helper: DatabaseHelper(path: path));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Directory('/tmp/opencode').createSync(recursive: true);

  late AppState state;

  setUp(() async {
    state = fileState();
    await state.helper.database;
  });

  tearDown(() async {
    await state.helper.close();
  });

  test('đăng nhập thủ thư thành công', () async {
    await state.dangNhap('thuthu@thuvien.vn', '123456');
    expect(state.currentUser?.laThuThu, isTrue);
  });

  test('tài khoản bị khóa không đăng nhập được', () async {
    expect(
      () => state.dangNhap('cuong@gmail.com', '123456'),
      throwsA(isA<AppException>()),
    );
    expect(state.currentUser, isNull);
  });

  test('sai mật khẩu bị từ chối', () async {
    expect(
      () => state.dangNhap('an@gmail.com', 'sai'),
      throwsA(isA<AppException>()),
    );
  });

  test('độc giả mượn tối đa 3 cuốn, hết sách, quá hạn', () async {
    await state.dangNhap('binh@gmail.com', '123456');
    expect(await state.muonSach(1), isNull);
    expect(await state.muonSach(3), 'Đã mượn tối đa 3 cuốn.');

    state.dangXuat();
    await state.dangNhap('an@gmail.com', '123456');
    expect(
      await state.muonSach(1),
      'Còn sách quá hạn. Trả sách trước khi mượn tiếp.',
    );

    final phieu = await state.phieuMuon(nguoiDungId: state.currentUser!.id);
    final dangMuon = phieu.where((p) => !p.daTra).toList();
    expect(dangMuon, isNotEmpty);
    expect(await state.traSach(dangMuon.first.id), isNull);
    expect(await state.muonSach(1), isNull);

    expect(await state.muonSach(9), 'Sách đã hết.');
  });

  test('không xóa thể loại còn sách, không xóa sách có phiếu', () async {
    await state.dangNhap('thuthu@thuvien.vn', '123456');
    expect(() => state.xoaTheLoai(1), throwsA(isA<AppException>()));
    expect(() => state.xoaSach(2), throwsA(isA<AppException>()));
    await state.themTheLoai('Tạm');
    final cats = await state.theLoai();
    final tam = cats.firstWhere((c) => c.ten == 'Tạm');
    await state.xoaTheLoai(tam.id);
    expect((await state.theLoai()).any((c) => c.ten == 'Tạm'), isFalse);
  });

  test('trả sách cộng lại kho', () async {
    await state.dangNhap('binh@gmail.com', '123456');
    final truoc = (await state.sachTheoId(1))!.soLuong;
    expect(await state.muonSach(1), isNull);
    expect((await state.sachTheoId(1))!.soLuong, truoc - 1);
    final phieu = await state.phieuMuon(
      nguoiDungId: state.currentUser!.id,
      dangMuon: true,
    );
    final soDo = phieu.firstWhere((p) => p.sachId == 1);
    expect(await state.traSach(soDo.id), isNull);
    expect((await state.sachTheoId(1))!.soLuong, truoc);
  });
}
