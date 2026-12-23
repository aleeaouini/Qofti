import { createContext, useContext, useEffect, useState, type ReactNode } from 'react'
import { api, getToken, setToken } from './api'

interface AuthState {
  authed: boolean
  login: (password: string) => Promise<void>
  logout: () => void
}
const AuthCtx = createContext<AuthState>(null!)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [authed, setAuthed] = useState(!!getToken())

  useEffect(() => {
    const onLogout = () => setAuthed(false)
    window.addEventListener('qofti:logout', onLogout)
    return () => window.removeEventListener('qofti:logout', onLogout)
  }, [])

  async function login(password: string) {
    const { token } = await api<{ token: string }>('/login', {
      method: 'POST',
      body: { password },
    })
    setToken(token)
    setAuthed(true)
  }
  function logout() {
    setToken(null)
    setAuthed(false)
  }

  return <AuthCtx.Provider value={{ authed, login, logout }}>{children}</AuthCtx.Provider>
}

export const useAuth = () => useContext(AuthCtx)