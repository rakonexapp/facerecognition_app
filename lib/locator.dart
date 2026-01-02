import 'package:get_it/get_it.dart';
import 'src/core/database/database.dart';
import 'src/core/services/ml_service.dart';
import 'src/core/services/camera_service.dart';

final locator = GetIt.instance;

void setupLocator() {
  locator.registerLazySingleton<AppDatabase>(() => AppDatabase());
  locator.registerLazySingleton<MLService>(() => MLService());
  locator.registerLazySingleton<CameraService>(() => CameraService());
}
