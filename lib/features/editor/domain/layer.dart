import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

enum LayerType { image, text, sticker, audio }
enum LayerAnimationType { none, fade, scale, slide, typewriter, shake, pulse, shimmer }
enum TransitionType { none, fade, dissolve, wipe, slide }

class Keyframe {
  final double time; // Relative to layer start
  final double? opacity;
  final double? scale;
  final Offset? position;

  Keyframe({required this.time, this.opacity, this.scale, this.position});

  Map<String, dynamic> toMap() => {
    'time': time,
    'opacity': opacity,
    'scale': scale,
    'posX': position?.dx,
    'posY': position?.dy,
  };

  factory Keyframe.fromMap(Map<dynamic, dynamic> map) => Keyframe(
    time: (map['time'] as num).toDouble(),
    opacity: (map['opacity'] as num?)?.toDouble(),
    scale: (map['scale'] as num?)?.toDouble(),
    position: map['posX'] != null ? Offset((map['posX'] as num).toDouble(), (map['posY'] as num).toDouble()) : null,
  );
}

class Layer {
  final String id;
  final LayerType type;
  final String content; // Path for image/sticker, string for text
  final Offset position;
  final double scale;
  final double rotation;
  final bool isVisible;
  final String? fontFamily;
  final int? color; // text color
  final int? backgroundColor; // background box color
  final double? letterSpacing;
  final double? fontSize;
  final int? shadowColor;
  final double? shadowBlur;
  final LayerAnimationType animationType;
  final Duration animationDuration;
  final bool isLooping;
  final double opacity;
  final TextStyle? textStyle;
  final double startTime; // in seconds
  final double clipDuration; // in seconds
  final double speed; // 1.0 is normal
  final double volume; // 0.0 to 1.0
  final TransitionType transitionIn;
  final TransitionType transitionOut;
  final double transitionDuration;
  final List<Keyframe> keyframes;

  Layer({
    required this.id,
    required this.type,
    required this.content,
    this.position = Offset.zero,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.isVisible = true,
    this.textStyle,
    this.opacity = 1.0,
    this.fontFamily,
    this.color,
    this.backgroundColor,
    this.letterSpacing,
    this.fontSize,
    this.shadowColor,
    this.shadowBlur,
    this.animationType = LayerAnimationType.none,
    this.animationDuration = const Duration(milliseconds: 800),
    this.isLooping = false,
    this.startTime = 0.0,
    this.clipDuration = 5.0, // Default 5s clip
    this.speed = 1.0,
    this.volume = 1.0,
    this.transitionIn = TransitionType.none,
    this.transitionOut = TransitionType.none,
    this.transitionDuration = 0.5,
    this.keyframes = const [],
  });

  Layer copyWith({
    String? id,
    LayerType? type,
    String? content,
    Offset? position,
    double? scale,
    double? rotation,
    bool? isVisible,
    TextStyle? textStyle,
    double? opacity,
    String? fontFamily,
    int? color,
    int? backgroundColor,
    double? letterSpacing,
    double? fontSize,
    int? shadowColor,
    double? shadowBlur,
    LayerAnimationType? animationType,
    Duration? animationDuration,
    bool? isLooping,
    double? startTime,
    double? clipDuration,
    double? speed,
    double? volume,
    TransitionType? transitionIn,
    TransitionType? transitionOut,
    double? transitionDuration,
    List<Keyframe>? keyframes,
  }) {
    return Layer(
      id: id ?? this.id,
      type: type ?? this.type,
      content: content ?? this.content,
      position: position ?? this.position,
      scale: scale ?? this.scale,
      rotation: rotation ?? this.rotation,
      isVisible: isVisible ?? this.isVisible,
      textStyle: textStyle ?? this.textStyle,
      opacity: opacity ?? this.opacity,
      fontFamily: fontFamily ?? this.fontFamily,
      color: color ?? this.color,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      fontSize: fontSize ?? this.fontSize,
      shadowColor: shadowColor ?? this.shadowColor,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      animationType: animationType ?? this.animationType,
      animationDuration: animationDuration ?? this.animationDuration,
      isLooping: isLooping ?? this.isLooping,
      startTime: startTime ?? this.startTime,
      clipDuration: clipDuration ?? this.clipDuration,
      speed: speed ?? this.speed,
      volume: volume ?? this.volume,
      transitionIn: transitionIn ?? this.transitionIn,
      transitionOut: transitionOut ?? this.transitionOut,
      transitionDuration: transitionDuration ?? this.transitionDuration,
      keyframes: keyframes ?? this.keyframes,
    );
  }

