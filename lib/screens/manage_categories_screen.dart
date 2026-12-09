import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';

class ManageCategoriesScreen extends StatelessWidget {
  const ManageCategoriesScreen({super.key});

  Future<void> _form(BuildContext context, {TheLoai? hienTai}) async {
    final ctl = TextEditingController(text: hienTai?.ten ?? '');
    final ten = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(hienTai == null ? 'Thêm thể loại' : 'Sửa thể loại'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tên thể loại'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Hủy')),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctl.text),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (ten == null || !context.mounted) return;
    final state = context.read<AppState>();
    try {
      if (hienTai == null) {
        await state.themTheLoai(ten);
      } else {
        await state.suaTheLoai(hienTai.id, ten);
      }
    } on AppException catch (e) {
      if (context.mounted) await baoLoi(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý thể loại')),
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: () => _form(context),
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<TheLoai>>(
        future: state.theLoai(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final cats = snap.data!;
          if (cats.isEmpty) return const EmptyHint('Chưa có thể loại.');
          return ListView.builder(
            itemCount: cats.length,
            itemBuilder: (context, i) {
              final c = cats[i];
              return ListTile(
                title: Text(c.ten),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _form(context, hienTai: c),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await xacNhan(context, 'Xóa thể loại "${c.ten}"?')) {
                          return;
                        }
                        try {
                          await state.xoaTheLoai(c.id);
                        } on AppException catch (e) {
                          if (context.mounted) await baoLoi(context, e.message);
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
