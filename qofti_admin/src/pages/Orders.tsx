import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api, dt, SLOT, STATUS, type Order, type OrderStatus } from '../api'
import { useEffect, useState } from 'react'
import { useSearchParams } from 'react-router-dom'

export default function Orders() {
  const qc = useQueryClient()
  const [filter, setFilter] = useState<'all' | OrderStatus>('all')
  

  const { data: orders = [], isLoading, error, dataUpdatedAt } = useQuery({
    queryKey: ['orders'],
    queryFn: () => api<Order[]>('/orders'),
    refetchInterval: 30_000, // commandes jdida tji wa7dha
  })

  const changeStatus = useMutation({
    mutationFn: (v: { id: number; status: OrderStatus }) =>
      api(`/orders/${v.id}/status`, { method: 'PATCH', body: { status: v.status } }),
    onSettled: () => qc.invalidateQueries({ queryKey: ['orders'] }),
  })
  const [params] = useSearchParams()
const target = params.get('order')

useEffect(() => {
  if (!target) return
  setFilter('all')
  document
    .getElementById(`order-${target}`)
    ?.scrollIntoView({ behavior: 'smooth', block: 'center' })
}, [target, orders.length])

  if (isLoading) return <p className="mut">Chargement…</p>
  if (error) return <p className="err">{(error as Error).message}</p>

  const keys = ['all', ...Object.keys(STATUS)] as ('all' | OrderStatus)[]
  const list = orders.filter((o) => filter === 'all' || o.status === filter)

  return (
    <>
      <div className="row" style={{ marginBottom: 12 }}>
        <div className="chips">
          {keys.map((k) => {
            const n = k === 'all' ? orders.length : orders.filter((o) => o.status === k).length
            return (
              <button
                key={k}
                className={`chip ${filter === k ? 'on' : ''}`}
                onClick={() => setFilter(k)}
              >
                {k === 'all' ? 'Toutes' : STATUS[k]} ({n})
              </button>
            )
          })}
        </div>
        <span className="sp" />
        <span className="mut">
          Mis à jour {new Date(dataUpdatedAt).toLocaleTimeString('fr-FR')}
        </span>
      </div>

      {list.length === 0 && <p className="mut">Aucune commande.</p>}

      {list.map((o) => (
        <div
  className="card"
  key={o.id}
  id={`order-${o.id}`}
  style={String(o.id) === target ? { outline: '2px solid #2E7D32' } : undefined}
>
          <div className="row">
            <strong>#{o.id}</strong>
            <span className={`badge ${o.status}`}>{STATUS[o.status]}</span>
            <span className="mut">{new Date(o.created_at).toLocaleString('fr-FR')}</span>
            <span className="sp" />
            <span className="total">{dt(o.total_millimes)} TND</span>
          </div>

          <div className="block">
            <div>
              <strong>{o.name ?? 'Client'}</strong> ·{' '}
              <a href={`tel:${o.phone}`}>{o.phone}</a>
            </div>
            <div className="mut">{o.address}</div>
            <div className="mut">
              Créneau: {SLOT[o.delivery_slot] ?? o.delivery_slot}
              {o.note ? ` · Note: ${o.note}` : ''}
            </div>
          </div>

          <div className="block">
            {(o.items ?? []).map((i, idx) => (
              <div key={idx}>
                • {i.name} × {i.qty} kg <span className="mut">({dt(i.price)} DT/kg)</span>
              </div>
            ))}
            {o.discount_millimes > 0 && (
              <div className="mut">
                Promo {o.promo_code}: -{dt(o.discount_millimes)} TND
              </div>
            )}
            <div className="mut">
              Livraison: {o.delivery_fee_millimes ? `${dt(o.delivery_fee_millimes)} TND` : 'gratuite'}
            </div>
          </div>

          <div className="row">
            <label className="mut">Statut</label>
            <select
              value={o.status}
              disabled={changeStatus.isPending}
              onChange={(e) =>
                changeStatus.mutate({ id: o.id, status: e.target.value as OrderStatus })
              }
            >
              {(Object.keys(STATUS) as OrderStatus[]).map((k) => (
                <option key={k} value={k}>{STATUS[k]}</option>
              ))}
            </select>
          </div>
        </div>
      ))}
    </>
  )
}