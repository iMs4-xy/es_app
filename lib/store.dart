import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

/// Keeps rank/name and the in-progress jet files on the device (works offline).
class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  late SharedPreferences _p;
  String rank = '';
  String name = '';
  bool setupDone = false;
  List<Jet> jets = [];

  String get who => '$rank $name'.trim();

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    await Templates.load();
    rank = _p.getString('rank') ?? '';
    name = _p.getString('name') ?? '';
    setupDone = _p.getBool('setupDone') ?? false;
    final raw = _p.getString('jets');
    if (raw != null) {
      try {
        jets = (jsonDecode(raw) as List)
            .map((e) => Jet.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        jets = [];
      }
    }
  }

  Future<void> saveProfile(String r, String n) async {
    rank = r.trim();
    name = n.trim();
    setupDone = true;
    await _p.setString('rank', rank);
    await _p.setString('name', name);
    await _p.setBool('setupDone', true);
    notifyListeners();
  }

  Future<void> persist() async {
    await _p.setString('jets', jsonEncode(jets.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  /// Today's date as DDMMYY, e.g. 221225.
  String todayCode() {
    final d = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}${two(d.month)}${two(d.year % 100)}';
  }

  Jet newJet() {
    final j = Jet(id: DateTime.now().microsecondsSinceEpoch.toString(), date: todayCode());
    jets.add(j);
    persist();
    return j;
  }

  Future<void> deleteJet(Jet j) async {
    jets.remove(j);
    await persist();
  }
}
