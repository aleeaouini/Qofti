import { useState, type FormEvent } from 'react'
import { useMutation, useQueryClient } from '@tanstack/react-query'
import { api, dt, stockLevel, type Category, type Product } from '../api'
import { useCategories, useProducts } from '../hooks'
import ImageInput from '../ImageInput'

const toMillimes = (v: string) => Math.round(parseFloat(v) * 1000)
const LEVEL = { ok: 'OK', low: 'Faible', out: 'Rupture' }

function AddProduct({ cats }: { cats: Category[] }) {
  const qc = useQueryClient()
  const [name, setName] = useState('')
  const [cat, setCat] = useState<number>(cats[0]?.id ?? 0)
  const [price, setPrice] = useState('')
  const [stock, setStock] = useState('')
  const [img, setImg] = useState<string | null>(null)
  const [badge, setBadge] = useState('')

  const add = useMutation({
    mutationFn: () => {
      const m = toMillimes(price)
      const s = parseFloat(stock || '0')
      if (!name.trim() || !Number.isInteger(m) || m <= 0 || !(s >= 0)) {
        throw new Error('Nom, prix et stock valides requis')
      }
      return api('/products', {
        method: 'POST',
        body: {
          name: name.trim(),
          category_id: cat || cats[0]?.id,
          price_millimes: m,
          stock_kg: s,
          image_url: img || null,
          badge: badge.trim() || null,
        },
      })
    },
    onSuccess: () => {
      setName(''); setPrice(''); setStock(''); setImg(null); setBadge('')
      qc.invalidateQueries({ queryKey: ['products'] })
    },
  })

  function onSubmit(e: FormEvent) {
    e.preventDefault()
    add.mutate()
  }

  return (
    <form className="card" onSubmit={onSubmit}>
      <strong>Ajouter un produit</strong>
      <div className="row" style={{ marginTop: 10 }}>
        <input placeholder="Nom (ex: Tomate)" value={name} onChange={(e) => setName(e.target.value)} />
        <select value={cat || cats[0]?.id} onChange={(e) => setCat(Number(e.target.value))}>
          {cats.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
        </select>
        <input type="number" step="0.001" min="0" placeholder="Prix DT/kg" style={{ width: 110 }}
               value={price} onChange={(e) => setPrice(e.target.value)} />
        <input type="number" step="0.5" min="0" placeholder="Stock (kg)" style={{ width: 110 }}
               value={stock} onChange={(e) => setStock(e.target.value)} />
        <input placeholder="Badge (Saison, Local…)" value={badge}
               onChange={(e) => setBadge(e.target.value)} />
        <ImageInput value={img} onChange={setImg} />
        <button className="btn" disabled={add.isPending}>Ajouter</button>
      </div>
      {add.error && <div className="err">{(add.error as Error).message}</div>}
    </form>
  )
}

function Row({ p, catName }: { p: Product; catName: string }) {
  const qc = useQueryClient()
  const [price, setPrice] = useState(dt(p.price_millimes))
  const [stock, setStock] = useState(String(p.stock_kg))
  const [low, setLow] = useState(String(p.low_stock_kg))
  const [badge, setBadge] = useState(p.badge ?? '')
  const [active, setActive] = useState(p.in_stock)
  const [img, setImg] = useState<string | null>(p.image_url)
  const level = stockLevel(p)

  const save = useMutation({
    mutationFn: () => {
      const m = toMillimes(price)
      const s = parseFloat(stock)
      const l = parseFloat(low)
      if (!Number.isInteger(m) || m <= 0) throw new Error('Prix invalide')
      if (!(s >= 0) || !(l >= 0)) throw new Error('Stock invalide')
      return api(`/products/${p.id}`, {
        method: 'PATCH',
        body: {
          price_millimes: m,
          stock_kg: s,
          low_stock_kg: l,
          badge: badge.trim() || null,
          in_stock: active,
          image_url: img || null,
        },
      })
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: ['products'] }),
    onError: (e) => alert((e as Error).message),
  })

  return (
    <tr>
      <td><strong>{p.name}</strong></td>
      <td>{catName}</td>
      <td>
        <ImageInput value={img} onChange={setImg} />
      </td>
      <td>
        <input type="number" step="0.001" min="0" style={{ width: 90 }}
               value={price} onChange={(e) => setPrice(e.target.value)} />
      </td>
      <td>
        <div className="row" style={{ flexWrap: 'nowrap' }}>
          <input type="number" step="0.5" min="0" style={{ width: 80 }}
                 value={stock} onChange={(e) => setStock(e.target.value)} />
          <span className={`badge ${level}`}>{LEVEL[level]}</span>
        </div>
      </td>
      <td>
        <input type="number" step="0.5" min="0" style={{ width: 70 }}
               value={low} onChange={(e) => setLow(e.target.value)} />
      </td>
      <td>
        <input style={{ width: 110 }} value={badge} onChange={(e) => setBadge(e.target.value)} />
      </td>
      <td>
        <input type="checkbox" checked={active} onChange={(e) => setActive(e.target.checked)} />
      </td>
      <td>
        <button className="btn sm" disabled={save.isPending} onClick={() => save.mutate()}>
          {save.isPending ? '…' : 'Enregistrer'}
        </button>
      </td>
    </tr>
  )
}

export default function Products() {
  const cats = useCategories()
  const prods = useProducts()

  if (cats.isLoading || prods.isLoading) return <p className="mut">Chargement…</p>
  if (cats.error || prods.error) return <p className="err">Erreur de chargement</p>

  const categories = cats.data ?? []
  const nameOf = (id: number) => categories.find((c) => c.id === id)?.name ?? ''

  return (
    <>
      <AddProduct cats={categories} />
      <table>
        <thead>
          <tr>
            <th>Produit</th><th>Catégorie</th><th>Image</th><th>Prix (DT/kg)</th>
            <th>Stock (kg)</th><th>Seuil alerte</th><th>Badge</th><th>Actif</th><th />
          </tr>
        </thead>
        <tbody>
          {(prods.data ?? []).map((p) => (
            <Row
              key={`${p.id}-${p.price_millimes}-${p.badge}-${p.in_stock}-${p.stock_kg}-${p.low_stock_kg}-${p.image_url}`}
              p={p}
              catName={nameOf(p.category_id)}
            />
          ))}
        </tbody>
      </table>
    </>
  )
}