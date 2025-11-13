
class Message {
  String id;
  String fromId;
  String toId;
  String text;
  int timestamp;
  bool edited;
  Message({required this.id, required this.fromId, required this.toId, required this.text, required this.timestamp, this.edited=false});
  Map<String, dynamic> toMap(){
    return {'id':id,'fromId':fromId,'toId':toId,'text':text,'timestamp':timestamp,'edited':edited?1:0};
  }
  factory Message.fromMap(Map<String, dynamic> m){
    return Message(id:m['id'], fromId:m['fromId'], toId:m['toId'], text:m['text'], timestamp:m['timestamp'], edited: (m['edited']??0)==1);
  }
}
