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
    title: 'Traduce lo que ves, escribes y dices',
    subtitle:
      'Sustituye lo que escribes por su traducción en el mismo campo o dicta para insertarla. Traduce también texto seleccionado y capturas de pantalla.',
    providers: 'Proveedores de modelos compatibles',
    demo: {
      label: 'Vista previa de la traducción',
      modes: [
        {
          id: 'write',
          hint: 'Pulsa ⇧ dos veces para repetir la demostración de sustitución.',
          name: 'Reemplazo relámpago',
          keys: ['⇧', '⇧'],
          before: 'La culpa no es mía, pero los platos sí los lavo.',
          beforeLang: 'es',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: 'La traducción sustituye el texto en el mismo campo. Si cambias de campo o cancelas, se conserva el original.',
        },
        {
          id: 'read',
          hint: 'Pulsa ⌥D para volver a ver la traducción del texto seleccionado.',
          name: 'Selección',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Esta reunión bien pudo haber sido un sándwich.',
          afterLang: 'es',
        },
        {
          id: 'ocr',
          hint: 'En tu Mac, pulsa ⌥S y arrastra para seleccionar la zona que quieres traducir.',
          name: 'Captura',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'No alimentar a la impresora después de medianoche.',
          afterLang: 'es',
        },
        {
          id: 'speak',
          hint: 'Mantén pulsada Fn mientras hablas. Al soltar la tecla, se inserta la traducción.',
          name: 'Voz',
          keys: ['Fn'],
          before: 'Eh, bueno, primero café y luego finjo que tengo un plan.',
          beforeLang: 'es',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: 'Tu Mac transcribe el audio. La primera vez se descarga un modelo de voz.',
        },
      ],
    },
    platform: {
      offer:
        'Gratis y de [código abierto], sin cuenta. Clave de API o modelo local: las solicitudes van directo a tu proveedor y la clave queda en el Llavero.',
      requirement: 'macOS 14+, solo Apple Silicon (chips M), certificado por Apple',
      actionLabel: 'Descargar para macOS',
      statusLabel: 'Versión preliminar',
      copyLinkLabel: 'Copiar enlace para Mac',
      copyLinkCopied: 'Enlace copiado',
      afterDownload: {
        title: 'Instala y configura umuo',
        fallback: '¿No empieza la descarga? [Descarga umuo desde GitHub Releases]',
        steps: [
          'Abre la imagen de disco descargada y arrastra umuo a la carpeta Aplicaciones.',
          'Introduce tu clave de API o conecta un modelo local. Para traducir texto seleccionado, autoriza umuo en Accesibilidad.',
        ],
      },
    },
  },
}
