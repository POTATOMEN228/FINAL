import 'package:flutter/material.dart';
import 'models/diary_entry.dart';
import 'screens/photo_diary_screen.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storageService = await StorageService.getInstance();
  final List<DiaryEntry> initialEntries = storageService.getDiaryEntries();

  runApp(
    NarxozPhotoDiaryApp(
      storageService: storageService,
      initialEntries: initialEntries,
    ),
  );
}

class NarxozPhotoDiaryApp extends StatelessWidget {
  final StorageService? storageService;
  final List<DiaryEntry>? initialEntries;

  const NarxozPhotoDiaryApp({
    super.key,
    this.storageService,
    this.initialEntries,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Narxoz Geotagged Photo Diary',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          primary: Colors.deepPurple,
          secondary: Colors.deepOrange,
        ),
      ),
      home: storageService != null
          ? PhotoDiaryScreen(
              storageService: storageService!,
              initialEntries: initialEntries ?? [],
            )
          : const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
    );
  }
}
