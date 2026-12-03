import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:commet/client/client.dart';
import 'package:commet/client/components/room_component.dart';
import 'package:commet/client/timeline_events/timeline_event.dart';
import 'package:commet/utils/image_or_icon.dart';
import 'package:flutter/material.dart';
import 'package:matrix/matrix.dart' show TryGetMapExtension;
import 'package:toml/toml.dart';

class RoomRealTimeActivitySession {
  Set<String> participants;

  String application;

  bool thirdparty;

  ImageOrIcon icon;

  String? knownName;
  String get name => knownName ?? application;

  ActivityInfo? associatedActivityInfo;

  RoomRealTimeActivitySession({
    required this.participants,
    required this.application,
    this.thirdparty = true,
    required this.icon,
    this.associatedActivityInfo,
    String? appName,
  }) {
    this.knownName = appName;
  }
}

enum ActivityType { Widget, WebXDC }

class ActivityInfo {
  ActivityType activityType;

  String displayName;

  String sessionId;

  ImageOrIcon icon;

  String? status;

  ActivityInfo({
    required this.activityType,
    required this.displayName,
    required this.sessionId,
    required this.icon,
    this.status,
  });
}

class WebXdcAppMetadata {
  String displayName;

  String? iconMimeType;

  Uint8List? iconData;

  WebXdcAppMetadata(this.displayName, {this.iconMimeType, this.iconData});
}

abstract class ActivitiesComponent<R extends Client, T extends Room>
    implements RoomComponent<R, T> {
  List<RoomRealTimeActivitySession> getRealTimeSessions();

  Stream<void> get onSessionsChanged;

  Future<void> clearMemberships(RoomRealTimeActivitySession session);

  ActivityInfo? getInfoFromEvent(TimelineEvent event, Timeline timeline);

  Future<void> openActivity(ActivityInfo activity, BuildContext context);

  bool get canInstallWebxdcApp;

  Future<void> installWebXdcActivity(
    WebXdcAppMetadata parsedInfo,
    Uint8List data,
    String fileName, {
    Function(String)? progressCallback,
  });

  static Future<WebXdcAppMetadata?> parseWebXdcFile(
    Uint8List data,
    String fileName,
  ) async {
    try {
      final archive = ZipDecoder().decodeBuffer(InputStream(data));

      final manifest = archive.findFile("manifest.toml");
      if (manifest == null) return null;
      print("Manifest content: ");
      final manifestContent = Utf8Decoder().convert(manifest.content);
      print(manifestContent);
      var document = await TomlDocument.parse(manifestContent).toMap();
      final appName = document.tryGet<String>("name");

      if (appName == null) return null;

      final info = WebXdcAppMetadata(appName);

      var icon = archive.findFile("icon.png");
      if (icon != null) info.iconMimeType = "image/png";

      if (icon == null) {
        icon = archive.findFile("icon.jpg");
        if (icon != null) info.iconMimeType = "image/jpeg";
      }

      if (icon != null) {
        info.iconData = Uint8List.fromList(icon.content);
      }

      return info;
    } catch (_) {}

    return null;
  }
}
