import { useState } from 'react'
import { Link } from 'react-router-dom'
import { Banknote, Bike, ShoppingBag, TriangleAlert, CalendarDays, MapPin } from 'lucide-react'
import { dt, hasPos, mapsUrl, NEXT, SLOT, STATUS, stockLevel, type Order } from '../api'
import { useChangeStatus, useOrders, useProducts } from '../hooks'

type Filter = 'all' | 'todo' | 'delivering'

const isToday = (iso: string, offset = 0) => {
  const d = new Date()
  d.setDate(d.getDate() - offset)
  return new Date(iso).toDateString() === d.toDateString()
}

function emoji(name: string) {
  const n = name.toLowerCase()
  const map: Record<string, string> = {
    tomate: '🍅', batata: '🥔', pomme: '🍎', concombre: '🥒', fraise: '🍓',
    orange: '🍊', carotte: '🥕', banane: '🍌', felfel: '🌶',
  }
  return Object.entries(map).find(([k]) => n.includes(k))?.[1] ?? '🥬'
}

function Stat(props: {
  label: string
  value: string
  unit?: string
  hint?: string
  tone?: 'green' | 'orange' | 'red'
  Icon: typeof ShoppingBag
}) {
  const { label, value, unit, hint, tone = 'green', Icon } = props
  return (
    <div className="card stat">
      <div className="row">
        <span className="mut">{label}</span>
        <span className="sp" />
        <span className={`ico ${tone}`}><Icon size={16} /></span>
      </div>
      <div className="row" style={{ alignItems: 'flex-end' }}>
        <span className={`big ${tone === 'red' ? 'red' : ''}`}>
          {value}
          {unit && <small> {unit}</small>}
        </span>
        <span className="sp" />
        {hint && <span className="pill">{hint}</span>}
      </div>
    </div>
  )
}

function Row({ o }: { o: Order }) {
  const change = useChangeStatus()
  const next = NEXT[o.status]
  return (
    <tr>
      <td className="num">#{o.id}</td>
      <td>
        <strong>{o.name ?? 'Client'}</strong>
        <div className="mut">{o.phone}</div>
      </td>
      <td>
  <div className="clip">{o.address}</div>
  <div className="mut">
    {SLOT[o.delivery_slot]?.split(' ')[0]}
            {hasPos(o) && (
          <>
            {' · '}
            <a className="link" target="_blank" rel="noreferrer" href={mapsUrl(o)}>
              <MapPin size={11} /> Carte
            </a>
          </>
        )}
  </div>
</td>
      <td><strong>{dt(o.total_millimes)}</strong> <span className="mut">TND</span></td>
      <td><span className={`badge ${o.status}`}>{STATUS[o.status]}</span></td>
      <td className="act">
        {next ? (
          <button className="link" disabled={change.isPending}
                  onClick={() => change.mutate({ id: o.id, status: next.to })}>
            {next.label}
          </button>
        ) : (
          <Link className="link muted" to="/orders">Détails</Link>
        )}
      </td>
    </tr>
  )
}

export default function Dashboard() {
  const { data: orders = [], isLoading } = useOrders()
  const { data: products = [] } = useProducts()
  const [filter, setFilter] = useState<Filter>('all')

  if (isLoading) return <p className="mut">Chargement…</p>

  const today = orders.filter((o) => isToday(o.created_at))
  const yesterday = orders.filter((o) => isToday(o.created_at, 1))
  const revenue = today
    .filter((o) => o.status !== 'cancelled')
    .reduce((s, o) => s + o.total_millimes, 0)
  const delivering = orders.filter((o) => o.status === 'delivering').length
  const alerts = products.filter((p) => stockLevel(p) !== 'ok')
  const rank = { out: 0, low: 1, ok: 2 }
  const byUrgency = [...products].sort((a, b) => rank[stockLevel(a)] - rank[stockLevel(b)])

  const delta = yesterday.length
    ? Math.round(((today.length - yesterday.length) / yesterday.length) * 100)
    : null

  const shown = orders
    .filter((o) =>
      filter === 'all' ? true
      : filter === 'todo' ? ['received', 'accepted', 'preparing'].includes(o.status)
      : o.status === 'delivering')
    .slice(0, 6)

  const chip = (k: Filter, label: string) => (
    <button className={`chip ${filter === k ? 'on' : ''}`} onClick={() => setFilter(k)}>
      {label}
    </button>
  )

  return (
    <>
      <div className="row" style={{ marginBottom: 16 }}>
        <div>
          <h1 className="h1">Tableau de bord</h1>
          <p className="mut">Suivi des commandes locales, livraisons et fraîcheur du stock en temps réel.</p>
        </div>
        <span className="sp" />
        <span className="pill"><CalendarDays size={13} /> Aujourd'hui</span>
      </div>

      <div className="stats">
        <Stat label="Commandes du jour" value={String(today.length)} Icon={ShoppingBag}
              hint={delta === null ? undefined : `${delta > 0 ? '+' : ''}${delta}%`} />
        <Stat label="Chiffre d'affaires" value={dt(revenue)} unit="TND" Icon={Banknote} />
        <Stat label="En livraison" value={String(delivering)} tone="orange" Icon={Bike} />
        <Stat label="Alertes stock" value={String(alerts.length)} tone="red" Icon={TriangleAlert}
              hint={alerts.slice(0, 2).map((p) => p.name).join(', ') || 'Tout est en stock'} />
      </div>

      <div className="grid2">
        <section className="card" style={{ padding: 0 }}>
          <div className="row" style={{ padding: '16px 18px' }}>
            <h3>Commandes récentes</h3>
            <span className="sp" />
            <div className="chips">
              {chip('all', 'Toutes')}
              {chip('todo', 'À préparer')}
              {chip('delivering', 'En livraison')}
            </div>
          </div>
          <table className="plain">
            <thead>
              <tr><th>N°</th><th>Client</th><th>Zone & Créneau</th><th>Total</th><th>Statut</th><th /></tr>
            </thead>
            <tbody>
              {shown.map((o) => <Row key={o.id} o={o} />)}
              {!shown.length && (
                <tr><td colSpan={6} className="mut" style={{ padding: 24 }}>Aucune commande.</td></tr>
              )}
            </tbody>
          </table>
        </section>

        <section className="card">
          <div className="row" style={{ marginBottom: 6 }}>
            <h3>Stock & Prix du jour</h3>
            <span className="sp" />
            <Link to="/products" className="link">Tout gérer</Link>
          </div>
                    {byUrgency.slice(0, 5).map((p) => {
            const lvl = stockLevel(p)
            return (
              <div className="stockrow" key={p.id}>
                <div className="thumb">
                  {p.image_url ? <img src={p.image_url} alt="" /> : emoji(p.name)}
                </div>
                <div>
                  <strong>{p.name}</strong>
                  <div className={lvl === 'out' ? 'mut red' : lvl === 'low' ? 'mut warn' : 'mut'}>
                    {lvl === 'out' ? 'Rupture de stock'
                      : lvl === 'low' ? `Stock faible · ${p.stock_kg} kg`
                      : `En stock · ${p.stock_kg} kg`}
                  </div>
                </div>
                <span className="sp" />
                <strong className="price">{dt(p.price_millimes)} TND</strong>
              </div>
            )
          })}
        </section>
      </div>
    </>
  )
}