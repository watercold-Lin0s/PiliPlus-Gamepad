import 'dart:async';
import 'dart:ffi';
import 'dart:io' show File, FileMode, Platform;

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'package:PiliPlus/utils/gamepad/gamepad_mapping.dart';

/// Windows XInput 手柄轮询：补齐 Flutter Windows 嵌入层未提供的手柄轴向与部分按键。
///
/// Flutter Windows 只把 VK_GAMEPAD_* 映射为 gameButton8..16（A/B/X/Y/LB/RB/LT/RT/十字键上），
/// Start/Back/L3/R3 与摇杆轴都不会进入 HardwareKeyboard。这里直接调用系统 xinput1_4.dll
/// 以 60Hz 轮询全部 4 个手柄槽位，把按键、扳机与左右摇杆统一交给 [GamepadInput]。
///
/// 轴编号与 Android MotionEvent 保持一致：0=左X、1=左Y、11=右X、14=右Y，
/// Y 轴取反以对齐 Android「上为负、下为正」的约定。
abstract final class WindowsXInput {
  static const int _triggerPress = 128;
  static const double _axisDeadzone = 0.05;
  static const double _axisDelta = 0.02;

  // XINPUT_GAMEPAD_* 位掩码
  static const int _dpadUp = 0x0001;
  static const int _dpadDown = 0x0002;
  static const int _dpadLeft = 0x0004;
  static const int _dpadRight = 0x0008;
  static const int _start = 0x0010;
  static const int _back = 0x0020;
  static const int _leftThumb = 0x0040;
  static const int _rightThumb = 0x0080;
  static const int _leftShoulder = 0x0100;
  static const int _rightShoulder = 0x0200;
  static const int _buttonA = 0x1000;
  static const int _buttonB = 0x2000;
  static const int _buttonX = 0x4000;
  static const int _buttonY = 0x8000;

  static const Map<int, GamepadTrigger> _buttonTriggers = {
    _buttonA: GamepadTrigger.a,
    _buttonB: GamepadTrigger.b,
    _buttonX: GamepadTrigger.x,
    _buttonY: GamepadTrigger.y,
    _leftShoulder: GamepadTrigger.lb,
    _rightShoulder: GamepadTrigger.rb,
    _back: GamepadTrigger.back,
    _start: GamepadTrigger.start,
    _leftThumb: GamepadTrigger.l3,
    _rightThumb: GamepadTrigger.r3,
  };

  static const Map<int, LogicalKeyboardKey> _dpadKeys = {
    _dpadUp: LogicalKeyboardKey.arrowUp,
    _dpadDown: LogicalKeyboardKey.arrowDown,
    _dpadLeft: LogicalKeyboardKey.arrowLeft,
    _dpadRight: LogicalKeyboardKey.arrowRight,
  };

  static int Function(int, Pointer<XInputState>)? _getState;
  static final List<int?> _lastPacket = List<int?>.filled(4, null);
  static final List<int> _lastButtons = List<int>.filled(4, 0);
  static final List<double> _lastAxes = List<double>.filled(4 * 4, 0);
  static bool _ltPressed = false;
  static bool _rtPressed = false;
  static bool _started = false;
  static File? _debugLog;

  /// 仅当 %LOCALAPPDATA%\PiliPlus\gamepad_debug.txt 存在时写诊断日志。
  static void debugLog(String line) {
    final log = _debugLog;
    if (log == null) return;
    try {
      log.writeAsStringSync(
        '${DateTime.now().toIso8601String()} $line\n',
        mode: FileMode.append,
      );
    } catch (_) {}
  }

