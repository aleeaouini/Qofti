import 'package:flutter/foundation.dart';
import 'api.dart';

class CartItem {
  final Product product;
  double qty;
  CartItem(this.product, this.qty);

  int get totalMillimes => (product.priceMillimes * qty).round();
}

final ValueNotifier<Map<int, CartItem>> cart =
    ValueNotifier<Map<int, CartItem>>({});

const freeDeliveryFromMillimes = 25000; 
const deliveryFeeMillimes = 2000;

// ---- Code promo (valide par le serveur) ----
final ValueNotifier<String?> promoCode = ValueNotifier<String?>(null);
int promoPercent = 0;

void setPromo(String code, int percent) {
  promoPercent = percent; // d'abord le %, puis le code (declenche l'UI)
  promoCode.value = code;
}

void removePromo() {
  promoPercent = 0;
  promoCode.value = null;
}
// ---- Panier ----
void addToCart(Product p, [double qty = 1]) {
  final m = Map<int, CartItem>.from(cart.value);
  if (m.containsKey(p.id)) {
    m[p.id]!.qty += qty;
  } else {
    m[p.id] = CartItem(p, qty);
  }
  cart.value = m;
}

void changeQty(int productId, double delta) {
  final m = Map<int, CartItem>.from(cart.value);
  final item = m[productId];
  if (item == null) return;
  item.qty += delta;
  if (item.qty <= 0) m.remove(productId);
  cart.value = m;
}

void removeFromCart(int productId) {
  final m = Map<int, CartItem>.from(cart.value)..remove(productId);
  cart.value = m;
}

void clearCart() {
  cart.value = {};
  removePromo();
}

int cartDiscount() {
  if (promoCode.value == null) return 0;
  return cartSubtotal() * promoPercent ~/ 100;
}

int cartCount() => cart.value.length;

int cartSubtotal() =>
    cart.value.values.fold(0, (sum, i) => sum + i.totalMillimes);



int cartDelivery() {
  final sub = cartSubtotal() - cartDiscount();
  if (sub <= 0) return 0;
  return sub >= freeDeliveryFromMillimes ? 0 : deliveryFeeMillimes;
}

int cartTotal() => cartSubtotal() - cartDiscount() + cartDelivery();

String fmt(int millimes) => (millimes / 1000).toStringAsFixed(3);