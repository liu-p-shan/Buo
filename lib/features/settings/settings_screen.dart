import 'package:flutter/material.dart';

import 'package:safemate/core/constants/app_constants.dart';
import 'package:safemate/core/database/database_manager.dart';
import 'package:safemate/core/database/note_dao.dart';
import 'package:safemate/core/navigation/app_routes.dart';
import 'package:safemate/core/security/secure_window.dart';
import 'package:safemate/core/settings/app_settings.dart';
import 'package:safemate/core/theme/app_theme.dart';
import 'package:safemate/features/settings/change_pin_screen.dart';

/// 设置页(v1.0.8 新增)
///
/// 安全类设置(指纹 / 自动锁定 / 防截屏)是应用级的;
/// 外观与笔记类设置(主题 / 字号 / 排序等)保存在当前空间里,
/// 两个空间互不影响,界面完全一致。
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int? _noteCount;
  int? _trashCount;

  SettingsController get _settings => SettingsController.instance;
  NoteDao get _dao => DatabaseManager.instance.dao;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final notes = await _dao.countActive();
    final trash = await _dao.countTrash();
    if (!mounted) return;
    setState(() {
      _noteCount = notes;
      _trashCount = trash;
    });
  }

  String get _autoLockLabel => switch (_settings.autoLockSeconds) {
        30 => '30 秒后',
        60 => '1 分钟后',
        300 => '5 分钟后',
        _ => '立即',
      };

  String get _themeLabel => switch (_settings.themeMode) {
        AppThemeMode.system => '跟随系统',
        AppThemeMode.light => '浅色',
        AppThemeMode.dark => '深色',
      };

  String get _fontLabel {
    final scale = _settings.fontScale;
    if (scale <= 0.95) return '小';
    if (scale <= 1.05) return '标准';
    if (scale <= 1.2) return '大';
    return '特大';
  }

  String get _sortLabel => switch (_settings.sortOrder) {
        NoteSort.updated => '最近更新',
        NoteSort.created => '最近创建',
        NoteSort.title => '标题',
      };

  String get _trashCleanLabel => switch (_settings.trashCleanDays) {
        7 => '7 天后',
        30 => '30 天后',
        _ => '从不',
      };

  Future<void> _changePin() async {
    final changed =
        await AppRoutes.pushSpring<bool>(context, const ChangePinScreen());
    if (changed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('密码已修改,下次解锁请用新密码')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: ImmersiveStatusBar.dark(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Text('设置',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ],
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: _settings,
                  builder: (context, _) => ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    children: [
                      const _SectionTitle('安全'),
                      _SettingsCard(children: [
                        _NavTile(
                          icon: Icons.key_outlined,
                          title: '修改密码',
                          subtitle: '修改当前空间的解锁密码',
                          onTap: _changePin,
                        ),
                        _SwitchTile(
                          icon: Icons.fingerprint,
                          title: '指纹解锁',
                          subtitle: '关闭后只能用密码解锁',
                          value: _settings.biometricEnabled,
                          onChanged: _settings.setBiometricEnabled,
                        ),
                        _NavTile(
                          icon: Icons.timer_outlined,
                          title: '自动锁定',
                          subtitle: '切到后台后多久锁定',
                          value: _autoLockLabel,
                          onTap: () async {
                            final picked = await _pickOption<int>(
                              context,
                              title: '自动锁定',
                              current: _settings.autoLockSeconds,
                              options: const [
                                (0, '立即(最安全)'),
                                (30, '30 秒后'),
                                (60, '1 分钟后'),
                                (300, '5 分钟后'),
                              ],
                            );
                            if (picked != null) {
                              await _settings.setAutoLockSeconds(picked);
                            }
                          },
                        ),
                        _SwitchTile(
                          icon: Icons.screenshot_monitor_outlined,
                          title: '防截屏',
                          subtitle: '开启后无法截屏、录屏,最近任务不显示内容',
                          value: _settings.secureWindowEnabled,
                          onChanged: (value) async {
                            await _settings.setSecureWindowEnabled(value);
                            await SecureWindow.setEnabled(value);
                          },
                          last: true,
                        ),
                      ]),
                      const _SectionTitle('外观'),
                      _SettingsCard(children: [
                        _NavTile(
                          icon: Icons.brightness_6_outlined,
                          title: '主题模式',
                          value: _themeLabel,
                          onTap: () async {
                            final picked = await _pickOption<AppThemeMode>(
                              context,
                              title: '主题模式',
                              current: _settings.themeMode,
                              options: const [
                                (AppThemeMode.system, '跟随系统'),
                                (AppThemeMode.light, '浅色'),
                                (AppThemeMode.dark, '深色'),
                              ],
                            );
                            if (picked != null) {
                              await _settings.setThemeMode(_dao, picked);
                            }
                          },
                        ),
                        _NavTile(
                          icon: Icons.text_fields,
                          title: '笔记字号',
                          subtitle: '列表与编辑器的文字大小',
                          value: _fontLabel,
                          onTap: () async {
                            final picked = await _pickOption<double>(
                              context,
                              title: '笔记字号',
                              current: _settings.fontScale,
                              options: const [
                                (0.9, '小'),
                                (1.0, '标准'),
                                (1.15, '大'),
                                (1.3, '特大'),
                              ],
                            );
                            if (picked != null) {
                              await _settings.setFontScale(_dao, picked);
                            }
                          },
                          last: true,
                        ),
                      ]),
                      const _SectionTitle('笔记'),
                      _SettingsCard(children: [
                        _NavTile(
                          icon: Icons.sort,
                          title: '排序方式',
                          subtitle: '置顶笔记始终排在最前',
                          value: _sortLabel,
                          onTap: () async {
                            final picked = await _pickOption<NoteSort>(
                              context,
                              title: '排序方式',
                              current: _settings.sortOrder,
                              options: const [
                                (NoteSort.updated, '最近更新'),
                                (NoteSort.created, '最近创建'),
                                (NoteSort.title, '标题'),
                              ],
                            );
                            if (picked != null) {
                              await _settings.setSortOrder(_dao, picked);
                            }
                          },
                        ),
                        _NavTile(
                          icon: Icons.auto_delete_outlined,
                          title: '回收站自动清理',
                          subtitle: '到期后彻底删除,无法恢复',
                          value: _trashCleanLabel,
                          onTap: () async {
                            final picked = await _pickOption<int>(
                              context,
                              title: '回收站自动清理',
                              current: _settings.trashCleanDays,
                              options: const [
                                (0, '从不'),
                                (7, '7 天后'),
                                (30, '30 天后'),
                              ],
                            );
                            if (picked != null) {
                              await _settings.setTrashCleanDays(_dao, picked);
                            }
                          },
                        ),
                        _SwitchTile(
                          icon: Icons.favorite_border,
                          title: '陪伴卡片',
                          subtitle: '在首页顶部显示每日贴士',
                          value: _settings.showCompanion,
                          onChanged: (value) =>
                              _settings.setShowCompanion(_dao, value),
                          last: true,
                        ),
                      ]),
                      const _SectionTitle('空间数据'),
                      _SettingsCard(children: [
                        _InfoTile(
                          icon: Icons.note_alt_outlined,
                          title: '笔记',
                          value: _noteCount == null ? '…' : '$_noteCount 条',
                        ),
                        _InfoTile(
                          icon: Icons.delete_outline,
                          title: '回收站',
                          value: _trashCount == null ? '…' : '$_trashCount 条',
                          last: true,
                        ),
                      ]),
                      const SizedBox(height: 24),
                      Text(
                        '${AppConstants.appName} ${AppConstants.appVersion} · 完全离线,设置只保存在本机',
                        textAlign: TextAlign.center,
                        style:
                            TextStyle(fontSize: 12, color: scheme.outline),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 底部选项选择器(单选,选中打勾)
Future<T?> _pickOption<T>(
  BuildContext context, {
  required String title,
  required T current,
  required List<(T, String)> options,
}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: scheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          for (final (value, label) in options)
            ListTile(
              title: Text(label, style: const TextStyle(fontSize: 15)),
              trailing: value == current
                  ? const Icon(Icons.check, color: AppColors.accent)
                  : null,
              onTap: () => Navigator.pop(sheetContext, value),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: scheme.onSurface),
    );
  }
}

class _TileDivider extends StatelessWidget {
  const _TileDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 64),
      child: Divider(
        height: 1,
        color: Theme.of(context)
            .colorScheme
            .outlineVariant
            .withValues(alpha: 0.5),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    required this.onTap,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? value;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        ListTile(
          leading: _TileIcon(icon),
          title: Text(title, style: const TextStyle(fontSize: 15)),
          subtitle: subtitle == null
              ? null
              : Text(subtitle!,
                  style: TextStyle(
                      fontSize: 12, color: scheme.onSurfaceVariant)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value != null)
                Text(value!,
                    style:
                        TextStyle(fontSize: 14, color: scheme.outline)),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, size: 20, color: scheme.outline),
            ],
          ),
          onTap: onTap,
        ),
        if (!last) const _TileDivider(),
      ],
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        ListTile(
          leading: _TileIcon(icon),
          title: Text(title, style: const TextStyle(fontSize: 15)),
          subtitle: subtitle == null
              ? null
              : Text(subtitle!,
                  style: TextStyle(
                      fontSize: 12, color: scheme.onSurfaceVariant)),
          trailing: Switch(
            value: value,
            activeTrackColor: AppColors.accent,
            onChanged: onChanged,
          ),
          onTap: () => onChanged(!value),
        ),
        if (!last) const _TileDivider(),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
    this.last = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        ListTile(
          leading: _TileIcon(icon),
          title: Text(title, style: const TextStyle(fontSize: 15)),
          trailing: Text(value,
              style: TextStyle(fontSize: 14, color: scheme.outline)),
        ),
        if (!last) const _TileDivider(),
      ],
    );
  }
}
