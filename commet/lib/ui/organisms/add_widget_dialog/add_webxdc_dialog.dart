import 'dart:typed_data';

import 'package:commet/client/components/activities/activities_component.dart';
import 'package:commet/config/build_config.dart';
import 'package:flutter/material.dart';
import 'package:tiamat/tiamat.dart' as tiamat;

enum WebxdcDialogResult { AppInstalled, AddAsAttachment, Cancel }

class AddWebxdcAppDialog extends StatefulWidget {
  const new({
    required this.appInfo,
    required this.appData,
    required this.component,
    super.key,
  });
  final WebXdcAppMetadata appInfo;
  final Uint8List appData;
  final ActivitiesComponent component;

  @override
  State<AddWebxdcAppDialog> createState() => _AddWebxdcAppDialogState();
}

class _AddWebxdcAppDialogState extends State<AddWebxdcAppDialog> {
  bool loading = false;
  String progress = "Installing...";

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 500,
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!loading) ...[
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  if (widget.appInfo.iconData != null)
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Image.memory(widget.appInfo.iconData!),
                    ),
                  tiamat.Text.label(
                    "Would you like to add '${widget.appInfo.displayName}' to the room?",
                  ),
                ],
              ),
            ),
            tiamat.Text.labelLow(
              "This will also add the webxdc widget hosted at '${BuildConfig.webxdcRunnerUrl.host}' to the room",
            ),

            tiamat.Button(
              text: "Install App",
              onTap: () async {
                setState(() {
                  loading = true;
                });

                await widget.component.installWebXdcActivity(
                  widget.appInfo,
                  widget.appData,
                  "",
                  progressCallback: (p0) {
                    setState(() {
                      progress = p0;
                    });
                  },
                );

                Navigator.pop(context, WebxdcDialogResult.AppInstalled);
              },
            ),
            tiamat.Button.secondary(
              text: "Add as attachment",
              onTap: () =>
                  Navigator.pop(context, WebxdcDialogResult.AddAsAttachment),
            ),
            tiamat.Button.secondary(
              text: "Cancel",
              onTap: () => Navigator.pop(context, WebxdcDialogResult.Cancel),
            ),
          ],

          if (loading) ...[
            Column(
              spacing: 12,
              children: [
                Center(
                  child: SizedBox(
                    width: 25,
                    height: 25,
                    child: CircularProgressIndicator(),
                  ),
                ),
                tiamat.Text.label(progress),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
