// 思维/人设 quick-switch capsule in the composer footer (知行版).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/persona_state.dart';
import '../settings/persona_page.dart';

void showPersonaSheet(BuildContext context) => showModalBottomSheet<void>(context: context, builder: (_) => const _PersonaSheet());
class _PersonaSheet extends ConsumerWidget { const _PersonaSheet(); @override Widget build(BuildContext context, WidgetRef ref) { final config = ref.watch(personaProvider); final controller = ref.read(personaProvider.notifier); return SafeArea(child: ListView(shrinkWrap: true, children: [SwitchListTile(title: const Text('思维/人设总开关'), value: config.enabled, onChanged: controller.setEnabled), for (final entry in config.entries) ListTile(leading: Icon(config.selectedId == entry.id ? Icons.radio_button_checked : Icons.radio_button_off), title: Text(entry.name), subtitle: Text(entry.hasBody ? '已导入 ${entry.body.length} 字' : '空槽'), onTap: () { controller.select(entry.id); Navigator.of(context).pop(); }), ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('管理人设 / 导入正文'), onTap: () { Navigator.of(context).pop(); Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PersonaPage())); })])); } }
class PersonaChip extends ConsumerWidget {
  const PersonaChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(personaProvider);
    final label = !config.enabled
        ? '人设关'
        : config.selected == null
        ? '人设未选'
        : config.selected!.name;
    return ActionChip(
      avatar: Icon(
        config.active ? Icons.psychology : Icons.psychology_outlined,
        size: 16,
      ),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => Consumer(
          builder: (context, ref, _) {
            final config = ref.watch(personaProvider);
            final controller = ref.read(personaProvider.notifier);
            return SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  SwitchListTile(
                    title: const Text('思维/人设总开关'),
                    value: config.enabled,
                    onChanged: controller.setEnabled,
                  ),
                  for (final entry in config.entries)
                    ListTile(
                      leading: Icon(
                        config.selectedId == entry.id
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                      ),
                      title: Text(entry.name),
                      subtitle: Text(entry.hasBody ? '已导入 ${entry.body.length} 字' : '空槽'),
                      onTap: () {
                        controller.select(entry.id);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined),
                    title: const Text('管理人设 / 导入正文'),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const PersonaPage()),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
