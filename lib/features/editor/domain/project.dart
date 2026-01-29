import 'package:uuid/uuid.dart';

class Project {
  final String id;
  final String name;
  final String? thumbnailPath;
  final DateTime lastModified;
  final String originalImagePath;
  final Map<String, dynamic> stateData;

  Project({
    String? id,
    required this.name,
    this.thumbnailPath,
    required this.lastModified,
    required this.originalImagePath,
    required this.stateData,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'thumbnailPath': thumbnailPath,
      'lastModified': lastModified.toIso8601String(),
      'originalImagePath': originalImagePath,
      'stateData': stateData,
    };
  }

  factory Project.fromMap(Map<dynamic, dynamic> map) {
    return Project(
      id: map['id'] as String,
      name: map['name'] as String,
      thumbnailPath: map['thumbnailPath'] as String?,
      lastModified: DateTime.parse(map['lastModified'] as String),
      originalImagePath: map['originalImagePath'] as String,
      stateData: Map<String, dynamic>.from(map['stateData'] as Map),
    );
  }
}
