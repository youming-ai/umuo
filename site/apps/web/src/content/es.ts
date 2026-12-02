import type { SiteContent } from './types'

/**
 * Texto en español. Misma estructura que zh-cn.ts; los datos vienen de docs/PRD.md (texto, captura
 * y voz; gratis, solo BYOK). Escrito para lectores hispanohablantes, no traducido palabra por palabra.
 */
export const es: SiteContent = {
  seo: {
    title: 'umuo: traduce lo que ves, escribes y dices en tu Mac',
    description:
      'umuo traduce en cualquier app de tu Mac: ⌃⌃ para el texto seleccionado, ⌃⌃ sin selección para escribir y traducir, ⌥⌥ para reemplazarlo en el sitio y ⌥⌘O para capturas de pantalla. Con tu propia clave de API (GPT, Claude, Gemini y más) o un modelo local: gratis, sin suscripción ni cuenta. Incluye dictado por voz.',
    ogLocale: 'es_ES',
  },
  nav: {
    languageLabel: 'Idioma',
    skipToContent: 'Ir al contenido principal',
    themeLabel: 'Tema',
    themeToLight: 'Cambiar al tema claro',
    themeToDark: 'Cambiar al tema oscuro',
  },
  hero: {
    shortcutBadge: 'Todo con atajos',
    title: {
      before: 'Traduce lo que ',
      words: ['ves', 'escribes', 'dices'],
      label: 'Traduce lo que ves, escribes y dices',
    },
    subtitle:
      'Traduce texto seleccionado o capturas, reemplaza texto en el sitio o habla para escribir una traducción.',
    providers: 'Proveedores de modelos compatibles',
    pauseMotion: 'Pausar las animaciones',
    resumeMotion: 'Reanudar las animaciones',
    demo: {
      label: 'Vista previa de la traducción',
      modes: [
        {
          id: 'write',
          hint: 'Pulsa ⌥ dos veces en esta página para probarlo',
          name: 'Reemplazo relámpago',
          keys: ['⌥', '⌥'],
          before: '¿Podemos hacer la reunión mañana a las 3 de la tarde?',
          beforeLang: 'es',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'Solo reemplaza en el mismo campo; si falla o lo cancelas, tu texto no cambia.',
        },
        {
          id: 'read',
          hint: 'Pulsa ⌃ dos veces en esta página para probarlo',
          name: 'Selección',
          keys: ['⌃', '⌃'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'El veloz zorro marrón salta sobre el perro perezoso.',
          afterLang: 'es',
        },
        {
          id: 'ocr',
          hint: 'La traducción de capturas se hace en tu Mac: pulsa ⌥⌘O y selecciona un área',
          name: 'Captura',
          keys: ['⌥', '⌘', 'O'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'El último tren sale del andén 2 a las 23:40.',
          afterLang: 'es',
        },
        {
          id: 'speak',
          hint: 'Toca ⌘ derecha, habla y vuelve a tocar para traducir; mantén Fn para pulirlo en el mismo idioma',
          name: 'Voz',
          keys: ['⌘ derecha'],
          before: 'Eh, o sea, ¿podemos pasar la reunión al viernes?',
          beforeLang: 'es',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'La voz se transcribe en tu Mac; la primera vez se descarga un modelo de voz de unos 560 MB.',
        },
      ],
    },
    platform: {
      offer: 'Gratis y de [código abierto]. Tu propia clave de API o un modelo local, sin cuenta.',
      requirement: 'macOS 14 o posterior, solo Apple Silicon (chips M)',
      actionLabel: 'Descargar para macOS',
      statusLabel: 'Versión preliminar',
      note: 'Aún sin notarizar. Si macOS la bloquea: Privacidad y seguridad › «Abrir igualmente».',
      afterDownload: {
        title: 'La descarga ha comenzado. Ahora:',
        fallback: '¿No empezó? [Descárgala desde GitHub Releases]',
        steps: [
          'Abre el archivo descargado y arrastra umuo a la carpeta Aplicaciones.',
          'Si macOS la bloquea al abrirla por primera vez, ve a Ajustes del Sistema › Privacidad y seguridad y haz clic en «Abrir igualmente».',
          'Sigue la configuración para elegir un proveedor de modelos e introducir tu clave de API. La traducción de selección necesita el permiso de Accesibilidad.',
        ],
      },
    },
  },
}
