import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';

class MyLoansScreen extends StatelessWidget {
  const MyLoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: const Text('Phiếu mượn của tôi')),
      body: FutureBuilder<List<PhieuMuon>>(
        future: state.phieuMuon(nguoiDungId: user.id),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyHint('Bạn chưa mượn cuốn nào.');
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (context, i) {
              final p = list[i];
              final status = p.daTra
                  ? 'Đã trả ${formatNgay(p.ngayTra!)}'
                  : p.quaHan
                  ? 'Quá hạn — hạn ${formatNgay(p.hanTra)}'
                  : 'Đang mượn — hạn ${formatNgay(p.hanTra)}';
              return ListTile(
                title: Text(p.tieuDe ?? ''),
                subtitle: Text('${p.tacGia} · $status'),
                trailing: p.daTra
                    ? null
                    : FilledButton.tonal(
                        onPressed: () async {
                          final err = await state.traSach(p.id);
                          if (!context.mounted) return;
                          if (err != null) {
                            await baoLoi(context, err);
                          } else {
                            baoOk(context, 'Đã trả sách.');
                          }
                        },
                        child: const Text('Trả'),
                      ),
              );
            },
          );
        },
      ),
    );
  }
}
