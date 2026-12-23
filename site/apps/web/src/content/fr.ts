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
    title: 'Traduisez ce que vous voyez, écrivez et dites',
    subtitle:
      'Remplacez votre texte par sa traduction ou dictez votre message. Traduisez aussi vos sélections et captures d’écran.',
    providers: 'Fournisseurs de modèles pris en charge',
    support: {
      offer:
        'Toutes les fonctions sont gratuites et débloquées. Si umuo vous plaît, vous pouvez [le soutenir] (9 US$, une fois) et obtenir un badge Soutien dans les réglages.',
      opening: 'Ouverture du paiement…',
      unavailable: 'Le paiement n’est pas encore ouvert. Revenez plus tard.',
      error: 'Impossible d’ouvrir le paiement. Réessayez.',
      pending: 'Confirmation du paiement, quelques secondes en général…',
      ready: 'Merci ! Voici votre clé de soutien :',
      howTo:
        'Collez-la dans umuo, sous Réglages → À propos → Soutenir umuo. La clé ne s’affiche qu’ici : gardez-la en lieu sûr.',
      keyLabel: 'Clé de soutien',
      copy: 'Copier',
      copied: 'Copié',
      failed:
        'Impossible de récupérer la clé. Rechargez la page ou consultez l’e-mail de confirmation du paiement.',
    },
    demo: {
      label: 'Aperçu de la traduction',
      modes: [
        {
          id: 'write',
          hint: 'Appuyez deux fois sur ⇧ pour revoir le remplacement du texte par sa traduction.',
          name: 'Remplacement éclair',
          keys: ['⇧', '⇧'],
          before: 'Je ne prends pas le blâme, mais je veux bien faire la vaisselle.',
          beforeLang: 'fr',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
          note: 'La traduction remplace le texte dans le champ d’origine. Si vous changez de champ ou annulez, le texte d’origine est conservé.',
        },
        {
          id: 'read',
          hint: 'Appuyez sur ⌥D pour revoir la traduction du texte sélectionné.',
          name: 'Sélection',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Cette réunion aurait très bien pu être un sandwich.',
          afterLang: 'fr',
        },
        {
          id: 'ocr',
          hint: 'Sur votre Mac, appuyez sur ⌥S et délimitez la zone à traduire.',
          name: 'Capture d’écran',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'Ne pas nourrir l’imprimante après minuit.',
          afterLang: 'fr',
        },
        {
          id: 'speak',
          hint: 'Maintenez la touche Fn enfoncée et parlez. Relâchez-la pour insérer la traduction.',
          name: 'Voix',
          keys: ['Fn'],
          before: 'Euh, bon, d’abord un café, ensuite je ferai semblant d’avoir un plan.',
          beforeLang: 'fr',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
          note: 'Votre Mac transcrit la voix. À la première utilisation, un modèle vocal est téléchargé.',
        },
      ],
    },
    platform: {
      offer:
        'Gratuit et [open source], sans compte. Clé API ou modèle local : requêtes directes vers votre fournisseur, clé gardée dans le Trousseau.',
      requirement: 'macOS 14+, Apple Silicon (puces M) uniquement, notarié par Apple',
      actionLabel: 'Télécharger pour macOS',
      statusLabel: 'Préversion',
      copyLinkLabel: 'Copier le lien pour Mac',
      copyLinkCopied: 'Lien copié',
      afterDownload: {
        title: 'Installer et configurer umuo',
        fallback: 'Le téléchargement ne démarre pas ? [Télécharger depuis GitHub Releases]',
        steps: [
          'Ouvrez l’image disque téléchargée, puis faites glisser umuo dans le dossier Applications.',
          'Ajoutez votre clé API ou connectez un modèle local. Pour traduire une sélection, autorisez umuo dans Accessibilité.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Tarifs',
      description:
        'Tarifs umuo : toutes les fonctions sont gratuites. La licence de soutien, facultative, coûte US$9 en une fois, sans renouvellement, via Waffo, remboursable 14 jours.',
      lead: 'Toutes les fonctions d’umuo sont gratuites. Pour soutenir son développement, vous pouvez acheter une licence de soutien : un seul paiement, sans renouvellement.',
      free: {
        name: 'umuo',
        amount: 'US$0',
        cadence: 'Gratuit, toutes les fonctions',
        items: [
          'Traduction de sélection, de saisie, de capture et de voix, et remplacement éclair',
          'Votre propre clé API ou un modèle local',
          'Les mises à jour à venir',
          'L’usage du modèle se règle directement auprès du fournisseur',
        ],
      },
      supporter: {
        name: 'Licence de soutien',
        amount: 'US$9',
        cadence: 'Un seul paiement, sans renouvellement',
        items: [
          'Une clé de licence, affichée sur la page dès le paiement',
          'Un remerciement dans les réglages d’umuo après activation',
          'Un soutien au développement d’umuo',
          'Aucune fonction supplémentaire : elles sont déjà toutes gratuites',
        ],
      },
      buy: 'Acheter une licence de soutien',
      note: 'Le paiement est traité par Waffo. Les taxes sont calculées au paiement selon votre région. Remboursement intégral sous 14 jours.',
    },
    terms: {
      title: 'Conditions d’utilisation',
      description:
        'Conditions d’utilisation d’umuo : licence du logiciel, achat et remise de la licence de soutien, remboursements, données et contact.',
      updated: 'Dernière mise à jour : 2026-12-22',
      sections: [
        {
          heading: 'Qui sommes-nous',
          body: 'umuo est proposé par umuo.app, établi au Japon (« nous »). Ces conditions couvrent l’application macOS umuo, le site umuo.app et l’achat de la licence de soutien. En utilisant le service ou en achetant, vous les acceptez.',
        },
        {
          heading: 'Licence du logiciel',
          body: 'umuo est gratuit et son code source est publié sous GPL-3.0. Vos droits d’utiliser, de modifier et de distribuer le logiciel sont ceux de la GPL-3.0 ; rien ici ne les restreint.',
        },
        {
          heading: 'Fournisseurs de modèles',
          body: 'umuo ne fournit ni modèle d’IA ni crédits. Vous configurez votre propre clé API ou un modèle local ; les frais et le traitement des données relèvent de votre contrat avec ce fournisseur. Une traduction par IA peut être erronée : vérifiez-la avant de vous y fier.',
        },
        {
          heading: 'Achat et remise de la licence de soutien',
          body: 'La licence de soutien est un achat facultatif de US$9, payé une fois, sans renouvellement automatique. Les taxes applicables sont calculées au paiement. Waffo traite le paiement ; nous ne voyons jamais votre numéro de carte complet. Dès la confirmation du paiement, la clé s’affiche sur la page ; collez-la dans les réglages d’umuo pour l’activer. La licence affiche une mention de soutien et ne débloque aucune fonction. Après son premier affichage, la clé ne peut être revue sur cette page que pendant 1 heure. Si vous ne la récupérez pas dans les 7 jours suivant le paiement, elle ne peut plus être affichée. Nous ne conservons qu’une empreinte de la clé et ne pouvons pas retrouver une clé perdue : gardez-la en lieu sûr.',
        },
        {
          heading: 'Remboursements',
          body: 'Dans les 14 jours suivant l’achat, écrivez à hello@umuo.app avec votre numéro de commande pour un remboursement intégral. La somme est rendue sur le moyen de paiement d’origine et la clé ne peut plus servir à de nouvelles activations. Vos autres droits légaux restent intacts.',
        },
        {
          heading: 'Données',
          body: 'Ce que vous traduisez ne passe jamais par nos serveurs. Lors d’un achat, Waffo traite votre e-mail, vos données de facturation et de paiement selon sa propre politique de confidentialité. Nous conservons le numéro de commande, un identifiant d’acheteur aléatoire, l’état de la licence et une empreinte de la clé. La clé elle-même est gardée 7 jours au plus pour que vous puissiez la récupérer. Lors de l’activation, umuo envoie la clé à umuo.app pour la vérifier, et notre serveur reçoit aussi votre adresse IP. Les adresses IP servent à limiter brièvement les requêtes, et notre hébergeur Cloudflare tient aussi des journaux d’accès. Nous ne vendons pas de données personnelles.',
        },
        {
          heading: 'Garantie et responsabilité',
          body: 'Le logiciel et le site sont fournis « en l’état », sans garantie d’aucune sorte, expresse ou implicite. Pour les dommages causés par notre faute simple, notre responsabilité totale est plafonnée au montant payé pour la licence de soutien. Ce plafond ne s’applique ni en cas de faute intentionnelle ou lourde, ni aux responsabilités que la loi interdit de limiter.',
        },
        {
          heading: 'Droit applicable, modifications et contact',
          body: 'Ces conditions sont régies par le droit japonais ; les protections impératives des consommateurs de votre pays restent applicables. En cas de modification, nous mettons à jour cette page et la date ci-dessus. Un achat conclu reste soumis aux conditions en vigueur à sa date. Des questions ? Écrivez à hello@umuo.app.',
        },
      ],
    },
  },
}
