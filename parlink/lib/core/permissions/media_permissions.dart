import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

enum MediaPermissionResult {
  granted,
  denied,
  permanentlyDenied,
}

abstract final class MediaPermissions {
  static Future<MediaPermissionResult> ensureFor(ImageSource source) async {
    // مرورگر خودش دسترسی را مدیریت می‌کند.
    if (kIsWeb) return MediaPermissionResult.granted;

    if (source == ImageSource.camera) {
      return _request(Permission.camera);
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return _requestPhotos();
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final photos = await _request(Permission.photos);
      if (photos == MediaPermissionResult.granted) {
        return photos;
      }
      return _request(Permission.storage);
    }

    return MediaPermissionResult.granted;
  }

  static Future<MediaPermissionResult> _requestPhotos() async {
    return _request(Permission.photos);
  }

  static Future<MediaPermissionResult> _request(Permission permission) async {
    final current = await permission.status;
    if (current.isGranted || current.isLimited) {
      return MediaPermissionResult.granted;
    }
    if (current.isPermanentlyDenied) {
      return MediaPermissionResult.permanentlyDenied;
    }

    final result = await permission.request();
    if (result.isGranted || result.isLimited) {
      return MediaPermissionResult.granted;
    }
    if (result.isPermanentlyDenied) {
      return MediaPermissionResult.permanentlyDenied;
    }
    return MediaPermissionResult.denied;
  }
}
