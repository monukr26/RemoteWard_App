import 'package:get_it/get_it.dart';

import '../../data/repositories/feedback_repository.dart';
import '../../logic/auth_bloc/auth_bloc.dart';
import '../../logic/export_cubit/export_cubit.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../services/auth_service.dart';
import '../services/biometric_service.dart';
import '../services/database_service.dart';
import '../services/device_metadata_service.dart';
import '../services/media_service.dart';
import '../services/storage_service.dart';

/// Global [GetIt] dependency injection container.
final GetIt sl = GetIt.instance;

/// Registers all core services, repositories, and presentation BLoCs/Cubits.
Future<void> setupServiceLocator() async {
  // Core Platform & Persistence Services
  if (!sl.isRegistered<DatabaseService>()) {
    sl.registerLazySingleton<DatabaseService>(DatabaseService.new);
  }
  if (!sl.isRegistered<StorageService>()) {
    sl.registerLazySingleton<StorageService>(StorageService.new);
  }
  if (!sl.isRegistered<AuthService>()) {
    sl.registerLazySingleton<AuthService>(AuthService.new);
  }
  if (!sl.isRegistered<BiometricService>()) {
    sl.registerLazySingleton<BiometricService>(BiometricService.new);
  }
  if (!sl.isRegistered<DeviceMetadataService>()) {
    sl.registerLazySingleton<DeviceMetadataService>(DeviceMetadataService.new);
  }
  if (!sl.isRegistered<MediaService>()) {
    sl.registerLazySingleton<MediaService>(MediaService.new);
  }

  // Repositories
  if (!sl.isRegistered<FeedbackRepository>()) {
    sl.registerLazySingleton<FeedbackRepository>(
      () => FeedbackRepositoryImpl(
        databaseService: sl<DatabaseService>(),
        storageService: sl<StorageService>(),
        deviceMetadataService: sl<DeviceMetadataService>(),
      ),
    );
  }

  // BLoCs & Cubits
  if (!sl.isRegistered<AuthBloc>()) {
    sl.registerFactory<AuthBloc>(
      () => AuthBloc(authService: sl<AuthService>()),
    );
  }
  if (!sl.isRegistered<FeedbackFormBloc>()) {
    sl.registerFactory<FeedbackFormBloc>(
      () => FeedbackFormBloc(
        feedbackRepository: sl<FeedbackRepository>(),
        mediaService: sl<MediaService>(),
      ),
    );
  }
  if (!sl.isRegistered<ExportCubit>()) {
    sl.registerFactory<ExportCubit>(
      () => ExportCubit(
        biometricService: sl<BiometricService>(),
        feedbackRepository: sl<FeedbackRepository>(),
      ),
    );
  }
}
