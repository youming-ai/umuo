import type { SiteContent } from './types'

/**
 * Deutscher Text. Gleiche Struktur wie zh-cn.ts; die Fakten stammen aus docs/PRD.md (Text, Screenshot
 * und Sprache; kostenlos, nur BYOK). Für deutschsprachige Leser geschrieben, nicht Wort für Wort übersetzt.
 */
export const de: SiteContent = {
  seo: {
    title: 'umuo – Übersetze, was du siehst, schreibst und sagst',
    description:
      'umuo übersetzt in jeder App auf deinem Mac: ⌥D für markierten Text, ⌥A für eigene Eingaben, ⇧⇧ ersetzt Getipptes an Ort und Stelle, ⌥S für Screenshots. Mit deinem eigenen API-Schlüssel (GPT, Claude, Gemini u. a.) oder einem lokalen Modell – kostenlos, ohne Abo und ohne Konto. Spracheingabe per Fn, direkt übersetzt.',
    ogLocale: 'de_DE',
  },
  nav: {
    languageLabel: 'Sprache',
    skipToContent: 'Zum Hauptinhalt springen',
    themeLabel: 'Design',
    themeToLight: 'Zum hellen Design wechseln',
    themeToDark: 'Zum dunklen Design wechseln',
  },
  hero: {
    title: 'Übersetze, was du siehst, schreibst und sagst',
    subtitle:
      'Ersetze deine Eingabe direkt durch die Übersetzung oder sprich, um die Übersetzung einzufügen. Übersetze auch markierten Text und Screenshots.',
    providers: 'Unterstützte Modellanbieter',
    demo: {
      label: 'Übersetzungsvorschau',
      modes: [
        {
          id: 'write',
          hint: 'Drück zweimal ⇧, um den Austausch durch die Übersetzung erneut zu sehen.',
          name: 'Blitz-Ersetzen',
          keys: ['⇧', '⇧'],
          before: 'Die Schuld nehme ich nicht auf mich, aber den Abwasch mache ich.',
          beforeLang: 'de',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: 'Die Übersetzung ersetzt deinen Text im selben Eingabefeld. Wenn du das Feld wechselst oder abbrichst, bleibt der Originaltext erhalten.',
        },
        {
          id: 'read',
          hint: 'Drück ⌥D, um die Übersetzung des markierten Textes erneut zu sehen.',
          name: 'Markierung',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Dieses Meeting hätte auch ein belegtes Brötchen sein können.',
          afterLang: 'de',
        },
        {
          id: 'ocr',
          hint: 'Drück auf deinem Mac ⌥S und zieh einen Rahmen um den Bereich, den du übersetzen willst.',
          name: 'Screenshot',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'Den Drucker nach Mitternacht bitte nicht füttern.',
          afterLang: 'de',
        },
        {
          id: 'speak',
          hint: 'Halte Fn gedrückt und sprich. Beim Loslassen wird die Übersetzung eingefügt.',
          name: 'Sprache',
          keys: ['Fn'],
          before: 'Äh, also, erst mal Kaffee – und dann so tun, als hätte ich einen Plan.',
          beforeLang: 'de',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: 'Dein Mac wandelt die Aufnahme in Text um. Beim ersten Mal lädt umuo ein Sprachmodell.',
        },
      ],
    },
    platform: {
      offer:
        'Kostenlos und [Open Source], ohne Konto. Eigener API-Schlüssel oder lokales Modell – Anfragen gehen direkt an deinen Anbieter, Schlüssel bleibt im Schlüsselbund.',
      requirement: 'macOS 14+, nur Apple Silicon (M-Chips), von Apple notarisiert',
      actionLabel: 'Für macOS laden',
      statusLabel: 'Vorschau',
      copyLinkLabel: 'Link für Mac kopieren',
      copyLinkCopied: 'Link kopiert',
      afterDownload: {
        title: 'umuo installieren und einrichten',
        fallback: 'Der Download startet nicht? [Von GitHub Releases laden]',
        steps: [
          'Öffne das geladene Disk-Image und zieh umuo in den Ordner „Programme“.',
          'Gib deinen API-Schlüssel ein oder verbinde ein lokales Modell. Erlaube unter „Bedienungshilfen“ den Zugriff auf markierten Text.',
        ],
      },
    },
  },
}
