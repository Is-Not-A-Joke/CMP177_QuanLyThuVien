import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';

class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({super.key, required this.sachId});

  final int sachId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết sách')),
      body: FutureBuilder<Sach?>(
        future: state.sachTheoId(sachId),
        builder: (context, snap) {
          final b = snap.data;
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (b == null) return const EmptyHint('Không tìm thấy sách.');
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.tieuDe, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text('Tác giả: ${b.tacGia}'),
                Text('Thể loại: ${b.tenTheLoai}'),
                Text('Còn trong kho: ${b.soLuong}'),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: b.soLuong <= 0
                        ? null
                        : () async {
                            final err = await state.muonSach(b.id);
                            if (!context.mounted) return;
                            if (err != null) {
                              await baoLoi(context, err);
                            } else {
                              baoOk(context, 'Đã mượn. Hạn trả 14 ngày.');
                              Navigator.of(context).pop();
                            }
                          },
                    child: Text(b.soLuong <= 0 ? 'Hết sách' : 'Mượn sách'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
