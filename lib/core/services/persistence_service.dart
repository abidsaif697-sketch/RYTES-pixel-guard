import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';



class PersistenceService {
  static const String _settingsBox = 'settings';
  static const String _historyBox = 'history';
  static const String _projectsBox = 'projects';

  Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_settingsBox);
    await Hive.openBox(_historyBox);
    await Hive.openBox(_projectsBox);
  }

  Future<void> saveProject(Map<String, dynamic> projectMap) async {
    final box = Hive.box(_projectsBox);
    await box.put(projectMap['id'], projectMap);
  }

  List<Map<dynamic, dynamic>> getProjects() {
    final box = Hive.box(_projectsBox);
    return box.values.cast<Map<dynamic, dynamic>>().toList();
  }

  Future<void> deleteProject(String id) async {
    final box = Hive.box(_projectsBox);
    await box.delete(id);
  }

  Future<void> saveUserToken(String token) async {
    final box = Hive.box(_settingsBox);
    await box.put('token', token);
  }

  String? getUserToken() {
    final box = Hive.box(_settingsBox);
    return box.get('token');
  }

  Future<void> clearAuth() async {
    final box = Hive.box(_settingsBox);
    await box.delete('token');
  }
}

final persistenceServiceProvider = Provider((ref) => PersistenceService());
