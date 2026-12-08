import 'dart:io';

import 'package:flutter/widgets.dart';

Widget buildLocalMediaImage(
  String path, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  return Image.file(
    File(path),
    fit: fit,
    errorBuilder: errorBuilder,
  );
}
