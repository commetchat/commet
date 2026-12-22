import 'package:commet/client/matrix/components/widgets/capabilities/matrix_widget_capability.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_capabilities_manager.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_component.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_message_handler.dart';

class MatrixCapabilityVoipLivekitDelegateDelayedLeave
    implements MatrixWidgetCapability {
  @override
  MatrixWidgetRunner runner;

  MatrixCapabilityVoipLivekitDelegateDelayedLeave({required this.runner});

  static const String name =
      "org.matrix.msc4533.rtc_livekit_delegate_delayed_leave";

  static MatrixWidgetCapabilityConstructorEntry entry = MapEntry(
    name,
    (runner, type, key) =>
        MatrixCapabilityVoipLivekitDelegateDelayedLeave(runner: runner),
  );

  static String getNameForType(String eventType, String? key) =>
      key == null ? "$name:$eventType" : "$name:$eventType#$key";

  @override
  String toString() {
    return "Livekit delegate delayed leave";
  }

  @override
  bool canHandleRequest(MatrixWidgetMessage message) {
    return false;
  }

  @override
  Future<MatrixWidgetMessage> handleRequest(MatrixWidgetMessage message) async {
    throw UnimplementedError();
  }

  @override
  void dispose() {}
}
