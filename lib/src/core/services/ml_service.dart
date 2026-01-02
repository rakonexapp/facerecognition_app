import 'dart:math';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class MLService {
  late FaceDetector _faceDetector;
  Interpreter? _interpreter;

  bool _isModelLoaded = false;

  bool get isModelLoaded => _isModelLoaded;

  MLService() {
    _initializeFaceDetector();
    _loadModel();
  }

  void _initializeFaceDetector() {
    final options = FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableLandmarks: true,
      enableClassification: false,
    );
    _faceDetector = FaceDetector(options: options);
  }

  Future<void> _loadModel() async {
    try {
      final options = InterpreterOptions();
      _interpreter = await Interpreter.fromAsset(
        'assets/models/mobilefacenet.tflite',
        options: options,
      );
      _isModelLoaded = true;
      debugPrint('Model loaded successfully');
    } catch (e) {
      debugPrint('Failed to load model: $e');
    }
  }

  Future<List<Face>> getFaces(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    return await _faceDetector.processImage(inputImage);
  }

  // Predict method handles cropping the face and running it through TFLite
  Future<List<double>?> predict(String imagePath, Face face) async {
    if (_interpreter == null) return null;

    // 1. Load image from path
    final bytes = await File(imagePath).readAsBytes();
    final image = img.decodeImage(bytes);
    if (image == null) return null;

    // 2. Crop face from image
    double x = face.boundingBox.left;
    double y = face.boundingBox.top;
    double w = face.boundingBox.width;
    double h = face.boundingBox.height;

    // Ensure cropping is within bounds
    x = max(0, x);
    y = max(0, y);
    if (x + w > image.width) w = image.width - x;
    if (y + h > image.height) h = image.height - y;

    img.Image croppedImage = img.copyCrop(
      image,
      x: x.toInt(),
      y: y.toInt(),
      width: w.toInt(),
      height: h.toInt(),
    );

    // 3. Resize to 112x112 (standard for mobilefacenet)
    img.Image resizedImage = img.copyResize(
      croppedImage,
      width: 112,
      height: 112,
    );

    List input = _imageToFloatList(resizedImage);

    final outputShape = _interpreter!.getOutputTensor(0).shape;
    final outputType = _interpreter!.getOutputTensor(0).type;

    var outputBuffer = List.filled(
      outputShape.reduce((a, b) => a * b),
      0.0,
    ).reshape(outputShape);

    _interpreter!.run(input, outputBuffer);

    List<double> embedding = List<double>.from(outputBuffer[0]);
    return embedding;
  }

  List _imageToFloatList(img.Image image) {
    var convertedBytes = Float32List(1 * 112 * 112 * 3);
    var buffer = Float32List.view(convertedBytes.buffer);
    int pixelIndex = 0;
    for (var i = 0; i < 112; i++) {
      for (var j = 0; j < 112; j++) {
        var pixel = image.getPixel(j, i);
        // Normalize: (pixel - 128) / 128
        buffer[pixelIndex++] = (pixel.r - 128) / 128; // Red
        buffer[pixelIndex++] = (pixel.g - 128) / 128; // Green
        buffer[pixelIndex++] = (pixel.b - 128) / 128; // Blue
      }
    }
    return convertedBytes.reshape([1, 112, 112, 3]);
  }

  void dispose() {
    _faceDetector.close();
    _interpreter?.close();
  }
}
