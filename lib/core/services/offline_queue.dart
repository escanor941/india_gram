import 'package:hive/hive.dart';

class OfflineQueue {
  static final box = Hive.box('offline');

  static void add(Map<String, dynamic> task) {
    final list = box.get('tasks', defaultValue: []);
    list.add(task);
    box.put('tasks', list);
  }

  static List getAll() {
    return box.get('tasks', defaultValue: []);
  }

  static void clear() {
    box.delete('tasks');
  }
}
