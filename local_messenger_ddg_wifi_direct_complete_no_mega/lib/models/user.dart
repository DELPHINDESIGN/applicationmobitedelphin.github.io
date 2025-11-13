
class UserProfile {
  String id;
  String name;
  String status;
  String? avatarPath;
  UserProfile({required this.id, required this.name, this.status = '', this.avatarPath});
  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'status': status, 'avatarPath': avatarPath};
  }
  factory UserProfile.fromMap(Map<String, dynamic> m) {
    return UserProfile(id: m['id'], name: m['name'], status: m['status'] ?? '', avatarPath: m['avatarPath']);
  }
}
