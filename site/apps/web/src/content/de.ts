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
    support: {
      offer:
        'Alle Funktionen sind kostenlos und freigeschaltet. Wenn dir umuo gefällt, kannst du es [unterstützen] (9 US$, einmalig) und bekommst in den Einstellungen ein Unterstützer-Abzeichen.',
      opening: 'Kasse wird geöffnet…',
      unavailable: 'Die Kasse ist noch nicht geöffnet. Bitte später wiederkommen.',
      error: 'Die Kasse ließ sich nicht öffnen. Bitte erneut versuchen.',
      pending: 'Zahlung wird bestätigt, meist nur ein paar Sekunden…',
      ready: 'Danke! Hier ist dein Unterstützer-Schlüssel:',
      howTo:
        'Füge ihn in umuo unter Einstellungen → Über → umuo unterstützen ein. Der Schlüssel wird nur hier angezeigt, bewahre ihn gut auf.',
      keyLabel: 'Unterstützer-Schlüssel',
      copy: 'Kopieren',
      copied: 'Kopiert',
      failed:
        'Der Schlüssel konnte nicht abgerufen werden. Lade die Seite neu oder sieh in der Zahlungsbestätigung nach.',
    },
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
  pages: {
    pricing: {
      title: 'Preise',
      description:
        'umuo Preise: Alle Funktionen sind kostenlos. Die freiwillige Unterstützer-Lizenz kostet einmalig US$9, ohne Verlängerung, über Waffo, 14 Tage erstattbar.',
      lead: 'Alle Funktionen von umuo sind kostenlos. Wenn du die Entwicklung unterstützen möchtest, kannst du eine Unterstützer-Lizenz kaufen: einmal zahlen, keine Verlängerung.',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: 'Kostenlos, alle Funktionen',
        items: [
          'Übersetzung von Auswahl, Eingabe, Screenshot und Sprache sowie Blitz-Ersetzen',
          'Eigener API-Schlüssel oder lokales Modell',
          'Künftige Updates',
          'Die Modellnutzung zahlst du direkt an den Anbieter',
        ],
      },
      supporter: {
        name: 'Unterstützer-Lizenz',
        amount: 'US$9',
        cadence: 'Einmalzahlung, keine Verlängerung',
        items: [
          'Ein Lizenzschlüssel, direkt nach der Zahlung auf der Webseite',
          'Ein Dankeschön in den umuo-Einstellungen nach der Aktivierung',
          'Unterstützt die weitere Entwicklung von umuo',
          'Schaltet keine Zusatzfunktionen frei: Alle sind bereits kostenlos',
        ],
      },
      buy: 'Unterstützer-Lizenz kaufen',
      note: 'Die Zahlung wickelt Waffo ab. Steuern werden beim Bezahlen je nach Region berechnet. Volle Erstattung innerhalb von 14 Tagen.',
    },
    terms: {
      title: 'Nutzungsbedingungen',
      description:
        'Nutzungsbedingungen von umuo: Softwarelizenz, Kauf und Erhalt der Unterstützer-Lizenz, Erstattung, Datenverarbeitung und Kontakt.',
      updated: 'Zuletzt aktualisiert: 2026-12-22',
      sections: [
        {
          heading: 'Wer wir sind',
          body: 'umuo wird von umuo.app mit Sitz in Japan („wir“) angeboten. Diese Bedingungen gelten für die macOS-App umuo, die Website umuo.app und den Kauf der Unterstützer-Lizenz. Mit der Nutzung oder dem Kauf stimmst du ihnen zu.',
        },
        {
          heading: 'Softwarelizenz',
          body: 'umuo ist kostenlos, der Quellcode steht unter GPL-3.0. Deine Rechte, die Software zu nutzen, zu ändern und weiterzugeben, richten sich nach der GPL-3.0 und werden hier nicht eingeschränkt.',
        },
        {
          heading: 'Modellanbieter',
          body: 'umuo stellt keine KI-Modelle und kein Guthaben bereit. Du richtest deinen eigenen API-Schlüssel oder ein lokales Modell ein; für Kosten und Datenverarbeitung gilt dein Vertrag mit dem Anbieter. KI-Übersetzungen können falsch sein, prüfe sie, bevor du dich darauf verlässt.',
        },
        {
          heading: 'Kauf und Erhalt der Unterstützer-Lizenz',
          body: 'Die Unterstützer-Lizenz ist ein freiwilliger Kauf für einmalig US$9 ohne automatische Verlängerung. Anfallende Steuern werden beim Bezahlen berechnet. Waffo wickelt die Zahlung ab; deine vollständige Kartennummer sehen wir nie. Sobald die Zahlung bestätigt ist, erscheint dein Lizenzschlüssel auf der Webseite. Füge ihn in den umuo-Einstellungen ein, um ihn zu aktivieren. Die Lizenz zeigt einen Unterstützer-Hinweis und schaltet keine Zusatzfunktionen frei. Nach der ersten Anzeige kannst du den Schlüssel auf dieser Seite nur noch 1 Stunde lang erneut ansehen. Holst du ihn nicht innerhalb von 7 Tagen nach der Zahlung ab, kann er nicht mehr angezeigt werden. Wir speichern nur einen Hash des Schlüssels und können verlorene Schlüssel nicht wiederherstellen. Bewahre ihn gut auf.',
        },
        {
          heading: 'Erstattung',
          body: 'Innerhalb von 14 Tagen nach dem Kauf erhältst du den vollen Betrag zurück: Schreib mit deiner Bestellnummer an hello@umuo.app. Das Geld geht an das ursprüngliche Zahlungsmittel, und der Schlüssel kann nicht mehr neu aktiviert werden. Deine übrigen gesetzlichen Rechte bleiben unberührt.',
        },
        {
          heading: 'Daten',
          body: 'Was du übersetzt, läuft nie über unsere Server. Beim Kauf verarbeitet Waffo E-Mail-Adresse, Rechnungs- und Zahlungsdaten nach der eigenen Datenschutzerklärung. Wir speichern die Bestellnummer, eine zufällig erzeugte Käufer-ID, den Lizenzstatus und einen Hash des Schlüssels. Der Schlüssel selbst wird höchstens 7 Tage vorgehalten, damit du ihn abholen kannst. Beim Aktivieren sendet umuo den Schlüssel zur Prüfung an umuo.app; dabei erhält unser Server auch deine IP-Adresse. IP-Adressen dienen der kurzzeitigen Begrenzung von Anfragen; auch unser Hoster Cloudflare führt Zugriffsprotokolle. Wir verkaufen keine personenbezogenen Daten.',
        },
        {
          heading: 'Gewährleistung und Haftung',
          body: 'Software und Website werden „wie besehen“ bereitgestellt, ohne ausdrückliche oder stillschweigende Gewährleistung. Für Schäden durch einfache Fahrlässigkeit ist unsere Haftung insgesamt auf den Betrag begrenzt, den du für die Unterstützer-Lizenz gezahlt hast. Diese Grenze gilt nicht bei Vorsatz oder grober Fahrlässigkeit und nicht für Haftung, die gesetzlich nicht beschränkt werden darf.',
        },
        {
          heading: 'Anwendbares Recht, Änderungen und Kontakt',
          body: 'Es gilt japanisches Recht; zwingende Verbraucherschutzvorschriften an deinem Wohnort bleiben wirksam. Bei Änderungen aktualisieren wir diese Seite und das Datum oben. Für abgeschlossene Käufe gelten die Bedingungen zum Kaufzeitpunkt. Fragen? Schreib an hello@umuo.app.',
        },
      ],
    },
  },
}
