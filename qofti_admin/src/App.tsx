import { Navigate, NavLink, Outlet, Route, Routes, useLocation, useNavigate, Link } from 'react-router-dom'
import {
  Bike, LayoutDashboard, LogOut, Package, Plus, Settings, ShoppingBag, Users, Leaf, Star, Tag
} from 'lucide-react'
// 2. import page
import Reviews from './pages/Reviews'
import Promos from './pages/Promos'

import { useAuth } from './auth'
import { useNewOrderAlert, useOrders } from './hooks'
import Dashboard from './pages/Dashboard'
import Login from './pages/Login'
import Orders from './pages/Orders'
import Products from './pages/Products'
import Soon from './pages/Soon'
const TITLES: Record<string, string> = {
  '/': 'Tableau de bord',
  '/orders': 'Commandes',
  '/products': 'Produits & Stock',
  '/drivers': 'Livreurs',
  '/clients': 'Clients',
  '/settings': 'Paramètres',
  '/reviews': 'Avis clients',
  '/promos': 'Codes promo',

}

function Shell() {
  const { logout } = useAuth()
  const { pathname } = useLocation()
  const { data: orders = [] } = useOrders()
  const pending = orders.filter((o) => o.status === 'received').length
  const navigate = useNavigate()
  useNewOrderAlert(orders, (id) => navigate(id ? `/orders?order=${id}` : '/orders'))

  const link = (to: string, label: string, Icon: typeof Package, badge?: number, end = false) => (
    <NavLink to={to} end={end} className={({ isActive }) => `navlink ${isActive ? 'active' : ''}`}>
      <Icon size={18} />
      <span>{label}</span>
      {!!badge && <span className="count">{badge}</span>}
    </NavLink>
  )

  return (
    <div className="shell">
      <aside className="side">
        <div className="brand">
          <div className="logo"><Leaf size={20} /></div>
          <div>
            <strong>Qofti</strong>
            <div className="mut">Espace Admin</div>
          </div>
        </div>
        <nav>
          {link('/', 'Tableau de bord', LayoutDashboard, undefined, true)}
          {link('/orders', 'Commandes', ShoppingBag, pending)}
          {link('/products', 'Produits & Stock', Package)}
          {link('/promos', 'Codes promo', Tag)}
          {link('/drivers', 'Livreurs', Bike)}
          {link('/clients', 'Clients', Users)}
          {link('/reviews', 'Avis', Star)}
          {link('/settings', 'Paramètres', Settings)}
        </nav>
        <div className="open">
          <strong><i className="dot" /> Magasin ouvert</strong>
          <div className="mut">Jedaida Centre · 08h00 - 21h30</div>
        </div>
      </aside>

      <div className="content">
        <div className="topbar">
          <h2>{TITLES[pathname] ?? ''}</h2>
          <span className="sp" />
          <Link to="/products" className="btn">
            <Plus size={16} /> Nouveau produit
          </Link>
          <button className="btn ghost" onClick={logout}>
            <LogOut size={16} /> Déconnexion
          </button>
        </div>
        <main>
          <Outlet />
        </main>
      </div>
    </div>
  )
}

function Protected() {
  const { authed } = useAuth()
  if (!authed) return <Navigate to="/login" replace />
  return <Shell />
}

export default function App() {
  return (
    <Routes>
      <Route path="/login" element={<Login />} />
      <Route element={<Protected />}>
        <Route path="/" element={<Dashboard />} />
        <Route path="/orders" element={<Orders />} />
        <Route path="/products" element={<Products />} />
        <Route path="/promos" element={<Promos />} />
        <Route path="/drivers" element={<Soon title="Livreurs" />} />
        <Route path="/clients" element={<Soon title="Clients" />} />
        <Route path="/reviews" element={<Reviews />} />
        <Route path="/settings" element={<Soon title="Paramètres" />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}