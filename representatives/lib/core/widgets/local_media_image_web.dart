import 'package:flutter/widgets.dart';

Widget buildLocalMediaImage(
  String path, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
}) {
  return Image.network(
    path,
    fit: fit,
    errorBuilder: errorBuilder,
  );
}
