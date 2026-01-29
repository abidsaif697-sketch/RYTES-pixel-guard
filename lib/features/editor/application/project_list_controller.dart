import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/persistence_service.dart';

class ProjectListController extends StateNotifier<List<Map<dynamic, dynamic>>> {
  final PersistenceService _persistenceService;

  ProjectListController(this._persistenceService) : super([]) {
    loadProjects();
  }

  void loadProjects() {
    state = _persistenceService.getProjects();
  }

  Future<void> deleteProject(String id) async {
    await _persistenceService.deleteProject(id);
    loadProjects();
  }
}

final projectListControllerProvider = StateNotifierProvider<ProjectListController, List<Map<dynamic, dynamic>>>((ref) {
  return ProjectListController(ref.read(persistenceServiceProvider));
});
