import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';
import 'book_form_screen.dart';

class ManageBooksScreen extends StatefulWidget {
  const ManageBooksScreen({super.key});

  @override
  State<ManageBooksScreen> createState() => _ManageBooksScreenState();
}

class _ManageBooksScreenState extends State<ManageBooksScreen> {
  final _tim = TextEditingController();
  int? _theLoaiId;

  @override
  void dispose() {
    _tim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý sách')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const BookFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Thêm sách'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _tim,
              decoration: const InputDecoration(
                hintText: 'Tìm theo tiêu đề hoặc tác giả',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          FutureBuilder<List<TheLoai>>(
            future: state.theLoai(),
            builder: (context, snap) {
              final cats = snap.data ?? const <TheLoai>[];
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('Tất cả'),
                      selected: _theLoaiId == null,
                      onSelected: (_) => setState(() => _theLoaiId = null),
                    ),
                    for (final c in cats) ...[
                      const SizedBox(width: 8),
                      FilterChip(
                        label: Text(c.ten),
                        selected: _theLoaiId == c.id,
                        onSelected: (_) => setState(() => _theLoaiId = c.id),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: FutureBuilder<List<Sach>>(
              future: state.sach(tuKhoa: _tim.text, theLoaiId: _theLoaiId),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final books = snap.data!;
                if (books.isEmpty) return const EmptyHint('Chưa có sách.');
                return ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (context, i) {
                    final b = books[i];
                    return ListTile(
                      title: Text(b.tieuDe),
                      subtitle: Text(
                        '${b.tacGia} · ${b.tenTheLoai} · còn ${b.soLuong}',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'sua') {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => BookFormScreen(sach: b),
                              ),
                            );
                          } else if (v == 'xoa') {
                            if (!await xacNhan(
                              context,
                              'Xóa sách "${b.tieuDe}"?',
                            )) {
                              return;
                            }
                            try {
                              await state.xoaSach(b.id);
                              if (context.mounted) baoOk(context, 'Đã xóa sách.');
                            } on AppException catch (e) {
                              if (context.mounted) await baoLoi(context, e.message);
                            }
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'sua', child: Text('Sửa')),
                          PopupMenuItem(value: 'xoa', child: Text('Xóa')),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
