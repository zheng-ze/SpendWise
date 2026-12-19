import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show KeepAliveLink;

class KeepAliveHold {
  KeepAliveLink? _link;

  void acquire(Ref ref) {
    release();
    _link = ref.keepAlive();
  }

  void release() {
    _link?.close();
    _link = null;
  }
}
