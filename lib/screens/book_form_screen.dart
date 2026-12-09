import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';

class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.sach});

  final Sach? sach;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _tieuDe;
  late final TextEditingController _tacGia;
  late final TextEditingController _soLuong;
  int? _theLoaiId;
  bool _dangXuLy = false;

  @override
  void initState() {
    super.initState();
    final s = widget.sach;
    _tieuDe = TextEditingController(text: s?.tieuDe ?? '');
    _tacGia = TextEditingController(text: s?.tacGia ?? '');
    _soLuong = TextEditingController(text: '${s?.soLuong ?? 1}');
    _theLoaiId = s?.theLoaiId;
  }

  @override
  void dispose() {
    _tieuDe.dispose();
    _tacGia.dispose();
    _soLuong.dispose();
    super.dispose();
  }

  Future<void> _luu() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_theLoaiId == null) {
      await baoLoi(context, 'Chọn thể loại.');
      return;
    }
    setState(() => _dangXuLy = true);
    final state = context.read<AppState>();
    try {
      final sl = int.parse(_soLuong.text.trim());
      if (widget.sach == null) {
        await state.themSach(
          tieuDe: _tieuDe.text,
          tacGia: _tacGia.text,
          theLoaiId: _theLoaiId!,
          soLuong: sl,
        );
      } else {
        await state.suaSach(
          id: widget.sach!.id,
          tieuDe: _tieuDe.text,
          tacGia: _tacGia.text,
          theLoaiId: _theLoaiId!,
          soLuong: sl,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) await baoLoi(context, e.message);
    } finally {
      if (mounted) setState(() => _dangXuLy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sua = widget.sach != null;
    return Scaffold(
      appBar: AppBar(title: Text(sua ? 'Sửa sách' : 'Thêm sách')),
      body: FutureBuilder<List<TheLoai>>(
        future: context.read<AppState>().theLoai(),
        builder: (context, snap) {
          final cats = snap.data ?? const <TheLoai>[];
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _tieuDe,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nhập tiêu đề' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tacGia,
                  decoration: const InputDecoration(
                    labelText: 'Tác giả',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nhập tác giả' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _theLoaiId,
                  decoration: const InputDecoration(
                    labelText: 'Thể loại',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final c in cats)
                      DropdownMenuItem(value: c.id, child: Text(c.ten)),
                  ],
                  onChanged: (v) => setState(() => _theLoaiId = v),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _soLuong,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Số lượng',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    if (n == null || n < 0) return 'Số lượng không hợp lệ';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _dangXuLy ? null : _luu,
                  child: Text(_dangXuLy ? 'Đang lưu…' : 'Lưu'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
