import 'language.dart';
import 'dart:math' as math;
import 'package:flutter/gestures.dart' show DragStartBehavior, DragStartDetails, DragUpdateDetails;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'appearance.dart';
import 'desktop_keys.dart';
import 'guides.dart';
import 'score_model.dart';

/// The sign gives the edge to move, 0 means that axis is locked.
enum Grip {
  left(-1, 0, '왼쪽'),
  right(1, 0, '오른쪽'),
  top(0, -1, '위'),
  bottom(0, 1, '아래'),
  nw(-1, -1, '왼쪽 위'),
  ne(1, -1, '오른쪽 위'),
  sw(-1, 1, '왼쪽 아래'),
  se(1, 1, '오른쪽 아래');

  const Grip(this.x, this.y, this.label);
  final int x, y;
  final String label;
  bool get corner => x != 0 && y != 0;
  String get hint => corner
      ? '$label 모서리 · 자유 조절  /  Shift로 비율 유지'
      : x == 0
          ? '$label · 높이 조절'
          : '$label · 너비 조절';
  MouseCursor get cursor {
    if (x == 0) return SystemMouseCursors.resizeUpDown;
    if (y == 0) return SystemMouseCursors.resizeLeftRight;
    if (DesktopKeys.device == DesktopKeys.mac) {
      return x == y ? const _Diagonal('nwse') : const _Diagonal('nesw');
    }
    return x == y
        ? SystemMouseCursors.resizeUpLeftDownRight
        : SystemMouseCursors.resizeUpRightDownLeft;
  }
}

// Flutter's macOS runner does not map the two standard diagonal cursor names.
class _Diagonal extends MouseCursor {
  final String orientation;
  const _Diagonal(this.orientation);
  @override
  String get debugDescription => 'Studio corner $orientation';
  @override
  MouseCursorSession createSession(int device) =>
      _DiagonalSession(this, device);
}

class _DiagonalSession extends MouseCursorSession {
  _DiagonalSession(_Diagonal super.cursor, super.device);
  bool live = true;
  @override
  Future<void> activate() async {
    try {
      await const MethodChannel('jeongganbo/window').invokeMethod<void>(
          'cornerCursor', (cursor as _Diagonal).orientation);
    } on MissingPluginException {
      if (live)
        await SystemChannels.mouseCursor.invokeMethod<void>(
            'activateSystemCursor', {'device': device, 'kind': 'precise'});
    } on PlatformException {
      if (live)
        await SystemChannels.mouseCursor.invokeMethod<void>(
            'activateSystemCursor', {'device': device, 'kind': 'precise'});
    }
  }

  @override
  void dispose() {
    live = false;
  }
}

MouseCursor movePointer(bool active) => DesktopKeys.device == DesktopKeys.mac
    ? (active ? SystemMouseCursors.grabbing : SystemMouseCursors.grab)
    : SystemMouseCursors.move;

Placement resizeFrame(JeongganScore score, int selected, Rect start,
    Offset delta, Size page, Grip grip,
    {required bool proportional, required bool snap}) {
  final limit = selected < 0 ? .20 : .01;
  final anchorX = grip.x < 0 ? start.right : start.left;
  final anchorY = grip.y < 0 ? start.bottom : start.top;
  final maxW = grip.x < 0 ? anchorX : 1 - anchorX,
      maxH = grip.y < 0 ? anchorY : 1 - anchorY;
  var width = start.width + grip.x * delta.dx,
      height = start.height + grip.y * delta.dy;
  Rect anchored(double w, double h) => Rect.fromLTWH(
      grip.x < 0 ? anchorX - w : anchorX,
      grip.y < 0 ? anchorY - h : anchorY,
      w,
      h);
  if (grip.corner && proportional) {
    // Project the physical drag onto the original diagonal, keeping the far corner fixed.
    final u = start.width * page.width, v = start.height * page.height;
    final factor =
        (width * page.width * u + height * page.height * v) / (u * u + v * v);
    final minScale = math.max(limit / start.width, limit / start.height);
    final maxScale =
        math.max(minScale, math.min(maxW / start.width, maxH / start.height));
    final scale = factor.clamp(minScale, maxScale).toDouble();
    return Placement(
        anchored(start.width * scale, start.height * scale), null, null);
  }
  width = width.clamp(limit, math.max(limit, maxW)).toDouble();
  height = height.clamp(limit, math.max(limit, maxH)).toDouble();
  if (!snap) {
    return Placement(anchored(
        grip.x == 0 ? start.width : width,
        grip.y == 0 ? start.height : height), null, null);
  }
  final result = alignFrame(score, selected, anchored(width, height), page,
      resize: true, snap: snap, fromLeft: grip.x < 0, fromTop: grip.y < 0);
  final rect = anchored(grip.x == 0 ? start.width : result.rect.width,
      grip.y == 0 ? start.height : result.rect.height);
  return Placement(
      rect, grip.x == 0 ? null : result.x, grip.y == 0 ? null : result.y);
}

