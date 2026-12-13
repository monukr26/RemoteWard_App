import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Snapshot of device hardware and OS telemetry attached to feedback entries.
class DeviceMetadata {
  const DeviceMetadata({
    required this.deviceModel,
    required this.osVersion,
    required this.appVersion,
  });

  final String deviceModel;
  final String osVersion;
  final String appVersion;
}

/// Low-level service gathering platform hardware and OS details.
class DeviceMetadataService {
  DeviceMetadataService({DeviceInfoPlugin? deviceInfo})
      : _deviceInfo = deviceInfo ?? DeviceInfoPlugin();

  static const String _defaultAppVersion = '1.0.0+1';

  final DeviceInfoPlugin _deviceInfo;

  Future<DeviceMetadata> capture() async {
    try {
      if (Platform.isAndroid) {
        final android = await _deviceInfo.androidInfo;
        final model = '${android.manufacturer} ${android.model}'.trim();
        final os = 'Android ${android.version.release} '
            '(API ${android.version.sdkInt})';
        return DeviceMetadata(
          deviceModel: model.isEmpty ? 'Android Device' : model,
          osVersion: os,
          appVersion: _defaultAppVersion,
        );
      }

      return DeviceMetadata(
        deviceModel: Platform.operatingSystem,
        osVersion: Platform.operatingSystemVersion,
        appVersion: _defaultAppVersion,
      );
    } catch (_) {
      return const DeviceMetadata(
        deviceModel: 'Unknown Device',
        osVersion: 'Unknown OS',
        appVersion: _defaultAppVersion,
      );
    }
  }
}
