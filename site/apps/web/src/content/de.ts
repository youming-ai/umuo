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
    shortcutBadge: 'Per Tastenkürzel',
    title: {
      before: 'Übersetze, was du ',
      words: ['siehst', 'schreibst', 'sagst'],
      label: 'Übersetze, was du siehst, schreibst und sagst',
    },
    subtitle:
      'Ersetze deine Eingabe direkt durch die Übersetzung oder sprich, um die Übersetzung einzufügen. Übersetze auch markierten Text und Screenshots.',
    providers: 'Unterstützte Modellanbieter',
    pauseMotion: 'Animationen pausieren',
    resumeMotion: 'Animationen fortsetzen',
    demo: {
      label: 'Übersetzungsvorschau',
      modes: [
        {
          id: 'write',
          hint: 'Drück zweimal ⇧, um den Austausch durch die Übersetzung erneut zu sehen.',
          name: 'Blitz-Ersetzen',
          keys: ['⇧', '⇧'],
          before: 'Können wir das Meeting morgen um 15 Uhr machen?',
          beforeLang: 'de',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'Die Übersetzung ersetzt deinen Text im selben Eingabefeld. Wenn du das Feld wechselst oder abbrichst, bleibt der Originaltext erhalten.',
        },
        {
          id: 'read',
          hint: 'Drück ⌥D, um die Übersetzung des markierten Textes erneut zu sehen.',
          name: 'Markierung',
          keys: ['⌥', 'D'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'Der schnelle braune Fuchs springt über den faulen Hund.',
          afterLang: 'de',
        },
        {
          id: 'ocr',
          hint: 'Drück auf deinem Mac ⌥S und zieh einen Rahmen um den Bereich, den du übersetzen willst.',
          name: 'Screenshot',
          keys: ['⌥', 'S'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'Der letzte Zug fährt um 23:40 Uhr von Gleis 2 ab.',
          afterLang: 'de',
        },
        {
          id: 'speak',
          hint: 'Halte Fn gedrückt und sprich. Beim Loslassen wird die Übersetzung eingefügt.',
          name: 'Sprache',
          keys: ['Fn'],
          before: 'Äh, also, können wir das Meeting auf Freitag verschieben',
          beforeLang: 'de',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'Dein Mac wandelt die Aufnahme in Text um. Beim ersten Mal lädt umuo ein Sprachmodell.',
        },
      ],
    },
    platform: {
      offer:
        'Kostenlos und [Open Source]. Nutze deinen API-Schlüssel oder ein lokales Modell. Du brauchst kein Konto.',
      requirement: 'macOS 14 oder neuer, nur Apple Silicon (M-Chips)',
      actionLabel: 'Für macOS laden',
      statusLabel: 'Vorschau',
      note: 'Noch nicht notarisiert. Bei einer Sperre: „Datenschutz & Sicherheit“ › „Dennoch öffnen“.',
      afterDownload: {
        title: 'umuo installieren und einrichten',
        fallback: 'Der Download startet nicht? [Von GitHub Releases laden]',
        steps: [
          'Öffne das geladene Disk-Image und zieh umuo in den Ordner „Programme“.',
          'Blockiert macOS den ersten Start, öffne Systemeinstellungen › Datenschutz & Sicherheit und klicke auf „Dennoch öffnen“.',
          'Gib deinen API-Schlüssel ein oder verbinde ein lokales Modell. Erlaube unter „Bedienungshilfen“ den Zugriff auf markierten Text.',
        ],
      },
    },
  },
}
