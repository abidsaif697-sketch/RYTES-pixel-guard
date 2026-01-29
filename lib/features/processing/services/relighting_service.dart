import 'dart:math';
import 'package:flutter/material.dart';

class RelightingService {
  /// Calculates the light intensity at a given pixel based on the light source
  /// and a simulated normal map.
  /// In 2026, this would use a real depth-to-normal model.
  static double calculateIntensity({
    required Offset pixelCoord,
    required Offset lightPos,
    required Size imageSize,
    double ambient = 0.2,
    double diffuseStrength = 1.0,
  }) {
    // 1. Simulate a Normal Vector for this pixel.
    // We assume the subject is in the center, so normals "bulge" outwards from center.
    final centerX = imageSize.width / 2;
    final centerY = imageSize.height / 2;
    
    // Normal calculation: Bulging sphere-like center
    final dx = (pixelCoord.dx - centerX) / (imageSize.width / 2);
    final dy = (pixelCoord.dy - centerY) / (imageSize.height / 2);
    
    // Normalize z to create a smooth dome effect (z is "forward" towards camera)
    double dz = 1.0 - sqrt(dx * dx + dy * dy);
    dz = dz.clamp(0.1, 1.0); 
    
    final normal = _Vector3(dx, dy, dz).normalize();
    
    // 2. Calculate Light Vector
    // Light is at lightPos, but with a fixed height (z = 0.5)
    final lightVector = _Vector3(
      (lightPos.dx - pixelCoord.dx) / 100, // scaled for interaction
      (lightPos.dy - pixelCoord.dy) / 100,
      0.5, 
    ).normalize();
    
    // 3. Dot Product (Diffuse Shading)
    final dotProduct = normal.dot(lightVector);
    final diffuse = max(0.0, dotProduct) * diffuseStrength;
    
    return (ambient + diffuse).clamp(0.0, 1.0);
  }
}

class _Vector3 {
  final double x, y, z;
  _Vector3(this.x, this.y, this.z);

  _Vector3 normalize() {
    final mag = sqrt(x * x + y * y + z * z);
    if (mag == 0) return _Vector3(0, 0, 1);
    return _Vector3(x / mag, y / mag, z / mag);
  }

  double dot(_Vector3 other) => x * other.x + y * other.y + z * other.z;
}
