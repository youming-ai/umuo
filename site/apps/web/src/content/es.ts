import type { SiteContent } from './types'

/**
 * Texto en español. Misma estructura que zh-cn.ts; los datos vienen de docs/PRD.md (texto, captura
 * y voz; prueba de 7 días y luego US$9, solo BYOK). Escrito para lectores hispanohablantes, no traducido palabra por palabra.
 */
export const es: SiteContent = {
  seo: {
    title: 'umuo: traduce lo que ves, escribes y dices en tu Mac',
    description:
      'umuo traduce en cualquier app de tu Mac: ⌥D para el texto seleccionado, ⌥A para escribir y traducir, ⇧⇧ para reemplazar en el sitio y ⌥S para capturas. Con tu clave de API (GPT, Claude, Gemini…) o un modelo local. Prueba gratis de 7 días y luego US$9 una sola vez, sin suscripción ni cuenta. Dictado traducido con Fn.',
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
    titleCycle: { before: 'Traduce lo que ', words: ['ves', 'escribes', 'dices'] },
    pauseTitle: 'Pausar la animación del título',
    subtitle:
      'En cualquier app, un atajo cambia tu texto por su traducción. También selecciones, capturas y voz.',
    providers: 'Proveedores de modelos compatibles',
    license: {
      opening: 'Abriendo el pago…',
      unavailable: 'Ahora mismo no se puede pagar. Inténtalo más tarde.',
      error: 'No se pudo abrir el pago. Inténtalo de nuevo.',
      pending: 'Confirmando el pago, suele tardar unos segundos…',
      ready: '¡Gracias por tu compra! Esta es tu clave de licencia:',
      howTo:
        'Pégala en umuo, en Ajustes → Licencia, para activarla. La clave solo se muestra aquí; guárdala en un lugar seguro.',
      keyLabel: 'Clave de licencia',
      copy: 'Copiar',
      copied: 'Copiada',
      failed:
        'No se pudo obtener la clave. Recarga la página y, si sigue sin funcionar, envía tu número de pedido a hello@umuo.app.',
    },
    demo: {
      label: 'Vista previa de la traducción',
      modes: [
        {
          id: 'write',
          name: 'Reemplazo relámpago',
          keys: ['⇧', '⇧'],
          before: 'La culpa no es mía, pero los platos sí los lavo.',
          beforeLang: 'es',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
        },
        {
          id: 'read',
          name: 'Selección',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Esta reunión bien pudo haber sido un sándwich.',
          afterLang: 'es',
        },
        {
          id: 'ocr',
          name: 'Captura',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'No alimentar a la impresora después de medianoche.',
          afterLang: 'es',
        },
        {
          id: 'speak',
          name: 'Voz',
          keys: ['Fn'],
          before: 'Eh, bueno, primero café y luego finjo que tengo un plan.',
          beforeLang: 'es',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
        },
      ],
    },
    platform: {
      offer:
        'Prueba gratis de 7 días y luego US$9 una sola vez. De [código abierto], con tu clave de API o un modelo local',
      requirement: 'macOS 14+, Apple Silicon',
      actionLabel: 'Descargar para macOS',
      statusLabel: 'Versión preliminar',
      afterDownload: {
        title: 'Instala y configura umuo',
        fallback: '¿No empieza la descarga? [Descarga umuo desde GitHub Releases]',
        steps: [
          'Abre la imagen de disco descargada y arrastra umuo a la carpeta Aplicaciones.',
          'Introduce tu clave de API o conecta un modelo local.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Precios',
      description:
        'Precios de umuo: prueba gratis de 7 días con todas las funciones y luego una licencia de US$9 en un solo pago, sin renovación. Hasta 3 Mac, actualizaciones para siempre y reembolso en 14 días.',
      trial: {
        name: 'Prueba',
        amount: 'US$0',
        cadence: '7 días, todas las funciones',
        items: [
          'Traducción de selección, texto escrito, capturas y voz, y reemplazo relámpago',
          'Sin registro ni tarjeta',
          'Tu propia clave de API o un modelo local',
        ],
      },
      license: {
        name: 'Licencia de umuo',
        amount: 'US$9',
        cadence: 'Un solo pago, sin renovación',
        items: [
          'Hasta 3 Mac; desvincula uno tú mismo para cambiar de equipo',
          'Actualizaciones para siempre',
          'Reembolso completo en los 14 días siguientes a la compra',
        ],
      },
      buy: 'Comprar licencia',
      note: 'Waffo se encarga del pago y los impuestos; el uso del modelo lo pagas aparte a tu proveedor. Los Mac que ya tenían umuo instalado antes de la primera versión de pago pueden seguir usándolo gratis. El código fuente es público, así que también puedes compilarlo tú mismo.',
    },
    terms: {
      title: 'Términos del servicio',
      description:
        'Términos del servicio de umuo: licencia del software, prueba, compra y activación de la licencia, reembolsos, datos y contacto.',
      updated: 'Última actualización: 2026-12-23',
      sections: [
        {
          heading: 'Quiénes somos',
          body: 'umuo lo ofrece umuo.app, con sede en Japón («nosotros»). Estos términos se aplican a la app umuo para macOS, al sitio umuo.app y a la compra de la licencia de umuo. Al usar el servicio o comprar, los aceptas.',
        },
        {
          heading: 'Licencia del software',
          body: 'El código fuente de umuo se publica bajo GPL-3.0. Tus derechos de usar, modificar y distribuir el software son los de la GPL-3.0; también puedes compilarlo tú mismo, y nada de lo aquí escrito limita esos derechos. Con la licencia de umuo pagas la app firmada por nosotros y notarizada por Apple, las actualizaciones automáticas y el soporte.',
        },
        {
          heading: 'Prueba y usuarios anteriores',
          body: 'Puedes probar gratis durante 7 días la app que publicamos, con todas las funciones, sin registrarte ni dar datos de pago. La prueba empieza la primera vez que abres la app. Si termina y no has activado una licencia, la traducción de texto, la traducción de capturas y la entrada por voz dejan de funcionar; los ajustes, el historial de traducción y las actualizaciones siguen disponibles. Los Mac que ya tenían umuo instalado antes de la primera versión de pago pueden seguir usándolo gratis, sin activación.',
        },
        {
          heading: 'Proveedores de modelos',
          body: 'umuo no ofrece modelos de IA ni créditos. Tú configuras tu propia clave API o un modelo local, y los costes y el tratamiento de datos se rigen por tu acuerdo con ese proveedor. Las traducciones de IA pueden tener errores: revísalas antes de confiar en ellas.',
        },
        {
          heading: 'Compra y entrega de la licencia',
          body: 'La licencia de umuo cuesta US$9, en un solo pago y sin renovación automática, e incluye todas las actualizaciones posteriores. Los impuestos aplicables se calculan al pagar. Waffo procesa el pago; nunca vemos el número completo de tu tarjeta. En cuanto se confirma el pago, la clave de licencia aparece en la página; pégala en umuo, en Ajustes → Licencia, para activarla. Después de mostrarse por primera vez, la clave solo puede volver a verse en esa página durante 1 hora. Si no la recoges en los 7 días siguientes al pago, ya no se podrá mostrar. Solo guardamos un hash de la clave y no podemos recuperar una clave perdida, así que consérvala bien.',
        },
        {
          heading: 'Activación y dispositivos',
          body: 'Una licencia puede estar activa en un máximo de 3 Mac a la vez. Para cambiar de equipo, desvincula tú mismo el Mac anterior y activa el nuevo. Una vez activado, umuo verifica la licencia en línea cada 24 horas; sin conexión, puedes seguir usándolo durante 14 días.',
        },
        {
          heading: 'Reembolsos',
          body: 'Durante los 14 días siguientes a la compra, escribe a hello@umuo.app con tu número de pedido y te devolveremos el importe completo. El dinero vuelve al medio de pago original. Tras el reembolso, la licencia deja de ser válida y los Mac activados con ella vuelven a quedar sin activar. Tus demás derechos legales no se ven afectados.',
        },
        {
          heading: 'Datos',
          body: 'Lo que traduces nunca pasa por nuestros servidores. Al comprar, Waffo trata tu correo y tus datos de facturación y pago según su propia política de privacidad. Nosotros guardamos el número de pedido, un identificador de comprador aleatorio, el estado de la licencia, un hash de la clave y el identificador, el nombre y la fecha de activación de cada dispositivo activado. La clave en sí se conserva 7 días como máximo para que puedas recogerla. Al activar, umuo envía a umuo.app la clave, un identificador de dispositivo aleatorio y el nombre de tu ordenador; en las verificaciones posteriores envía la clave y el identificador del dispositivo. Nuestro servidor también recibe tu dirección IP, que se usa para limitar peticiones durante un breve periodo, y nuestro proveedor de alojamiento, Cloudflare, guarda registros de acceso. No vendemos datos personales. Más información en la política de privacidad.',
        },
        {
          heading: 'Garantías y responsabilidad',
          body: 'El software y el sitio se ofrecen «tal cual», sin garantías de ningún tipo, expresas o implícitas. Por los daños causados por nuestra negligencia leve, nuestra responsabilidad total se limita al importe que pagaste por la licencia de umuo. Este límite no se aplica en caso de dolo o negligencia grave, ni a las responsabilidades que la ley no permite limitar.',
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
          body: 'Lo que traduces, tus ajustes y tu historial de traducción se quedan en tu Mac y no se nos envían. El texto de las capturas de pantalla se reconoce en tu Mac. Las grabaciones de voz se transcriben en tu Mac y se eliminan justo después. El historial se guarda 90 días de forma predeterminada; en umuo puedes borrarlo, cambiar ese plazo o desactivarlo. El texto que quieres traducir va directamente de tu Mac al proveedor de modelos que elegiste, según la política de privacidad de ese proveedor. Si el modelo se ejecuta en tu Mac, el texto no sale de él. Las claves de API se guardan en el llavero del sistema y solo se envían al proveedor correspondiente al hacer una petición. La clave de licencia, un identificador de dispositivo aleatorio, la fecha de inicio de la prueba y los datos de activación también se guardan únicamente en el llavero del sistema. La app no incluye analítica ni telemetría.',
        },
        {
          heading: 'Otras conexiones de la app',
          body: 'Buscar y descargar actualizaciones conecta con GitHub, y la primera vez que usas la voz se descarga un modelo de Hugging Face. Estos servicios reciben tu dirección IP. Al activar una licencia, la app envía a nuestro servidor la clave de licencia, un identificador de dispositivo generado al azar y el nombre de tu ordenador, que sirve para reconocer tus equipos en la lista de dispositivos. Después verifica la licencia cada 24 horas enviando la clave y el identificador del dispositivo; sin conexión, puedes seguir usándola durante 14 días. Al desvincular un dispositivo también se envían la clave y el identificador de ese dispositivo. Si nunca has introducido una clave, la app no se conecta por motivos de licencia.',
        },
        {
          heading: 'El sitio web',
          body: 'El sitio no usa seguimiento publicitario ni analítico. Si cambias de idioma, guardamos una cookie llamada umuo-lang que dura un año. Si cambias de tema, tu elección se guarda en el navegador. Después de una compra, un código de recogida se conserva temporalmente en la pestaña actual. Cuando visitas el sitio, el servidor recibe tu dirección IP, información del navegador y la dirección solicitada. Las direcciones IP se usan para limitar peticiones durante un breve periodo. Los registros de acceso se guardan en nuestro proveedor de alojamiento, Cloudflare, 7 días como máximo.',
        },
        {
          heading: 'Compras y licencias',
          body: 'Waffo procesa el pago y recopila tu correo y tus datos de facturación y pago según su propia política de privacidad. Para gestionar reembolsos y consultas, podemos ver los datos de pedidos y compradores en nuestro panel de Waffo, pero nunca el número completo de tu tarjeta. Nuestro servidor guarda el número de pedido, un identificador de comprador aleatorio, el estado de la licencia, la fecha de su última actualización y un hash de la clave, además del identificador, el nombre y la fecha de activación de cada Mac activado, para verificar las licencias y limitar el número de dispositivos. La clave en sí se conserva 7 días como máximo, solo para que puedas recogerla.',
        },
        {
          heading: 'Comunicación, base jurídica y conservación',
          body: 'No vendemos datos personales. Aparte de Cloudflare y Waffo para los fines anteriores, solo comunicamos datos cuando la ley lo exige. Estos proveedores pueden tratar datos fuera de tu país o región. Tratamos los datos de compra para cumplir nuestro contrato contigo, y los de registros y limitación de peticiones por nuestro interés legítimo en mantener seguro el sitio. Los datos de licencias y dispositivos se conservan sin límite de tiempo para que puedas volver a activar más adelante; al desvincular un dispositivo se elimina su registro. Los correos que nos envías se usan solo para atender tu solicitud.',
        },
        {
          heading: 'Tus derechos, cambios y contacto',
          body: 'Puedes pedir que te mostremos, corrijamos o eliminemos los datos personales que tenemos, así como oponerte a su tratamiento o limitarlo. Escribe a hello@umuo.app, con el número de pedido si se trata de una compra. Una vez eliminados los datos de una licencia, su clave deja de funcionar. También puedes reclamar ante la autoridad de protección de datos de tu lugar de residencia. Si esta política cambia, actualizaremos esta página y la fecha de arriba.',
        },
      ],
    },
  },
}
