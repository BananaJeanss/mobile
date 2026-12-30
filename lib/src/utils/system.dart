import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Various system utilities.
class const System._() {
  static const _channel = MethodChannel('mobile.lichess.org/system');

  static const instance = System._();

  /// Returns the system total RAM in megabytes.
  Future<int?> getTotalRam() async {
    try {
      return await _channel.invokeMethod<int>('getTotalRam');
    } on PlatformException catch (e) {
      debugPrint('Failed to get total RAM: ${e.message}');
      return null;
    } on MissingPluginException catch (_) {
      return null;
    }
  }

  /// Returns the default browser's package name and version, or `null` if it can't be determined.
  ///
  /// Only available on Android (returns `null` on other platforms).
  Future<({String package, String? version})?> getDefaultBrowser() async {
    if (!Platform.isAndroid) {
      return null;
    }
    try {
      final info = await _channel.invokeMapMethod<String, String?>('getDefaultBrowser');
      final package = info?['package'];
      if (package == null) {
        return null;
      }
      return (package: package, version: info?['version']);
    } on PlatformException catch (e) {
      debugPrint('Failed to get default browser: ${e.message}');
      return null;
    } on MissingPluginException catch (_) {
      return null;
    }
  }

  /// Opens [uri] in the system browser, outside the app.
  ///
  /// On Android the intent is explicitly targeted at the default browser package, so that URLs
  /// which are also declared as App Links (for example the 8-character lichess.org paths matched
  /// by `/........`) are not routed back into the app and dropped by the app link handler.
  ///
  /// Returns `true` if the browser was launched.
  Future<bool> openInBrowser(Uri uri) async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final launched = await _channel.invokeMethod<bool>('openInBrowser', {'url': '$uri'});
        return launched ?? false;
      } on PlatformException catch (e) {
        debugPrint('Failed to open $uri in the browser: ${e.message}');
        return false;
      } on MissingPluginException catch (_) {
        return false;
      }
    }
    return await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  }

  /// Clear all user data from the app.
  ///
  /// Only available on Android.
  Future<bool> clearUserData() async {
    if (Platform.isAndroid) {
      try {
        final result = await _channel.invokeMethod<bool>('clearApplicationUserData');
        return result ?? false;
      } on PlatformException catch (e) {
        debugPrint('Failed to clear user data: ${e.message}');
        return false;
      }
    }

    throw UnimplementedError('This method is only available on Android');
  }
}

/// A provider that returns OS version of an Android device.
final androidVersionProvider = FutureProvider<AndroidBuildVersion?>((ref) async {
  if (!Platform.isAndroid) {
    return null;
  }
  final info = await DeviceInfoPlugin().androidInfo;
  return info.version;
});
