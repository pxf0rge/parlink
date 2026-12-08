import 'package:flutter/widgets.dart';

import 'local_media_image_io.dart'
    if (dart.library.html) 'local_media_image_web.dart' as impl;

/// تصویر از مسیر محلی — روی موبایل File، روی وب Network/blob.
Widget localMediaImage(
  String path, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  return impl.buildLocalMediaImage(
    path,
    fit: fit,
    errorBuilder: errorBuilder,
  );
}
