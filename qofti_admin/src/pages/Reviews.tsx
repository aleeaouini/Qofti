import { useQuery } from '@tanstack/react-query'
import { Star } from 'lucide-react'
import { Link } from 'react-router-dom'
import { api, type Review } from '../api'

function Stars({ n }: { n: number }) {
  return (
    <span style={{ display: 'inline-flex', gap: 2 }}>
      {[1, 2, 3, 4, 5].map((i) => (
        <Star
          key={i}
          size={16}
          color="#F59E0B"
          fill={i <= n ? '#F59E0B' : 'none'}
        />
      ))}
    </span>
  )
}

export default function Reviews() {
  const { data: reviews = [], isLoading, error } = useQuery({
    queryKey: ['reviews'],
    queryFn: () => api<Review[]>('/reviews'),
    refetchInterval: 60_000,
  })

  if (isLoading) return <p className="mut">Chargement…</p>
  if (error) return <p className="err">{(error as Error).message}</p>

  const avg = reviews.length
    ? reviews.reduce((s, r) => s + r.rating, 0) / reviews.length
    : 0

  return (
    <>
      <div className="row" style={{ marginBottom: 16 }}>
        <div>
          <h1 className="h1">Avis clients</h1>
          <p className="mut">
            {reviews.length
              ? `Note moyenne ${avg.toFixed(1)} / 5 · ${reviews.length} avis`
              : 'Aucun avis pour le moment.'}
          </p>
        </div>
      </div>

      {reviews.map((r) => (
        <div className="card" key={r.id}>
          <div className="row">
            <Stars n={r.rating} />
            <strong>{r.name ?? 'Client'}</strong>
            <Link className="link" to="/orders">Commande #{r.order_id}</Link>
            <span className="sp" />
            <span className="mut">
              {new Date(r.created_at).toLocaleDateString('fr-FR')}
            </span>
          </div>
          {r.comment && <div className="block">{r.comment}</div>}
        </div>
      ))}
    </>
  )
}