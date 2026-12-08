import 'package:commet/client/matrix/components/widgets/capabilities/matrix_widget_capability.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_capabilities_manager.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_component.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_message_handler.dart';

class MatrixCapabilityVoipGetRtcTransports implements MatrixWidgetCapability {
  @override
  MatrixWidgetRunner runner;

  MatrixCapabilityVoipGetRtcTransports({required this.runner});

  static const String name = "org.matrix.msc4515.rtc_transports";

  static MatrixWidgetCapabilityConstructorEntry entry = MapEntry(
    name,
    (runner, type, key) => MatrixCapabilityVoipGetRtcTransports(runner: runner),
  );

  static String getNameForType(String eventType, String? key) =>
      key == null ? "$name:$eventType" : "$name:$eventType#$key";

  @override
  String toString() {
    return "Get RTC Transports";
  }

  @override
  bool canHandleRequest(MatrixWidgetMessage message) {
    return message.action == "org.matrix.msc4515.get_rtc_transports";
  }

  @override
  Future<MatrixWidgetMessage> handleRequest(MatrixWidgetMessage message) async {
    var wellKnown = await runner.room!.matrixRoom.client.getWellknown();

    final availableFoci =
        wellKnown.additionalProperties["org.matrix.msc4143.rtc_foci"]
            as List<dynamic>?;

    if (availableFoci != null) {
      return message.createResponseObject(
        response: {"rtc_transports": availableFoci},
      );
    }

    return message.createResponseError(message: "No available transports");
  }

  @override
  void dispose() {}
}
