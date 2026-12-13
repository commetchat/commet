import 'package:flutter/material.dart';
import 'package:json_annotation/json_annotation.dart';

class ColorConverter implements JsonConverter<Color, String> {
  const ColorConverter();

  @override
  fromJson(json) {
    final hexCode = json.replaceAll('#', '');
    final hexWithAlpha = hexCode.length == 6 ? 'FF$hexCode' : hexCode;
    try {
      return Color(int.parse(hexWithAlpha, radix: 16));
    } catch (e, _) {
      return Color(0xFFFFFFFF);
    }
  }

  @override
  toJson(object) {
    return "#${object.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}";
  }
}

class LTWHRectConverter implements JsonConverter<Rect, List<dynamic>> {
  const LTWHRectConverter();

  @override
  fromJson(json) {
    return Rect.fromLTWH(json[0], json[1], json[2], json[3]);
  }

  @override
  toJson(object) {
    return [object.left, object.top, object.width, object.height];
  }
}

class EdgeInsetsConverter implements JsonConverter<EdgeInsets, List<dynamic>> {
  const EdgeInsetsConverter();

  @override
  fromJson(json) {
    return EdgeInsets.fromLTRB(
      convert(json[0]),
      convert(json[1]),
      convert(json[2]),
      convert(json[3]),
    );
  }

  double convert(dynamic value) {
    if (value is int) {
      return value.toDouble();
    }

    if (value is double) {
      return value;
    }

    return 0.0;
  }

  @override
  toJson(object) {
    return [object.left, object.top, object.right, object.bottom];
  }
}

class BoxFitConverter implements JsonConverter<BoxFit, String> {
  const BoxFitConverter();

  @override
  fromJson(json) {
    return switch (json) {
      "fill" => BoxFit.fill,
      "contain" => BoxFit.contain,
      "cover" => BoxFit.cover,
      "fitWidth" => BoxFit.fitWidth,
      "fitHeight" => BoxFit.fitHeight,
      "none" => BoxFit.none,
      "scaleDown" => BoxFit.scaleDown,
      _ => BoxFit.cover,
    };
  }

  double convert(dynamic value) {
    if (value is int) {
      return value.toDouble();
    }

    if (value is double) {
      return value;
    }

    return 0.0;
  }

  @override
  toJson(object) {
    return switch (object) {
      BoxFit.fill => "fill",
      BoxFit.contain => "contain",
      BoxFit.cover => "cover",
      BoxFit.fitWidth => "fitWidth",
      BoxFit.fitHeight => "fitHeight",
      BoxFit.none => "none",
      BoxFit.scaleDown => "scaleDown",
    };
  }
}

class AlignmentGeometryConverter
    implements JsonConverter<AlignmentGeometry, String> {
  const AlignmentGeometryConverter();

  @override
  fromJson(json) {
    return switch (json) {
      "bottomCenter" => AlignmentGeometry.bottomCenter,
      "bottomEnd" => AlignmentGeometry.bottomEnd,
      "bottomLeft" => AlignmentGeometry.bottomLeft,
      "bottomRight" => AlignmentGeometry.bottomRight,
      "center" => AlignmentGeometry.center,
      "centerEnd" => AlignmentGeometry.centerEnd,
      "centerLeft" => AlignmentGeometry.centerLeft,
      "centerRight" => AlignmentGeometry.centerRight,
      "topCenter" => AlignmentGeometry.topCenter,
      "topEnd" => AlignmentGeometry.topEnd,
      "topLeft" => AlignmentGeometry.topLeft,
      "topRight" => AlignmentGeometry.topRight,
      "topStart" => AlignmentGeometry.topStart,
      _ => AlignmentGeometry.center,
    };
  }

  double convert(dynamic value) {
    if (value is int) {
      return value.toDouble();
    }

    if (value is double) {
      return value;
    }

    return 0.0;
  }

  @override
  toJson(object) {
    return switch (object) {
      AlignmentGeometry.bottomCenter => "bottomCenter",
      AlignmentGeometry.bottomEnd => "bottomEnd",
      AlignmentGeometry.bottomLeft => "bottomLeft",
      AlignmentGeometry.bottomRight => "bottomRight",
      AlignmentGeometry.center => "center",
      AlignmentGeometry.centerEnd => "centerEnd",
      AlignmentGeometry.centerLeft => "centerLeft",
      AlignmentGeometry.centerRight => "centerRight",
      AlignmentGeometry.topCenter => "topCenter",
      AlignmentGeometry.topEnd => "topEnd",
      AlignmentGeometry.topLeft => "topLeft",
      AlignmentGeometry.topRight => "topRight",
      AlignmentGeometry.topStart => "topStart",
      _ => "center",
    };
  }
}
