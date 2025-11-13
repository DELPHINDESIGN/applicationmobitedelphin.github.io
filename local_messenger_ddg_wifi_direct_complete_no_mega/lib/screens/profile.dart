
import 'package:flutter/material.dart';
import '../services/db.dart';
import '../models/user.dart';

class ProfileScreen extends StatefulWidget {
  final DatabaseService databaseService;
  ProfileScreen({required this.databaseService});
  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<List<UserProfile>> _future;
  @override
  void initState(){
    super.initState();
    _future = widget.databaseService.allUsers();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Profil')),
      body: FutureBuilder<List<UserProfile>>(
        future: _future,
        builder: (_,snap){
          if(!snap.hasData) return Center(child:CircularProgressIndicator());
          final users = snap.data!;
          return ListView.builder(itemCount: users.length, itemBuilder: (_,i){
            final u = users[i];
            return ListTile(
              leading: CircleAvatar(backgroundImage: AssetImage('assets/avatar.png')),
              title: Text(u.name),
              subtitle: Text(u.status),
            );
          });
        },
      ),
    );
  }
}
