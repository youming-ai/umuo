# umuo

<div align="center">

**Traducción y expresión por voz para macOS · Gratis y de código abierto · Con tu propia clave de modelo**

macOS 14+ · Apple Silicon · Swift + SwiftUI + AppKit · Núcleo compartido en Rust · Solo BYOK · Licencia MIT

[简体中文](../../README.md) · [English](README.en.md) · [繁體中文](README.zh-TW.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · **Español** · [Tiếng Việt](README.vi.md)

[Sitio web](https://umuo.app) · [Descargar (Apple Silicon)](https://umuo.app/download/macos) · [Todas las versiones](https://github.com/youming-ai/umuo/releases) · [Cómo contribuir](../../CONTRIBUTING.md)

[![Release](https://img.shields.io/github/v/release/youming-ai/umuo?label=release)](https://github.com/youming-ai/umuo/releases/latest)
[![CI](https://github.com/youming-ai/umuo/actions/workflows/ci.yml/badge.svg)](https://github.com/youming-ai/umuo/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](../../LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%C2%B7%20Apple%20Silicon-lightgrey)

</div>

---

## Funciones

| Función | Atajo predeterminado | Qué hace |
| --- | --- | --- |
| Traducir selección | ⌃⌃ | Selecciona texto y la traducción aparece en un panel junto al puntero |
| Reemplazo relámpago | ⌥⌥ | Cambia el texto del campo por su traducción, en el mismo sitio |
| Ventana de escritura | ⌃⌃ sin selección | Abre una ventana pequeña: escribe, traduce y copia o pega el resultado |
| Traducir captura | ⌥⌘O | Selecciona un área de la pantalla; Apple Vision la reconoce en tu Mac y se traduce |
| Dictado | Mantén Fn | Habla y el texto, ya pulido, se escribe en el campo |
| Traducción por voz | Mantén ⌘ derecha | Habla y la traducción al idioma de destino se escribe en el campo |

Puedes cambiar todos los atajos en Ajustes. umuo es gratis; usa tu propia clave de modelo y los modelos de pago te los cobra directamente el proveedor.

## Instalación

En un Mac con Apple Silicon (macOS 14+), [descarga el instalador](https://umuo.app/download/macos), abre `umuo-v<versión>.dmg` y arrastra umuo a la carpeta Aplicaciones.

El instalador aún no está notarizado por Apple. Si macOS bloquea la primera apertura, ve a Ajustes del Sistema › Privacidad y seguridad y elige «Abrir igualmente». Después, actualiza desde la propia app.

Tras cada actualización, macOS te pedirá una vez que permitas a la nueva versión leer la clave guardada. La clave sigue ahí, no hace falta volver a introducirla: elige «Permitir siempre» en el aviso del sistema.

## Primeros pasos

1. Abre umuo, elige un proveedor en Ajustes › Motores y guarda tu clave de API; para un modelo local, introduce el endpoint y el nombre del modelo.
2. Concede los permisos que se te indiquen: **Accesibilidad** (leer y escribir texto) y **Monitorización de entrada** (⌃⌃, ⌥⌥ y los atajos de voz con Fn y ⌘ derecha). La traducción de capturas necesita además **Grabación de pantalla**, y la voz, el **Micrófono**.
3. Selecciona texto en cualquier app y pulsa Control dos veces (⌃⌃).

La primera vez que uses la voz, umuo descargará de Hugging Face un modelo de transcripción local de unos 560 MB.

Si tienes [PopClip](https://www.popclip.app/) (2024.12+), ejecuta `open scripts/popclip/umuo.popclipext` para instalar la extensión y, tras seleccionar texto, haz clic en el icono de umuo para traducirlo.

## Privacidad

- Las claves de modelo solo se guardan en el Llavero del sistema; las solicitudes van directamente de tu Mac al endpoint que configuraste, y los servidores de umuo nunca reciben tu contenido ni tu clave.
- Las grabaciones de voz se transcriben en tu Mac y se eliminan justo después; el audio nunca se sube. El pulido y la traducción usan el modelo de texto que configuraste, así que, con un modelo en la nube, el texto transcrito se envía a ese proveedor.
- El historial de traducciones se queda en tu Mac: puedes buscar en él, eliminar registros, fijar cuántos días se conserva o desactivarlo por completo.
- La telemetría de contenido está desactivada por defecto.

## Compilar desde el código fuente

Necesitas un Mac con Apple Silicon, macOS 14+, Xcode 26 (o las Command Line Tools con el SDK de macOS 26), [rustup](https://rustup.rs) y [Bun](https://bun.sh). Las versiones las fijan `rust-toolchain.toml` y `package.json`.

```bash
bun install
bun run dev:macos              # compila y abre el cliente (las versiones de desarrollo no registran atajos globales)
bun run dev:macos --hotkeys    # con atajos; cierra antes otras instancias de umuo
bun run verify                 # comprobación completa antes de hacer commit, igual que la CI
```

El resto de comandos están en `package.json`. El código está en [`apps/macos/`](../../apps/macos/) (cliente nativo), [`crates/`](../../crates/) (núcleo en Rust) y [`site/`](../../site/README.md) (sitio web). Los requisitos, la arquitectura y el manual de publicación están en la [documentación del proyecto](../README.md).

## Contribuir

Las issues y pull requests son bienvenidas; consulta la [guía de contribución](../../CONTRIBUTING.md). Informa de vulnerabilidades de seguridad por el [canal privado](../../SECURITY.md).

## Licencia

[MIT](../../LICENSE), para todo el repositorio (incluido el sitio web en `site/`). El nombre «umuo» y el icono de la nutria no están cubiertos por la licencia MIT: si distribuyes una versión modificada, usa otro nombre y otro icono. El código de terceros figura en [THIRD_PARTY_NOTICES](../../THIRD_PARTY_NOTICES).