  static void start({
    required void Function(GamepadTrigger trigger, bool pressed) onTrigger,
    required void Function(int axis, double value) onAxis,
    required void Function(LogicalKeyboardKey key, bool pressed) onDpad,
  }) {
    if (_started || !Platform.isWindows) return;
    _started = true;

    final localAppData = Platform.environment['LOCALAPPDATA'];
    if (localAppData != null) {
      final sep = Platform.pathSeparator;
      final base = '$localAppData${sep}PiliPlus';
      final flag = File('$base${sep}gamepad_debug.txt');
      if (flag.existsSync()) {
        _debugLog = File('$base${sep}gamepad_debug.log');
        try {
          _debugLog!.writeAsStringSync('=== WindowsXInput.start ===\n');
        } catch (_) {}
      }
    }

    // xinput1_4.dll 为 Windows 10/11 自带版本；旧系统回退到 1_3 / 9_1_0。
    for (final name in ['xinput1_4.dll', 'xinput1_3.dll', 'xinput9_1_0.dll']) {
      try {
        final lib = DynamicLibrary.open(name);
        _getState = lib.lookupFunction<
            Uint32 Function(Uint32, Pointer<XInputState>),
            int Function(int, Pointer<XInputState>)>('XInputGetState');
        debugLog('loaded $name');
        break;
      } on ArgumentError {
        // 该 DLL 未导出具名 XInputGetState（如 xinput9_1_0.dll），尝试下一个。
      } on Error {
        // DLL 不存在或无法加载，尝试下一个。
      }
    }
    if (_getState == null) {
      debugLog('no XInputGetState found');
      return;
    }

    final getState = _getState!;
    Timer.periodic(const Duration(milliseconds: 16), (_) {
      final state = calloc<XInputState>();
      try {
        for (var slot = 0; slot < 4; slot++) {
          final result = getState(slot, state);
          if (result != 0) {
            debugLog('slot $slot disconnected (hr=$result)');
            if (_lastPacket[slot] != null) {
              _releaseSlot(slot, onTrigger, onAxis, onDpad);
              _lastPacket[slot] = null;
            }
            continue;
          }
          final packet = state.ref.packetNumber;
          if (_lastPacket[slot] == packet) continue;
          _lastPacket[slot] = packet;

          final pad = state.ref.gamepad;
          final buttons = pad.buttons;
          final prev = _lastButtons[slot];
          _lastButtons[slot] = buttons;
          if (buttons != prev) {
            debugLog('slot $slot buttons=0x${buttons.toRadixString(16)} '
                'LT=${pad.leftTrigger} RT=${pad.rightTrigger}');
          }

          for (final entry in _buttonTriggers.entries) {
            final mask = entry.key;
            final pressed = (buttons & mask) != 0;
            if (pressed != ((prev & mask) != 0)) {
              debugLog('slot $slot button ${entry.value.name} $pressed');
              onTrigger(entry.value, pressed);
            }
          }
          for (final entry in _dpadKeys.entries) {
            final mask = entry.key;
            final pressed = (buttons & mask) != 0;
            if (pressed != ((prev & mask) != 0)) {
              debugLog('slot $slot dpad mask=0x${mask.toRadixString(16)} $pressed');
              onDpad(entry.value, pressed);
            }
          }

          // 仅在首个手柄上读取扳机，避免多手柄重复触发同一动作。
          if (slot == 0) {
            final lt = pad.leftTrigger >= _triggerPress;
            if (lt != _ltPressed) {
              _ltPressed = lt;
              debugLog('LT $lt');
              onTrigger(GamepadTrigger.lt, lt);
            }
            final rt = pad.rightTrigger >= _triggerPress;
            if (rt != _rtPressed) {
              _rtPressed = rt;
              debugLog('RT $rt');
              onTrigger(GamepadTrigger.rt, rt);
            }
          }

          // 与 Android AXIS_X/AXIS_Y/AXIS_Z/AXIS_RZ 对齐，Y 轴取反。
          final values = <double>[
            pad.thumbLX / 32768.0,
            -pad.thumbLY / 32768.0,
            pad.thumbRX / 32768.0,
            -pad.thumbRY / 32768.0,
          ];
          for (var i = 0; i < 4; i++) {
            var value = values[i];
            if (value.abs() < _axisDeadzone) value = 0;
            final index = slot * 4 + i;
            if ((value - _lastAxes[index]).abs() < _axisDelta) continue;
            _lastAxes[index] = value;
            debugLog('axis ${_androidAxes[i]} = ${value.toStringAsFixed(3)}');
            onAxis(_androidAxes[i], value);
          }
        }
      } on Object catch (e) {
        debugLog('poll error: $e');
        // XInput 不可用时静默降级，不影响键盘操作。
      } finally {
        calloc.free(state);
      }
    });
  }

  static const _androidAxes = [0, 1, 11, 14];

  static void _releaseSlot(
    int slot,
    void Function(GamepadTrigger, bool) onTrigger,
    void Function(int, double) onAxis,
    void Function(LogicalKeyboardKey, bool) onDpad,
  ) {
    for (final trigger in _buttonTriggers.values) {
      onTrigger(trigger, false);
    }
    for (final key in _dpadKeys.values) {
      onDpad(key, false);
    }
    if (slot == 0) {
      if (_ltPressed) {
        _ltPressed = false;
        onTrigger(GamepadTrigger.lt, false);
      }
      if (_rtPressed) {
        _rtPressed = false;
        onTrigger(GamepadTrigger.rt, false);
      }
    }
    for (var i = 0; i < 4; i++) {
      final index = slot * 4 + i;
      if (_lastAxes[index] == 0) continue;
      _lastAxes[index] = 0;
      onAxis(_androidAxes[i], 0);
    }
    _lastButtons[slot] = 0;
  }
}

/// XINPUT_GAMEPAD（12 字节，自然对齐）
final class XInputGamepad extends Struct {
  @Uint16()
  external int buttons;

  @Uint8()
  external int leftTrigger;

  @Uint8()
  external int rightTrigger;

  @Int16()
  external int thumbLX;

  @Int16()
  external int thumbLY;

  @Int16()
  external int thumbRX;

  @Int16()
  external int thumbRY;
}

/// XINPUT_STATE（16 字节）
final class XInputState extends Struct {
  @Uint32()
  external int packetNumber;

  external XInputGamepad gamepad;
}
