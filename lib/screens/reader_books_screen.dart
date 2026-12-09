import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../models.dart';
import '../widgets.dart';
import 'book_detail_screen.dart';

class ReaderBooksScreen extends StatefulWidget {
  const ReaderBooksScreen({super.key});

  @override
  State<ReaderBooksScreen> createState() => _ReaderBooksScreenState();
}

class _ReaderBooksScreenState extends State<ReaderBooksScreen> {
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
      appBar: AppBar(title: const Text('Khám phá sách')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _tim,
              decoration: const InputDecoration(
                hintText: 'Tìm sách hoặc tác giả',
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
                if (books.isEmpty) return const EmptyHint('Không tìm thấy sách.');
                return ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (context, i) {
                    final b = books[i];
                    return ListTile(
                      title: Text(b.tieuDe),
                      subtitle: Text('${b.tacGia} · ${b.tenTheLoai}'),
                      trailing: Text(b.soLuong > 0 ? 'Còn ${b.soLuong}' : 'Hết'),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => BookDetailScreen(sachId: b.id),
                          ),
                        );
                      },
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
