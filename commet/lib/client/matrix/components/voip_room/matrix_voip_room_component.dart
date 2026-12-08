import 'dart:async';

import 'package:collection/collection.dart';
import 'package:commet/client/components/voip/voip_session.dart';
import 'package:commet/client/components/voip_room/voip_room_component.dart';
import 'package:commet/client/components/widgets/widget_component.dart';
import 'package:commet/client/matrix/components/matrix_sync_listener.dart';
import 'package:commet/client/matrix/components/voip_room/matrix_livekit_backend.dart';
import 'package:commet/client/matrix/components/widgets/matrix_widget_component.dart';
import 'package:commet/client/matrix/matrix_client.dart';
import 'package:commet/client/matrix/matrix_room.dart';
import 'package:commet/config/build_config.dart';
import 'package:commet/main.dart';
import 'package:matrix/matrix.dart';
import 'package:permission_handler/permission_handler.dart';

class MatrixVoipRoomComponent
    implements
        VoipRoomComponent<MatrixClient, MatrixRoom>,
        MatrixRoomSyncListener {
  static const callMemberStateEvent = "org.matrix.msc3401.call.member";

  @override
  MatrixClient client;

  @override
  MatrixRoom room;

  late MatrixLivekitBackend backend;

  VoipSession? currentSession;

  MatrixVoipRoomComponent(this.client, this.room) {
    backend = MatrixLivekitBackend(room);
  }

  static bool isVoipRoom(MatrixRoom room) {
    return room.matrixRoom.getState(EventTypes.RoomCreate)?.content['type'] ==
        "org.matrix.msc3417.call";
  }

  StreamController _onParticipantsChanged = StreamController.broadcast();

  @override
  onSync(JoinedRoomUpdate update) {
    if (update.timeline?.events == null) {
      return;
    }

    for (var event in update.timeline!.events!) {
      if (event.type == callMemberStateEvent) {
        _onParticipantsChanged.add(());
      }
    }
  }

  @override
  List<String> getCurrentParticipants() {
    final state = room.matrixRoom.states[callMemberStateEvent];
    if (state == null) {
      return [];
    }

    List<String> participants = List.empty(growable: true);
    for (var pair in state.entries) {
      if (pair.value.content.isEmpty) {
        continue;
      }

      final sender = pair.value.senderId;
      if (participants.contains(sender)) {
        continue;
      }

      participants.add(sender);
    }

    return participants;
  }

  @override
  Stream<void> get onParticipantsChanged => _onParticipantsChanged.stream;

  @override
  Future<VoipSession?> joinCall() async {
    if (preferences.useBuiltinElementCall.value) {
      if (BuildConfig.ANDROID) {
        if (await Permission.microphone.request().isGranted == false) {
          return null;
        }

        await Permission.camera.request();
      }

      var comp = room.client.getComponent<WidgetComponent>();
      var widgets = comp!.getWidgets(room);

      var elementCallWidget = widgets.firstWhereOrNull(
        (i) =>
            (i is MatrixUserWidgetInfo) &&
            i.builtInWidget != null &&
            i.type == "io.element.call",
      );

      if (elementCallWidget != null) {
        comp.openWidget(elementCallWidget, room, navigator.currentContext!);
      }

      return null;
    }

    currentSession = await backend.join();
    currentSession?.onStateChanged.listen(onStateChanged);
    return currentSession;
  }

  @override
  Future<String?> getCallServerUrl() async {
    final url = await backend.getFociUrl();
    return url.firstOrNull?.authority.toString();
  }

  void onStateChanged(void event) {
    final state = currentSession?.state;
    print("Got call state: ${state}");

    if (state == VoipState.ended) {
      currentSession = null;
    }
  }

  @override
  bool get canJoinCall => room.matrixRoom.canChangeStateEvent(
    MatrixVoipRoomComponent.callMemberStateEvent,
  );

  @override
  Future<void> clearAllCallMembershipStatus() async {
    final state = room.matrixRoom.states[callMemberStateEvent];
    if (state == null) {
      return;
    }

    var futures = [
      for (var entry in state.entries)
        if (entry.value.senderId == client.matrixClient.userID)
          client.matrixClient.setRoomStateWithKey(
            room.identifier,
            MatrixVoipRoomComponent.callMemberStateEvent,
            entry.key,
            {},
          ),
    ];

    await Future.wait(futures);
  }
}
