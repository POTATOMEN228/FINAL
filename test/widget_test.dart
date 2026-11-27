import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tasks/main.dart';
import 'package:tasks/models/diary_entry.dart';
import 'package:tasks/services/storage_service.dart';

void main() {
  group('DiaryEntry Serialization & Model Tests', () {
    test('toJson and fromJson convert DiaryEntry model correctly', () {
      final entry = DiaryEntry(
        id: '1001',
        imagePath: '/path/to/photo.jpg',
        caption: 'Campus Quad at Narxoz',
        latitude: 43.238949,
        longitude: 76.889709,
        accuracy: 12.4,
        timestamp: '2026-11-24 14:30:15',
      );

      final jsonMap = entry.toJson();
      expect(jsonMap['id'], '1001');
      expect(jsonMap['imagePath'], '/path/to/photo.jpg');
      expect(jsonMap['caption'], 'Campus Quad at Narxoz');
      expect(jsonMap['latitude'], 43.238949);
      expect(jsonMap['longitude'], 76.889709);
      expect(jsonMap['accuracy'], 12.4);
      expect(jsonMap['timestamp'], '2026-11-24 14:30:15');

      final deserialized = DiaryEntry.fromJson(jsonMap);
      expect(deserialized.id, '1001');
      expect(deserialized.imagePath, '/path/to/photo.jpg');
      expect(deserialized.caption, 'Campus Quad at Narxoz');
      expect(deserialized.latitude, 43.238949);
      expect(deserialized.longitude, 76.889709);
      expect(deserialized.accuracy, 12.4);
      expect(deserialized.timestamp, '2026-11-24 14:30:15');
    });

    test('formattedCoordinates formats N/S and E/W correctly', () {
      final entry1 = DiaryEntry(
        id: '1',
        imagePath: '',
        caption: '',
        latitude: 43.238949,
        longitude: 76.889709,
        accuracy: 5.0,
        timestamp: '',
      );
      expect(entry1.formattedCoordinates, '43.2389° N, 76.8897° E');

      final entry2 = DiaryEntry(
        id: '2',
        imagePath: '',
        caption: '',
        latitude: -12.3456,
        longitude: -45.6789,
        accuracy: 5.0,
        timestamp: '',
      );
      expect(entry2.formattedCoordinates, '12.3456° S, 45.6789° W');
    });
  });

  group('StorageService Unit Tests', () {
    test('Default diary entries fallback to empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      expect(storage.getDiaryEntries(), isEmpty);
    });

    test('Saving and loading diary entries persist in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final entries = [
        DiaryEntry(
          id: '101',
          imagePath: '/test/image.jpg',
          caption: 'Library Hall',
          latitude: 43.2380,
          longitude: 76.8890,
          accuracy: 8.5,
          timestamp: '2026-11-24 12:00:00',
        ),
      ];

      await storage.saveDiaryEntries(entries);

      final loaded = storage.getDiaryEntries();
      expect(loaded.length, 1);
      expect(loaded.first.caption, 'Library Hall');
      expect(loaded.first.latitude, 43.2380);
      expect(loaded.first.longitude, 76.8890);
    });
  });

  group('PhotoDiaryScreen Widget & Integration Tests', () {
    testWidgets('Renders all required UI sections correctly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      await tester.pumpWidget(NarxozPhotoDiaryApp(
        storageService: storage,
        initialEntries: const [],
      ));
      await tester.pumpAndSettle();

      expect(find.text('Narxoz Photo Journal'), findsOneWidget);
      expect(find.text('[ Captured Photo / Preview Box ]'), findsOneWidget);
      expect(find.byKey(const Key('take_photo_button')), findsOneWidget);
      expect(find.byKey(const Key('pick_gallery_button')), findsOneWidget);
      expect(find.byKey(const Key('fetch_gps_button')), findsOneWidget);
      expect(find.byKey(const Key('caption_text_field')), findsOneWidget);
      expect(find.byKey(const Key('save_entry_button')), findsOneWidget);
      expect(find.text('No Diary Entries Yet'), findsOneWidget);
    });

    testWidgets('Tapping Defense Info button shows defense Q&A dialog', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      await tester.pumpWidget(NarxozPhotoDiaryApp(
        storageService: storage,
        initialEntries: const [],
      ));
      await tester.pumpAndSettle();

      final defenseBtn = find.byKey(const Key('defense_info_button'));
      expect(defenseBtn, findsOneWidget);
      await tester.tap(defenseBtn);
      await tester.pumpAndSettle();

      expect(find.text('In-Class Defense Notes'), findsOneWidget);
      expect(find.textContaining('NSCameraUsageDescription'), findsWidgets);
      expect(find.textContaining('Don\'t ask again'), findsWidgets);
    });

    testWidgets('Renders initial diary entries and allows deletion', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = StorageService(prefs);

      final initialEntries = [
        DiaryEntry(
          id: 'test_id_1',
          imagePath: '/fake/path.png',
          caption: 'Campus Quad at Narxoz',
          latitude: 43.2389,
          longitude: 76.8897,
          accuracy: 10.0,
          timestamp: '2026-11-24 14:30:00',
        ),
      ];

      await tester.pumpWidget(NarxozPhotoDiaryApp(
        storageService: storage,
        initialEntries: initialEntries,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Campus Quad at Narxoz'), findsOneWidget);
      expect(find.text('43.2389° N, 76.8897° E'), findsOneWidget);

      final deleteBtn = find.byKey(const Key('delete_entry_button_test_id_1'));
      expect(deleteBtn, findsOneWidget);

      await tester.ensureVisible(deleteBtn);
      await tester.pumpAndSettle();

      await tester.tap(deleteBtn, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.text('Campus Quad at Narxoz'), findsNothing);
      expect(find.text('No Diary Entries Yet'), findsOneWidget);
    });
  });
}