  factory Layer.image(String path) => Layer(
        id: const Uuid().v4(),
        type: LayerType.image,
        content: path,
        position: const Offset(0.5, 0.5),
      );

  factory Layer.text(String text) => Layer(
        id: const Uuid().v4(),
        type: LayerType.text,
        content: text,
        position: const Offset(0.5, 0.5),
        color: Colors.white.value,
        fontSize: 24.0,
        fontFamily: 'Roboto',
      );

  factory Layer.sticker(String emoji) => Layer(
        id: const Uuid().v4(),
        type: LayerType.sticker,
        content: emoji,
        position: const Offset(0.5, 0.5),
        scale: 2.0,
      );

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'content': content,
      'position_dx': position.dx,
      'position_dy': position.dy,
      'scale': scale,
      'rotation': rotation,
      'isVisible': isVisible,
      'fontFamily': fontFamily,
      'color': color,
      'backgroundColor': backgroundColor,
      'letterSpacing': letterSpacing,
      'fontSize': fontSize,
      'shadowColor': shadowColor,
      'shadowBlur': shadowBlur,
      'animationType': animationType.name,
      'animationDurationMs': animationDuration.inMilliseconds,
      'isLooping': isLooping,
      'opacity': opacity,
      'startTime': startTime,
      'clipDuration': clipDuration,
      'speed': speed,
      'volume': volume,
      'transitionIn': transitionIn.index,
      'transitionOut': transitionOut.index,
      'transitionDuration': transitionDuration,
      'keyframes': keyframes.map((k) => k.toMap()).toList(),
    };
  }

  factory Layer.fromMap(Map<dynamic, dynamic> map) {
    return Layer(
      id: map['id'] as String,
      type: LayerType.values.byName(map['type'] as String),
      content: map['content'] as String,
      position: Offset((map['position_dx'] as num).toDouble(), (map['position_dy'] as num).toDouble()),
      scale: (map['scale'] as num).toDouble(),
      rotation: (map['rotation'] as num).toDouble(),
      isVisible: map['isVisible'] as bool,
      fontFamily: map['fontFamily'] as String?,
      color: map['color'] as int?,
      backgroundColor: map['backgroundColor'] as int?,
      letterSpacing: map['letterSpacing'] as double?,
      fontSize: map['fontSize'] as double?,
      shadowColor: map['shadowColor'] as int?,
      shadowBlur: map['shadowBlur'] as double?,
      animationType: LayerAnimationType.values.byName(map['animationType'] as String),
      animationDuration: Duration(milliseconds: map['animationDurationMs'] as int),
      isLooping: map['isLooping'] as bool,
      opacity: (map['opacity'] as num).toDouble(),
      startTime: (map['startTime'] as num?)?.toDouble() ?? 0.0,
      clipDuration: (map['clipDuration'] as num?)?.toDouble() ?? 5.0,
      speed: (map['speed'] as num?)?.toDouble() ?? 1.0,
      volume: (map['volume'] as num?)?.toDouble() ?? 1.0,
      transitionIn: TransitionType.values[(map['transitionIn'] as int?) ?? 0],
      transitionOut: TransitionType.values[(map['transitionOut'] as int?) ?? 0],
      transitionDuration: (map['transitionDuration'] as num?)?.toDouble() ?? 0.5,
      keyframes: (map['keyframes'] as List?)?.map((k) => Keyframe.fromMap(k)).toList() ?? [],
    );
  }
}
