import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

/// Network protocol (JSON):
/// Input  : {"type":"input","left":bool,"right":bool,"jump":bool,"low":bool,"high":bool,"power":"fire"|null}
/// State  : {"type":"state","bx":..,"by":..,"bvx":..,"bvy":..,"p1x":..,"p1y":..,"p2x":..,"p2y":..,"s1":0,"s2":0,"t":90,"fx":{...}}
/// Hello  : {"type":"hello","name":"...","char":"mina"}
/// Start  : {"type":"start"}

class PlayerInput {
  bool left = false, right = false, jump = false, low = false, high = false;
  String? power;
  Map<String, dynamic> toJson() => {'type': 'input', 'left': left, 'right': right, 'jump': jump, 'low': low, 'high': high, 'power': power};
  static PlayerInput fromJson(Map<String, dynamic> j) {
    final p = PlayerInput();
    p.left = j['left'] == true; p.right = j['right'] == true; p.jump = j['jump'] == true;
    p.low = j['low'] == true; p.high = j['high'] == true; p.power = j['power'] as String?;
    return p;
  }
  void clearEdges() { low = false; high = false; power = null; }
}

/// LAN host: runs a WebSocket server on this phone (port 8765).
class LanHost {
  HttpServer? _server;
  WebSocket? _client;
  String roomCode = '';
  String localIp = '';
  final _inputCtrl = StreamController<PlayerInput>.broadcast();
  final _helloCtrl = StreamController<Map<String, dynamic>>.broadcast();
  Stream<PlayerInput> get remoteInputs => _inputCtrl.stream;
  Stream<Map<String, dynamic>> get hellos => _helloCtrl.stream;
  bool get hasClient => _client != null;
  void Function()? onClientConnected;
  void Function()? onClientDisconnected;

  Future<void> start() async {
    roomCode = (1000 + DateTime.now().millisecondsSinceEpoch % 9000).toString();
    try {
      final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final i in ifaces) {
        for (final a in i.addresses) {
          if (!a.isLoopback) { localIp = a.address; break; }
        }
        if (localIp.isNotEmpty) break;
      }
    } catch (_) {}
    _server = await HttpServer.bind(InternetAddress.anyIPv4, 8765);
    _server!.listen((req) async {
      if (WebSocketTransformer.isUpgradeRequest(req)) {
        final ws = await WebSocketTransformer.upgrade(req);
        _client = ws;
        onClientConnected?.call();
        ws.listen((data) {
          try {
            final j = jsonDecode(data as String) as Map<String, dynamic>;
            if (j['type'] == 'input') _inputCtrl.add(PlayerInput.fromJson(j));
            if (j['type'] == 'hello') _helloCtrl.add(j);
          } catch (_) {}
        }, onDone: () { _client = null; onClientDisconnected?.call(); });
      } else {
        req.response.statusCode = 200;
        req.response.write('Kora El Ras LAN host');
        await req.response.close();
      }
    });
  }

  void sendState(Map<String, dynamic> state) {
    try { _client?.add(jsonEncode(state)); } catch (_) {}
  }

  void sendHello(String name, String charId) {
    try { _client?.add(jsonEncode({'type': 'hello', 'name': name, 'char': charId})); } catch (_) {}
  }

  void sendStart() {
    try { _client?.add(jsonEncode({'type': 'start'})); } catch (_) {}
  }

  Future<void> stop() async {
    try { await _client?.close(); } catch (_) {}
    try { await _server?.close(force: true); } catch (_) {}
  }
}

/// WebSocket client used for both LAN join and Online server.
class WsClient {
  WebSocket? _ws;
  final _stateCtrl = StreamController<Map<String, dynamic>>.broadcast();
  final _helloCtrl = StreamController<Map<String, dynamic>>.broadcast();
  final _startCtrl = StreamController<void>.broadcast();
  final _roleCtrl = StreamController<String>.broadcast();
  Stream<Map<String, dynamic>> get states => _stateCtrl.stream;
  Stream<Map<String, dynamic>> get hellos => _helloCtrl.stream;
  Stream<void> get starts => _startCtrl.stream;
  Stream<String> get roles => _roleCtrl.stream;
  bool get connected => _ws != null;
  void Function()? onDisconnected;

  Future<void> connect(String url) async {
    _ws = await WebSocket.connect(url).timeout(const Duration(seconds: 10));
    _ws!.listen((data) {
      try {
        final j = jsonDecode(data as String) as Map<String, dynamic>;
        if (j['type'] == 'state') _stateCtrl.add(j);
        if (j['type'] == 'hello') _helloCtrl.add(j);
        if (j['type'] == 'start') _startCtrl.add(null);
        if (j['type'] == 'role') _roleCtrl.add((j['role'] ?? 'client') as String);
      } catch (_) {}
    }, onDone: () { _ws = null; onDisconnected?.call(); });
  }

