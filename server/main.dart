// Kora El Ras online relay server (pure Dart, no packages).
// Run: dart run server/main.dart [port]
// Pairs two WebSocket clients into a room: first = host (authoritative),
// second = client. All other messages are relayed between the pair.
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> args) async {
  final port = args.isNotEmpty ? int.tryParse(args.first) ?? 8765 : 8765;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  stdout.writeln('Kora El Ras server listening on ws://0.0.0.0:$port');

  WebSocket? waiting;

  await for (final req in server) {
    if (!WebSocketTransformer.isUpgradeRequest(req)) {
      req.response.statusCode = 200;
      req.response.write('Kora El Ras online server');
      await req.response.close();
      continue;
    }
    final ws = await WebSocketTransformer.upgrade(req);
    if (waiting == null) {
      waiting = ws;
      ws.add(jsonEncode({'type': 'role', 'role': 'host'}));
      stdout.writeln('Host connected, waiting for opponent...');
      ws.listen(
        (data) {
          // Host messages relay to peer if paired (peer stored via closure below).
          final peer = _peerOf[ws];
          peer?.add(data);
        },
        onDone: () {
          if (waiting == ws) waiting = null;
          _peerOf.remove(ws)?.close();
          _peerOf.removeWhere((k, v) => v == ws);
          stdout.writeln('Host disconnected');
        },
      );
    } else {
      final host = waiting!;
      waiting = null;
      _peerOf[host] = ws;
      _peerOf[ws] = host;
      ws.add(jsonEncode({'type': 'role', 'role': 'client'}));
      stdout.writeln('Client connected, match paired!');
      ws.listen(
        (data) {
          final peer = _peerOf[ws];
          peer?.add(data);
        },
        onDone: () {
          _peerOf.remove(ws)?.close();
          _peerOf.removeWhere((k, v) => v == ws);
          stdout.writeln('Client disconnected');
        },
      );
    }
  }
}

final Map<WebSocket, WebSocket> _peerOf = {};
