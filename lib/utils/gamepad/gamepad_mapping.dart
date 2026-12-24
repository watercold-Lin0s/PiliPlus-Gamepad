import 'package:flutter/services.dart' show LogicalKeyboardKey;

/// 播放器支持的手柄功能，可映射到任意手柄按键或摇杆方向。
///
/// [targetKey] 对应 [PlayerFocus] 中已有的键盘快捷键，
/// 复用现有长按连发、倍速、弹幕等逻辑，避免重复实现。
enum GamepadAction {
  none('不映射', null),
  togglePlayPause('播放 / 暂停', LogicalKeyboardKey.space),
  seekBackward('快退（长按连发）', LogicalKeyboardKey.arrowLeft),
  seekForward('快进（长按连发）', LogicalKeyboardKey.arrowRight),
  volumeDown('减小音量（长按连发）', LogicalKeyboardKey.arrowDown),
  volumeUp('增大音量（长按连发）', LogicalKeyboardKey.arrowUp),
  toggleFullscreen('切换全屏', LogicalKeyboardKey.keyF),
  toggleDanmaku('开关弹幕', LogicalKeyboardKey.keyD),
  toggleMute('静音', LogicalKeyboardKey.keyM),
  togglePip('画中画', LogicalKeyboardKey.keyP),
  screenshot('截图', LogicalKeyboardKey.keyS),
  lockControls('锁定控件', LogicalKeyboardKey.keyL),
  sendDanmaku('发送弹幕 / 跳过片段', LogicalKeyboardKey.enter),
  prevEpisode('上一集', LogicalKeyboardKey.bracketLeft),
  nextEpisode('下一集', LogicalKeyboardKey.bracketRight),
  speedDown('降低倍速', LogicalKeyboardKey.comma),
  speedUp('提高倍速', LogicalKeyboardKey.period),
  coin('投币', LogicalKeyboardKey.keyW),
  favorite('收藏', LogicalKeyboardKey.keyE),
  watchLater('稍后再看', LogicalKeyboardKey.keyT),
  back('返回', LogicalKeyboardKey.escape);

  const GamepadAction(this.label, this.targetKey);

  final String label;
  final LogicalKeyboardKey? targetKey;

  static GamepadAction? fromName(String name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// 可映射的手柄输入（按键 + 摇杆方向）。
///
/// 按键来自 Flutter 的 [LogicalKeyboardKey.gameButton*]（Android/蓝牙 HID 手柄）；
/// Windows 端由 `windows_xinput.dart` 直接轮询 XInput 统一上报按键与摇杆；
/// Android 摇杆来自原生 `MotionEvent` 轴事件（见 MainActivity.kt）。
/// 十字键在 Android 上已由系统映射为方向键，Windows 端同样映射为方向键。
enum GamepadTrigger {
  a(
    'A',
    LogicalKeyboardKey.gameButtonA,
    GamepadAction.togglePlayPause,
  ),
  b('B', LogicalKeyboardKey.gameButtonB, GamepadAction.back),
  x('X', LogicalKeyboardKey.gameButtonX, GamepadAction.toggleDanmaku),
  y('Y', LogicalKeyboardKey.gameButtonY, GamepadAction.toggleFullscreen),
  lb('LB / L1', LogicalKeyboardKey.gameButtonLeft1, GamepadAction.seekBackward),
  rb('RB / R1', LogicalKeyboardKey.gameButtonRight1, GamepadAction.seekForward),
  lt('LT / L2', LogicalKeyboardKey.gameButtonLeft2, GamepadAction.volumeDown),
  rt('RT / R2', LogicalKeyboardKey.gameButtonRight2, GamepadAction.volumeUp),
  back(
    'Back / Select',
    LogicalKeyboardKey.gameButtonSelect,
    GamepadAction.back,
  ),
  start(
    'Start / Menu',
    LogicalKeyboardKey.gameButtonStart,
    GamepadAction.togglePlayPause,
  ),
  l3('L3', LogicalKeyboardKey.gameButtonThumbLeft, GamepadAction.speedDown),
  r3('R3', LogicalKeyboardKey.gameButtonThumbRight, GamepadAction.speedUp),
  leftStickLeft(
    '左摇杆 ←',
    null,
    GamepadAction.seekBackward,
    androidAxis: 0,
    axisDirection: -1,
  ),
  leftStickRight(
    '左摇杆 →',
    null,
    GamepadAction.seekForward,
    androidAxis: 0,
    axisDirection: 1,
  ),
  leftStickUp(
    '左摇杆 ↑',
    null,
    GamepadAction.volumeUp,
    androidAxis: 1,
    axisDirection: -1,
  ),
  leftStickDown(
    '左摇杆 ↓',
    null,
    GamepadAction.volumeDown,
    androidAxis: 1,
    axisDirection: 1,
  ),
  rightStickLeft(
    '右摇杆 ←',
    null,
    GamepadAction.prevEpisode,
    androidAxis: 11,
    axisDirection: -1,
  ),
  rightStickRight(
    '右摇杆 →',
    null,
    GamepadAction.nextEpisode,
    androidAxis: 11,
    axisDirection: 1,
  ),
  rightStickUp(
    '右摇杆 ↑',
    null,
    GamepadAction.speedUp,
    androidAxis: 14,
    axisDirection: -1,
  ),
  rightStickDown(
    '右摇杆 ↓',
    null,
    GamepadAction.speedDown,
    androidAxis: 14,
    axisDirection: 1,
  );

  const GamepadTrigger(
    this.label,
    this.logicalKey,
    this.defaultAction, {
    this.androidAxis,
    this.axisDirection,
  });

  final String label;
  final LogicalKeyboardKey? logicalKey;
  final GamepadAction defaultAction;

  /// Android MotionEvent 轴编号：0=AXIS_X, 1=AXIS_Y, 11=AXIS_Z, 14=AXIS_RZ
  final int? androidAxis;

  /// -1 表示轴负方向（左/上），1 表示轴正方向（右/下）。
  final int? axisDirection;

  /// 是否为摇杆方向（而非按键）。
  bool get isAxis => androidAxis != null;

  static GamepadTrigger? fromLogicalKey(LogicalKeyboardKey key) {
    for (final trigger in values) {
      if (trigger.logicalKey == key) return trigger;
    }
    return null;
  }

  static GamepadTrigger? fromAxis(int axis, int direction) {
    for (final trigger in values) {
      if (trigger.androidAxis == axis && trigger.axisDirection == direction) {
        return trigger;
      }
    }
    return null;
  }

  static GamepadTrigger? fromName(String name) {
    for (final trigger in values) {
      if (trigger.name == name) return trigger;
    }
    return null;
  }
}
