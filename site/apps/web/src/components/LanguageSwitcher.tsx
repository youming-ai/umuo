import { type FocusEvent, useEffect, useId, useRef, useState } from 'react'
import { LOCALE_LABEL, LOCALES } from '../config'
import type { Locale } from '../content/types'
import { LocaleLink } from '../lib/router'
import { CheckIcon, LanguagesIcon } from './icons'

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

  const handleBlur = (event: FocusEvent<HTMLDivElement>) => {
    if (!open) return
    const next = event.relatedTarget
    if (!(next instanceof Node) || !container.current?.contains(next)) {
      setOpen(false)
    }
  }

  return (
    <div ref={container} className="language-switcher" onBlur={handleBlur}>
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
          {LOCALES.map((code) => {
            const active = code === locale
            return (
              <li key={code}>
                <LocaleLink
                  locale={code}
                  current={active}
                  onNavigate={() => {
                    setOpen(false)
                    trigger.current?.focus()
                  }}
                  className={[
                    'lang-item flex items-center justify-between gap-2 rounded-control py-2 text-sm',
                    active
                      ? 'bg-background-tertiary text-text-primary'
                      : 'text-text-secondary hover:bg-background-tertiary hover:text-text-primary',
                  ].join(' ')}
                >
                  <span>{LOCALE_LABEL[code]}</span>
                  {active ? <CheckIcon className="lang-check" /> : null}
                </LocaleLink>
              </li>
            )
          })}
        </ul>
      ) : null}
    </div>
  )
}
