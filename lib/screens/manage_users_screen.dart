import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';

class ManageUsersScreen extends StatelessWidget {
  const ManageUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý độc giả')),
      body: FutureBuilder<List<NguoiDung>>(
        future: state.docGia(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final users = snap.data!;
          if (users.isEmpty) return const EmptyHint('Chưa có độc giả.');
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, i) {
              final u = users[i];
              return SwitchListTile(
                title: Text(u.hoTen),
                subtitle: Text(
                  u.biKhoa ? '${u.email} · đang khóa' : u.email,
                ),
                value: !u.biKhoa,
                onChanged: (mo) async {
                  await state.khoaDocGia(u.id, !mo);
                  if (context.mounted) {
                    baoOk(
                      context,
                      mo ? 'Đã mở khóa ${u.hoTen}.' : 'Đã khóa ${u.hoTen}.',
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
