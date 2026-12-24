import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/utils/gamepad/gamepad_input.dart';
import 'package:PiliPlus/utils/gamepad/gamepad_mapping.dart';
import 'package:material_ui/material_ui.dart';

class GamepadMappingPage extends StatefulWidget {
  const GamepadMappingPage({super.key});

  @override
  State<GamepadMappingPage> createState() => _GamepadMappingPageState();
}

class _GamepadMappingPageState extends State<GamepadMappingPage> {
  @override
  void initState() {
    super.initState();
    GamepadInput.init();
  }

  Future<void> _pickAction(GamepadTrigger trigger) async {
    final selected = await showDialog<GamepadAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${trigger.label} → 选择功能'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final action in GamepadAction.values)
                  ListTile(
                    title: Text(action.label),
                    trailing: GamepadInput.configuredAction(trigger) == action
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => Navigator.of(context).pop(action),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      GamepadInput.setBinding(trigger, selected);
      setState(() {});
    }
  }

  Widget _buildTile(GamepadTrigger trigger) {
    final action = GamepadInput.configuredAction(trigger);
    return ListTile(
      title: Text(trigger.label),
      subtitle: Text(
        '当前：${action.label}',
        style: TextStyle(color: Theme.of(context).colorScheme.outline),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _pickAction(trigger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttons = GamepadTrigger.values.where((e) => !e.isAxis).toList();
    final axes = GamepadTrigger.values.where((e) => e.isAxis).toList();
    return SimpleScaffold(
      appBar: AppBar(
        title: const Text('手柄按键映射'),
        actions: [
          TextButton(
            onPressed: () {
              GamepadInput.resetBindings();
              setState(() {});
            },
            child: const Text('重置'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          ViewSliverSafeArea.all(
            sliver: SliverList.list(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    '请先连接蓝牙/USB 手柄。十字键在 Android 上已映射为方向键，可直接控制音量与进度；'
                    '关闭「启用手柄映射」时仍可编辑配置，但不会生效。',
                  ),
                ),
                for (final trigger in buttons) _buildTile(trigger),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text('摇杆方向（Android）'),
                ),
                for (final trigger in axes) _buildTile(trigger),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
