import type { SiteContent } from './types'

/**
 * Texto en español. Misma estructura que zh-cn.ts; los datos vienen de docs/PRD.md (texto, captura
 * y voz; gratis, solo BYOK). Escrito para lectores hispanohablantes, no traducido palabra por palabra.
 */
export const es: SiteContent = {
  seo: {
    title: 'umuo: traduce lo que ves, escribes y dices en tu Mac',
    description:
      'umuo traduce en cualquier app de tu Mac: ⌥D para el texto seleccionado, ⌥A para escribir y traducir, ⇧⇧ para reemplazarlo en el sitio y ⌥S para capturas de pantalla. Con tu propia clave de API (GPT, Claude, Gemini y más) o un modelo local: gratis, sin suscripción ni cuenta. Dictado traducido con Fn.',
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
      'Sustituye lo que escribes por su traducción en el mismo campo o dicta para insertarla. Traduce también texto seleccionado y capturas de pantalla.',
    providers: 'Proveedores de modelos compatibles',
    pauseMotion: 'Pausar las animaciones',
    resumeMotion: 'Reanudar las animaciones',
    demo: {
      label: 'Vista previa de la traducción',
      modes: [
        {
          id: 'write',
          hint: 'Pulsa ⇧ dos veces para repetir la demostración de sustitución.',
          name: 'Reemplazo relámpago',
          keys: ['⇧', '⇧'],
          before: '¿Podemos hacer la reunión mañana a las 3 de la tarde?',
          beforeLang: 'es',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'La traducción sustituye el texto en el mismo campo. Si cambias de campo o cancelas, se conserva el original.',
        },
        {
          id: 'read',
          hint: 'Pulsa ⌥D para volver a ver la traducción del texto seleccionado.',
          name: 'Selección',
          keys: ['⌥', 'D'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'El veloz zorro marrón salta sobre el perro perezoso.',
          afterLang: 'es',
        },
        {
          id: 'ocr',
          hint: 'En tu Mac, pulsa ⌥S y arrastra para seleccionar la zona que quieres traducir.',
          name: 'Captura',
          keys: ['⌥', 'S'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'El último tren sale del andén 2 a las 23:40.',
          afterLang: 'es',
        },
        {
          id: 'speak',
          hint: 'Mantén pulsada Fn mientras hablas. Al soltar la tecla, se inserta la traducción.',
          name: 'Voz',
          keys: ['Fn'],
          before: 'Eh, o sea, ¿podemos pasar la reunión al viernes?',
          beforeLang: 'es',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'Tu Mac transcribe el audio. La primera vez se descarga un modelo de voz.',
        },
      ],
    },
    platform: {
      offer:
        'Gratis y de [código abierto]. Usa tu clave de API o un modelo local, sin crear una cuenta.',
      requirement: 'macOS 14 o posterior, solo Apple Silicon (chips M)',
      actionLabel: 'Descargar para macOS',
      statusLabel: 'Versión preliminar',
      note: 'Aún sin notarizar. Si macOS la bloquea: Privacidad y seguridad › «Abrir igualmente».',
      afterDownload: {
        title: 'Instala y configura umuo',
        fallback: '¿No empieza la descarga? [Descarga umuo desde GitHub Releases]',
        steps: [
          'Abre la imagen de disco descargada y arrastra umuo a la carpeta Aplicaciones.',
          'Si macOS la bloquea al abrirla por primera vez, ve a Ajustes del Sistema › Privacidad y seguridad y haz clic en «Abrir igualmente».',
          'Introduce tu clave de API o conecta un modelo local. Para traducir texto seleccionado, autoriza umuo en Accesibilidad.',
        ],
      },
    },
  },
}
