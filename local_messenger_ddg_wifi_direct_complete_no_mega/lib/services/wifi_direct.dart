
import 'dart:async';
import 'package:flutter/services.dart';

class WifiDirectService {
  static const MethodChannel _method = MethodChannel('wifi_direct/methods');
  static const EventChannel _events = EventChannel('wifi_direct/events');

  Stream<dynamic>? _eventStream;

  Stream<dynamic> get events {
    _eventStream ??= _events.receiveBroadcastStream();
    return _eventStream!;
  }

  Future<bool> startDiscovery() async {
    try {
      return await _method.invokeMethod('startDiscovery');
    } catch (e) {
      return false;
    }
  }

  Future<bool> stopDiscovery() async {
    try {
      return await _method.invokeMethod('stopDiscovery');
    } catch (e) {
      return false;
    }
  }

  Future<bool> connect(String deviceAddress) async {
    try {
      return await _method.invokeMethod('connect', {'deviceAddress': deviceAddress});
    } catch (e) {
      return false;
    }
  }

  Future<bool> startServer() async {
    try {
      return await _method.invokeMethod('startServer');
    } catch (e) {
      return false;
    }
  }

  Future<bool> send({String? ip, required String message}) async {
    try {
      return await _method.invokeMethod('send', {'ip': ip, 'message': message});
    } catch (e) {
      return false;
    }
  }
}
