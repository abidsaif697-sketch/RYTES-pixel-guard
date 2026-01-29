enum EditType {
  brightness,
  contrast,
  saturation,
  filter,
}

enum FilterType {
  none,
  greyscale,
  sepia,
  vintage,
  cinematic,
  cool,
  warm,
}

class EditAction {
  final String id;
  final EditType type;
  final double value;
  final FilterType? filterType;

  const EditAction({
    required this.id,
    required this.type,
    required this.value,
    this.filterType,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'value': value,
      'filterType': filterType?.name,
    };
  }

  factory EditAction.fromMap(Map<dynamic, dynamic> map) {
    return EditAction(
      id: map['id'] as String,
      type: EditType.values.byName(map['type'] as String),
      value: (map['value'] as num).toDouble(),
      filterType: map['filterType'] != null ? FilterType.values.byName(map['filterType'] as String) : null,
    );
  }
}
