import 'dart:async';

import 'package:PiliPlus/utils/wiliwili_style.dart';
import 'package:material_ui/material_ui.dart';

/// 全 App 统一的 wiliwili 式焦点高亮框。
/// 只读取 FocusManager 的焦点矩形做绘制，不拦截任何点击/键盘事件，
/// 不改变原有焦点遍历与业务逻辑。
class WiliFocusOverlay extends StatefulWidget {
  final Widget child;

  const WiliFocusOverlay({super.key, required this.child});

  @override
  State<WiliFocusOverlay> createState() => _WiliFocusOverlayState();
}

class _WiliFocusOverlayState extends State<WiliFocusOverlay>
    with WidgetsBindingObserver {
  FocusNode? _focused;
  Rect? _rect;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_onFocusChanged);
    _onFocusChanged();
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusChanged);
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  void _onFocusChanged() {
    final focus = FocusManager.instance.primaryFocus;
    if (focus != _focused) {
      _focused = focus;
      _ticker?.cancel();
      _ticker = null;
      if (_focused != null) {
        // 焦点节点在滚动/动画时会移动，跟随刷新其矩形
        _ticker = Timer.periodic(const Duration(milliseconds: 32), (_) {
          _syncRect();
        });
      }
    }
    _syncRect();
  }

  void _syncRect() {
    if (!mounted) return;
    final focus = _focused;
    Rect? next;
    if (focus != null && focus.hasFocus && focus.context != null) {
      try {
        final r = focus.rect;
        final size = MediaQuery.sizeOf(context);
        // 根 FocusScopeNode 的矩形是整窗，不能把整个窗口描边
        final isRootScope = focus is FocusScopeNode ||
            focus == FocusManager.instance.rootScope;
        final isFullScreen = r.width >= size.width * 0.72 &&
            r.height >= size.height * 0.55;
        if (!isRootScope && !isFullScreen &&
            r.width > 16 && r.height > 16 &&
            r.width < 20000 && r.height < 20000) {
          next = r;
        }
      } catch (_) {
        // 焦点节点卸载过程中可能取不到 RenderObject
      }
    }
    if (next != _rect) {
      setState(() => _rect = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_rect != null)
          Positioned.fromRect(
            rect: _rect!,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _WiliFocusPainter(rect: _rect!),
              ),
            ),
          ),
      ],
    );
  }
}

class _WiliFocusPainter extends CustomPainter {
  final Rect rect;

  const _WiliFocusPainter({required this.rect});

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(WiliStyle.radius);
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      radius,
    );
    // 轻微高亮底色，突出当前手柄/键盘焦点
    canvas.drawRRect(
      outer,
      Paint()
        ..color = WiliStyle.cyan.withValues(alpha: 0.10)
        ..style = PaintingStyle.fill,
    );
    // wiliwili 标志性的青蓝色焦点描边
    final inner = RRect.fromRectAndRadius(
      const Offset(1.5, 1.5) & Size(size.width - 3, size.height - 3),
      radius,
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..color = WiliStyle.cyan
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_WiliFocusPainter oldDelegate) =>
      oldDelegate.rect != rect;
}
