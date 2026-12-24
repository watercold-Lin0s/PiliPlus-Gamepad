import 'dart:async';
import 'dart:io' show Platform;

import 'package:PiliPlus/utils/gamepad/gamepad_mapping.dart';
import 'package:PiliPlus/utils/gamepad/windows_xinput.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

/// 手柄输入总控：把手柄按键与摇杆统一映射为播放器已有的快捷键事件。
///
/// - 按键：由 Flutter [HardwareKeyboard] 产生 `LogicalKeyboardKey.gameButton*`，
///   经 [remap] 翻译为对应快捷键后交给 [PlayerFocus] 处理。
/// - 摇杆/方向：由 Android `EventChannel('PiliPlus/gamepad')` 上报轴值，
///   越过死区后产生合成的 KeyDown/KeyUp，支持长按连发。
abstract final class GamepadInput {
  static const EventChannel _channel = EventChannel('PiliPlus/gamepad');
  static const double _pressThreshold = 0.65;
  static const double _releaseThreshold = 0.35;

  static final Map<GamepadTrigger, GamepadAction> _bindings = {
    for (final trigger in GamepadTrigger.values) trigger: trigger.defaultAction,
  };
  static final Map<GamepadTrigger, bool> _axisActive = {};
  /// Windows XInput 按键 / 十字键当前激活状态，用于开关映射时释放长按。
  static final Map<Object, LogicalKeyboardKey> _activeVirtual = {};

  static bool _initialized = false;
  static final StreamController<KeyEvent> _syntheticEvents =
      StreamController<KeyEvent>.broadcast();

  /// 摇杆产生的合成按键事件，供播放器页面订阅。
  static Stream<KeyEvent> get syntheticKeyEvents => _syntheticEvents.stream;

  static bool get enabled => Pref.enableGamepadMapping;

  static void init() {
    if (_initialized) return;
    _initialized = true;
    reload();
    if (Platform.isAndroid) {
      _channel.receiveBroadcastStream().listen(
        _onRawAxis,
        onError: (Object _) {},
      );
    } else if (Platform.isWindows) {
      WindowsXInput.start(
        onTrigger: _onWindowsTrigger,
        onAxis: (axis, value) => _onRawAxis([axis, value]),
        onDpad: _onWindowsDpad,
      );
    }
  }

  static void reload() {
    for (final target in _activeVirtual.values) {
      _emitSynthetic(target, isActive: false);
    }
    _activeVirtual.clear();
    // 关闭或重载映射时释放所有摇杆的长按状态，防止连发定时器卡住。
    for (final entry in _axisActive.entries) {
      if (!entry.value) continue;
      final target = _bindings[entry.key]?.targetKey;
      if (target != null && target != LogicalKeyboardKey.escape) {
        _emitSynthetic(target, isActive: false);
      }
    }
    _axisActive.clear();
    _bindings.clear();
    for (final trigger in GamepadTrigger.values) {
      _bindings[trigger] = trigger.defaultAction;
    }
    final saved = GStorage.setting.get(SettingBoxKey.gamepadMapping);
    if (saved is Map) {
      saved.forEach((key, value) {
        if (key is! String || value is! String) return;
        final trigger = GamepadTrigger.fromName(key);
        final action = GamepadAction.fromName(value);
        if (trigger != null && action != null) {
          _bindings[trigger] = action;
        }
      });
    }
  }

  static GamepadAction actionFor(GamepadTrigger trigger) =>
      enabled ? configuredAction(trigger) : GamepadAction.none;

  /// 忽略总开关，读取当前保存的绑定，供设置界面展示与编辑。
  static GamepadAction configuredAction(GamepadTrigger trigger) =>
      _bindings[trigger] ?? trigger.defaultAction;

  static void setBinding(GamepadTrigger trigger, GamepadAction action) {
    _bindings[trigger] = action;
    final map = <String, String>{
      for (final entry in _bindings.entries) entry.key.name: entry.value.name,
    };
    GStorage.setting.put(SettingBoxKey.gamepadMapping, map);
  }

  static void resetBindings() {
    GStorage.setting.delete(SettingBoxKey.gamepadMapping);
    reload();
  }

  /// 将手柄按键事件转换为播放器快捷键事件。
  ///
  /// 非手柄按键、未启用映射或映射为「不映射」时返回 `null`。
  static KeyEvent? remap(KeyEvent event) {
    // Windows 端按键由 XInput 统一上报，避免与 Flutter 部分 gameButton8..16 重复触发。
    if (!enabled || event is KeyRepeatEvent || Platform.isWindows) return null;
    final trigger = GamepadTrigger.fromLogicalKey(event.logicalKey);
    if (trigger == null) return null;
    final target = actionFor(trigger).targetKey;
    if (target == null) return null;
    if (event is KeyDownEvent) {
      return KeyDownEvent(
        physicalKey: event.physicalKey,
        logicalKey: target,
        timeStamp: event.timeStamp,
        synthesized: true,
      );
    }
    if (event is KeyUpEvent) {
      return KeyUpEvent(
        physicalKey: event.physicalKey,
        logicalKey: target,
        timeStamp: event.timeStamp,
        synthesized: true,
      );
    }
    return null;
  }

