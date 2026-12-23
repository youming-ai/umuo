import type { SiteContent } from './types'

/**
 * Deutscher Text. Gleiche Struktur wie zh-cn.ts; die Fakten stammen aus docs/PRD.md (Text, Screenshot
 * und Sprache; 7 Tage Test, dann US$9, nur BYOK). Für deutschsprachige Leser geschrieben, nicht Wort für Wort übersetzt.
 */
export const de: SiteContent = {
  seo: {
    title: 'umuo – Übersetze, was du siehst, schreibst und sagst',
    description:
      'umuo übersetzt in jeder App auf deinem Mac: ⌥D für markierten Text, ⌥A für eigene Eingaben, ⇧⇧ ersetzt Getipptes an Ort und Stelle, ⌥S für Screenshots. Mit eigenem API-Schlüssel (GPT, Claude, Gemini u. a.) oder lokalem Modell. 7 Tage gratis testen, dann einmalig US$9, ohne Abo und Konto. Spracheingabe per Fn.',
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
    titleCycle: { before: 'Übersetze, was du ', words: ['siehst', 'schreibst', 'sagst'] },
    pauseTitle: 'Titelanimation pausieren',
    subtitle:
      'Ein Kurzbefehl in jeder App, und dein Text wird zur Übersetzung. Auch für Auswahl, Screenshots und Sprache.',
    providers: 'Unterstützte Modellanbieter',
    license: {
      opening: 'Kasse wird geöffnet…',
      unavailable: 'Die Zahlung ist gerade nicht möglich. Bitte später erneut versuchen.',
      error: 'Die Kasse ließ sich nicht öffnen. Bitte erneut versuchen.',
      pending: 'Zahlung wird bestätigt, meist nur ein paar Sekunden…',
      ready: 'Danke für deinen Kauf! Hier ist dein Lizenzschlüssel:',
      howTo:
        'Füge ihn in umuo unter Einstellungen → Lizenz ein, um ihn zu aktivieren. Der Schlüssel wird nur hier angezeigt, bewahre ihn gut auf.',
      keyLabel: 'Lizenzschlüssel',
      copy: 'Kopieren',
      copied: 'Kopiert',
      failed:
        'Der Schlüssel konnte nicht abgerufen werden. Lade die Seite neu. Hilft das nicht, schick deine Bestellnummer an hello@umuo.app.',
    },
    demo: {
      label: 'Übersetzungsvorschau',
      modes: [
        {
          id: 'write',
          name: 'Blitz-Ersetzen',
          keys: ['⇧', '⇧'],
          before: 'Die Schuld nehme ich nicht auf mich, aber den Abwasch mache ich.',
          beforeLang: 'de',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
        },
        {
          id: 'read',
          name: 'Markierung',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Dieses Meeting hätte auch ein belegtes Brötchen sein können.',
          afterLang: 'de',
        },
        {
          id: 'ocr',
          name: 'Screenshot',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'Den Drucker nach Mitternacht bitte nicht füttern.',
          afterLang: 'de',
        },
        {
          id: 'speak',
          name: 'Sprache',
          keys: ['Fn'],
          before: 'Äh, also, erst mal Kaffee – und dann so tun, als hätte ich einen Plan.',
          beforeLang: 'de',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
        },
      ],
    },
    platform: {
      offer:
        '7 Tage kostenlos testen, dann einmalig US$9. [Open Source], mit eigenem API-Schlüssel oder lokalem Modell',
      requirement: 'macOS 14+, Apple Silicon',
      actionLabel: 'Für macOS laden',
      statusLabel: 'Vorschau',
      afterDownload: {
        title: 'umuo installieren und einrichten',
        fallback: 'Der Download startet nicht? [Von GitHub Releases laden]',
        steps: [
          'Öffne das geladene Disk-Image und zieh umuo in den Ordner „Programme“.',
          'Gib deinen API-Schlüssel ein oder verbinde ein lokales Modell.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Preise',
      description:
        'umuo Preise: 7 Tage kostenlos mit allen Funktionen testen, danach einmalig US$9 für die Lizenz, ohne Verlängerung. Für bis zu 3 Macs, Updates auf Dauer inklusive, 14 Tage erstattbar.',
      trial: {
        name: 'Testphase',
        amount: 'US$0',
        cadence: '7 Tage, alle Funktionen',
        items: [
          'Übersetzung von Auswahl, Eingabe, Screenshot und Sprache sowie Blitz-Ersetzen',
          'Ohne Registrierung, ohne Kreditkarte',
          'Eigener API-Schlüssel oder lokales Modell',
        ],
      },
      license: {
        name: 'umuo-Lizenz',
        amount: 'US$9',
        cadence: 'Einmalzahlung, keine Verlängerung',
        items: [
          'Bis zu 3 Macs; zum Wechseln meldest du einen Mac selbst ab',
          'Updates auf Dauer inklusive',
          'Volle Erstattung innerhalb von 14 Tagen nach dem Kauf',
        ],
      },
      buy: 'Lizenz kaufen',
      note: 'Zahlung und Steuern wickelt Waffo ab; die Modellnutzung zahlst du separat an den Anbieter. Macs, auf denen umuo schon vor der ersten kostenpflichtigen Version installiert war, können es weiter kostenlos nutzen. Der Quellcode ist öffentlich, du kannst umuo also auch selbst kompilieren.',
    },
    terms: {
      title: 'Nutzungsbedingungen',
      description:
        'Nutzungsbedingungen von umuo: Softwarelizenz, Testphase, Kauf und Aktivierung der Lizenz, Erstattung, Datenverarbeitung und Kontakt.',
      updated: 'Zuletzt aktualisiert: 2026-12-23',
      sections: [
        {
          heading: 'Wer wir sind',
          body: 'umuo wird von umuo.app mit Sitz in Japan („wir“) angeboten. Diese Bedingungen gelten für die macOS-App umuo, die Website umuo.app und den Kauf der umuo-Lizenz. Mit der Nutzung oder dem Kauf stimmst du ihnen zu.',
        },
        {
          heading: 'Softwarelizenz',
          body: 'Der Quellcode von umuo steht unter GPL-3.0. Deine Rechte, die Software zu nutzen, zu ändern und weiterzugeben, richten sich nach der GPL-3.0. Du kannst umuo auch selbst aus dem Quellcode kompilieren; diese Rechte werden hier nicht eingeschränkt. Mit einer umuo-Lizenz bezahlst du die von uns signierte und von Apple notarisierte App, automatische Updates und Support.',
        },
        {
          heading: 'Testphase und bestehende Nutzer',
          body: 'Die von uns veröffentlichte App kannst du 7 Tage lang kostenlos testen, mit allen Funktionen, ohne Registrierung und ohne Zahlungsdaten. Die Testphase beginnt mit dem ersten Start. Ist nach Ablauf keine Lizenz aktiviert, funktionieren Textübersetzung, Screenshot-Übersetzung und Spracheingabe nicht mehr; Einstellungen, Übersetzungsverlauf und Updates bleiben verfügbar. Macs, auf denen umuo schon vor der ersten kostenpflichtigen Version installiert war, können es weiter kostenlos nutzen, ganz ohne Aktivierung.',
        },
        {
          heading: 'Modellanbieter',
          body: 'umuo stellt keine KI-Modelle und kein Guthaben bereit. Du richtest deinen eigenen API-Schlüssel oder ein lokales Modell ein; für Kosten und Datenverarbeitung gilt dein Vertrag mit dem Anbieter. KI-Übersetzungen können falsch sein, prüfe sie, bevor du dich darauf verlässt.',
        },
        {
          heading: 'Kauf und Erhalt der Lizenz',
          body: 'Die umuo-Lizenz kostet einmalig US$9, verlängert sich nicht automatisch und enthält alle späteren Updates. Anfallende Steuern werden beim Bezahlen berechnet. Waffo wickelt die Zahlung ab; deine vollständige Kartennummer sehen wir nie. Sobald die Zahlung bestätigt ist, erscheint dein Lizenzschlüssel auf der Webseite. Füge ihn in umuo unter Einstellungen → Lizenz ein, um ihn zu aktivieren. Nach der ersten Anzeige kannst du den Schlüssel auf dieser Seite nur noch 1 Stunde lang erneut ansehen. Holst du ihn nicht innerhalb von 7 Tagen nach der Zahlung ab, kann er nicht mehr angezeigt werden. Wir speichern nur einen Hash des Schlüssels und können verlorene Schlüssel nicht wiederherstellen. Bewahre ihn gut auf.',
        },
        {
          heading: 'Aktivierung und Geräte',
          body: 'Eine Lizenz kann auf bis zu 3 Macs gleichzeitig aktiviert sein. Beim Wechsel meldest du den alten Mac selbst ab und aktivierst dann den neuen. Nach der Aktivierung prüft umuo die Lizenz alle 24 Stunden online; ohne Verbindung kannst du es 14 Tage lang weiter nutzen.',
        },
        {
          heading: 'Erstattung',
          body: 'Innerhalb von 14 Tagen nach dem Kauf erhältst du den vollen Betrag zurück: Schreib mit deiner Bestellnummer an hello@umuo.app. Das Geld geht an das ursprüngliche Zahlungsmittel. Nach der Erstattung ist die Lizenz ungültig, und damit aktivierte Macs gelten wieder als nicht aktiviert. Deine übrigen gesetzlichen Rechte bleiben unberührt.',
        },
        {
          heading: 'Daten',
          body: 'Was du übersetzt, läuft nie über unsere Server. Beim Kauf verarbeitet Waffo E-Mail-Adresse, Rechnungs- und Zahlungsdaten nach der eigenen Datenschutzerklärung. Wir speichern die Bestellnummer, eine zufällig erzeugte Käufer-ID, den Lizenzstatus, einen Hash des Schlüssels sowie ID, Name und Aktivierungszeitpunkt jedes aktivierten Geräts. Der Schlüssel selbst wird höchstens 7 Tage vorgehalten, damit du ihn abholen kannst. Beim Aktivieren sendet umuo den Schlüssel, eine zufällige Geräte-ID und den Namen deines Computers an umuo.app; bei späteren Prüfungen den Schlüssel und die Geräte-ID. Unser Server erhält dabei auch deine IP-Adresse, die der kurzzeitigen Begrenzung von Anfragen dient; auch unser Hoster Cloudflare führt Zugriffsprotokolle. Wir verkaufen keine personenbezogenen Daten. Näheres steht in der Datenschutzerklärung.',
        },
        {
          heading: 'Gewährleistung und Haftung',
          body: 'Software und Website werden „wie besehen“ bereitgestellt, ohne ausdrückliche oder stillschweigende Gewährleistung. Für Schäden durch einfache Fahrlässigkeit ist unsere Haftung insgesamt auf den Betrag begrenzt, den du für die umuo-Lizenz gezahlt hast. Diese Grenze gilt nicht bei Vorsatz oder grober Fahrlässigkeit und nicht für Haftung, die gesetzlich nicht beschränkt werden darf.',
        },
        {
          heading: 'Anwendbares Recht, Änderungen und Kontakt',
          body: 'Es gilt japanisches Recht; zwingende Verbraucherschutzvorschriften an deinem Wohnort bleiben wirksam. Bei Änderungen aktualisieren wir diese Seite und das Datum oben. Für abgeschlossene Käufe gelten die Bedingungen zum Kaufzeitpunkt. Fragen? Schreib an hello@umuo.app.',
        },
      ],
    },
    privacy: {
      title: 'Datenschutzerklärung',
      description:
        'Datenschutzerklärung von umuo: welche Daten App und Website verarbeiten, wer sie erhält, wie lange sie bleiben und wie du sie einsehen oder löschen lässt.',
      updated: 'Zuletzt aktualisiert: 2026-12-23',
      sections: [
        {
          heading: 'Geltungsbereich',
          body: 'Diese Erklärung beschreibt, wie die umuo-App für macOS und die Website umuo.app personenbezogene Daten verarbeiten. umuo wird von umuo.app mit Sitz in Japan („wir“) bereitgestellt. Ein Konto brauchst du nicht.',
        },
        {
          heading: 'Die umuo-App',
          body: 'Was du übersetzt, deine Einstellungen und dein Übersetzungsverlauf bleiben auf deinem Mac und werden nicht an uns gesendet. Text in Screenshots wird auf deinem Mac erkannt. Sprachaufnahmen werden auf deinem Mac in Text umgewandelt und direkt danach gelöscht. Der Verlauf wird standardmäßig 90 Tage aufbewahrt; du kannst ihn in umuo löschen, die Dauer ändern oder ihn abschalten. Zu übersetzender Text geht direkt von deinem Mac an den Modellanbieter, den du gewählt hast; dafür gilt dessen Datenschutzerklärung. Läuft das Modell auf deinem Mac, verlässt der Text ihn nicht. API-Schlüssel liegen im Schlüsselbund des Systems und werden nur bei einer Anfrage an den jeweiligen Anbieter gesendet. Auch Lizenzschlüssel, eine zufällige Geräte-ID, der Beginn der Testphase und die Aktivierungsdaten liegen nur im Schlüsselbund des Systems. Die App enthält keine Analyse- oder Telemetriefunktionen.',
        },
        {
          heading: 'Weitere Verbindungen der App',
          body: 'Für die Suche nach Updates und deren Download verbindet sich die App mit GitHub; bei der ersten Spracheingabe lädt sie ein Modell von Hugging Face. Diese Dienste erhalten deine IP-Adresse. Wenn du eine Lizenz aktivierst, sendet die App den Lizenzschlüssel, eine zufällig erzeugte Geräte-ID und den Namen deines Computers an unseren Server; am Namen erkennst du deine Geräte in der Geräteliste. Danach prüft sie die Lizenz alle 24 Stunden und sendet dabei Schlüssel und Geräte-ID; ohne Verbindung kannst du umuo 14 Tage lang weiter nutzen. Auch beim Abmelden eines Geräts werden der Schlüssel und die ID dieses Geräts gesendet. Hast du nie einen Schlüssel eingegeben, baut die App keine Verbindung wegen der Lizenz auf.',
        },
        {
          heading: 'Die Website',
          body: 'Die Website verwendet kein Werbe- oder Analyse-Tracking. Wenn du die Sprache wechselst, setzen wir ein Cookie namens umuo-lang, das ein Jahr gültig ist. Wenn du das Design wechselst, wird deine Wahl im Browser gespeichert. Nach einem Kauf bleibt ein Abholcode vorübergehend im aktuellen Tab gespeichert. Beim Besuch erhält der Server deine IP-Adresse, Browserinformationen und die aufgerufene Adresse. IP-Adressen dienen der kurzzeitigen Begrenzung von Anfragen. Zugriffsprotokolle liegen bei unserem Hoster Cloudflare, höchstens 7 Tage.',
        },
        {
          heading: 'Kauf und Lizenzen',
          body: 'Waffo wickelt die Zahlung ab und erhebt E-Mail-Adresse, Rechnungs- und Zahlungsdaten nach der eigenen Datenschutzerklärung. Um Erstattungen und Fragen zu bearbeiten, können wir Bestell- und Käuferdaten im Waffo-Dashboard sehen, aber nie deine vollständige Kartennummer. Unser Server speichert die Bestellnummer, eine zufällig erzeugte Käufer-ID, den Lizenzstatus, den Zeitpunkt der letzten Änderung und einen Hash des Schlüssels sowie Geräte-ID, Name und Aktivierungszeitpunkt jedes aktivierten Macs, um Lizenzen zu prüfen und die Zahl der Geräte zu begrenzen. Der Schlüssel selbst wird höchstens 7 Tage vorgehalten, nur damit du ihn abholen kannst.',
        },
        {
          heading: 'Weitergabe, Rechtsgrundlage und Speicherdauer',
          body: 'Wir verkaufen keine personenbezogenen Daten. Außer an Cloudflare und Waffo für die genannten Zwecke geben wir Daten nur weiter, wenn das Gesetz es verlangt. Diese Anbieter können Daten außerhalb deines Landes oder deiner Region verarbeiten. Kaufdaten verarbeiten wir, um den Vertrag mit dir zu erfüllen; Protokoll- und Begrenzungsdaten auf Grundlage unseres berechtigten Interesses an der Sicherheit der Website. Lizenz- und Gerätedaten bleiben unbefristet gespeichert, damit du später erneut aktivieren kannst; meldest du ein Gerät ab, wird sein Eintrag gelöscht. E-Mails an uns verwenden wir nur, um dein Anliegen zu bearbeiten.',
        },
        {
          heading: 'Deine Rechte, Änderungen und Kontakt',
          body: 'Du kannst Auskunft, Berichtigung oder Löschung der personenbezogenen Daten verlangen, die wir über dich haben, und der Verarbeitung widersprechen oder sie einschränken lassen. Schreib an hello@umuo.app, bei Käufen mit der Bestellnummer. Ist ein Lizenzeintrag gelöscht, wird der Schlüssel ungültig. Du kannst dich auch bei deiner Datenschutzbehörde beschweren. Ändert sich diese Erklärung, aktualisieren wir diese Seite und das Datum oben.',
        },
      ],
    },
  },
}
