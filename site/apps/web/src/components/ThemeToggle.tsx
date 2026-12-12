import type { NavContent } from '../content/types'
import type { Theme } from '../lib/theme'
import { ThemeIcon } from './icons'

/** 固定图标结构，按 html[data-theme] 由 CSS 切换日月图形，避免预渲染主题未知时造成 hydration 不一致。 */
export function ThemeToggle({
  theme,
  onToggleTheme,
  labels,
}: {
  theme: Theme
  onToggleTheme: () => void
  labels: NavContent
}) {
  const actionLabel = theme === 'dark' ? labels.themeToLight : labels.themeToDark
  return (
    <button
      type="button"
      onClick={onToggleTheme}
      className="btn-ghost nav-control"
      aria-label={actionLabel}
      title={actionLabel}
    >
      <ThemeIcon />
    </button>
  )
}
