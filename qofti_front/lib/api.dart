import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'auth.dart';


final baseUrl = kIsWeb ? 'http://localhost:3000' : 'http://10.0.2.2:3000';
String? _img(String? u) =>
    (u == null || u.isEmpty) ? u : (u.startsWith('/') ? '$baseUrl$u' : u);

class Category {
  final int id;
  final String name;
  Category({required this.id, required this.name});
  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(id: j['id'], name: j['name']);
}

class Product {
  final int id;
  final int? categoryId;        
  final String name;
  final int priceMillimes;
  final String unit;
  final String? imageUrl;
  final String? badge;
  final String? description;

  Product({
    required this.id,
    this.categoryId,              
    required this.name,
    required this.priceMillimes,
    required this.unit,
    this.imageUrl,
    this.badge,
    this.description,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        categoryId: j['category_id'],  
        name: j['name'],
        priceMillimes: j['price_millimes'],
        unit: j['unit'],
        imageUrl: _img(j['image_url']),
        badge: j['badge'],
        description: j['description'],
      );

  String get priceValue => (priceMillimes / 1000).toStringAsFixed(3);
  String get price => '$priceValue TND/$unit';
}

Future<List<Category>> fetchCategories() async {
  final r = await http.get(Uri.parse('$baseUrl/categories'));
  if (r.statusCode != 200) throw Exception('Erreur categories');
  return (jsonDecode(r.body) as List).map((e) => Category.fromJson(e)).toList();
}

Future<List<Product>> fetchProducts({int? categoryId}) async {
  final uri = Uri.parse('$baseUrl/products').replace(
    queryParameters: categoryId != null ? {'category_id': '$categoryId'} : null,
  );
  final r = await http.get(uri);
  if (r.statusCode != 200) throw Exception('Erreur produits');
  return (jsonDecode(r.body) as List).map((e) => Product.fromJson(e)).toList();
}
String cleanPhone(String v) => v.replaceAll(RegExp(r'\s|\+216'), '');

Map<String, dynamic> _decode(http.Response r) {
  try {
    return jsonDecode(r.body) as Map<String, dynamic>;
  } catch (_) {
    return {};
  }
}

Future<void> requestOtp(String phone) async {
  final r = await http.post(
    Uri.parse('$baseUrl/auth/request-otp'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'phone': phone}),
  );
  if (r.statusCode != 200) {
    throw Exception(_decode(r)['error'] ?? 'Erreur serveur');
  }
}
Future<void> verifyOtp(String phone, String code) async {
  final r = await http.post(
    Uri.parse('$baseUrl/auth/verify-otp'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'phone': phone, 'code': code}),
  );
  final body = _decode(r);
  if (r.statusCode != 200) throw Exception(body['error'] ?? 'Erreur serveur');
  final user = Map<String, dynamic>.from((body['user'] as Map?) ?? {});
  await saveAuth(body['token'] as String, phone, user);
}

/// Met a jour le profil (nom, adresse par defaut, position)
Future<void> updateProfile({
  String? name,
  String? address,
  double? lat,
  double? lng,
}) async {
  final r = await http.patch(
    Uri.parse('$baseUrl/auth/me'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${authToken.value}',
    },
    body: jsonEncode({
      if (name != null) 'name': name,
      if (address != null) 'address': address,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    }),
  );
  final body = _decode(r);
  if (r.statusCode != 200) throw Exception(body['error'] ?? 'Erreur serveur');
  await saveProfile(body);
}

Future<void> updateName(String name) => updateProfile(name: name);



Future<Map<String, dynamic>> createOrder(Map<String, dynamic> payload) async {
  final r = await http.post(
    Uri.parse('$baseUrl/orders'),
    headers: {
      'Content-Type': 'application/json',
      if (authToken.value != null) 'Authorization': 'Bearer ${authToken.value}',
    },
    body: jsonEncode(payload),
  );
  final body = _decode(r);
  if (r.statusCode == 401) {
    await logout();
    throw Exception('Session expirée, reconnectez-vous');
  }
  if (r.statusCode != 201) throw Exception(body['error'] ?? 'Erreur serveur');
  return body;
}

Future<void> submitReview(int orderId, int rating, String comment) async {
  final r = await http.post(
    Uri.parse('$baseUrl/orders/$orderId/review'),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${authToken.value}',
    },
    body: jsonEncode({'rating': rating, 'comment': comment}),
  );
  if (r.statusCode == 401) {
    await logout();
    throw Exception('Session expirée, reconnectez-vous');
  }
  if (r.statusCode != 201) {
    throw Exception(_decode(r)['error'] ?? 'Erreur serveur');
  }
}

/// Verifie un code promo aupres du serveur. Retourne le pourcentage.
Future<int> checkPromo(String code, int subtotalMillimes) async {
  final r = await http.post(
    Uri.parse('$baseUrl/promo/check'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({'code': code, 'subtotal_millimes': subtotalMillimes}),
  );
  final body = _decode(r);
  if (r.statusCode != 200) throw Exception(body['error'] ?? 'Erreur serveur');
  return (body['percent'] as num).toInt();
}