  void sendInput(PlayerInput input) {
    try { _ws?.add(jsonEncode(input.toJson())); } catch (_) {}
  }

  void sendRaw(Map<String, dynamic> j) {
    try { _ws?.add(jsonEncode(j)); } catch (_) {}
  }

  void sendHello(String name, String charId) {
    try { _ws?.add(jsonEncode({'type': 'hello', 'name': name, 'char': charId})); } catch (_) {}
  }

  Future<void> close() async {
    try { await _ws?.close(); } catch (_) {}
  }
}

/// Nearby Connections (Bluetooth/WiFi Direct) friend play — Android only.
/// Host advertises, guest discovers. Same JSON protocol over bytes payloads.
class NearbyService {
  static const String serviceId = 'com.mena.koraelras';
  final _inputCtrl = StreamController<PlayerInput>.broadcast();
  final _stateCtrl = StreamController<Map<String, dynamic>>.broadcast();
  final _helloCtrl = StreamController<Map<String, dynamic>>.broadcast();
  final _foundCtrl = StreamController<({String id, String name})>.broadcast();
  Stream<PlayerInput> get remoteInputs => _inputCtrl.stream;
  Stream<Map<String, dynamic>> get states => _stateCtrl.stream;
  Stream<Map<String, dynamic>> get hellos => _helloCtrl.stream;
  Stream<({String id, String name})> get found => _foundCtrl.stream;
  String? endpointId;
  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  void Function()? onConnected;
  void Function()? onDisconnected;

  Future<bool> requestPermissions() async {
    if (!supported) return false;
    try {
      final statuses = await [
        Permission.locationWhenInUse,
        Permission.bluetooth,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
        Permission.nearbyWifiDevices,
      ].request();
      return statuses.values.any((s) => s.isGranted);
    } catch (_) {
      return false;
    }
  }

  void _onPayload(String endpoint, Payload payload) {
    try {
      if (payload.bytes == null) return;
      final j = jsonDecode(String.fromCharCodes(payload.bytes!)) as Map<String, dynamic>;
      if (j['type'] == 'input') _inputCtrl.add(PlayerInput.fromJson(j));
      if (j['type'] == 'state') _stateCtrl.add(j);
      if (j['type'] == 'hello') _helloCtrl.add(j);
    } catch (_) {}
  }

  Future<bool> startAdvertising(String nick) async {
    if (!supported) return false;
    try {
      return await Nearby().startAdvertising(
        nick,
        Strategy.P2P_POINT_TO_POINT,
        serviceId: serviceId,
        onConnectionInitiated: (id, info) async {
          await Nearby().acceptConnection(id, onPayLoadRecieved: _onPayload);
        },
        onConnectionResult: (id, status) {
          if (status == Status.CONNECTED) { endpointId = id; onConnected?.call(); }
        },
        onDisconnected: (id) { endpointId = null; onDisconnected?.call(); },
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> startDiscovery(String nick) async {
    if (!supported) return false;
    try {
      return await Nearby().startDiscovery(
        nick,
        Strategy.P2P_POINT_TO_POINT,
        serviceId: serviceId,
        onEndpointFound: (id, name, svc) => _foundCtrl.add((id: id, name: name)),
        onEndpointLost: (_) {},
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> requestConnection(String nick, String id) async {
    try {
      await Nearby().requestConnection(
        nick,
        id,
        onConnectionInitiated: (eid, info) async {
          await Nearby().acceptConnection(eid, onPayLoadRecieved: _onPayload);
        },
        onConnectionResult: (eid, status) {
          if (status == Status.CONNECTED) { endpointId = eid; onConnected?.call(); }
        },
        onDisconnected: (eid) { endpointId = null; onDisconnected?.call(); },
      );
    } catch (_) {}
  }

  void _send(Map<String, dynamic> j) {
    if (endpointId == null) return;
    try {
      Nearby().sendBytesPayload(endpointId!, Uint8List.fromList(utf8.encode(jsonEncode(j))));
    } catch (_) {}
  }

  void sendInput(PlayerInput i) => _send(i.toJson());
  void sendState(Map<String, dynamic> s) => _send(s);
  void sendHello(String name, String charId) => _send({'type': 'hello', 'name': name, 'char': charId});

  Future<void> stop() async {
    try { await Nearby().stopAdvertising(); } catch (_) {}
    try { await Nearby().stopDiscovery(); } catch (_) {}
    try { await Nearby().stopAllEndpoints(); } catch (_) {}
  }
}
