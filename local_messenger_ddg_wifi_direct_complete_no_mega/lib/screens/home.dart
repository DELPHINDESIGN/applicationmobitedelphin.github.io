import 'peers.dart';

import 'package:flutter/material.dart';
import '../services/db.dart';
import '../models/user.dart';
import 'chat_screen.dart';
import 'profile.dart';
import 'package:uuid/uuid.dart';

class HomeScreen extends StatefulWidget {
  final DatabaseService databaseService;
  HomeScreen({required this.databaseService});
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<UserProfile> users = [];
  final uuid = Uuid();
  @override
  void initState(){
    super.initState();
    _load();
  }
  _load() async {
    users = await widget.databaseService.allUsers();
    if(users.isEmpty){
      // create a default user
      final me = UserProfile(id: uuid.v4(), name: 'Moi', status: 'Disponible');
      await widget.databaseService.saveUser(me);
      users = await widget.databaseService.allUsers();
    }
    setState(()=>{});
  }

  _createContact() async {
    final id = uuid.v4();
    final u = UserProfile(id: id, name: 'Contact ${users.length+1}', status: 'Salut !');
    await widget.databaseService.saveUser(u);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('DDG — Messagerie locale'),
        actions: [
          IconButton(onPressed: (){ Navigator.push(context, MaterialPageRoute(builder: (_)=>PeersScreen())); }, icon: Icon(Icons.wifi)),
          IconButton(onPressed: _createContact, icon: Icon(Icons.person_add)),
          IconButton(onPressed: (){
            Navigator.push(context, MaterialPageRoute(builder: (_)=>ProfileScreen(databaseService: widget.databaseService)));
          }, icon: Icon(Icons.person))
        ],
      ),
      body: ListView.builder(
        itemCount: users.length,
        itemBuilder: (_,i){
          final u = users[i];
          return ListTile(
            leading: CircleAvatar(backgroundImage: AssetImage('assets/avatar.png')),
            title: Text(u.name),
            subtitle: Text(u.status),
            onTap: (){
              Navigator.push(context, MaterialPageRoute(builder: (_)=>ChatScreen(databaseService: widget.databaseService, meId: users.first.id, peer: u)));
            },
          );
        },
      ),
    );
  }
}
