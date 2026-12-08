import 'dart:async';

import 'package:http/http.dart' as http;

class ProgressMultipartRequest extends http.MultipartRequest {
  ProgressMultipartRequest(
    super.method,
    super.url, {
    this.onProgress,
  });

  final void Function(int bytesSent, int totalBytes)? onProgress;

  @override
  http.ByteStream finalize() {
    final stream = super.finalize();
    final total = contentLength;
    var sent = 0;
    return http.ByteStream(
      stream.transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleData: (data, sink) {
            sink.add(data);
            sent += data.length;
            onProgress?.call(sent, total);
          },
        ),
      ),
    );
  }
}
