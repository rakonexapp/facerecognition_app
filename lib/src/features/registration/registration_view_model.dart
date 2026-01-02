import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../core/services/camera_service.dart';
import '../../core/services/ml_service.dart';
import '../../core/database/database.dart';
import '../../../locator.dart';
import 'dart:convert';

class RegistrationViewModel extends ChangeNotifier {
  final CameraService _cameraService = locator<CameraService>();
  final MLService _mlService = locator<MLService>();
  final AppDatabase _database = locator<AppDatabase>();

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  XFile? _capturedImage;
  XFile? get capturedImage => _capturedImage;

  Face? _detectedFace;
  Face? get detectedFace => _detectedFace;

  Future<void> initialize() async {
    await _cameraService.initialize();
    notifyListeners();
  }

  CameraController? get cameraController => _cameraService.controller;

  Future<void> takePicture() async {
    _setBusy(true);
    _errorMessage = null;
    _detectedFace = null;

    try {
      final image = await _cameraService.takePicture();
      if (image != null) {
        _capturedImage = image;
        final faces = await _mlService.getFaces(image.path);
        if (faces.isEmpty) {
          _errorMessage = "No face detected!";
        } else if (faces.length > 1) {
          _errorMessage =
              "Multiple faces detected! Please ensure only one person is in the frame.";
        } else {
          _detectedFace = faces.first;
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
    }
    _setBusy(false);
  }

  Future<bool> registerUser(String name) async {
    if (_capturedImage == null || _detectedFace == null) {
      _errorMessage = "No face to register.";
      notifyListeners();
      return false;
    }
    _setBusy(true);
    try {
      final embedding = await _mlService.predict(
        _capturedImage!.path,
        _detectedFace!,
      );

      if (embedding != null) {
        await _database
            .into(_database.employees)
            .insert(
              EmployeesCompanion.insert(
                name: name,
                embedding: jsonEncode(embedding),
              ),
            );
        _setBusy(false);
        return true;
      } else {
        _errorMessage = "Failed to generate face embedding.";
      }
    } catch (e) {
      _errorMessage = "Registration failed: $e";
    }

    _setBusy(false);
    return false;
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }
}
