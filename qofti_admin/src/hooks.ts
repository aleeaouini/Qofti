import { useEffect, useRef } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api, type Category, type Order, type OrderStatus, type Product } from './api'

export const useOrders = () =>
  useQuery({
    queryKey: ['orders'],
    queryFn: () => api<Order[]>('/orders'),
    refetchInterval: 15_000, // 15s: akthar reactivité
    refetchIntervalInBackground: true,
  })

export const useProducts = () =>
  useQuery({ queryKey: ['products'], queryFn: () => api<Product[]>('/products') })

export const useCategories = () =>
  useQuery({ queryKey: ['categories'], queryFn: () => api<Category[]>('/categories') })

export function useChangeStatus() {
  const qc = useQueryClient()
  return useMutation({
    mutationFn: (v: { id: number; status: OrderStatus }) =>
      api(`/orders/${v.id}/status`, { method: 'PATCH', body: { status: v.status } }),
    onSettled: () => qc.invalidateQueries({ queryKey: ['orders'] }),
  })
}

// ---------- Notification commande jdida ----------
function beep() {
  const a = new Audio('/notif.mp3')
  a.volume = 0.7
  a.play().catch(() => {
    /* bloqué avant le 1er clic */
  })
}

const BASE_TITLE = 'Qofti Admin'

export function useNewOrderAlert(orders: Order[], onOpen: (id?: number) => void) {
  const lastId = useRef<number | null>(null)
  const openRef = useRef(onOpen)
  openRef.current = onOpen

  useEffect(() => {
    if ('Notification' in window && Notification.permission === 'default') {
      Notification.requestPermission()
    }
  }, [])

  const pending = orders.filter((o) => o.status === 'received').length
  useEffect(() => {
    document.title = pending > 0 ? `(${pending}) ${BASE_TITLE}` : BASE_TITLE
    return () => { document.title = BASE_TITLE }
  }, [pending])

  useEffect(() => {
    if (!orders.length) return
    const maxId = Math.max(...orders.map((o) => o.id))
    if (lastId.current === null) {
      lastId.current = maxId
      return
    }
    if (maxId > lastId.current) {
      const fresh = orders.filter((o) => o.id > (lastId.current as number))
      lastId.current = maxId
      beep()
      if ('Notification' in window && Notification.permission === 'granted') {
        const o = fresh[0]
        const n = new Notification(
          fresh.length > 1 ? `${fresh.length} nouvelles commandes` : `Nouvelle commande #${o.id}`,
          { body: `${o.name ?? 'Client'} · ${(o.total_millimes / 1000).toFixed(3)} TND` },
        )
        n.onclick = () => {
          window.focus()
          openRef.current(fresh.length === 1 ? o.id : undefined)
          n.close()
        }
      }
    }
  }, [orders])
}