import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

/// Hardware and OS metadata service backed by `device_info_plus`.
class DeviceInfoService {
  DeviceInfoService({DeviceInfoPlugin? deviceInfoPlugin})
      : _deviceInfoPlugin = deviceInfoPlugin ?? DeviceInfoPlugin();

  final DeviceInfoPlugin _deviceInfoPlugin;

  /// Captures the device descriptor formatted as:
  /// `"$manufacturer $model (Android $release, SDK $sdkInt)"`.
  Future<String> getDeviceInfo() async {
    try {
      if (Platform.isAndroid) {
        final android = await _deviceInfoPlugin.androidInfo;
        final manufacturer = android.manufacturer.trim();
        final model = android.model.trim();
        final release = android.version.release;
        final sdkInt = android.version.sdkInt;
        final label = '$manufacturer $model'.trim();
        return '${label.isEmpty ? 'Android Device' : label} '
            '(Android $release, SDK $sdkInt)';
      }

      return '${Platform.operatingSystem} (${Platform.operatingSystemVersion})';
    } catch (_) {
      return 'Unknown Device';
    }
  }
}
