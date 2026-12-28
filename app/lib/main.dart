import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home_shell.dart';
import 'services/area_king_controller.dart';
import 'theme/area_king_theme.dart';

const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var supabaseReady = false;
  if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
    supabaseReady = true;
  }

  final controller = AreaKingController(supabaseEnabled: supabaseReady);
  runApp(AreaKingApp(controller: controller));
}

class AreaKingApp extends StatelessWidget {
  final AreaKingController controller;

  const AreaKingApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Area King',
      debugShowCheckedModeBanner: false,
      theme: AreaKingTheme.dark(),
      home: HomeShell(controller: controller),
    );
  }
}
