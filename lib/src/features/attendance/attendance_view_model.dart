import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:math';
import 'dart:convert';
import '../../core/services/camera_service.dart';
import '../../core/services/ml_service.dart';
import '../../core/database/database.dart';
import '../../../locator.dart';

class AttendanceViewModel extends ChangeNotifier {
  final CameraService _cameraService = locator<CameraService>();
  final MLService _mlService = locator<MLService>();
  final AppDatabase _database = locator<AppDatabase>();

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _message;
  String? get message => _message;

  XFile? _capturedImage;
  XFile? get capturedImage => _capturedImage;

  Future<void> initialize() async {
    await _cameraService.initialize();
    notifyListeners();
  }

  CameraController? get cameraController => _cameraService.controller;

  Future<void> recognizeFace() async {
    _setBusy(true);
    _message = null;
    _capturedImage = null;

    try {
      final image = await _cameraService.takePicture();
      if (image == null) {
        _setBusy(false);
        return;
      }
      _capturedImage = image;

      final faces = await _mlService.getFaces(image.path);
      if (faces.isEmpty) {
        _message = "No face detected.";
      } else {
        final face = faces.first;
        final embedding = await _mlService.predict(image.path, face);

        if (embedding != null) {
          final match = await _findBestMatch(embedding);
          if (match != null) {
            _message = "Attendance Marked: ${match.name}";
          } else {
            _message = "User not found (Unknown Face).";
          }
        } else {
          _message = "Failed to generate embedding.";
        }
      }
    } catch (e) {
      _message = "Error: $e";
    }

    _setBusy(false);
  }

  Future<Employee?> _findBestMatch(List<double> newEmbedding) async {
    final employees = await _database.select(_database.employees).get();

    Employee? bestMatch;
    double minDistance = double.infinity;
    const double threshold = 1.0;

    for (var employee in employees) {
      List<double> storedEmbedding = List<double>.from(
        jsonDecode(employee.embedding),
      );
      double distance = _euclideanDistance(newEmbedding, storedEmbedding);

      if (distance < minDistance) {
        minDistance = distance;
        bestMatch = employee;
      }
    }

    if (minDistance < threshold) {
      return bestMatch;
    }
    return null;
  }

  double _euclideanDistance(List<double> e1, List<double> e2) {
    if (e1.length != e2.length) return double.infinity;
    double sum = 0.0;
    for (int i = 0; i < e1.length; i++) {
      sum += pow((e1[i] - e2[i]), 2);
    }
    return sqrt(sum);
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}
