# Face Attendance App Documentation

## Overview
The Face Attendance App is a mobile application developed with Flutter that uses face recognition technology to register employees and mark their attendance. It provides a robust, offline-capable solution for workforce management by leveraging on-device machine learning.

## Architecture
The application follows a clean, modular architecture with a focus on separation of concerns.

### Tech Stack
- **Framework**: Flutter (Dart)
- **State Management**: Provider & ViewModel pattern
- **Dependency Injection**: GetIt
- **Local Database**: Drift (SQLite)
- **Face Detection**: Google ML Kit (Face Detection)
- **Face Recognition**: TensorFlow Lite (MobileFaceNet model)
- **Camera Handling**: Camera package

### Project Structure
- `lib/src/core`: Shared core components.
    - `database`: Database definitions and tables.
    - `services`: Singleton services for ML and Camera.
- `lib/src/features`: Business features of the application.
    - `registration`: Logic and UI for adding new employees.
    - `attendance`: Logic and UI for identifying employees and marking attendance.
    - `employees`: Employee management (listing and deleting).
    - `home`: Navigation and entry point.

## Features

### 1. Employee Registration
- Captures a high-quality photo using the device camera.
- Detects the face in the image using Google ML Kit.
- Generates a unique 128-dimensional facial embedding (feature vector) using the MobileFaceNet TFLite model.
- Stores the employee's name and facial embedding in the local SQLite database.

### 2. Attendance Marking
- Captures a real-time photo of the person.
- Extracts the facial embedding of the detected face.
- Compares the new embedding against all stored embeddings in the database using **Euclidean Distance**.
- Identifies the employee if a match is found within a predefined threshold (currently set to 1.0).

### 3. Employee Management
- Displays a list of all registered employees.
- Provides the ability to delete employee records from the database.

## Core Services

### MLService (`lib/src/core/services/ml_service.dart`)
This service encapsulates the machine learning logic.
- **Face Detector**: Uses Google ML Kit's Face Detector to locate faces and landmarks.
- **Interpreter**: Manages the MobileFaceNet TFLite model.
- **`predict` method**:
    1. Crops the detected face from the original image.
    2. Resizes the cropped face to 112x112 pixels.
    3. Normalizes the pixel values.
    4. Runs the TFLite model to generate facial embeddings.

### CameraService (`lib/src/core/services/camera_service.dart`)
- Handles camera initialization.
- Manages camera lifecycle and provides access to the `CameraController`.
- Facilitates capturing images.

## Database

### AppDatabase (`lib/src/core/database/database.dart`)
Powered by **Drift**, the database provides a type-safe interface for SQLite.

#### Employees Table:
- `id`: Primary key (Auto-incrementing integer).
- `name`: String (Employee's name).
- `embedding`: String (JSON-encoded list of doubles representing the facial feature vector).

## Workflow

### Registration Workflow:
1. User enters the employee's name.
2. User captures a photo.
3. System validates if exactly one face is detected.
4. System generates facial embedding.
5. Record is saved to the database.

### Attendance Workflow:
1. User captures a photo.
2. System detects the face.
3. System generates facial embedding.
4. System calculates the Euclidean distance between this embedding and all embeddings in the database.
5. The employee with the smallest distance (below the threshold) is identified.
6. Attendance is marked for that employee.
