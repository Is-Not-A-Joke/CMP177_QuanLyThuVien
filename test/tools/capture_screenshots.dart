import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quan_ly_thu_vien/app_state.dart';
import 'package:quan_ly_thu_vien/database.dart';
import 'package:quan_ly_thu_vien/main.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _fontDir = '/home/tpc-pascal/flutter/bin/cache/artifacts/material_fonts';

/// Test mặc định chỉ có font Ahem (ô vuông); nạp Roboto + MaterialIcons để ảnh chụp có chữ thật.
Future<void> loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('$_fontDir/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Italic.ttf',
    'Roboto-Medium.ttf',
    'Roboto-MediumItalic.ttf',
    'Roboto-Bold.ttf',
    'Roboto-BoldItalic.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

const _out = '/home/tpc-pascal/Work/bao-cao-LTTTBDD/output/images';

AppState fresh() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final path =
      '/tmp/opencode/thuvien_shot_${DateTime.now().microsecondsSinceEpoch}.db';
  return AppState(helper: DatabaseHelper(path: path));
}

/// Cho phép FutureBuilder/sqflite (async thật) hoàn tất rồi mới vẽ frame.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
}

Future<void> save(WidgetTester tester, String name) async {
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.5);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> pumpApp(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(411, 891);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(RepaintBoundary(child: ThuVienApp(state: state)));
  await settle(tester);
}

Future<void> login(WidgetTester tester, AppState state, String email) async {
  await tester.runAsync(() => state.dangNhap(email, '123456'));
  await settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Directory('/tmp/opencode').createSync(recursive: true);

  testWidgets('chụp ảnh màn hình cho báo cáo', (tester) async {
    debugDisableShadows = false; // bật lại bóng đổ thật thay vì viền đen khi chạy test
    await loadFonts();
    final state = fresh();
    await tester.runAsync(() => state.helper.database);

    await pumpApp(tester, state);
    await save(tester, '01-dang-nhap');

    await tester.tap(find.text('Chưa có tài khoản? Đăng ký độc giả'));
    await settle(tester);
    await save(tester, '02-dang-ky');
    await tester.pageBack();
    await settle(tester);

    await login(tester, state, 'thuthu@thuvien.vn');
    await save(tester, '03-tong-quan-thu-thu');

    await tester.tap(find.text('Sách'));
    await settle(tester);
    await save(tester, '04-quan-ly-sach');

    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await save(tester, '05-them-sach');
    await tester.pageBack();
    await settle(tester);

    await tester.tap(find.text('Thể loại'));
    await settle(tester);
    await save(tester, '06-quan-ly-the-loai');

    await tester.tap(find.text('Mượn/Trả'));
    await settle(tester);
    await save(tester, '08-quan-ly-muon-tra');

    await tester.tap(find.text('Độc giả'));
    await settle(tester);
    await save(tester, '07-quan-ly-doc-gia');

    state.dangXuat();
    await settle(tester);
    await login(tester, state, 'binh@gmail.com');
    await save(tester, '09-kham-pha-sach');

    await tester.tap(find.text('Số đỏ'));
    await settle(tester);
    await save(tester, '10-chi-tiet-sach');
    await tester.pageBack();
    await settle(tester);

    await tester.tap(find.text('Phiếu mượn'));
    await settle(tester);
    await save(tester, '11-phieu-muon-cua-toi');

    await tester.tap(find.text('Tài khoản'));
    await settle(tester);
    await save(tester, '12-tai-khoan');

    await tester.runAsync(() => state.helper.close());
    debugDisableShadows = true;
  });
}
