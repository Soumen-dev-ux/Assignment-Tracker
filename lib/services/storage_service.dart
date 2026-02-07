
import 'package:shared_preferences/shared_preferences.dart';
import '../models/assignment.dart';
import 'dart:convert';

class StorageService {
  static const String _assignmentsKey = 'assignments';
  static const String _themeKey = 'theme_mode';

  Future<List<Assignment>> getAssignments() async {
    final prefs = await SharedPreferences.getInstance();
    final String? assignmentsString = prefs.getString(_assignmentsKey);

    if (assignmentsString != null) {
      final List<dynamic> decodedList = json.decode(assignmentsString);
      return decodedList.map((item) => Assignment.fromMap(item)).toList();
    }
    return [];
  }

  Future<void> saveAssignments(List<Assignment> assignments) async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = json.encode(
      assignments.map((assignment) => assignment.toMap()).toList(),
    );
    await prefs.setString(_assignmentsKey, encodedList);
  }

  Future<bool> getIsDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_themeKey) ?? false; // Default to light mode (false)
  }

  Future<void> saveIsDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, isDark);
  }

  Future<DateTime?> getStudyTargetTime() async {
    final prefs = await SharedPreferences.getInstance();
    final String? timeString = prefs.getString('study_target_time');
    if (timeString != null) {
      return DateTime.parse(timeString);
    }
    return null;
  }

  Future<void> saveStudyTargetTime(DateTime? time) async {
    final prefs = await SharedPreferences.getInstance();
    if (time == null) {
      await prefs.remove('study_target_time');
    } else {
      await prefs.setString('study_target_time', time.toIso8601String());
    }
  }
}
