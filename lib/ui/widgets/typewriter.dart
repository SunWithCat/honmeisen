import 'dart:async';

import 'package:flutter/foundation.dart';

/// 打字机节奏：默认 22ms 一字逐字显示，可立即补全。
/// 只管节奏状态；渲染留在各场景自己听 [notifyListeners]。
class TypewriterController extends ChangeNotifier {
  TypewriterController({
    this.interval = const Duration(milliseconds: 22),
    this.onDone,
  });

  final Duration interval;
  final VoidCallback? onDone;

  Timer? _timer;
  String _text = '';
  int _chars = 0;
  var _doneFired = false;

  String get shown => _text.substring(0, _chars.clamp(0, _text.length));
  bool get isComplete => _chars >= _text.length;

  /// 换一段文字，从头打起；空文本直接算打完。
  void start(String text) {
    _timer?.cancel();
    _text = text;
    _chars = 0;
    _doneFired = false;
    if (text.isEmpty) {
      notifyListeners();
      _notifyDone();
      return;
    }
    _timer = Timer.periodic(interval, (_) => _tick());
    notifyListeners();
  }

  /// 立即显示全部文字。
  void completeNow() {
    if (isComplete) return;
    _timer?.cancel();
    _chars = _text.length;
    notifyListeners();
    _notifyDone();
  }

  void _tick() {
    if (_chars >= _text.length) {
      _timer?.cancel();
      return;
    }
    _chars += 1;
    if (isComplete) {
      _timer?.cancel();
      notifyListeners();
      // 最后才通知 onDone，允许回调里直接 start 下一段。
      _notifyDone();
      return;
    }
    notifyListeners();
  }

  void _notifyDone() {
    if (_doneFired) return;
    _doneFired = true;
    onDone?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
