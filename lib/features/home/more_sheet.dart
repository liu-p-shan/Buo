import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:safemate/core/constants/app_constants.dart';
import 'package:safemate/core/navigation/app_routes.dart';
import 'package:safemate/core/security/app_lock_controller.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:safemate/core/security/secure_window.dart';
import 'package:safemate/core/theme/app_theme.dart';
import 'package:safemate/features/home/trash_screen.dart';
import 'package:safemate/features/settings/settings_screen.dart';

Future<void> showMoreSheet(BuildContext context, {VoidCallback? onChanged}) {
  final scheme = Theme.of(context).colorScheme;
  return showModalBottomSheet<void>(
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
                  borderRadius: BorderRadius.circular(2))),
          _MoreAction(
            icon: Icons.settings_outlined,
            label: '设置',
            onTap: () async {
              Navigator.pop(sheetContext);
              await AppRoutes.pushSpring(context, const SettingsScreen());
              onChanged?.call();
            },
          ),
          _MoreAction(
            icon: Icons.delete_outline,
            label: '回收站',
            onTap: () async {
              Navigator.pop(sheetContext);
              await AppRoutes.pushSpring(context, const TrashScreen());
              onChanged?.call();
            },
          ),
          _MoreAction(
            icon: Icons.info_outline,
            label: '关于 Buo',
            onTap: () {
              Navigator.pop(sheetContext);
              AppRoutes.showSpringDialog(
                context,
                builder: (_) => const _AboutDialog(),
              );
            },
          ),
          _MoreAction(
            icon: Icons.system_update,
            label: '检查更新',
            onTap: () async {
              Navigator.pop(sheetContext);
              final opened = await SecureWindow.openExternalUrl(
                  AppConstants.updatePageUrl);
              if (!opened && context.mounted) {
                AppRoutes.showSpringDialog(
                  context,
                  builder: (_) => const _UpdateFallbackDialog(),
                );
              }
            },
          ),
          _MoreAction(
            icon: Icons.favorite_outline,
            label: '赞助作者',
            onTap: () {
              Navigator.pop(sheetContext);
              AppRoutes.showSpringDialog(
                context,
                builder: (_) => const _SponsorDialog(),
              );
            },
          ),
          _MoreAction(
            icon: Icons.lock_outline,
            label: '立即锁定',
            onTap: () {
              Navigator.pop(sheetContext);
              AppLockController.instance.lock(reason: 'manual-lock');
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class _MoreAction extends StatelessWidget {
  const _MoreAction(
      {required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: scheme.onSurface),
      ),
      title: Text(label, style: const TextStyle(fontSize: 15)),
      onTap: onTap,
    );
  }
}

/// "关于"弹窗:版本 + 联系方式(QQ 一键复制)
class _AboutDialog extends StatelessWidget {
  const _AboutDialog();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Material(
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: Container(
          width: 324,
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          color: scheme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.accent, AppColors.companion],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.shield_outlined,
                    size: 32, color: Colors.white),
              ),
              const SizedBox(height: 14),
              const Text(AppConstants.appName,
                  style:
                      TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(AppConstants.appTagline,
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 6),
              Text('版本 ${AppConstants.appVersion} (${AppConstants.appBuild})',
                  style: TextStyle(fontSize: 12, color: scheme.outline)),
              const SizedBox(height: 18),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 6),
              const _AboutRow(label: '开发者', value: AppConstants.contactName),
              const _QQRow(),
              const SizedBox(height: 8),
              Text(AppConstants.contactHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).pop(),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child: Text('我知道了',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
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

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const Spacer(),
          Text(value,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _QQRow extends StatefulWidget {
  const _QQRow();

  @override
  State<_QQRow> createState() => _QQRowState();
}

class _QQRowState extends State<_QQRow> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text('QQ',
              style:
                  TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
          const Spacer(),
          const Text(AppConstants.contactQQ,
              style:
                  TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(width: 10),
          Material(
            color: _copied
                ? AppColors.success.withValues(alpha: 0.12)
                : AppColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () async {
                await Clipboard.setData(
                    const ClipboardData(text: AppConstants.contactQQ));
                if (!mounted) return;
                setState(() => _copied = true);
                Future.delayed(const Duration(seconds: 2),
                    () => mounted ? setState(() => _copied = false) : null);
              },
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: Text(_copied ? '已复制' : '复制',
                    style: TextStyle(
                        fontSize: 12,
                        color:
                            _copied ? AppColors.success : AppColors.accent)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// 浏览器打开失败时的兜底弹窗:显示发布页地址,可一键复制后手动粘贴到浏览器
class _UpdateFallbackDialog extends StatelessWidget {
  const _UpdateFallbackDialog();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Material(
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: Container(
          width: 324,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          color: scheme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('检查更新',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                  '没能自动打开浏览器。请复制下面的地址,粘贴到浏览器打开,就能看到最新版本(当前版本 ${AppConstants.appVersion}):',
                  style:
                      TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 12),
              SelectableText(AppConstants.updatePageUrl,
                  style: TextStyle(fontSize: 12, color: AppColors.accent)),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Material(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.of(context).pop(),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('关闭',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Material(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          await Clipboard.setData(const ClipboardData(
                              text: AppConstants.updatePageUrl));
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('复制地址',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// 赞助弹窗:支付宝收款码(链接由 App 现场生成二维码)+ 一键打开支付宝。
/// 钱由支付宝直达作者账户,App 本身不经手、不联网。
class _SponsorDialog extends StatelessWidget {
  const _SponsorDialog();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Material(
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: Container(
          width: 324,
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          color: scheme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('赞助作者',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('Buo 免费、无广告。如果它帮到了你,可以自愿赞助,请作者喝瓶水。赞助不影响任何功能。',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: QrImageView(
                  data: AppConstants.sponsorAlipayUrl,
                  version: QrVersions.auto,
                  size: 190,
                ),
              ),
              const SizedBox(height: 10),
              Text('用支付宝扫一扫,或点下方按钮直接打开支付宝',
                  style: TextStyle(fontSize: 12, color: scheme.outline)),
              Text('付款前请核对收款人:刘(**澎)',
                  style: TextStyle(fontSize: 12, color: scheme.outline)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: Material(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final opened = await SecureWindow.openExternalUrl(
                          AppConstants.sponsorAlipayUrl);
                      if (!opened && context.mounted) {
                        await Clipboard.setData(const ClipboardData(
                            text: AppConstants.sponsorAlipayUrl));
                        if (context.mounted) Navigator.of(context).pop();
                      }
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child: Text('打开支付宝赞助',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('下次一定'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
