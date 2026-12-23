import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'api.dart' show baseUrl;
import 'auth.dart';

class Address {
  final int id;
  final String label; // dar | khedma | autre
  final String address;
  final double lat, lng;
  final bool isDefault;
  Address(this.id, this.label, this.address, this.lat, this.lng, this.isDefault);

  factory Address.fromJson(Map<String, dynamic> j) => Address(
        j['id'] as int,
        j['label'] as String,
        j['address'] as String,
        num.parse('${j['lat']}').toDouble(),
        num.parse('${j['lng']}').toDouble(),
        j['is_default'] == true,
      );

  String get labelText => switch (label) {
        'dar' => 'Dar',
        'khedma' => 'Khedma',
        _ => 'Autre',
      };
  IconData get icon => switch (label) {
        'dar' => Icons.home_outlined,
        'khedma' => Icons.work_outline,
        _ => Icons.place_outlined,
      };
}

final ValueNotifier<List<Address>> addresses = ValueNotifier([]);

Future<dynamic> _call(String method, String path,
    [Map<String, dynamic>? body]) async {
  final uri = Uri.parse('$baseUrl/addresses$path');
  final h = {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${authToken.value}',
  };
  final http.Response r = switch (method) {
    'GET' => await http.get(uri, headers: h),
    'POST' => await http.post(uri, headers: h, body: jsonEncode(body)),
    'PATCH' => await http.patch(uri, headers: h, body: jsonEncode(body)),
    _ => await http.delete(uri, headers: h),
  };
  dynamic data;
  try {
    data = jsonDecode(r.body);
  } catch (_) {}
  if (r.statusCode == 401) {
    await logout();
    throw Exception('Session expirée, reconnectez-vous');
  }
  if (r.statusCode >= 300) {
    throw Exception((data is Map ? data['error'] : null) ?? 'Erreur serveur');
  }
  return data;
}

/// Recharge la liste et met le profil (header "Livrer à") sur l'adresse par défaut.
Future<void> loadAddresses() async {
  if (!isLoggedIn) {
    addresses.value = [];
    return;
  }
  final d = await _call('GET', '');
  final list = (d as List)
      .map((e) => Address.fromJson(e as Map<String, dynamic>))
      .toList();
  addresses.value = list;
  final def = list.where((a) => a.isDefault).firstOrNull;
  await saveProfile({
    'name': userName.value,
    'address': def?.address,
    'lat': def?.lat,
    'lng': def?.lng,
  });
}

Future<void> addAddress({
  required String label,
  required String address,
  required double lat,
  required double lng,
}) async {
  await _call('POST', '',
      {'label': label, 'address': address, 'lat': lat, 'lng': lng});
  await loadAddresses();
}

Future<void> editAddress(int id,
    {String? label, String? address, double? lat, double? lng}) async {
  await _call('PATCH', '/$id', {
    if (label != null) 'label': label,
    if (address != null) 'address': address,
    if (lat != null) 'lat': lat,
    if (lng != null) 'lng': lng,
  });
  await loadAddresses();
}

Future<void> setDefaultAddress(int id) async {
  await _call('PATCH', '/$id', {'is_default': true});
  await loadAddresses();
}

Future<void> removeAddress(int id) async {
  await _call('DELETE', '/$id');
  await loadAddresses();
}