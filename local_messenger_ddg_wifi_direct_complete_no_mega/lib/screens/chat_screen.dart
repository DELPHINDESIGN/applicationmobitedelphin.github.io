
import 'package:flutter/material.dart';
import '../services/db.dart';
import '../models/user.dart';
import '../models/message.dart';
import 'package:uuid/uuid.dart';
import '../services/wifi_direct.dart';


class ChatScreen extends StatefulWidget {
  final DatabaseService databaseService;
  final String meId;
  final UserProfile peer;
  ChatScreen({required this.databaseService, required this.meId, required this.peer});
  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<Message> messages = [];
  final ctrl = TextEditingController();
  final uuid = Uuid();
  final WifiDirectService _wifi = WifiDirectService();

  @override
  void initState(){
    super.initState();
    _load();
  }

  _load() async {
    messages = await widget.databaseService.messagesBetween(widget.meId, widget.peer.id);
    setState(()=>{});
  }

  _send() async {
    if(ctrl.text.trim().isEmpty) return;
    final m = Message(id: uuid.v4(), fromId: widget.meId, toId: widget.peer.id, text: ctrl.text.trim(), timestamp: DateTime.now().millisecondsSinceEpoch);
    await widget.databaseService.saveMessage(m);
    ctrl.clear();
    _load();
    // trigger Wi-Fi Direct send via native channel
    try { await _wifi.send(message: m.text); } catch(e){}
    // TODO: trigger local notification
  }

  _edit(Message m) async {
    final res = await showDialog(context: context, builder: (_){
      final editCtrl = TextEditingController(text: m.text);
      return AlertDialog(
        title: Text('Modifier le message'),
        content: TextField(controller: editCtrl),
        actions: [TextButton(onPressed: ()=>Navigator.pop(context), child: Text('Annuler')), TextButton(onPressed: ()=>Navigator.pop(context, editCtrl.text), child: Text('OK'))],
      );
    });
    if(res!=null){
      m.text = res;
      m.edited = true;
      await widget.databaseService.saveMessage(m);
      _load();
    }
  }

  _delete(Message m) async {
    await widget.databaseService.deleteMessage(m.id);
    _load();
  }

  Widget _buildBubble(Message m){
    final mine = m.fromId == widget.meId;
    return ListTile(
      title: Align(
        alignment: mine?Alignment.centerRight:Alignment.centerLeft,
        child: Container(
          padding: EdgeInsets.all(10),
          decoration: BoxDecoration(color: mine?Colors.blueAccent:Colors.grey[300], borderRadius: BorderRadius.circular(8)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children:[
              Text(m.text, style: TextStyle(color: mine?Colors.white:Colors.black)),
              if(m.edited) Text('édité', style: TextStyle(fontSize:10, color: mine?Colors.white70:Colors.black54)),
              Row(children: [
                IconButton(onPressed: ()=>_edit(m), icon: Icon(Icons.edit, size:16)),
                IconButton(onPressed: ()=>_delete(m), icon: Icon(Icons.delete, size:16)),
              ], mainAxisSize: MainAxisSize.min)
            ]
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [CircleAvatar(backgroundImage: AssetImage('assets/avatar.png')), SizedBox(width:8), Text(widget.peer.name)]),
      ),
      body: Column(
        children: [
          Expanded(child: ListView.builder(itemCount: messages.length, itemBuilder: (_,i){
            final m = messages[i];
            return _buildBubble(m);
          })),
          SafeArea(
            child: Row(children: [
              Expanded(child: TextField(controller: ctrl, decoration: InputDecoration(hintText: 'Écrire un message'))),
              IconButton(onPressed: _send, icon: Icon(Icons.send))
            ],),
          )
        ],
      ),
    );
  }
}
