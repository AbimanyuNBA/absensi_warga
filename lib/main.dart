import 'package:flutter/material.dart'; // <-- Ubah dari material_ui menjadi flutter/material
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/list_warga_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://kcgowlxeasyuywnxtrko.supabase.co',
    publishableKey: 'sb_publishable_D7sSumyfzz5G75p0PAz39A_qTQqWDeg',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CRUD Warga',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const ListWargaScreen(),
    );
  }
}