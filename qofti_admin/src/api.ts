const BASE = '/api/admin'
let token: string | null = sessionStorage.getItem('qofti_admin')

export const getToken = () => token
export function setToken(t: string | null) {
  token = t
  if (t) sessionStorage.setItem('qofti_admin', t)
  else sessionStorage.removeItem('qofti_admin')
}

export async function api<T = unknown>(
  path: string,
  opts: { method?: string; body?: unknown } = {},
): Promise<T> {
  const r = await fetch(BASE + path, {
    method: opts.method ?? 'GET',
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  })
  const data = await r.json().catch(() => ({}))
  if (!r.ok) {
    if (r.status === 401 && path !== '/login') {
      setToken(null)
      window.dispatchEvent(new Event('qofti:logout'))
    }
    throw new Error((data as { error?: string }).error ?? 'Erreur')
  }
  return data as T
}

// ---------- Types ----------
export type OrderStatus =
  | 'received' | 'accepted' | 'preparing' | 'delivering' | 'delivered' | 'cancelled'

export interface OrderItem { name: string; qty: number; price: number }
export interface Order {
  id: number
  status: OrderStatus
  name: string | null
  phone: string
  address: string
  delivery_slot: 'morning' | 'afternoon' | 'evening'
  note: string | null
  subtotal_millimes: number
  discount_millimes: number
  promo_code: string | null
  delivery_fee_millimes: number
  total_millimes: number
  created_at: string
  items: OrderItem[] | null
  lat?: number | string | null   // pg yarja3 NUMERIC ka string
  lng?: number | string | null
}
export interface Category { id: number; name: string }
export interface Product {
  id: number
  category_id: number
  name: string
  price_millimes: number
  unit: string
  image_url: string | null
  badge: string | null
  description: string | null
  in_stock: boolean
  stock_kg: number
  low_stock_kg: number
}

// ---------- Helpers ----------
export const STATUS: Record<OrderStatus, string> = {
  received: 'Reçue',
  accepted: 'Acceptée',
  preparing: 'En préparation',
  delivering: 'En route',
  delivered: 'Livrée',
  cancelled: 'Annulée',
}
export const SLOT: Record<string, string> = {
  morning: 'Sbeh (8h-12h)',
  afternoon: '3chiya (12h-17h)',
  evening: 'Layl (17h-21h)',
}
export const NEXT: Partial<Record<OrderStatus, { label: string; to: OrderStatus }>> = {
  received: { label: 'Accepter', to: 'accepted' },
  accepted: { label: 'Préparer', to: 'preparing' },
  preparing: { label: 'Expédier', to: 'delivering' },
  delivering: { label: 'Marquer livrée', to: 'delivered' },
}
export type StockLevel = 'ok' | 'low' | 'out'
export const stockLevel = (p: Product): StockLevel =>
  !p.in_stock || p.stock_kg <= 0 ? 'out' : p.stock_kg <= p.low_stock_kg ? 'low' : 'ok'

export const hasPos = (o: Pick<Order, 'lat' | 'lng'>) =>
  o.lat != null && o.lng != null &&
  Number.isFinite(Number(o.lat)) && Number.isFinite(Number(o.lng))

export const mapsUrl = (o: Pick<Order, 'lat' | 'lng'>) =>
  `https://www.google.com/maps/search/?api=1&query=${Number(o.lat)},${Number(o.lng)}`

// Carte integree OpenStreetMap (bla cle API)
export const osmEmbed = (o: Pick<Order, 'lat' | 'lng'>) => {
  const lat = Number(o.lat)
  const lng = Number(o.lng)
  const d = 0.004
  return `https://www.openstreetmap.org/export/embed.html?bbox=${lng - d},${lat - d},${lng + d},${lat + d}&layer=mapnik&marker=${lat},${lng}`
}
export interface Review {
  id: number
  order_id: number
  rating: number
  comment: string | null
  created_at: string
  name: string | null
  phone: string
}
export async function uploadImage(file: File): Promise<string> {
  const fd = new FormData()
  fd.append('image', file)
  const r = await fetch(BASE + '/upload', {
    method: 'POST',
    headers: token ? { Authorization: `Bearer ${token}` } : {},
    body: fd,
  })
  const data = await r.json().catch(() => ({}))
  if (!r.ok) throw new Error((data as { error?: string }).error ?? 'Erreur upload')
  return (data as { url: string }).url
}

export const dt = (millimes: number) => (millimes / 1000).toFixed(3)