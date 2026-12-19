import 'dart:ui' show Offset, Size;

import 'package:flutter_hbb/common.dart' show SessionID;
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Session extends Fake implements FFI {
  @override
  final sessionId = SessionID('00000000-0000-4000-8000-000000000001');
}

class _Canvas extends CanvasModel {
  _Canvas(FFI session) : super(WeakReference(session));

  late Size viewport;
  @override
  Size getSize() => viewport;
  @override
  int getDisplayWidth() => 3024;
  @override
  int getDisplayHeight() => 1964;

  void resize(Size window, String style) {
    viewport = window;
    updateSize();
    final view = ViewStyle(
        style: style,
        width: window.width,
        height: window.height,
        displayWidth: getDisplayWidth(),
        displayHeight: getDisplayHeight());
    update(0, 0, view.scale);
    resetOffset();
  }
}

void main() {
  test(
      'a Retina desktop stays centered and fully visible while resizing and moving the mouse',
      () {
    final canvas = _Canvas(_Session());
    addTearDown(canvas.dispose);
    const small = Size(960, 520);
    canvas.resize(small, kRemoteViewStyleOriginal);
    final initial = Offset(canvas.x, canvas.y);
    canvas.moveDesktopMouse(1, 1);
    expect(Offset(canvas.x, canvas.y), isNot(initial));

    for (final window in [
      small,
      const Size(620, 920),
      const Size(3840, 2160),
      small
    ]) {
      canvas.resize(window, kRemoteViewStyleAdaptive);
      final center = Offset(canvas.x, canvas.y);
      expect(center.dx, greaterThanOrEqualTo(-1e-8));
      expect(center.dy, greaterThanOrEqualTo(-1e-8));
      expect(center.dx * 2 + canvas.getDisplayWidth() * canvas.scale,
          closeTo(window.width, 1e-8));
      expect(center.dy * 2 + canvas.getDisplayHeight() * canvas.scale,
          closeTo(window.height, 1e-8));
      expect(center.dx.abs() < 1e-8 || center.dy.abs() < 1e-8, isTrue);
      for (final x in [0.0, window.width / 2, window.width - 1]) {
        for (final y in [0.0, window.height / 2, window.height - 1]) {
          canvas.moveDesktopMouse(x, y);
          expect(Offset(canvas.x, canvas.y), center);
        }
      }
    }
  });
}
