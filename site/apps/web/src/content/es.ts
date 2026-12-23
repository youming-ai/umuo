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
    support: {
      offer:
        'Todas las funciones son gratis y sin bloqueos. Si te gusta umuo, puedes [apoyarlo] (US$9, un solo pago) y verás una insignia de Colaborador en Ajustes.',
      opening: 'Abriendo el pago…',
      unavailable: 'El pago aún no está disponible. Vuelve más tarde.',
      error: 'No se pudo abrir el pago. Inténtalo de nuevo.',
      pending: 'Confirmando el pago, suele tardar unos segundos…',
      ready: '¡Gracias! Esta es tu clave de colaborador:',
      howTo:
        'Pégala en umuo, en Ajustes → Acerca de → Apoyar umuo. La clave solo se muestra aquí; guárdala en un lugar seguro.',
      keyLabel: 'Clave de colaborador',
      copy: 'Copiar',
      copied: 'Copiada',
      failed:
        'No se pudo obtener la clave. Recarga la página o revisa el correo de confirmación del pago.',
    },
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
  pages: {
    pricing: {
      title: 'Precios',
      description:
        'Precios de umuo: todas las funciones son gratis. La licencia de apoyo es opcional y cuesta US$9 una sola vez, sin renovación, con Waffo y reembolso en 14 días.',
      lead: 'Todas las funciones de umuo son gratis. Si quieres apoyar su desarrollo, puedes comprar una licencia de apoyo: un solo pago, sin renovación.',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: 'Gratis, todas las funciones',
        items: [
          'Traducción de selección, texto escrito, capturas y voz, y reemplazo relámpago',
          'Tu propia clave API o un modelo local',
          'Futuras actualizaciones',
          'El uso del modelo se paga directamente al proveedor',
        ],
      },
      supporter: {
        name: 'Licencia de apoyo',
        amount: 'US$9',
        cadence: 'Un solo pago, sin renovación',
        items: [
          'Una clave de licencia, visible en la página justo después de pagar',
          'Un agradecimiento en los ajustes de umuo al activarla',
          'Apoya el desarrollo de umuo',
          'No desbloquea funciones: ya son todas gratis',
        ],
      },
      buy: 'Comprar licencia de apoyo',
      note: 'Waffo procesa el pago. Los impuestos se calculan al pagar según tu región. Reembolso completo en los 14 días siguientes a la compra.',
    },
    terms: {
      title: 'Términos del servicio',
      description:
        'Términos del servicio de umuo: licencia del software, compra y entrega de la licencia de apoyo, reembolsos, datos y contacto.',
      updated: 'Última actualización: 2026-12-22',
      sections: [
        {
          heading: 'Quiénes somos',
          body: 'umuo lo ofrece umuo.app, con sede en Japón («nosotros»). Estos términos se aplican a la app umuo para macOS, al sitio umuo.app y a la compra de la licencia de apoyo. Al usar el servicio o comprar, los aceptas.',
        },
        {
          heading: 'Licencia del software',
          body: 'umuo es gratuito y su código fuente se publica bajo GPL-3.0. Tus derechos de usar, modificar y distribuir el software son los de la GPL-3.0, y nada de lo aquí escrito los limita.',
        },
        {
          heading: 'Proveedores de modelos',
          body: 'umuo no ofrece modelos de IA ni créditos. Tú configuras tu propia clave API o un modelo local, y los costes y el tratamiento de datos se rigen por tu acuerdo con ese proveedor. Las traducciones de IA pueden tener errores: revísalas antes de confiar en ellas.',
        },
        {
          heading: 'Compra y entrega de la licencia de apoyo',
          body: 'La licencia de apoyo es una compra opcional de US$9, en un solo pago y sin renovación automática. Los impuestos aplicables se calculan al pagar. Waffo procesa el pago; nunca vemos el número completo de tu tarjeta. En cuanto se confirma el pago, la clave aparece en la página; pégala en los ajustes de umuo para activarla. La licencia muestra una mención de apoyo y no desbloquea funciones. Después de mostrarse por primera vez, la clave solo puede volver a verse en esa página durante 1 hora. Si no la recoges en los 7 días siguientes al pago, ya no se podrá mostrar. Solo guardamos un hash de la clave y no podemos recuperar una clave perdida, así que consérvala bien.',
        },
        {
          heading: 'Reembolsos',
          body: 'Durante los 14 días siguientes a la compra, escribe a hello@umuo.app con tu número de pedido y te devolveremos el importe completo. El dinero vuelve al medio de pago original y la clave ya no sirve para nuevas activaciones. Tus demás derechos legales no se ven afectados.',
        },
        {
          heading: 'Datos',
          body: 'Lo que traduces nunca pasa por nuestros servidores. Al comprar, Waffo trata tu correo y tus datos de facturación y pago según su propia política de privacidad. Nosotros guardamos el número de pedido, un identificador de comprador aleatorio, el estado de la licencia y un hash de la clave. La clave en sí se conserva 7 días como máximo para que puedas recogerla. Al activar, umuo envía la clave a umuo.app para verificarla, y nuestro servidor también recibe tu dirección IP. Las direcciones IP se usan para limitar peticiones durante un breve periodo, y nuestro proveedor de alojamiento, Cloudflare, también guarda registros de acceso. No vendemos datos personales.',
        },
        {
          heading: 'Garantías y responsabilidad',
          body: 'El software y el sitio se ofrecen «tal cual», sin garantías de ningún tipo, expresas o implícitas. Por los daños causados por nuestra negligencia leve, nuestra responsabilidad total se limita al importe que pagaste por la licencia de apoyo. Este límite no se aplica en caso de dolo o negligencia grave, ni a las responsabilidades que la ley no permite limitar.',
        },
        {
          heading: 'Ley aplicable, cambios y contacto',
          body: 'Estos términos se rigen por las leyes de Japón; siguen vigentes las normas imperativas de protección al consumidor de tu lugar de residencia. Si cambian, actualizaremos esta página y la fecha de arriba. Las compras ya realizadas se rigen por los términos vigentes en ese momento. ¿Preguntas? Escribe a hello@umuo.app.',
        },
      ],
    },
    privacy: {
      title: 'Política de privacidad',
      description:
        'Política de privacidad de umuo: qué datos tratan la app y el sitio, quién los recibe, cuánto se guardan y cómo consultarlos o eliminarlos.',
      updated: 'Última actualización: 2026-12-23',
      sections: [
        {
          heading: 'Alcance',
          body: 'Esta política explica cómo la app umuo para macOS y el sitio umuo.app tratan los datos personales. umuo lo ofrece umuo.app, con sede en Japón («nosotros»). No necesitas una cuenta para usarlo.',
        },
        {
          heading: 'La app umuo',
          body: 'Lo que traduces, tus ajustes y tu historial de traducción se quedan en tu Mac y no se nos envían. El texto de las capturas de pantalla se reconoce en tu Mac. Las grabaciones de voz se transcriben en tu Mac y se eliminan justo después. El historial se guarda 90 días de forma predeterminada; en umuo puedes borrarlo, cambiar ese plazo o desactivarlo. El texto que quieres traducir va directamente de tu Mac al proveedor de modelos que elegiste, según la política de privacidad de ese proveedor. Si el modelo se ejecuta en tu Mac, el texto no sale de él. Las claves API se guardan en el llavero del sistema y solo se envían al proveedor correspondiente al hacer una petición. La app no incluye analítica ni telemetría.',
        },
        {
          heading: 'Otras conexiones de la app',
          body: 'Buscar y descargar actualizaciones conecta con GitHub, y la primera vez que usas la voz se descarga un modelo de Hugging Face. Estos servicios reciben tu dirección IP. La app solo se conecta a nuestro servidor cuando activas una licencia de apoyo, y envía la clave de licencia.',
        },
        {
          heading: 'El sitio web',
          body: 'El sitio no usa seguimiento publicitario ni analítico. Si cambias de idioma, guardamos una cookie llamada umuo-lang que dura un año. Si cambias de tema, tu elección se guarda en el navegador. Después de una compra, un código de recogida se conserva temporalmente en la pestaña actual. Cuando visitas el sitio, el servidor recibe tu dirección IP, información del navegador y la dirección solicitada. Las direcciones IP se usan para limitar peticiones durante un breve periodo. Los registros de acceso se guardan en nuestro proveedor de alojamiento, Cloudflare, 7 días como máximo.',
        },
        {
          heading: 'Compras y licencia de apoyo',
          body: 'Waffo procesa el pago y recopila tu correo y tus datos de facturación y pago según su propia política de privacidad. Para gestionar reembolsos y consultas, podemos ver los datos de pedidos y compradores en nuestro panel de Waffo, pero nunca el número completo de tu tarjeta. Nuestro servidor guarda el número de pedido, un identificador de comprador aleatorio, el estado de la licencia, la fecha de su última actualización y un hash de la clave, para verificar las activaciones. La clave en sí se conserva 7 días como máximo, solo para que puedas recogerla.',
        },
        {
          heading: 'Comunicación, base jurídica y conservación',
          body: 'No vendemos datos personales. Aparte de Cloudflare y Waffo para los fines anteriores, solo comunicamos datos cuando la ley lo exige. Estos proveedores pueden tratar datos fuera de tu país o región. Tratamos los datos de compra para cumplir nuestro contrato contigo, y los de registros y limitación de peticiones por nuestro interés legítimo en mantener seguro el sitio. Los datos de la licencia se conservan sin límite de tiempo para que puedas volver a activarla más adelante. Los correos que nos envías se usan solo para atender tu solicitud.',
        },
        {
          heading: 'Tus derechos, cambios y contacto',
          body: 'Puedes pedir que te mostremos, corrijamos o eliminemos los datos personales que tenemos, así como oponerte a su tratamiento o limitarlo. Escribe a hello@umuo.app, con el número de pedido si se trata de una compra. Una vez eliminados los datos de una licencia, su clave ya no se puede activar. También puedes reclamar ante la autoridad de protección de datos de tu lugar de residencia. Si esta política cambia, actualizaremos esta página y la fecha de arriba.',
        },
      ],
    },
  },
}