  static void _emitVirtual(
    Object source,
    LogicalKeyboardKey? target,
    bool isActive,
  ) {
    if (target == null) return;
    if (target == LogicalKeyboardKey.escape) {
      // 合成按键不会经过全局早期按键处理器，返回功能需直接触发。
      if (isActive) onBack();
      return;
    }
    if (isActive) {
      _activeVirtual[source] = target;
      _emitSynthetic(target, isActive: true);
    } else if (_activeVirtual.remove(source) != null) {
      _emitSynthetic(target, isActive: false);
    }
  }

  static void _onWindowsTrigger(GamepadTrigger trigger, bool pressed) {
    WindowsXInput.debugLog('dispatch ${trigger.name} -> ${actionFor(trigger).name} ($pressed)');
    _emitVirtual(trigger, actionFor(trigger).targetKey, pressed);
  }

  static void _onWindowsDpad(LogicalKeyboardKey key, bool pressed) {
    WindowsXInput.debugLog('dispatch dpad ${key.keyId} ($pressed)');
    _emitVirtual(key, key, pressed);
  }

  static void _onRawAxis(dynamic raw) {
    if (raw is! List || raw.length < 2) return;
    final axis = raw[0] as int?;
    final value = (raw[1] as num?)?.toDouble();
    if (axis == null || value == null) return;
    final direction = value >= 0 ? 1 : -1;
    final trigger = GamepadTrigger.fromAxis(axis, direction);
    if (trigger == null) return;

    final wasActive = _axisActive[trigger] ?? false;
    final threshold = wasActive ? _releaseThreshold : _pressThreshold;
    final isActive = value.abs() >= threshold;
    if (isActive == wasActive) return;
    _axisActive[trigger] = isActive;

    final action = actionFor(trigger);
    final target = action.targetKey;
    WindowsXInput.debugLog('axis ${trigger.name} (${value.toStringAsFixed(2)}) -> ${action.name} active=$isActive');
    if (target == null) return;
    if (target == LogicalKeyboardKey.escape) {
      // 合成按键不会经过全局早期按键处理器，返回功能需直接触发。
      if (isActive) onBack();
      return;
    }
    final now = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch);
    // 合成事件不进入 HardwareKeyboard，使用一个独立的物理键避免与真实按键混淆。
    _emitSynthetic(target, isActive: isActive, timeStamp: now);
  }

  static void _emitSynthetic(
    LogicalKeyboardKey target, {
    required bool isActive,
    Duration? timeStamp,
  }) {
    const physicalKey = PhysicalKeyboardKey.gameButton16;
    WindowsXInput.debugLog('emit ${isActive ? "down" : "up"} ${target.debugName}');
    final event = isActive
        ? KeyDownEvent(
            physicalKey: physicalKey,
            logicalKey: target,
            timeStamp:
                timeStamp ??
                Duration(milliseconds: DateTime.now().millisecondsSinceEpoch),
            synthesized: true,
          )
        : KeyUpEvent(
            physicalKey: physicalKey,
            logicalKey: target,
            timeStamp:
                timeStamp ??
                Duration(milliseconds: DateTime.now().millisecondsSinceEpoch),
            synthesized: true,
          );
    // 沿当前焦点节点向上派发：播放页内由 PlayerFocus 消费，其它页面可触发
    // 祖先 Shortcuts 的焦点移动（方向键）与按钮激活（A/Space、Enter）。
    final focus = FocusManager.instance.primaryFocus;
    if (focus != null) {
      for (final node in [focus, ...focus.ancestors]) {
        final result = node.onKeyEvent?.call(node, event) ?? KeyEventResult.ignored;
        if (result != KeyEventResult.ignored) {
          WindowsXInput.debugLog('focus handled ${target.debugName} by $node');
          return;
        }
      }
    }
    _syntheticEvents.add(
      event,
    );
  }

  /// 全局返回逻辑，供 Esc 键与手柄返回键共用。
  static void onBack() {
    if (SmartDialog.checkExist()) {
      SmartDialog.dismiss();
      return;
    }

    final route = Get.routing.route;
    if (route is GetPageRoute) {
      if (route.popDisposition == .doNotPop) {
        route.onPopInvokedWithResult(false, null);
        return;
      }
    }

    final navigator = Get.key.currentState!;
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
}

/// 订阅 [GamepadInput.syntheticKeyEvents] 并把合成按键交给播放器处理。
class GamepadAxisListener extends StatefulWidget {
  const GamepadAxisListener({
    super.key,
    required this.onKeyEvent,
    required this.child,
  });

  final ValueChanged<KeyEvent> onKeyEvent;
  final Widget child;

  @override
  State<GamepadAxisListener> createState() => _GamepadAxisListenerState();
}

class _GamepadAxisListenerState extends State<GamepadAxisListener> {
  StreamSubscription<KeyEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    GamepadInput.init();
    _subscription = GamepadInput.syntheticKeyEvents.listen((event) {
      if (mounted) widget.onKeyEvent(event);
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
