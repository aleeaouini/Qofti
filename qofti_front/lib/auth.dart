import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final ValueNotifier<String?> authToken = ValueNotifier<String?>(null);
final ValueNotifier<String?> userName = ValueNotifier<String?>(null);
final ValueNotifier<String?> userAddress = ValueNotifier<String?>(null);
String? userPhone;
double? userLat;
double? userLng;

bool get isLoggedIn => authToken.value != null;
bool get hasName => (userName.value ?? '').trim().isNotEmpty;
bool get hasAddress => (userAddress.value ?? '').trim().isNotEmpty;
bool get hasPosition => userLat != null && userLng != null;

Future<void> loadAuth() async {
  final p = await SharedPreferences.getInstance();
  userPhone = p.getString('phone');
  userName.value = p.getString('name');
  userAddress.value = p.getString('address');
  userLat = p.getDouble('lat');
  userLng = p.getDouble('lng');
  authToken.value = p.getString('token');
}

Future<void> _setStr(SharedPreferences p, String k, String? v) async {
  if (v == null || v.trim().isEmpty) {
    await p.remove(k);
  } else {
    await p.setString(k, v);
  }
}

/// Memorise le profil renvoye par le serveur (name, address, lat, lng)
Future<void> saveProfile(Map<String, dynamic> u) async {
  final p = await SharedPreferences.getInstance();
  final name = u['name'] as String?;
  final address = u['address'] as String?;
  final lat = (u['lat'] as num?)?.toDouble();
  final lng = (u['lng'] as num?)?.toDouble();

  await _setStr(p, 'name', name);
  await _setStr(p, 'address', address);
  if (lat != null && lng != null) {
    await p.setDouble('lat', lat);
    await p.setDouble('lng', lng);
  } else {
    await p.remove('lat');
    await p.remove('lng');
  }

  userName.value = (name ?? '').trim().isEmpty ? null : name;
  userAddress.value = (address ?? '').trim().isEmpty ? null : address;
  userLat = lat;
  userLng = lng;
}

Future<void> saveAuth(
    String token, String phone, Map<String, dynamic> user) async {
  final p = await SharedPreferences.getInstance();
  await p.setString('token', token);
  await p.setString('phone', phone);
  userPhone = phone;
  await saveProfile(user);
  authToken.value = token; // en dernier: le profil est deja pret pour l'UI
}

Future<void> logout() async {
  final p = await SharedPreferences.getInstance();
  for (final k in ['token', 'phone', 'name', 'address', 'lat', 'lng']) {
    await p.remove(k);
  }
  userPhone = null;
  userName.value = null;
  userAddress.value = null;
  userLat = null;
  userLng = null;
  authToken.value = null;
}