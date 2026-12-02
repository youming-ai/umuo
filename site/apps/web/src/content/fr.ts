import type { SiteContent } from './types'

/**
 * Texte français. Même structure que zh-cn.ts ; les faits viennent de docs/PRD.md (texte, capture
 * d’écran et voix ; gratuit, BYOK uniquement). Rédigé pour des lecteurs francophones, pas traduit mot à mot.
 */
export const fr: SiteContent = {
  seo: {
    title: 'umuo – Traduisez ce que vous voyez, écrivez, dites',
    description:
      'umuo traduit dans n’importe quelle app de votre Mac : ⌃⌃ pour le texte sélectionné, ⌃⌃ sans sélection pour saisir et traduire, ⌥⌥ pour remplacer sur place, ⌥⌘O pour les captures d’écran. Avec votre propre clé API (GPT, Claude, Gemini…) ou un modèle local : gratuit, sans abonnement ni compte. Dictée vocale incluse.',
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
      'Traduisez une sélection ou une capture, remplacez le texte sur place, ou parlez pour saisir une traduction.',
    providers: 'Fournisseurs de modèles pris en charge',
    pauseMotion: 'Mettre en pause les animations',
    resumeMotion: 'Reprendre les animations',
    demo: {
      label: 'Aperçu de la traduction',
      modes: [
        {
          id: 'write',
          hint: 'Appuyez deux fois sur ⌥ sur cette page pour essayer',
          name: 'Remplacement éclair',
          keys: ['⌥', '⌥'],
          before: 'On peut faire la réunion demain à 15 h ?',
          beforeLang: 'fr',
          after: 'Could we do the meeting at 3 p.m. tomorrow?',
          afterLang: 'en',
          note: 'Remplace uniquement dans le même champ ; en cas d’échec ou d’annulation, rien ne change.',
        },
        {
          id: 'read',
          hint: 'Appuyez deux fois sur ⌃ sur cette page pour essayer',
          name: 'Sélection',
          keys: ['⌃', '⌃'],
          before: 'The quick brown fox jumps over the lazy dog.',
          beforeLang: 'en',
          after: 'Le renard brun rapide saute par-dessus le chien paresseux.',
          afterLang: 'fr',
        },
        {
          id: 'ocr',
          hint: 'La traduction de captures se fait sur votre Mac : appuyez sur ⌥⌘O et sélectionnez une zone',
          name: 'Capture d’écran',
          keys: ['⌥', '⌘', 'O'],
          before: '終電は 23:40、2 番線から発車します。',
          beforeLang: 'ja',
          after: 'Le dernier train part du quai 2 à 23 h 40.',
          afterLang: 'fr',
        },
        {
          id: 'speak',
          hint: 'Touchez ⌘ droite, parlez, touchez à nouveau pour traduire ; maintenez Fn pour reformuler dans la même langue',
          name: 'Voix',
          keys: ['⌘ droite'],
          before: 'Euh, en fait, on peut déplacer la réunion à vendredi',
          beforeLang: 'fr',
          after: 'Could we move the meeting to Friday?',
          afterLang: 'en',
          note: 'La voix est transcrite sur votre Mac ; la première utilisation télécharge un modèle vocal d’environ 560 Mo.',
        },
      ],
    },
    platform: {
      offer: 'Gratuit et [open source]. Votre propre clé API ou un modèle local, sans compte.',
      requirement: 'macOS 14 ou plus récent, Apple Silicon (puces M) uniquement',
      actionLabel: 'Télécharger pour macOS',
      statusLabel: 'Préversion',
      note: 'Pas encore notarisée. Si macOS la bloque : Confidentialité et sécurité › « Ouvrir quand même ».',
      afterDownload: {
        title: 'Le téléchargement a commencé. Ensuite :',
        fallback: 'Rien ne se passe ? [Téléchargez-la depuis GitHub Releases]',
        steps: [
          'Ouvrez le fichier téléchargé et glissez umuo dans le dossier Applications.',
          'Si macOS la bloque au premier lancement, ouvrez Réglages Système › Confidentialité et sécurité et cliquez sur « Ouvrir quand même ».',
          'Suivez la configuration pour choisir un fournisseur de modèles et saisir votre clé API. La traduction de sélection nécessite l’autorisation Accessibilité.',
        ],
      },
    },
  },
}
