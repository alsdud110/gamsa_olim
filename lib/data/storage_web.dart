import 'package:shared_preferences/shared_preferences.dart';

Future<String?> readJournal() async => (await SharedPreferences.getInstance()).getString('journal');
Future<void> writeJournal(String s) async => (await SharedPreferences.getInstance()).setString('journal', s);
Future<void> setAsideJournal() async {}