/// Visible grips stay small. The transparent hit target is larger and
/// placed outside the center on narrow vertical text boxes.
class DesignHandles extends StatelessWidget {
  final Rect area;
  final Size page;
  final double screenScale;
  final bool grid;
  // Local divider centers, in unscaled points, to keep the grips clear of daegang controls.
  final List<double> dividers;
  final ValueChanged<DragStartDetails> start;
  final VoidCallback end;
  final void Function(DragUpdateDetails, Grip) update;
  final bool shift;
  const DesignHandles(
      {super.key,
      required this.area,
      required this.page,
      this.screenScale = 1,
      required this.start,
      required this.end,
      required this.update,
      required this.grid,
      this.dividers = const [],
      required this.shift});
  @override
  Widget build(BuildContext context) {
    final frame = Rect.fromLTWH(area.left * page.width, area.top * page.height,
        area.width * page.width, area.height * page.height);
    final scale = screenScale.clamp(.15, 8.0).toDouble();
    final size = (26 / scale).clamp(12.0, 68.0).toDouble();
    final dx = math.max(size * .60, frame.width / 2),
        dy = math.max(size * .60, frame.height / 2);
    double sideCenter() {
      final center = frame.height / 2;
      if (!grid || dividers.isEmpty) return center;
      // Keep the side handles aligned. Start at the midpoint and step away
      // from a horizontal boundary until both controls can be grabbed.
      var best = center, clearance = -1.0;
      for (double offset = 0; offset <= center - size; offset += 2) {
        for (final y in [center - offset, center + offset]) {
          var space = double.infinity;
          for (final edge in dividers) {
            space = math.min(space, (edge - y).abs());
          }
          if (space >= size * 1.25) return y;
          if (space > clearance) {
            best = y;
            clearance = space;
          }
        }
      }
      return best;
    }

    final middle = sideCenter();
    Widget buildGrip(Grip grip) {
      final y = grid && grip.y == 0
          ? frame.top + middle
          : frame.center.dy + grip.y * dy;
      final x = frame.center.dx + grip.x * dx;
      final color = shift && grip.corner ? handleInk : sheetAccent;
      return Positioned(
          left: (x - size / 2).clamp(0, page.width - size).toDouble(),
          top: (y - size / 2).clamp(0, page.height - size).toDouble(),
          width: size,
          height: size,
          child: MouseRegion(
              cursor: grip.cursor,
              key: ValueKey('cursor-${grip.name}'),
              child: Tooltip(
                  message: trMaybe(grip.hint),
                  waitDuration: const Duration(milliseconds: 360),
                  child: GestureDetector(
                      key: ValueKey(grip == Grip.se
                          ? 'resize-area'
                          : 'resize-${grip.name}'),
                      behavior: HitTestBehavior.opaque,
                      dragStartBehavior: DragStartBehavior.down,
                      onPanStart: start,
                      onPanUpdate: (d) => update(d, grip),
                      onPanEnd: (_) => end(),
                      onPanCancel: end,
                      child: Center(
                          child: Container(
                              width: (grip.corner ? 9 : grip.x == 0 ? 15 : 7) / scale,
                              height: (grip.corner ? 9 : grip.x == 0 ? 7 : 15) / scale,
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  border: Border.all(color: color, width: 1.5 / scale),
                                  borderRadius: BorderRadius.circular(
                                      (grip.corner ? 3 : 4) / scale))))))));
    }

    return Stack(children: [for (final grip in Grip.values) buildGrip(grip)]);
  }
}

