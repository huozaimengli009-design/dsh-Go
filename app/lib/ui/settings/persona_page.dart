// 思维/人设 (知行版): persona presets, world book, import/export, preview.
// Bodies live only on this phone; the code ships empty slots.

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../state/persona_state.dart';

class PersonaPage extends ConsumerWidget {
  const PersonaPage({super.key});

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty) return;
    final controller = ref.read(personaProvider.notifier);
    var count = 0;
    for (final file in picked) {
      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes, allowMalformed: true);
      if (file.name.toLowerCase().endsWith('.json')) {
        controller.importConfigJson(text);
      } else {
        controller.importTextFile(file.name, text);
      }
      count++;
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('已导入 $count 个文件')));
    }
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/PERSONA-backup.json');
    await file.writeAsString(ref.read(personaProvider.notifier).exportJson(), flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(personaProvider);
    final controller = ref.read(personaProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('思维/人设')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('总开关'),
            subtitle: Text(config.active ? '当前生效：${config.selected!.name}' : '未生效（关着或当前档正文为空）'),
            value: config.enabled,
            onChanged: controller.setEnabled,
          ),
          const Divider(),
          for (final entry in config.entries)
            ListTile(
              leading: Icon(
                config.selectedId == entry.id ? Icons.radio_button_checked : Icons.radio_button_off,
              ),
              title: Text(entry.name),
              subtitle: Text(entry.hasBody ? '已导入 ${entry.body.length} 字' : '空槽，待导入正文'),
              onTap: () => controller.select(entry.id),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => _PersonaEditPage(entryId: entry.id)),
                ),
              ),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('新增档位'),
            onTap: () {
              final id = 'custom-${DateTime.now().millisecondsSinceEpoch}';
              controller.upsertEntry(PersonaEntry(id: id, name: '新档位'));
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => _PersonaEditPage(entryId: id)),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('世界书'),
            subtitle: Text('${config.lore.length} 条关键词条目'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const _LorePage()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.file_upload_outlined),
            title: const Text('一键导入正文（多选文件）'),
            subtitle: const Text('general/hardcore/reversing/writing/crawl 对应五档；.json 整包导入'),
            onTap: () => _import(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: const Text('一键导出备份'),
            onTap: () => _export(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.visibility_outlined),
            title: const Text('注入预览'),
            subtitle: const Text('看当前档位实际拼进消息的内容'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const _PersonaPreviewPage()),
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonaEditPage extends ConsumerStatefulWidget {
  const _PersonaEditPage({required this.entryId});

  final String entryId;

  @override
  ConsumerState<_PersonaEditPage> createState() => _PersonaEditPageState();
}

class _PersonaEditPageState extends ConsumerState<_PersonaEditPage> {
  final _name = TextEditingController();
  final _body = TextEditingController();
  final _appendix = TextEditingController();
  final _examples = TextEditingController();
  String _mode = 'system';
  String _strength = 'medium';
  bool _filled = false;

  @override
  void dispose() {
    _name.dispose();
    _body.dispose();
    _appendix.dispose();
    _examples.dispose();
    super.dispose();
  }

  void _fill(PersonaEntry entry) {
    if (_filled) return;
    _filled = true;
    _name.text = entry.name;
    _body.text = entry.body;
    _appendix.text = entry.appendix;
    _examples.text = entry.examples;
    _mode = entry.mode;
    _strength = entry.strength;
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(personaProvider);
    final entry = config.entries.where((e) => e.id == widget.entryId).firstOrNull;
    if (entry == null) {
      return const Scaffold(body: Center(child: Text('档位不存在')));
    }
    _fill(entry);
    return Scaffold(
      appBar: AppBar(
        title: const Text('编辑档位'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              ref.read(personaProvider.notifier).removeEntry(entry.id);
              Navigator.of(context).pop();
            },
          ),
          TextButton(
            onPressed: () {
              ref.read(personaProvider.notifier).upsertEntry(
                entry.copyWith(
                  name: _name.text.trim().isEmpty ? entry.name : _name.text.trim(),
                  body: _body.text,
                  appendix: _appendix.text,
                  examples: _examples.text,
                  mode: _mode,
                  strength: _strength,
                ),
              );
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _name, decoration: const InputDecoration(labelText: '档名')),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            minLines: 8,
            maxLines: null,
            decoration: const InputDecoration(labelText: '正文', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _appendix,
            minLines: 2,
            maxLines: null,
            decoration: const InputDecoration(labelText: '附加说明（可选）', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _examples,
            minLines: 2,
            maxLines: null,
            decoration: const InputDecoration(labelText: '示例对话（可选）', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(labelText: '注入位置'),
            items: const [
              DropdownMenuItem(value: 'system', child: Text('系统（默认）')),
              DropdownMenuItem(value: 'userPrefix', child: Text('用户前缀')),
              DropdownMenuItem(value: 'both', child: Text('两者')),
            ],
            onChanged: (v) => setState(() => _mode = v ?? 'system'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _strength,
            decoration: const InputDecoration(labelText: '强度'),
            items: const [
              DropdownMenuItem(value: 'light', child: Text('轻')),
              DropdownMenuItem(value: 'medium', child: Text('中')),
              DropdownMenuItem(value: 'heavy', child: Text('重')),
            ],
            onChanged: (v) => setState(() => _strength = v ?? 'medium'),
          ),
        ],
      ),
    );
  }
}

class _LorePage extends ConsumerWidget {
  const _LorePage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(personaProvider);
    final controller = ref.read(personaProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('世界书')),
      body: ListView(
        children: [
          for (final lore in config.lore)
            ListTile(
              title: Text(lore.keywords.isEmpty ? '（未填关键词）' : lore.keywords),
              subtitle: Text(lore.content, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: Switch(
                value: lore.enabled,
                onChanged: (v) => controller.upsertLore(lore.copyWith(enabled: v)),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => _LoreEditPage(loreId: lore.id)),
              ),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: const Text('新增条目'),
            subtitle: const Text('关键词用英文逗号分隔，消息含关键词时触发'),
            onTap: () {
              final id = 'lore-${DateTime.now().millisecondsSinceEpoch}';
              controller.upsertLore(LoreEntry(id: id));
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => _LoreEditPage(loreId: id)),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LoreEditPage extends ConsumerStatefulWidget {
  const _LoreEditPage({required this.loreId});

  final String loreId;

  @override
  ConsumerState<_LoreEditPage> createState() => _LoreEditPageState();
}

class _LoreEditPageState extends ConsumerState<_LoreEditPage> {
  final _keywords = TextEditingController();
  final _content = TextEditingController();
  bool _filled = false;

  @override
  void dispose() {
    _keywords.dispose();
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lore = ref.watch(personaProvider).lore.where((l) => l.id == widget.loreId).firstOrNull;
    if (lore == null) return const Scaffold(body: Center(child: Text('条目不存在')));
    if (!_filled) {
      _filled = true;
      _keywords.text = lore.keywords;
      _content.text = lore.content;
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('编辑世界书条目'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              ref.read(personaProvider.notifier).removeLore(lore.id);
              Navigator.of(context).pop();
            },
          ),
          TextButton(
            onPressed: () {
              ref.read(personaProvider.notifier).upsertLore(
                lore.copyWith(keywords: _keywords.text, content: _content.text),
              );
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _keywords,
            decoration: const InputDecoration(labelText: '关键词（英文逗号分隔）'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _content,
            minLines: 6,
            maxLines: null,
            decoration: const InputDecoration(labelText: '内容', border: OutlineInputBorder()),
          ),
        ],
      ),
    );
  }
}

class _PersonaPreviewPage extends ConsumerStatefulWidget {
  const _PersonaPreviewPage();

  @override
  ConsumerState<_PersonaPreviewPage> createState() => _PersonaPreviewPageState();
}

class _PersonaPreviewPageState extends ConsumerState<_PersonaPreviewPage> {
  final _probe = TextEditingController();

  @override
  void dispose() {
    _probe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(personaProvider);
    final block = config.injectionBlock(_probe.text);
    return Scaffold(
      appBar: AppBar(title: const Text('注入预览')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _probe,
            decoration: const InputDecoration(
              labelText: '试触发消息（测世界书命中）',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SelectableText(block.isEmpty ? '当前未生效：总开关关着、没选档，或当前档正文为空。' : block),
        ],
      ),
    );
  }
}
