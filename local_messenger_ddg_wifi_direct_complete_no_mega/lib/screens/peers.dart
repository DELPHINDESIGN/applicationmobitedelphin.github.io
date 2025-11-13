
import 'dart:async';
import 'package:flutter/material.dart';
import '../services/wifi_direct.dart';

class PeersScreen extends StatefulWidget {
  const PeersScreen({Key? key}) : super(key: key);

  @override
  _PeersScreenState createState() => _PeersScreenState();
}

class _PeersScreenState extends State<PeersScreen> {
  final WifiDirectService _wifi = WifiDirectService();
  StreamSubscription? _sub;
  List<Map<String, dynamic>> peers = [];
  String status = 'idle';

  @override
  void initState() {
    super.initState();
    _sub = _wifi.events.listen((e) {
      if (e is Map) {
        final ev = Map<String, dynamic>.from(e);
        final name = ev['event'];
        if (name == 'peers_changed') {
          final list = List.from(ev['peers'] ?? []);
          setState(() {
            peers = list.map((p) => Map<String, dynamic>.from(p)).toList();
          });
        } else if (name == 'discovery_started') {
          setState(() => status = 'discovering');
        } else if (name == 'discovery_stopped') {
          setState(() => status = 'stopped');
        } else if (name == 'connection_info') {
          setState(() => status = 'connected');
        } else if (name == 'message_received') {
          final msg = ev['message'];
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reçu: $msg')));
        }
      }
    }, onError: (err) {
      print('wifi event error: $err');
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  _startDiscovery() async {
    final ok = await _wifi.startDiscovery();
    if (!ok) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur démarrage découverte')));
  }

  _stopDiscovery() async {
    await _wifi.stopDiscovery();
  }

  _connect(String deviceAddress) async {
    final ok = await _wifi.connect(deviceAddress);
    if (!ok) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur connexion')));
  }

  _startServer() async {
    await _wifi.startServer();
  }

  _send(String msg) async {
    await _wifi.send(message: msg);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Envoyé: $msg')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Pairs Wi‑Fi Direct')),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(children: [
              ElevatedButton(onPressed: _startDiscovery, child: Text('Démarrer découverte')),
              SizedBox(width:8),
              ElevatedButton(onPressed: _stopDiscovery, child: Text('Arrêter')),
              SizedBox(width:8),
              ElevatedButton(onPressed: _startServer, child: Text('Démarrer serveur')),
            ]),
          ),
          Expanded(child: ListView.builder(itemCount: peers.length, itemBuilder: (_,i){
            final p = peers[i];
            return ListTile(
              title: Text(p['deviceName'] ?? 'Inconnu'),
              subtitle: Text(p['deviceAddress'] ?? ''),
              trailing: ElevatedButton(onPressed: ()=>_connect(p['deviceAddress']), child: Text('Connect')),
            );
          }))
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: ()=>_send('Hello from ${DateTime.now().millisecondsSinceEpoch}'),
        child: Icon(Icons.send),
        tooltip: 'Envoyer message test',
      ),
    );
  }
}
