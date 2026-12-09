import type { SiteContent } from './types'

/**
 * Texte français. Même structure que zh-cn.ts ; les faits viennent de docs/PRD.md (texte, capture
 * d’écran et voix ; gratuit, BYOK uniquement). Rédigé pour des lecteurs francophones, pas traduit mot à mot.
 */
export const fr: SiteContent = {
  seo: {
    title: 'umuo – Traduisez ce que vous voyez, écrivez et dites',
    description:
      'umuo traduit dans n’importe quelle app de votre Mac : ⌥D pour le texte sélectionné, ⌥A pour saisir et traduire, ⇧⇧ pour remplacer sur place, ⌥S pour les captures d’écran. Avec votre propre clé API (GPT, Claude, Gemini…) ou un modèle local : gratuit, sans abonnement ni compte. Dictée traduite en maintenant Fn.',
    ogLocale: 'fr_FR',
  },
  nav: {
    languageLabel: 'Langue',
    skipToContent: 'Aller au contenu principal',
    themeLabel: 'Thème',
    themeToLight: 'Passer au thème clair',
    themeToDark: 'Passer au thème sombre',
  },
  hero: {
    shortcutBadge: 'Tout au clavier',
    title: {
      before: 'Traduisez ce que vous ',
      words: ['voyez', 'écrivez', 'dites'],
      label: 'Traduisez ce que vous voyez, écrivez et dites',
    },
    subtitle:
      'Remplacez votre texte par sa traduction ou dictez votre message. Traduisez aussi vos sélections et captures d’écran.',
    providers: 'Fournisseurs de modèles pris en charge',
    pauseMotion: 'Mettre en pause les animations',
    resumeMotion: 'Reprendre les animations',
    demo: {
      label: 'Aperçu de la traduction',
      modes: [
        {
          id: 'write',
          hint: 'Appuyez deux fois sur ⇧ pour revoir le remplacement du texte par sa traduction.',
          name: 'Remplacement éclair',
          keys: ['⇧', '⇧'],
          before: 'On peut faire la réunion demain à 15 h ?',
          beforeLang: 'fr',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'La traduction remplace le texte dans le champ d’origine. Si vous changez de champ ou annulez, le texte d’origine est conservé.',
        },
        {
          id: 'read',
          hint: 'Appuyez sur ⌥D pour revoir la traduction du texte sélectionné.',
          name: 'Sélection',
          keys: ['⌥', 'D'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'Le renard brun rapide saute par-dessus le chien paresseux.',
          afterLang: 'fr',
        },
        {
          id: 'ocr',
          hint: 'Sur votre Mac, appuyez sur ⌥S et délimitez la zone à traduire.',
          name: 'Capture d’écran',
          keys: ['⌥', 'S'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'Le dernier train part du quai 2 à 23 h 40.',
          afterLang: 'fr',
        },
        {
          id: 'speak',
          hint: 'Maintenez la touche Fn enfoncée et parlez. Relâchez-la pour insérer la traduction.',
          name: 'Voix',
          keys: ['Fn'],
          before: 'Euh, en fait, on peut déplacer la réunion à vendredi',
          beforeLang: 'fr',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'Votre Mac transcrit la voix. À la première utilisation, un modèle vocal est téléchargé.',
        },
      ],
    },
    platform: {
      offer:
        'Gratuit et [open source]. Utilisez votre clé API ou un modèle local, sans créer de compte.',
      requirement: 'macOS 14 ou plus récent, Apple Silicon (puces M) uniquement',
      actionLabel: 'Télécharger pour macOS',
      statusLabel: 'Préversion',
      note: 'Pas encore notarisée. Si macOS la bloque : Confidentialité et sécurité › « Ouvrir quand même ».',
      afterDownload: {
        title: 'Installer et configurer umuo',
        fallback: 'Le téléchargement ne démarre pas ? [Télécharger depuis GitHub Releases]',
        steps: [
          'Ouvrez l’image disque téléchargée, puis faites glisser umuo dans le dossier Applications.',
          'Si macOS la bloque au premier lancement, ouvrez Réglages Système › Confidentialité et sécurité et cliquez sur « Ouvrir quand même ».',
          'Ajoutez votre clé API ou connectez un modèle local. Pour traduire une sélection, autorisez umuo dans Accessibilité.',
        ],
      },
    },
  },
}
