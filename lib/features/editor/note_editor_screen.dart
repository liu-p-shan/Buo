import 'package:flutter/material.dart';

import 'package:safemate/core/database/database_manager.dart';
import 'package:safemate/core/database/note_dao.dart';
import 'package:safemate/core/settings/app_settings.dart';
import 'package:safemate/core/theme/app_theme.dart';
import 'package:safemate/features/home/widgets/note_card.dart';

/// 笔记编辑器(新建/编辑共用)
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note});

  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _content;
  late int _color;
  late bool _pinned;
  bool _saving = false;
  bool _leaving = false;

  bool get _isNew => widget.note == null;

  /// 正文 + 标题总字数(按字符计)
  int get _wordCount =>
      _title.text.runes.length + _content.text.runes.length;

  bool get _dirty {
    final note = widget.note;
    if (note == null) {
      return _title.text.trim().isNotEmpty ||
          _content.text.trim().isNotEmpty;
    }
    return _title.text.trim() != note.title ||
        _content.text.trim() != note.content ||
        _color != note.color ||
        _pinned != note.pinned;
  }

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _title = TextEditingController(text: note?.title ?? '');
    _content = TextEditingController(text: note?.content ?? '');
    _color = note?.color ?? 0;
    _pinned = note?.pinned ?? false;
    // 字数统计实时刷新
    _title.addListener(_onTextChanged);
    _content.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  /// 把当前内容写入数据库;空笔记不落库(新建直接丢弃,已有笔记保留原文)
  Future<void> _persist() async {
    final title = _title.text.trim();
    final content = _content.text.trim();
    if (title.isEmpty && content.isEmpty) return;
    if (!_dirty) return;
    final dao = DatabaseManager.instance.dao;
    final note = widget.note;
    if (note == null) {
      await dao.create(
          title: title, content: content, color: _color, pinned: _pinned);
    } else {
      await dao.update(note.copyWith(
        title: title,
        content: content,
        color: _color,
        pinned: _pinned,
      ));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    await _persist();
    if (mounted) Navigator.of(context).pop();
  }

  /// 返回时自动保存,写一半退出也不会丢
  Future<void> _leave() async {
    if (_leaving || _saving) return;
    _leaving = true;
    await _persist();
    if (mounted) Navigator.of(context).pop();
  }

  String get _updatedLabel {
    final note = widget.note;
    if (note == null) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(note.updatedAt);
    String two(int v) => v.toString().padLeft(2, '0');
    return '上次修改:${d.month}月${d.day}日 ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _delete() async {
    final note = widget.note;
    if (note == null) return;
    await DatabaseManager.instance.dao.moveToTrash(note.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fontScale = SettingsController.instance.fontScale;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: Scaffold(
      body: ImmersiveStatusBar.dark(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── 自绘标题栏 ──
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: _leave,
                  ),
                  Expanded(
                    child: Text(
                      _isNew ? '新建笔记' : '编辑笔记',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (!_isNew)
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: '移入回收站',
                      onPressed: _delete,
                    ),
                  const SizedBox(width: 6),
                  Material(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _saving ? null : _save,
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text('保存',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: TextField(
                  controller: _title,
                  autofocus: _isNew,
                  textInputAction: TextInputAction.next,
                  style: TextStyle(
                      fontSize: 20 * fontScale, fontWeight: FontWeight.w700),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '标题',
                  ),
                ),
              ),
              if (!_isNew)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
                  child: Text(
                    _updatedLabel,
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _content,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    keyboardType: TextInputType.multiline,
                    style: TextStyle(fontSize: 15 * fontScale, height: 1.6),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: '写点什么…',
                      hintStyle: TextStyle(color: scheme.outline),
                    ),
                  ),
                ),
              ),
              _EditorBottomBar(
                selectedColor: _color,
                pinned: _pinned,
                wordCount: _wordCount,
                onSelectColor: (i) => setState(() => _color = i),
                onTogglePinned: () => setState(() => _pinned = !_pinned),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _EditorBottomBar extends StatelessWidget {
  const _EditorBottomBar({
    required this.selectedColor,
    required this.pinned,
    required this.wordCount,
    required this.onSelectColor,
    required this.onTogglePinned,
  });

  final int selectedColor;
  final bool pinned;
  final int wordCount;
  final ValueChanged<int> onSelectColor;
  final VoidCallback onTogglePinned;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 10, 16, 10 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
            top: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < NoteCard.palette.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => onSelectColor(i),
                    child: AnimatedScale(
                      scale: selectedColor == i ? 1.25 : 1,
                      duration: AppMotion.normal,
                      curve: AppMotion.bounceIn, // 选中回弹
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: NoteCard.palette[i],
                          border: selectedColor == i
                              ? Border.all(color: scheme.onSurface, width: 2)
                              : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            '共 $wordCount 字',
            style: TextStyle(fontSize: 12, color: scheme.outline),
          ),
          const SizedBox(width: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: pinned ? 1 : 0),
            duration: AppMotion.normal,
            curve: AppMotion.bounceIn,
            builder: (_, t, child) =>
                Transform.rotate(angle: t * 0.5, child: child!),
            child: IconButton(
              icon: Icon(
                pinned ? Icons.star : Icons.star_border,
                color: pinned ? AppColors.companion : scheme.outline,
              ),
              tooltip: pinned ? '取消置顶' : '置顶',
              onPressed: onTogglePinned,
            ),
          ),
        ],
      ),
    );
  }
}
