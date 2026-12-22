import '@fontsource-variable/urbanist'
import './index.css'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import App from './App.tsx'
import { prefetchCommonPages } from './routes/prefetch'
import { preloadServices } from './services'

preloadServices()

const root = document.getElementById('root')
if (!root) throw new Error('Missing #root element in index.html')

createRoot(root).render(
  <StrictMode>
    <App />
  </StrictMode>,
)

window.addEventListener('load', prefetchCommonPages, { once: true })
