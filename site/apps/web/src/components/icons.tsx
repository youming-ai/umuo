import type { ReactNode } from 'react'

/**
 * 内联 SVG 图标。全部 `aria-hidden`（旁边的文字已经说明含义），
 * 不用 emoji、不引外链图片。stroke 用 `currentColor`，跟随文本颜色。
 */

const strokeProps = {
  fill: 'none',
  stroke: 'currentColor',
  strokeWidth: 1.6,
  strokeLinecap: 'round' as const,
  strokeLinejoin: 'round' as const,
}

function Svg({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      className={className}
      aria-hidden="true"
      focusable="false"
      {...strokeProps}
    >
      {children}
    </svg>
  )
}

export function PauseIcon({ paused }: { paused: boolean }) {
  return <Svg>{paused ? <path d="M8 5.5v13l10-6.5z" /> : <path d="M9 6v12M15 6v12" />}</Svg>
}

/**
 * logo：从水里探出头的小水獭（蓝底），两只爪子搭在水面上。满底色的彩色图标，不随主题变色；
 * 与 public/favicon.svg 是同一张图，改一处要同步另一处。
 */
export function LogoMark({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 100 100" className={className} aria-hidden="true" focusable="false">
      <defs>
        <clipPath id="umuo-logo-tile">
          <rect width="100" height="100" rx="22" />
        </clipPath>
      </defs>
      <g clipPath="url(#umuo-logo-tile)">
        <rect width="100" height="100" fill="#0A84FF" />
        <circle cx="27" cy="52" r="7.5" fill="#A8734D" stroke="#fff" strokeWidth="3.5" />
        <circle cx="95" cy="47" r="7.5" fill="#A8734D" stroke="#fff" strokeWidth="3.5" />
        <ellipse cx="61" cy="70" rx="38" ry="33" fill="#A8734D" stroke="#fff" strokeWidth="3.5" />
        <circle cx="27" cy="52" r="5.8" fill="#A8734D" />
        <circle cx="95" cy="47" r="5.8" fill="#A8734D" />
        <circle cx="28" cy="52" r="3" fill="#7E5236" />
        <circle cx="94" cy="47" r="3" fill="#7E5236" />
        <ellipse cx="61" cy="70" rx="36.2" ry="31.2" fill="#A8734D" />
        <ellipse cx="60" cy="77" rx="29" ry="17" fill="#F4E6D2" />
        <ellipse cx="45" cy="61" rx="4.4" ry="5" fill="#2a1f1a" />
        <ellipse cx="74" cy="58" rx="4.4" ry="5" fill="#2a1f1a" />
        <circle cx="46.4" cy="59.3" r="1.6" fill="#fff" />
        <circle cx="75.4" cy="56.3" r="1.6" fill="#fff" />
        <path d="M53 68Q60 65 67 67.5Q67.5 72 60 74Q52.5 72.5 53 68Z" fill="#2a1f1a" />
        <path
          d="M60 74V77M60 77Q56.5 80.5 53 78M60 77Q63.5 80.5 67 78"
          fill="none"
          stroke="#2a1f1a"
          strokeWidth="1.8"
          strokeLinecap="round"
        />
        <path
          d="M43 73L30 70M43 77L29 78M77 71L91 67M78 75L92 74"
          fill="none"
          stroke="#7E5236"
          strokeWidth="1.4"
          strokeLinecap="round"
        />
        <ellipse cx="36" cy="69" rx="4.2" ry="2.8" fill="#ff9fb0" opacity=".55" />
        <ellipse cx="84" cy="65" rx="4.2" ry="2.8" fill="#ff9fb0" opacity=".55" />
        <path
          d="M0 89Q8 84 16 89T32 89T48 89T64 89T80 89T96 89T112 89V100H0Z"
          fill="#5FB2FF"
          stroke="#fff"
          strokeWidth="3"
        />
        <ellipse cx="44" cy="89" rx="7" ry="4.5" fill="#A8734D" stroke="#fff" strokeWidth="2.5" />
        <ellipse cx="77" cy="88" rx="7" ry="4.5" fill="#A8734D" stroke="#fff" strokeWidth="2.5" />
      </g>
    </svg>
  )
}

export function DownloadIcon({ className }: { className?: string }) {
  return (
    <Svg className={className}>
      <path d="M12 3v12" />
      <path d="m7 12 5 5 5-5" />
      <path d="M5 21h14" />
    </Svg>
  )
}

export function CopyIcon({ className }: { className?: string }) {
  return (
    <Svg className={className}>
      <rect x="9" y="9" width="11" height="11" rx="2" />
      <path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1" />
    </Svg>
  )
}

export function CheckIcon({ className }: { className?: string }) {
  return (
    <Svg className={className}>
      <path d="M5 13l4 4L19 7" />
    </Svg>
  )
}

/** Lucide 的 languages 图标（ISC，许可见 public/licenses/lucide.txt）。 */
export function LanguagesIcon() {
  return (
    <Svg>
      <path d="m5 8 6 6" />
      <path d="m4 14 6-6 2-3" />
      <path d="M2 5h12" />
      <path d="M7 2h1" />
      <path d="m22 22-5-10-5 10" />
      <path d="M14 18h6" />
    </Svg>
  )
}

/**
 * 主题切换图标：同一 SVG 内同时含太阳与月亮两层，由 CSS 按 `html[data-theme]` 显隐。
 * 保持服务端与客户端 DOM 结构一致，避免预渲染主题未知时出现 hydration 警告。
 */
export function ThemeIcon({ className }: { className?: string }) {
  return (
    <Svg className={className}>
      <g className="theme-icon-sun">
        <circle cx="12" cy="12" r="4" />
        <path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41" />
      </g>
      <g className="theme-icon-moon">
        <path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z" />
      </g>
    </Svg>
  )
}

/** GitHub 标志（Octicons `mark-github`，实心）：颜色跟随文字，装饰性，链接本身带 aria-label */
export function GitHubIcon({ className }: { className?: string }) {
  return (
    <svg
      className={className}
      viewBox="0 0 16 16"
      fill="currentColor"
      aria-hidden="true"
      focusable="false"
    >
      <path d="M8 0c4.42 0 8 3.58 8 8a8.013 8.013 0 0 1-5.45 7.59c-.4.08-.55-.17-.55-.38 0-.27.01-1.13.01-2.2 0-.75-.25-1.23-.54-1.48 1.78-.2 3.65-.88 3.65-3.95 0-.88-.31-1.59-.82-2.15.08-.2.36-1.02-.08-2.12 0 0-.67-.22-2.2.82-.64-.18-1.32-.27-2-.27-.68 0-1.36.09-2 .27-1.53-1.03-2.2-.82-2.2-.82-.44 1.1-.16 1.92-.08 2.12-.51.56-.82 1.28-.82 2.15 0 3.06 1.86 3.75 3.64 3.95-.23.2-.44.55-.51 1.07-.46.21-1.61.55-2.33-.66-.15-.24-.6-.83-1.23-.82-.67.01-.27.38.01.53.34.19.73.9.82 1.13.16.45.68 1.31 2.69.94 0 .67.01 1.3.01 1.49 0 .21-.15.45-.55.38A7.995 7.995 0 0 1 0 8c0-4.42 3.58-8 8-8Z" />
    </svg>
  )
}
