import 'dart:async';
import 'dart:io';

import 'package:commet/client/components/widgets/widget_component.dart';
import 'package:commet/client/matrix/components/widgets/runners/in_app_web_view/matrix_inappwebview_widget_transceiver.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_capabilities_manager.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_component.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_message_handler.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_transport.dart';
import 'package:commet/client/matrix/components/widgets/runners/remote_http/matrix_built_in_widget_server.dart';
import 'package:commet/client/matrix/matrix_client.dart';
import 'package:commet/client/matrix/matrix_room.dart';
import 'package:commet/debug/log.dart';
import 'package:commet/main.dart';
import 'package:commet/utils/notifying_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class MatrixUserWidgetInAppWebviewRunner implements MatrixWidgetRunner {
  @override
  MatrixRoom? room;

  @override
  MatrixClient client;

  @override
  late String widgetId;

  @override
  late WidgetMessageTransport messageTransport;

  @override
  late WidgetEventHandler eventHandler;

  @override
  late WidgetCapabilityManager capabilities;

  late InAppWebViewController controller;

  UserWidgetInfo info;

  final StreamController onExitController;

  @override
  NotifyingList<LogEntry> logs = NotifyingList.empty(growable: true);

  StreamController _onClosed = StreamController.broadcast();

  @override
  Stream<void> get onClosed => _onClosed.stream;

  final MatrixBuiltInWidgetServer? builtInWidgetServer;

  MatrixUserWidgetInAppWebviewRunner({
    required InAppWebViewController webViewController,
    required this.room,
    required this.widgetId,
    required this.info,
    required this.onExitController,
    required BuildContext context,
    required this.client,
    this.builtInWidgetServer,
    bool privileged = false,
  }) {
    var tx = MatrixInAppWebViewWidgetTransceiver(webViewController);

    this.controller = webViewController;

    messageTransport = MatrixWidgetTransport(tx);
    eventHandler = MatrixWidgetMessageHandler(runner: this);
    capabilities = MatrixWidgetCapabilitiesManager(
      runner: this,
      context: context,
      privileged: privileged,
    );
  }

  @override
  Future<void> dispose() async {
    Log.w("Disposing widget runner!");
    try {
      controller.dispose(isKeepAlive: false);
    } catch (_) {}
    onExitController.add(null);
    _onClosed.add(());
  }

  @override
  StreamController<void> onCapabilitiesUpdated = StreamController.broadcast();
}

class MatrixWidgetInappwebviewRunnerWidget extends StatefulWidget {
  const MatrixWidgetInappwebviewRunnerWidget({
    required this.widgetId,
    required this.initialPageData,
    required this.room,
    required this.component,
    required this.info,
    required this.onExitController,
    this.builtInWidgetServer,
    this.server,
    this.privileged = false,
    super.key,
  });
  final String initialPageData;
  final String widgetId;
  final MatrixRoom room;
  final MatrixWidgetComponent? component;
  final UserWidgetInfo info;
  final StreamController onExitController;
  final HttpServer? server;
  final MatrixBuiltInWidgetServer? builtInWidgetServer;
  final bool privileged;

  @override
  State<MatrixWidgetInappwebviewRunnerWidget> createState() =>
      _MatrixWidgetInappwebviewRunnerWidgetState();
}

class _MatrixWidgetInappwebviewRunnerWidgetState
    extends State<MatrixWidgetInappwebviewRunnerWidget> {
  MatrixUserWidgetInAppWebviewRunner? runner;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: InAppWebView(
        initialSettings: InAppWebViewSettings(transparentBackground: true),
        initialUrlRequest: widget.server == null
            ? null
            : URLRequest(
                url: WebUri("http://localhost:${widget.server!.port}"),
              ),
        initialData: widget.server != null
            ? null
            : InAppWebViewInitialData(
                data: widget.initialPageData,
                baseUrl: WebUri("http://localhost/widget"),
              ),
        onConsoleMessage: (controller, consoleMessage) {
          Log.i("InAppWebView] $consoleMessage");

          if (preferences.widgetDeveloperMode.value) {
            runner?.logs.add(LogEntry(LogType.info, consoleMessage.message));
          }
        },
        onWebViewCreated: (controller) {
          Log.i("On web view created");

          runner = MatrixUserWidgetInAppWebviewRunner(
            webViewController: controller,
            info: widget.info,
            room: widget.room,
            context: context,
            widgetId: widget.widgetId,
            onExitController: widget.onExitController,
            client: widget.room.client as MatrixClient,
            builtInWidgetServer: widget.builtInWidgetServer,
            privileged: widget.privileged,
          );

          widget.component!.registerRunner(runner!);
        },
      ),
    );
  }

  @override
  Future<void> dispose() async {
    Log.i("Matrix InappWebViewWidget disposed");
    runner!.dispose();
    super.dispose();
  }
}
