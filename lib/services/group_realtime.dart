// Study Groups: live "refresh now" signals for an open chat (WebSocket).
//
// The socket carries no message content. When the server says "changed" the
// chat simply refreshes through the normal messages endpoint. If the socket
// cannot connect or drops, the chat keeps working through its regular polling.

import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../core/constants.dart';
import '../core/storage.dart';

class GroupRealtime {
  final int groupId;

  /// The server says something changed: refresh the chat.
  final void Function() onChanged;

  /// The connection went up or down.
  final void Function(bool connected) onConnection;

  GroupRealtime({
    required this.groupId,
    required this.onChanged,
    required this.onConnection,
  });

  static const _pingEvery = Duration(seconds: 25);
  static const _helloTimeout = Duration(seconds: 12);
  // Server close codes after which reconnecting makes no sense.
  static const _finalCodes = {4001, 4003, 4004, 4009};

  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _pingTimer;
  Timer? _retryTimer;
  Timer? _helloTimer;
  bool _stopped = true;
  bool _connected = false;
  int _attempt = 0;

  bool get connected => _connected;

  Uri get _uri {
    final base = AppConstants.baseUrl; // https://host/api/v1
    final ws = base.startsWith('https')
        ? base.replaceFirst('https', 'wss')
        : base.replaceFirst('http', 'ws');
    return Uri.parse('$ws/groups/$groupId/ws');
  }

  /// Start (or restart) the connection.
  void start() {
    _stopped = false;
    _attempt = 0;
    _retryTimer?.cancel();
    _open();
  }

  /// Close the connection and stop retrying (screen closed or app in background).
  void stop() {
    _stopped = true;
    _retryTimer?.cancel();
    _teardown();
  }

  Future<void> _open() async {
    if (_stopped) return;
    _teardown();
    final token = AppStorage.getToken();
    if (token == null) return;
    try {
      final ch = WebSocketChannel.connect(_uri);
      _channel = ch;
      await ch.ready;
      if (_stopped || !identical(_channel, ch)) {
        try {
          ch.sink.close();
        } catch (_) {}
        return;
      }
      _sub = ch.stream.listen(
        (data) => _onData(data),
        onDone: () => _onClosed(ch),
        onError: (_) => _onClosed(ch),
        cancelOnError: true,
      );
      ch.sink.add(jsonEncode({'token': token}));
      // The server must answer "hello" soon, otherwise treat it as failed.
      _helloTimer = Timer(_helloTimeout, () {
        if (!_connected) _onClosed(ch);
      });
    } catch (_) {
      _scheduleRetry();
    }
  }

  void _onData(dynamic data) {
    if (data is! String) return;
    Map<String, dynamic>? msg;
    try {
      final d = jsonDecode(data);
      if (d is Map<String, dynamic>) msg = d;
    } catch (_) {
      return;
    }
    switch (msg?['t']) {
      case 'hello':
        _helloTimer?.cancel();
        _attempt = 0;
        _setConnected(true);
        _pingTimer?.cancel();
        _pingTimer = Timer.periodic(_pingEvery, (_) {
          try {
            _channel?.sink.add('ping');
          } catch (_) {}
        });
        // Catch up on anything that happened while we were not connected.
        onChanged();
        break;
      case 'changed':
        onChanged();
        break;
      default:
        break; // 'pong' and unknown events are ignored
    }
  }

  void _onClosed(WebSocketChannel ch) {
    if (!identical(_channel, ch)) return; // an older connection closing
    final code = ch.closeCode;
    _teardown();
    if (_stopped) return;
    if (code != null && _finalCodes.contains(code)) {
      _stopped = true;
      // Let the chat check why (it shows its normal "removed" message).
      onChanged();
      return;
    }
    _scheduleRetry();
  }

  void _scheduleRetry() {
    _setConnected(false);
    if (_stopped) return;
    _retryTimer?.cancel();
    final secs = [2, 4, 8, 16, 30][_attempt < 4 ? _attempt : 4];
    _attempt++;
    _retryTimer = Timer(Duration(seconds: secs), _open);
  }

  void _teardown() {
    _pingTimer?.cancel();
    _helloTimer?.cancel();
    _sub?.cancel();
    _sub = null;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        ch.sink.close();
      } catch (_) {}
    }
    _setConnected(false);
  }

  void _setConnected(bool v) {
    if (_connected == v) return;
    _connected = v;
    onConnection(v);
  }

  void dispose() => stop();
}
