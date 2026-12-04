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
      'Markierten Text oder Screenshots übersetzen, Text an Ort und Stelle ersetzen oder sprechen und übersetzt eingeben.',
    providers: 'Unterstützte Modellanbieter',
    pauseMotion: 'Animationen pausieren',
    resumeMotion: 'Animationen fortsetzen',
    demo: {
      label: 'Übersetzungsvorschau',
      modes: [
        {
          id: 'write',
          hint: 'Drück auf dieser Seite zweimal ⇧, um es auszuprobieren',
          name: 'Blitz-Ersetzen',
          keys: ['⇧', '⇧'],
          before: 'Können wir das Meeting morgen um 15 Uhr machen?',
          beforeLang: 'de',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'Ersetzt nur im selben Eingabefeld; bei Fehler oder Abbruch bleibt dein Text, wie er ist.',
        },
        {
          id: 'read',
          hint: 'Drück auf dieser Seite ⌥D, um es auszuprobieren',
          name: 'Markierung',
          keys: ['⌥', 'D'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'Der schnelle braune Fuchs springt über den faulen Hund.',
          afterLang: 'de',
        },
        {
          id: 'ocr',
          hint: 'Die Screenshot-Übersetzung läuft auf deinem Mac: ⌥S drücken und einen Bereich aufziehen',
          name: 'Screenshot',
          keys: ['⌥', 'S'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'Der letzte Zug fährt um 23:40 Uhr von Gleis 2 ab.',
          afterLang: 'de',
        },
        {
          id: 'speak',
          hint: 'Fn halten und sprechen; beim Loslassen wird die Übersetzung in der Zielsprache eingefügt',
          name: 'Sprache',
          keys: ['Fn'],
          before: 'Äh, also, können wir das Meeting auf Freitag verschieben',
          beforeLang: 'de',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'Sprache wird auf deinem Mac transkribiert; beim ersten Mal wird ein Sprachmodell von etwa 560 MB geladen.',
        },
      ],
    },
    platform: {
      offer:
        'Kostenlos und [Open Source]. Dein eigener API-Schlüssel oder ein lokales Modell, kein Konto.',
      requirement: 'macOS 14 oder neuer, nur Apple Silicon (M-Chips)',
      actionLabel: 'Für macOS laden',
      statusLabel: 'Vorschau',
      note: 'Noch nicht notarisiert. Bei einer Sperre: „Datenschutz & Sicherheit“ › „Dennoch öffnen“.',
      afterDownload: {
        title: 'Der Download hat begonnen. Als Nächstes:',
        fallback: 'Startet nicht? [Von GitHub Releases laden]',
        steps: [
          'Öffne die geladene Datei und zieh umuo in den Ordner „Programme“.',
          'Blockiert macOS den ersten Start, öffne Systemeinstellungen › Datenschutz & Sicherheit und klicke auf „Dennoch öffnen“.',
          'Wähle in der Einrichtung einen Modellanbieter und gib deinen API-Schlüssel ein. Die Übersetzung markierten Texts braucht die Berechtigung „Bedienungshilfen“.',
        ],
      },
    },
  },
}
