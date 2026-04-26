import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Receives deep-link intents from the native side (Android only). Today
/// this just carries `openChallenge` requests from the blocker pipeline,
/// but is structured so other native→Flutter routes can piggy-back on the
/// same channel.
class DeepLinkChannel {
  DeepLinkChannel({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_name) {
    if (Platform.isAndroid) {
      _channel.setMethodCallHandler(_onCall);
    }
  }

  static const _name = 'com.mindgate/deep_link';

  final MethodChannel _channel;
  final StreamController<DeepLinkIntent> _controller =
      StreamController<DeepLinkIntent>.broadcast();

  Stream<DeepLinkIntent> get intents => _controller.stream;

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'openChallenge':
        final args = (call.arguments as Map?)?.cast<Object?, Object?>();
        final pkg = args?['package'] as String?;
        if (pkg != null && pkg.isNotEmpty) {
          _controller.add(DeepLinkIntent.openChallenge(pkg));
        }
        break;
    }
  }

  void dispose() {
    if (Platform.isAndroid) {
      _channel.setMethodCallHandler(null);
    }
    _controller.close();
  }
}

class DeepLinkIntent {
  const DeepLinkIntent._(this.kind, {this.package});
  factory DeepLinkIntent.openChallenge(String pkg) =>
      DeepLinkIntent._(DeepLinkKind.openChallenge, package: pkg);

  final DeepLinkKind kind;
  final String? package;
}

enum DeepLinkKind { openChallenge }
