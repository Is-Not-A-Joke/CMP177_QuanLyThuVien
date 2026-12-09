import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tổng quan thư viện'),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            onPressed: () => state.dangXuat(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, int>>(
        future: state.thongKe(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final t = snap.data!;
          return GridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: 2,
            childAspectRatio: 1.2,
            children: [
              StatCard(
                label: 'Đầu sách',
                value: '${t['sach']}',
                icon: Icons.menu_book,
              ),
              StatCard(
                label: 'Thể loại',
                value: '${t['the_loai']}',
                icon: Icons.category,
              ),
              StatCard(
                label: 'Độc giả',
                value: '${t['doc_gia']}',
                icon: Icons.people,
              ),
              StatCard(
                label: 'Đang mượn',
                value: '${t['dang_muon']}',
                icon: Icons.assignment,
              ),
              StatCard(
                label: 'Quá hạn',
                value: '${t['qua_han']}',
                icon: Icons.warning_amber,
              ),
            ],
          );
        },
      ),
    );
  }
}
