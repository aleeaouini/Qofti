import { useState, type FormEvent } from 'react'
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { api, dt } from '../api'

interface Promo {
  id: number
  code: string
  percent: number
  min_subtotal_millimes: number
  max_uses: number | null
  used_count: number
  expires_at: string | null
  active: boolean
}

function statusOf(p: Promo): { label: string; cls: string } {
  if (!p.active) return { label: 'Désactivé', cls: 'cancelled' }
  if (p.expires_at && new Date(p.expires_at) <= new Date()) return { label: 'Expiré', cls: 'cancelled' }
  if (p.max_uses != null && p.used_count >= p.max_uses) return { label: 'Épuisé', cls: 'cancelled' }
  return { label: 'Actif', cls: '' }
}

function AddPromo() {
  const qc = useQueryClient()
  const [code, setCode] = useState('')
  const [percent, setPercent] = useState('')
  const [min, setMin] = useState('')
  const [max, setMax] = useState('')
  const [date, setDate] = useState('')

  const add = useMutation({
    mutationFn: () => {
      const pct = parseInt(percent, 10)
      if (!code.trim() || !(pct >= 1 && pct <= 100)) {
        throw new Error('Code et pourcentage (1 à 100) requis')
      }
      return api('/promos', {
        method: 'POST',
        body: {
          code: code.trim(),
          percent: pct,
          min_subtotal_millimes: min ? Math.round(parseFloat(min) * 1000) : 0,
          max_uses: max ? parseInt(max, 10) : null,
          // valable jusqu'a la fin de la journee choisie
          expires_at: date ? new Date(`${date}T23:59:59`).toISOString() : null,
        },
      })
    },
    onSuccess: () => {
      setCode(''); setPercent(''); setMin(''); setMax(''); setDate('')
      qc.invalidateQueries({ queryKey: ['promos'] })
    },
  })

  function onSubmit(e: FormEvent) {
    e.preventDefault()
    add.mutate()
  }

  return (
    <form className="card" onSubmit={onSubmit}>
      <strong>Nouveau code promo</strong>
      <div className="row" style={{ marginTop: 10 }}>
        <input placeholder="Code (ex: RAMADAN20)" value={code}
               onChange={(e) => setCode(e.target.value.toUpperCase())} />
        <input type="number" min="1" max="100" placeholder="Réduction %" style={{ width: 120 }}
               value={percent} onChange={(e) => setPercent(e.target.value)} />
        <input type="number" min="0" step="0.5" placeholder="Minimum (TND)" style={{ width: 130 }}
               value={min} onChange={(e) => setMin(e.target.value)} />
        <input type="number" min="1" placeholder="Utilisations max" style={{ width: 140 }}
               value={max} onChange={(e) => setMax(e.target.value)} />
        <label className="mut">Expire le</label>
        <input type="date" value={date} onChange={(e) => setDate(e.target.value)} />
        <button className="btn" disabled={add.isPending}>Créer</button>
      </div>
      <div className="mut" style={{ marginTop: 6 }}>
        Minimum, utilisations et date sont optionnels (vide = sans limite).
      </div>
      {add.error && <div className="err">{(add.error as Error).message}</div>}
    </form>
  )
}

export default function Promos() {
  const qc = useQueryClient()
  const { data = [], isLoading, error } = useQuery({
    queryKey: ['promos'],
    queryFn: () => api<Promo[]>('/promos'),
  })

  const refresh = () => qc.invalidateQueries({ queryKey: ['promos'] })
  const toggle = useMutation({
    mutationFn: (p: Promo) => api(`/promos/${p.id}`, { method: 'PATCH', body: { active: !p.active } }),
    onSuccess: refresh,
    onError: (e) => alert((e as Error).message),
  })
  const remove = useMutation({
    mutationFn: (id: number) => api(`/promos/${id}`, { method: 'DELETE' }),
    onSuccess: refresh,
    onError: (e) => alert((e as Error).message),
  })

  if (isLoading) return <p className="mut">Chargement…</p>
  if (error) return <p className="err">{(error as Error).message}</p>

  return (
    <>
      <AddPromo />
      <table>
        <thead>
          <tr>
            <th>Code</th><th>Réduction</th><th>Minimum</th><th>Utilisations</th>
            <th>Expire</th><th>Statut</th><th />
          </tr>
        </thead>
        <tbody>
          {data.map((p) => {
            const st = statusOf(p)
            return (
              <tr key={p.id}>
                <td><strong>{p.code}</strong></td>
                <td>-{p.percent}%</td>
                <td>{p.min_subtotal_millimes ? `${dt(p.min_subtotal_millimes)} TND` : '—'}</td>
                <td>{p.used_count} / {p.max_uses ?? '∞'}</td>
                <td>{p.expires_at ? new Date(p.expires_at).toLocaleDateString('fr-FR') : '—'}</td>
                <td><span className={`badge ${st.cls}`}>{st.label}</span></td>
                <td>
                  <div className="row" style={{ flexWrap: 'nowrap' }}>
                    <button className="btn ghost sm" disabled={toggle.isPending}
                            onClick={() => toggle.mutate(p)}>
                      {p.active ? 'Désactiver' : 'Activer'}
                    </button>
                    <button className="btn ghost sm" disabled={remove.isPending}
                            onClick={() => window.confirm(`Supprimer ${p.code} ?`) && remove.mutate(p.id)}>
                      Supprimer
                    </button>
                  </div>
                </td>
              </tr>
            )
          })}
          {!data.length && (
            <tr><td colSpan={7} className="mut" style={{ padding: 24 }}>Aucun code promo.</td></tr>
          )}
        </tbody>
      </table>
    </>
  )
}