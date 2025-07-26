import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'face_landmark_painter.dart';

class FaceDetectorView extends StatefulWidget {
  const FaceDetectorView({Key? key}) : super(key: key);

  @override
  State<FaceDetectorView> createState() => _FaceDetectorViewState();
}

class _FaceDetectorViewState extends State<FaceDetectorView> {
  late CameraController _controller;
  Future<void>? _initializeControllerFuture;
  late FaceDetector _faceDetector;
  List<Face> _faces = [];
  Size? _imageSize;
  Timer? _throttleTimer;
  bool _faceDetected = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
            (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _initializeControllerFuture = _controller.initialize();

      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.accurate,
          enableLandmarks: true,
        ),
      );

      await _initializeControllerFuture;

      _controller.startImageStream((CameraImage image) {
        if (_throttleTimer?.isActive ?? false) return;

        _throttleTimer = Timer(const Duration(milliseconds: 500), () async {
          final inputImage = _processCameraImage(image);
          final faces = await _faceDetector.processImage(inputImage);

          if (mounted) {
            setState(() {
              _faces = faces;
              _imageSize = Size(image.width.toDouble(), image.height.toDouble());
              _faceDetected = faces.isNotEmpty;
            });
          }
        });
      });

      setState(() {});
    } catch (e) {
      debugPrint("Camera init failed: $e");
    }
  }

  InputImage _processCameraImage(CameraImage image) {
    final WriteBuffer allBytes = WriteBuffer();
    for (Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: InputImageRotation.rotation0deg,
      format: InputImageFormat.nv21,
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: metadata,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _faceDetector.close();
    _throttleTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_initializeControllerFuture == null || _imageSize == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            final originalWidth = _controller.value.previewSize!.height;
            final originalHeight = _controller.value.previewSize!.width;

            return Center(
              child: SizedBox(
                width: originalWidth * 1.5,
                height: originalHeight * 1.5,
                child: Stack(
                  children: [
                    CameraPreview(_controller),
                    CustomPaint(
                      painter: FaceLandmarkPainter(
                        faces: _faces,
                        imageSize: _imageSize!,
                        isFrontCamera: true,
                      ),
                    ),
                    if (_faceDetected)
                      Positioned(
                        top: 40,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.red.withOpacity(0.8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              "👀 얼굴 감지됨!",
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }
}
