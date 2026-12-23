export default function Soon({ title }: { title: string }) {
  return (
    <div className="card" style={{ textAlign: 'center', padding: 48 }}>
      <h3>{title}</h3>
      <p className="mut">Bientôt disponible.</p>
    </div>
  )
}