import 'package:flutter/material.dart';

import 'package:safemate/core/constants/app_constants.dart';
import 'package:safemate/core/security/auth_service.dart';
import 'package:safemate/core/theme/app_theme.dart';
import 'package:safemate/features/shared/pin_pad.dart';

enum _Stage { current, newFirst, newConfirm }

/// 修改密码:先验证当前密码,再设置新密码并确认。
/// 只修改当前所在空间的密码,已有笔记不受影响。
class ChangePinScreen extends StatefulWidget {
  const ChangePinScreen({super.key});

  @override
  State<ChangePinScreen> createState() => _ChangePinScreenState();
}

class _ChangePinScreenState extends State<ChangePinScreen> {
  _Stage _stage = _Stage.current;
  String _entry = '';
  String _currentPin = '';
  String _newPin = '';
  String? _error;
  bool _busy = false;
  int _errorNonce = 0;

  String get _title => switch (_stage) {
        _Stage.current => '输入当前密码',
        _Stage.newFirst => '设置新密码',
        _Stage.newConfirm => '再次输入新密码',
      };

  String get _hint => switch (_stage) {
        _Stage.current => '先确认是本人操作',
        _Stage.newFirst =>
          '${AppConstants.pinMinLength}–${AppConstants.pinMaxLength} 位数字,不要与原密码相同',
        _Stage.newConfirm => '两次输入要一致',
      };

  void _digit(String d) {
    if (_busy || _entry.length >= AppConstants.pinMaxLength) return;
    setState(() {
      _entry += d;
      _error = null;
    });
  }

  void _fail(String message) {
    setState(() {
      _error = message;
      _entry = '';
      _errorNonce++;
      _busy = false;
    });
  }

  Future<void> _next() async {
    if (_busy) return;
    if (_entry.length < AppConstants.pinMinLength) {
      _fail('至少 ${AppConstants.pinMinLength} 位数字');
      return;
    }
    switch (_stage) {
      case _Stage.current:
        setState(() => _busy = true);
        final ok = await AuthService.instance.verifyCurrentPin(_entry);
        if (!mounted) return;
        if (!ok) {
          _fail('当前密码不对,请重试');
          return;
        }
        setState(() {
          _currentPin = _entry;
          _entry = '';
          _error = null;
          _busy = false;
          _stage = _Stage.newFirst;
        });
      case _Stage.newFirst:
        if (_entry == _currentPin) {
          _fail('新密码与当前密码相同,换一个吧');
          return;
        }
        setState(() {
          _newPin = _entry;
          _entry = '';
          _error = null;
          _stage = _Stage.newConfirm;
        });
      case _Stage.newConfirm:
        if (_entry != _newPin) {
          setState(() {
            _stage = _Stage.newFirst;
            _newPin = '';
          });
          _fail('两次输入不一致,请重新设置');
          return;
        }
        setState(() => _busy = true);
        final result = await AuthService.instance.changeCurrentPin(
          currentPin: _currentPin,
          newPin: _newPin,
        );
        if (!mounted) return;
        switch (result) {
          case ChangePinResult.success:
            Navigator.of(context).pop(true);
          case ChangePinResult.wrongCurrent:
            setState(() => _stage = _Stage.current);
            _fail('当前密码不对,请重试');
          case ChangePinResult.conflictsWithOther:
            setState(() {
              _stage = _Stage.newFirst;
              _newPin = '';
            });
            _fail('这个密码与已有密码冲突,请换一个');
          case ChangePinResult.error:
            _fail('修改失败,请稍后再试');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: ImmersiveStatusBar.dark(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed:
                          _busy ? null : () => Navigator.of(context).pop(),
                    ),
                    const Text('修改密码',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                  ],
                ),
                const Spacer(),
                Text(_title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_hint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, color: scheme.onSurfaceVariant)),
                const SizedBox(height: 28),
                ShakeWrap(
                  nonce: _errorNonce,
                  child: PinDots(length: _entry.length, error: _error != null),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 20,
                  child: Text(
                    _busy ? '处理中…' : (_error ?? ''),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: _error != null
                          ? AppColors.danger
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Spacer(),
                PinPad(
                  enabled: !_busy,
                  onDigit: _digit,
                  onBackspace: () => setState(() {
                    if (_entry.isNotEmpty) {
                      _entry = _entry.substring(0, _entry.length - 1);
                    }
                  }),
                ),
                const SizedBox(height: 18),
                Material(
                  color: _entry.length >= AppConstants.pinMinLength && !_busy
                      ? AppColors.accent
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: _busy ? null : _next,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        _stage == _Stage.newConfirm ? '确认修改' : '下一步',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color:
                              _entry.length >= AppConstants.pinMinLength &&
                                      !_busy
                                  ? Colors.white
                                  : scheme.outline,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
