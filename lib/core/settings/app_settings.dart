import 'package:flutter/foundation.dart';

import 'package:safemate/core/constants/app_constants.dart';
import 'package:safemate/core/database/note_dao.dart';
import 'package:safemate/core/storage/secure_storage.dart';
import 'package:safemate/core/utils/log.dart';

/// 主题模式(每个空间独立保存)
enum AppThemeMode { system, light, dark }

/// 设置中枢(v1.0.8 新增)
///
/// 两层存储,刻意分开:
/// 1. 应用级安全设置(自动锁定 / 指纹 / 防截屏)存安全存储的偏好块,
///    锁屏状态下也要能读(决定指纹按钮是否出现、后台多久锁定);
/// 2. 空间级外观与笔记设置(主题 / 字号 / 排序 / 回收站清理 / 陪伴卡片)
///    存当前空间数据库的 meta 表 —— 两空间各存各的、结构完全对称,
///    锁定后恢复默认,锁屏界面不泄露任何空间的偏好。
class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController instance = SettingsController._();

  // ── 应用级安全设置 ──────────────────────────────────────────
  /// 切到后台后自动锁定的延迟秒数;0 = 立即锁定(默认,最安全)
  int autoLockSeconds = 0;

  /// 是否允许指纹解锁
  bool biometricEnabled = true;

  /// 是否开启防截屏 / 防录屏 / 最近任务预览遮蔽
  bool secureWindowEnabled = true;

  // ── 空间级设置(解锁后从当前空间 meta 表加载)────────────────
  AppThemeMode themeMode = AppThemeMode.system;
  double fontScale = 1.0;
  NoteSort sortOrder = NoteSort.updated;

  /// 回收站自动清理天数;0 = 从不自动清理
  int trashCleanDays = 0;

  /// 首页是否显示陪伴卡片
  bool showCompanion = true;

  bool _spaceLoaded = false;
  bool get spaceLoaded => _spaceLoaded;

  // ── 加载 ────────────────────────────────────────────────────

  /// 启动时加载应用级设置;失败一律回落默认值,绝不阻塞启动
  Future<void> loadAppLevel() async {
    try {
      final json =
          await SecureStorageService.instance.readJson(AppConstants.prefBlobKey);
      if (json != null) {
        autoLockSeconds = (json['autoLockSeconds'] as num?)?.toInt() ?? 0;
        biometricEnabled = json['biometricEnabled'] as bool? ?? true;
        secureWindowEnabled = json['secureWindowEnabled'] as bool? ?? true;
      }
    } catch (e) {
      Log.d('[SafeMate] settings load failed: ${e.runtimeType}');
    }
    notifyListeners();
  }

  /// 解锁进入某个空间后,加载该空间自己的设置
  Future<void> loadSpace(NoteDao dao) async {
    try {
      themeMode = switch (await dao.metaGet('themeMode')) {
        'light' => AppThemeMode.light,
        'dark' => AppThemeMode.dark,
        _ => AppThemeMode.system,
      };
      fontScale = double.tryParse(await dao.metaGet('fontScale') ?? '') ?? 1.0;
      sortOrder = switch (await dao.metaGet('sortOrder')) {
        'created' => NoteSort.created,
        'title' => NoteSort.title,
        _ => NoteSort.updated,
      };
      trashCleanDays =
          int.tryParse(await dao.metaGet('trashCleanDays') ?? '') ?? 0;
      showCompanion = (await dao.metaGet('showCompanion')) != '0';
    } catch (e) {
      Log.d('[SafeMate] space settings load failed: ${e.runtimeType}');
    }
    _spaceLoaded = true;
    notifyListeners();
  }

  /// 锁定时把空间级设置恢复默认(锁屏界面保持中性)
  void resetSpace() {
    themeMode = AppThemeMode.system;
    fontScale = 1.0;
    sortOrder = NoteSort.updated;
    trashCleanDays = 0;
    showCompanion = true;
    _spaceLoaded = false;
    notifyListeners();
  }

  // ── 应用级设置写入 ──────────────────────────────────────────

  Future<void> setAutoLockSeconds(int seconds) async {
    autoLockSeconds = seconds;
    notifyListeners();
    await _saveAppLevel();
  }

  Future<void> setBiometricEnabled(bool value) async {
    biometricEnabled = value;
    notifyListeners();
    await _saveAppLevel();
  }

  Future<void> setSecureWindowEnabled(bool value) async {
    secureWindowEnabled = value;
    notifyListeners();
    await _saveAppLevel();
  }

  Future<void> _saveAppLevel() async {
    try {
      await SecureStorageService.instance.writeJson(AppConstants.prefBlobKey, {
        'autoLockSeconds': autoLockSeconds,
        'biometricEnabled': biometricEnabled,
        'secureWindowEnabled': secureWindowEnabled,
      });
    } catch (e) {
      Log.d('[SafeMate] settings save failed: ${e.runtimeType}');
    }
  }

  // ── 空间级设置写入(写入当前空间的 meta 表)──────────────────

  Future<void> setThemeMode(NoteDao dao, AppThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    await _saveSpace(dao, 'themeMode', mode.name);
  }

  Future<void> setFontScale(NoteDao dao, double scale) async {
    fontScale = scale;
    notifyListeners();
    await _saveSpace(dao, 'fontScale', scale.toString());
  }

  Future<void> setSortOrder(NoteDao dao, NoteSort sort) async {
    sortOrder = sort;
    notifyListeners();
    await _saveSpace(dao, 'sortOrder', sort.name);
  }

  Future<void> setTrashCleanDays(NoteDao dao, int days) async {
    trashCleanDays = days;
    notifyListeners();
    await _saveSpace(dao, 'trashCleanDays', days.toString());
  }

  Future<void> setShowCompanion(NoteDao dao, bool value) async {
    showCompanion = value;
    notifyListeners();
    await _saveSpace(dao, 'showCompanion', value ? '1' : '0');
  }

  Future<void> _saveSpace(NoteDao dao, String key, String value) async {
    try {
      await dao.metaSet(key, value);
    } catch (e) {
      Log.d('[SafeMate] space settings save failed: ${e.runtimeType}');
    }
  }
}
