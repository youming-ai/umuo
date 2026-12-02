import { useEffect, useId, useRef, useState } from 'react'
import { LOCALE_LABEL, LOCALES } from '../config'
import type { Locale } from '../content/types'
import { LocaleLink } from '../lib/router'
import { LanguagesIcon } from './icons'

/** 语言菜单向下展开，切换就地生效。 */
export function LanguageMenu({ locale, label }: { locale: Locale; label: string }) {
  const [open, setOpen] = useState(false)
  const panelId = useId()
  const buttonLabel = `${label} (${LOCALE_LABEL[locale]})`
  const container = useRef<HTMLDivElement>(null)
  const trigger = useRef<HTMLButtonElement>(null)

  useEffect(() => {
    if (!open) return
    const outside = (event: PointerEvent) => {
      if (event.target instanceof Node && !container.current?.contains(event.target)) setOpen(false)
    }
    const handleEscape = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return
      setOpen(false)
      trigger.current?.focus()
    }
    document.addEventListener('pointerdown', outside)
    document.addEventListener('keydown', handleEscape)
    return () => {
      document.removeEventListener('pointerdown', outside)
      document.removeEventListener('keydown', handleEscape)
    }
  }, [open])

  return (
    <div ref={container} className="language-switcher">
      <button
        ref={trigger}
        type="button"
        aria-expanded={open}
        aria-controls={open ? panelId : undefined}
        aria-label={buttonLabel}
        title={buttonLabel}
        onClick={() => setOpen((current) => !current)}
        className="btn-ghost nav-control"
      >
        <LanguagesIcon />
      </button>
      {open ? (
        <ul
          id={panelId}
          aria-label={label}
          className="lang-menu top-full z-50 mt-2 rounded-card border border-border bg-surface shadow-lg"
        >
          {LOCALES.map((code) => (
            <li key={code}>
              <LocaleLink
                locale={code}
                current={code === locale}
                onNavigate={() => {
                  setOpen(false)
                  trigger.current?.focus()
                }}
                className={[
                  'lang-item block rounded-control py-2 text-sm',
                  code === locale
                    ? 'bg-background-tertiary text-text-primary'
                    : 'text-text-secondary hover:bg-background-tertiary hover:text-text-primary',
                ].join(' ')}
              >
                {LOCALE_LABEL[code]}
              </LocaleLink>
            </li>
          ))}
        </ul>
      ) : null}
    </div>
  )
}
