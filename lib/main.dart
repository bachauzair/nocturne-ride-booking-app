import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'map_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  runApp(const NocturneApp());
}

const mint = Color(0xFFBCF6CF);
const surface = Color(0xFF171E20);

class NocturneApp extends StatelessWidget {
  const NocturneApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nocturne • Move beautifully',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF101719),
      colorScheme: const ColorScheme.dark(primary: mint, surface: surface),
      useMaterial3: true,
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: Color(0xFFABB5B5)),
      ),
    ),
    home: const MapScreen(),
  );
}
