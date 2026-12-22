import 'dart:io';

import 'package:archive/archive.dart';
import 'package:commet/debug/log.dart';
import 'package:commet/utils/mime.dart';
import 'package:flutter/services.dart';

class MatrixBuiltInWidgetServer {
  HttpServer server;
  String assetName;
  Archive? archive;

  MatrixBuiltInWidgetServer(this.server, this.assetName) {
    Log.i("Starting built in widget server");

    init();
  }

  Future<void> close() {
    Log.i("Shutting down built-in widget server");
    return server.close(force: true);
  }

  Future<void> init() async {
    var bytes = (await rootBundle.load("assets/widgets/${assetName}")).buffer
        .asUint8List();

    archive = ZipDecoder().decodeBuffer(InputStream(bytes));

    server.listen(onRequest);
  }

  void onRequest(HttpRequest event) {
    if (event.uri.path == "/") {
      sendFile(event, "/index.html");
      return;
    }

    sendFile(event, event.uri.path);
  }

  Future<void> sendFile(HttpRequest request, String filePath) async {
    if (archive == null) return;

    if (filePath.startsWith("/")) {
      filePath = filePath.substring(1);
    }

    final file = archive!.findFile(filePath);

    if (file == null && filePath != "/index.html") {
      sendFile(request, "/index.html");
      return;
    }

    var mime = Mime.lookupType(filePath);
    mime ??= "application/octet-stream";

    var bytes = Uint8List.fromList(file!.content);
    Log.i("Sending: $filePath   >   $mime");

    request.response
      ..headers.clear()
      ..headers.contentType = ContentType.parse(mime)
      ..headers.contentLength = bytes.length
      ..statusCode = 200
      ..headers.add("X-Frame-Options", "ALLOWALL")
      ..add(bytes)
      ..close();
  }
}
