import type { SiteContent } from './types'

/**
 * Texte français. Même structure que zh-cn.ts ; les faits viennent de docs/PRD.md (texte, capture
 * d’écran et voix ; essai de 7 jours puis US$9, BYOK uniquement). Rédigé pour des lecteurs francophones, pas traduit mot à mot.
 */
export const fr: SiteContent = {
  seo: {
    title: 'umuo – Traduisez ce que vous voyez, écrivez et dites',
    description:
      'umuo traduit dans n’importe quelle app de votre Mac : ⌥D pour la sélection, ⌥A pour saisir et traduire, ⇧⇧ pour remplacer sur place, ⌥S pour les captures. Avec votre clé API (GPT, Claude, Gemini…) ou un modèle local. Essai gratuit de 7 jours, puis US$9 une fois, sans abonnement ni compte. Dictée traduite avec Fn.',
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
    titleCycle: { before: 'Traduisez ce que vous ', words: ['voyez', 'écrivez', 'dites'] },
    pauseTitle: 'Mettre en pause l’animation du titre',
    subtitle:
      'Dans n’importe quelle app, un raccourci remplace votre texte par sa traduction. Sélections, captures et voix aussi.',
    providers: 'Fournisseurs de modèles pris en charge',
    license: {
      opening: 'Ouverture du paiement…',
      unavailable: 'Le paiement est momentanément indisponible. Réessayez plus tard.',
      error: 'Impossible d’ouvrir le paiement. Réessayez.',
      pending: 'Confirmation du paiement, quelques secondes en général…',
      ready: 'Merci pour votre achat ! Voici votre clé de licence :',
      howTo:
        'Collez-la dans umuo, sous Réglages → Licence, pour l’activer. La clé ne s’affiche qu’ici : gardez-la en lieu sûr.',
      keyLabel: 'Clé de licence',
      copy: 'Copier',
      copied: 'Copié',
      failed:
        'Impossible de récupérer la clé. Rechargez la page ; si cela ne suffit pas, envoyez votre numéro de commande à hello@umuo.app.',
    },
    demo: {
      label: 'Aperçu de la traduction',
      modes: [
        {
          id: 'write',
          name: 'Remplacement éclair',
          keys: ['⇧', '⇧'],
          before: 'Je ne prends pas le blâme, mais je veux bien faire la vaisselle.',
          beforeLang: 'fr',
          after: 'I won’t take the blame, but I’ll do the dishes.',
          afterLang: 'en',
        },
        {
          id: 'read',
          name: 'Sélection',
          keys: ['⌥', 'D'],
          before: 'This meeting could’ve been a sandwich.',
          beforeLang: 'en',
          after: 'Cette réunion aurait très bien pu être un sandwich.',
          afterLang: 'fr',
        },
        {
          id: 'ocr',
          name: 'Capture d’écran',
          keys: ['⌥', 'S'],
          before: 'DO NOT FEED THE PRINTER AFTER MIDNIGHT.',
          beforeLang: 'en',
          after: 'Ne pas nourrir l’imprimante après minuit.',
          afterLang: 'fr',
        },
        {
          id: 'speak',
          name: 'Voix',
          keys: ['Fn'],
          before: 'Euh, bon, d’abord un café, ensuite je ferai semblant d’avoir un plan.',
          beforeLang: 'fr',
          after: 'Coffee first. Pretend to have a plan later.',
          afterLang: 'en',
        },
      ],
    },
    platform: {
      offer:
        '7 jours d’essai gratuit, puis US$9 une fois. [Open source], avec votre clé API ou un modèle local',
      requirement: 'macOS 14+, Apple Silicon',
      actionLabel: 'Télécharger pour macOS',
      statusLabel: 'Préversion',
      afterDownload: {
        title: 'Installer et configurer umuo',
        fallback: 'Le téléchargement ne démarre pas ? [Télécharger depuis GitHub Releases]',
        steps: [
          'Ouvrez l’image disque téléchargée, puis faites glisser umuo dans le dossier Applications.',
          'Ajoutez votre clé API ou connectez un modèle local.',
        ],
      },
    },
  },
  pages: {
    pricing: {
      title: 'Tarifs',
      description:
        'Tarifs umuo : 7 jours d’essai gratuit avec toutes les fonctions, puis une licence à US$9 en une fois, sans renouvellement. Jusqu’à 3 Mac, mises à jour à vie, remboursable pendant 14 jours.',
      trial: {
        name: 'Essai',
        amount: 'US$0',
        cadence: '7 jours, toutes les fonctions',
        items: [
          'Traduction de sélection, de saisie, de capture et de voix, et remplacement éclair',
          'Sans inscription ni carte bancaire',
          'Votre propre clé API ou un modèle local',
        ],
      },
      license: {
        name: 'Licence umuo',
        amount: 'US$9',
        cadence: 'Un seul paiement, sans renouvellement',
        items: [
          'Jusqu’à 3 Mac ; dissociez-en un vous-même pour en changer',
          'Mises à jour à vie',
          'Remboursement intégral dans les 14 jours suivant l’achat',
        ],
      },
      buy: 'Acheter une licence',
      note: 'Waffo se charge du paiement et des taxes ; l’usage du modèle se règle à part, auprès de votre fournisseur. Les Mac sur lesquels umuo était installé avant la sortie de la première version payante peuvent continuer à l’utiliser gratuitement. Le code source est public : vous pouvez aussi le compiler vous-même.',
    },
    terms: {
      title: 'Conditions d’utilisation',
      description:
        'Conditions d’utilisation d’umuo : licence du logiciel, essai, achat et activation de la licence, remboursements, données et contact.',
      updated: 'Dernière mise à jour : 2026-12-23',
      sections: [
        {
          heading: 'Qui sommes-nous',
          body: 'umuo est proposé par umuo.app, établi au Japon (« nous »). Ces conditions couvrent l’application macOS umuo, le site umuo.app et l’achat de la licence umuo. En utilisant le service ou en achetant, vous les acceptez.',
        },
        {
          heading: 'Licence du logiciel',
          body: 'Le code source d’umuo est publié sous GPL-3.0. Vos droits d’utiliser, de modifier et de distribuer le logiciel sont ceux de la GPL-3.0 ; vous pouvez aussi le compiler vous-même, et rien ici ne restreint ces droits. En achetant une licence umuo, vous payez l’app que nous signons et faisons notariser par Apple, les mises à jour automatiques et l’assistance.',
        },
        {
          heading: 'Essai et utilisateurs existants',
          body: 'L’app que nous publions s’essaie gratuitement pendant 7 jours, avec toutes les fonctions, sans inscription ni moyen de paiement. L’essai commence au premier lancement. S’il se termine sans qu’une licence soit activée, la traduction de texte, la traduction de captures d’écran et la saisie vocale s’arrêtent ; les réglages, l’historique de traduction et les mises à jour restent accessibles. Les Mac sur lesquels umuo était installé avant la sortie de la première version payante peuvent continuer à l’utiliser gratuitement, sans activation.',
        },
        {
          heading: 'Fournisseurs de modèles',
          body: 'umuo ne fournit ni modèle d’IA ni crédits. Vous configurez votre propre clé API ou un modèle local ; les frais et le traitement des données relèvent de votre contrat avec ce fournisseur. Une traduction par IA peut être erronée : vérifiez-la avant de vous y fier.',
        },
        {
          heading: 'Achat et remise de la licence',
          body: 'La licence umuo coûte US$9, payés en une fois, sans renouvellement automatique, et comprend toutes les mises à jour ultérieures. Les taxes applicables sont calculées au paiement. Waffo traite le paiement ; nous ne voyons jamais votre numéro de carte complet. Dès la confirmation du paiement, la clé de licence s’affiche sur la page ; collez-la dans umuo, sous Réglages → Licence, pour l’activer. Après son premier affichage, la clé ne peut être revue sur cette page que pendant 1 heure. Si vous ne la récupérez pas dans les 7 jours suivant le paiement, elle ne peut plus être affichée. Nous ne conservons qu’une empreinte de la clé et ne pouvons pas retrouver une clé perdue : gardez-la en lieu sûr.',
        },
        {
          heading: 'Activation et appareils',
          body: 'Une licence peut être active sur 3 Mac au maximum en même temps. Pour changer de Mac, dissociez vous-même l’ancien, puis activez le nouveau. Une fois activé, umuo vérifie la licence en ligne toutes les 24 heures ; sans connexion, vous pouvez continuer à l’utiliser pendant 14 jours.',
        },
        {
          heading: 'Remboursements',
          body: 'Dans les 14 jours suivant l’achat, écrivez à hello@umuo.app avec votre numéro de commande pour un remboursement intégral. La somme est rendue sur le moyen de paiement d’origine. Après le remboursement, la licence n’est plus valable et les Mac activés repassent à l’état non activé. Vos autres droits légaux restent intacts.',
        },
        {
          heading: 'Données',
          body: 'Ce que vous traduisez ne passe jamais par nos serveurs. Lors d’un achat, Waffo traite votre e-mail, vos données de facturation et de paiement selon sa propre politique de confidentialité. Nous conservons le numéro de commande, un identifiant d’acheteur aléatoire, l’état de la licence, une empreinte de la clé, ainsi que l’identifiant, le nom et la date d’activation de chaque appareil activé. La clé elle-même est gardée 7 jours au plus pour que vous puissiez la récupérer. Lors de l’activation, umuo envoie à umuo.app la clé, un identifiant d’appareil aléatoire et le nom de votre ordinateur ; les vérifications suivantes envoient la clé et l’identifiant d’appareil. Notre serveur reçoit aussi votre adresse IP, qui sert à limiter brièvement les requêtes, et notre hébergeur Cloudflare tient des journaux d’accès. Nous ne vendons pas de données personnelles. Pour en savoir plus, consultez la politique de confidentialité.',
        },
        {
          heading: 'Garantie et responsabilité',
          body: 'Le logiciel et le site sont fournis « en l’état », sans garantie d’aucune sorte, expresse ou implicite. Pour les dommages causés par notre faute simple, notre responsabilité totale est plafonnée au montant payé pour la licence umuo. Ce plafond ne s’applique ni en cas de faute intentionnelle ou lourde, ni aux responsabilités que la loi interdit de limiter.',
        },
        {
          heading: 'Droit applicable, modifications et contact',
          body: 'Ces conditions sont régies par le droit japonais ; les protections impératives des consommateurs de votre pays restent applicables. En cas de modification, nous mettons à jour cette page et la date ci-dessus. Un achat conclu reste soumis aux conditions en vigueur à sa date. Des questions ? Écrivez à hello@umuo.app.',
        },
      ],
    },
    privacy: {
      title: 'Politique de confidentialité',
      description:
        'Politique de confidentialité d’umuo : données traitées par l’app et le site, destinataires, durée de conservation, accès et suppression.',
      updated: 'Dernière mise à jour : 2026-12-23',
      sections: [
        {
          heading: 'Champ d’application',
          body: 'Cette politique explique comment l’app umuo pour macOS et le site umuo.app traitent les données personnelles. umuo est fourni par umuo.app, basé au Japon (« nous »). Aucun compte n’est nécessaire.',
        },
        {
          heading: 'L’app umuo',
          body: 'Ce que vous traduisez, vos réglages et votre historique de traduction restent sur votre Mac et ne nous sont pas envoyés. Le texte des captures d’écran est reconnu sur votre Mac. Les enregistrements vocaux sont transcrits sur votre Mac, puis supprimés aussitôt. L’historique est conservé 90 jours par défaut ; vous pouvez le supprimer, changer cette durée ou le désactiver dans umuo. Le texte à traduire va directement de votre Mac au fournisseur de modèle que vous avez choisi, selon la politique de confidentialité de ce dernier. Avec un modèle exécuté sur votre Mac, le texte ne le quitte pas. Les clés API sont stockées dans le trousseau du système et envoyées uniquement au fournisseur concerné lors d’une requête. La clé de licence, un identifiant d’appareil aléatoire, la date de début de l’essai et les données d’activation sont eux aussi stockés uniquement dans le trousseau du système. L’app ne contient ni outil d’analyse ni télémétrie.',
        },
        {
          heading: 'Autres connexions de l’app',
          body: 'La recherche et le téléchargement des mises à jour passent par GitHub, et la première saisie vocale télécharge un modèle depuis Hugging Face. Ces services reçoivent votre adresse IP. Lorsque vous activez une licence, l’app envoie à notre serveur la clé de licence, un identifiant d’appareil généré aléatoirement et le nom de votre ordinateur, qui sert à reconnaître vos appareils dans la liste. Elle vérifie ensuite la licence toutes les 24 heures en envoyant la clé et l’identifiant d’appareil ; sans connexion, vous pouvez continuer à l’utiliser pendant 14 jours. Dissocier un appareil envoie aussi la clé et l’identifiant de cet appareil. Si vous n’avez jamais saisi de clé, l’app n’établit aucune connexion liée à la licence.',
        },
        {
          heading: 'Le site',
          body: 'Le site n’utilise aucun suivi publicitaire ou analytique. Si vous changez de langue, nous déposons un cookie nommé umuo-lang, valable un an. Si vous changez de thème, votre choix est enregistré dans votre navigateur. Après un achat, un code de retrait est conservé temporairement dans l’onglet en cours. Lors de votre visite, le serveur reçoit votre adresse IP, des informations sur votre navigateur et l’adresse demandée. Les adresses IP servent à limiter brièvement les requêtes. Les journaux d’accès sont conservés chez notre hébergeur Cloudflare, 7 jours au plus.',
        },
        {
          heading: 'Achats et licences',
          body: 'Waffo traite le paiement et recueille votre e-mail, vos données de facturation et de paiement selon sa propre politique de confidentialité. Pour traiter les remboursements et les questions, nous pouvons voir les commandes et les informations des acheteurs dans notre tableau de bord Waffo, mais jamais votre numéro de carte complet. Notre serveur conserve le numéro de commande, un identifiant d’acheteur aléatoire, l’état de la licence, la date de sa dernière mise à jour et une empreinte de la clé, ainsi que l’identifiant, le nom et la date d’activation de chaque Mac activé, afin de vérifier les licences et de limiter le nombre d’appareils. La clé elle-même est gardée 7 jours au plus, uniquement pour que vous puissiez la récupérer.',
        },
        {
          heading: 'Partage, base légale et conservation',
          body: 'Nous ne vendons pas de données personnelles. En dehors de Cloudflare et de Waffo pour les usages ci-dessus, nous ne communiquons des données que si la loi l’exige. Ces prestataires peuvent traiter des données hors de votre pays ou région. Nous traitons les données d’achat pour exécuter notre contrat avec vous, et les données de journaux et de limitation des requêtes au titre de notre intérêt légitime à sécuriser le site. Les données de licence et d’appareils sont conservées sans limite de durée pour que vous puissiez réactiver plus tard ; dissocier un appareil supprime ses données. Les e-mails que vous nous envoyez servent uniquement à traiter votre demande.',
        },
        {
          heading: 'Vos droits, modifications et contact',
          body: 'Vous pouvez demander à consulter, corriger ou supprimer les données personnelles que nous détenons, vous opposer à leur traitement ou en demander la limitation. Écrivez à hello@umuo.app, avec votre numéro de commande s’il s’agit d’un achat. Une fois les données de licence supprimées, la clé cesse de fonctionner. Vous pouvez aussi saisir l’autorité de protection des données de votre lieu de résidence. Si cette politique change, nous mettons à jour cette page et la date ci-dessus.',
        },
      ],
    },
  },
}
