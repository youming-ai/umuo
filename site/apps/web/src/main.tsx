import { StrictMode } from 'react'
import { createRoot, hydrateRoot } from 'react-dom/client'
import { App } from './App'
import { pagePath } from './config'
import { localeFromPath, pageFromPath } from './lib/router'
import './styles/app.css'

/**
 * `/en` 这类地址固定一种语言。线上 Worker 直接给那种语言的页面，并把 `/en/` 301 到 `/en`；
 * 没有 Worker 的情况（本地开发、纯静态托管）在这里兜底：按地址定语言（不写 cookie），地址统一成 `/en`。
 */
const pathLocale = localeFromPath(window.location.pathname)
if (pathLocale) {
  document.documentElement.dataset.locale = pathLocale
  const path = `/${pathLocale}${pagePath(pageFromPath(window.location.pathname))}`
  if (window.location.pathname !== path) {
    window.history.replaceState(null, '', `${path}${window.location.search}${window.location.hash}`)
  }
}

const container = document.getElementById('root')
if (!container) throw new Error('缺少 #root 挂载点')

const tree = (
  <StrictMode>
    <App />
  </StrictMode>
)

/**
 * 构建产物是预渲染过的（容器里已经有正文），开发服务器与 SPA 回退则是空的。
 *
 * 有内容就必须走 `hydrateRoot`：用 `createRoot` 会把预渲染的 DOM 全部丢掉重渲染，
 * 首屏白闪一次，预渲染也就白做了。
 */
if (container.hasChildNodes()) {
  hydrateRoot(container, tree)
} else {
  createRoot(container).render(tree)
}
