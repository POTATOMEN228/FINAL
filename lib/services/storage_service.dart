import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/diary_entry.dart';

class StorageService {
  static const String _keyDiaryEntries = 'geotagged_diary_entries';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> getInstance() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  List<DiaryEntry> getDiaryEntries() {
    final String? jsonString = _prefs.getString(_keyDiaryEntries);
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
      return jsonList
          .map((item) => DiaryEntry.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<bool> saveDiaryEntries(List<DiaryEntry> entries) async {
    final List<Map<String, dynamic>> jsonList =
        entries.map((e) => e.toJson()).toList();
    return await _prefs.setString(_keyDiaryEntries, jsonEncode(jsonList));
  }

  Future<bool> clearDiaryEntries() async {
    return await _prefs.remove(_keyDiaryEntries);
  }
}
