import { useState } from 'react'
import { uploadImage } from './api'

export default function ImageInput(props: {
  value: string | null
  onChange: (url: string | null) => void
}) {
  const { value, onChange } = props
  const [busy, setBusy] = useState(false)
  const [err, setErr] = useState('')

  async function pick(e: React.ChangeEvent<HTMLInputElement>) {
    const f = e.target.files?.[0]
    if (!f) return
    setBusy(true)
    setErr('')
    try {
      onChange(await uploadImage(f))
    } catch (x) {
      setErr((x as Error).message)
    } finally {
      setBusy(false)
    }
  }

  return (
    <div>
      {value && (
        <img src={value} alt="" style={{ width: 96, height: 96, objectFit: 'cover', borderRadius: 12, display: 'block', marginBottom: 8 }} />
      )}
      <input type="file" accept="image/jpeg,image/png,image/webp" onChange={pick} disabled={busy} />
      {busy && <span className="mut"> Envoi…</span>}
      {value && !busy && (
        <button type="button" className="link" onClick={() => onChange(null)}> Retirer</button>
      )}
      {err && <div className="err">{err}</div>}
    </div>
  )
}