import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceLandmarkPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;
  final bool isFrontCamera;

  FaceLandmarkPainter({
    required this.faces,
    required this.imageSize,
    required this.isFrontCamera,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    final paint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0;

    for (final face in faces) {
      for (final entry in face.landmarks.entries) {
        final landmark = entry.value;
        if (landmark != null) {
          double x = landmark.position.x * scaleX;
          double y = landmark.position.y * scaleY;

          if (isFrontCamera) {
            x = size.width - x;
          }

          final offset = Offset(x, y);
          canvas.drawCircle(offset, 4.0, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant FaceLandmarkPainter oldDelegate) {
    return oldDelegate.faces != faces ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.isFrontCamera != isFrontCamera;
  }
}
