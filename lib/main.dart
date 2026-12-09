import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app_state.dart';
import 'database.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(helper: DatabaseHelper()),
      child: const ThuVienApp(),
    ),
  );
}

class ThuVienApp extends StatelessWidget {
  const ThuVienApp({super.key, this.state});

  /// Injected in widget tests; production uses the provider from [main].
  final AppState? state;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'Quản lý thư viện',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        useMaterial3: true,
      ),
      home: Consumer<AppState>(
        builder: (context, s, _) {
          return s.currentUser == null
              ? const LoginScreen()
              : HomeShell(key: ValueKey(s.currentUser!.id));
        },
      ),
    );
    final injected = state;
    if (injected == null) return app;
    return ChangeNotifierProvider.value(value: injected, child: app);
  }
}
