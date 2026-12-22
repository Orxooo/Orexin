# Historique des versions

[简体中文](zh-Hans.md) · [繁體中文](zh-Hant.md) · [English](../../CHANGELOG.md) · [日本語](ja.md) · **Français** · [Deutsch](de.md) · [Español](es.md)

[Retour au README](../i18n/README.fr.md)

Les paquets d’installation et les instructions de mise à niveau sont disponibles sur la [page des versions](https://github.com/Orxooo/Orexin/releases).

## 1.3.0 · Liquid Glass — 2026-12-22

### Nouveautés

- Choisissez **Apparence → Liquid Glass** pour suivre le mode clair ou sombre du Mac. Orexin utilise le rendu natif de Liquid Glass à partir de macOS 26 et des matériaux translucides sous macOS 15.
- La fenêtre principale et les deux panneaux de la barre des menus adoptent de nouvelles commandes et les icônes Lucide. La barre latérale flotte au-dessus du fond. Les libellés anglais tiennent mieux dans les fenêtres étroites.

### Améliorations

- Le journal prépare les entrées en arrière-plan et réutilise les lignes inchangées. Les alertes se chargent au fil du défilement. Les animations s’arrêtent hors écran ou quand l’app est inactive.
- Le mode IA et les règles partagent la détection des processus. Orexin limite les relevés redondants et les mises à jour de la barre des menus. Seuls les plans modifiés sont enregistrés. La fin des commandes est signalée au CLI et les écritures du journal se terminent avant la fermeture normale.
- La version stable conserve la recherche de mises à jour. Les versions Dev la désactivent sans modifier les préférences de la version stable.

### Corrections

- Une seule fenêtre s’ouvre pour les alertes reçues ensemble. « Tout marquer comme lu » conserve les messages dans le journal.

## 1.2.0 · AI Mode — 2026-12-15

- Dans Modes de travail, sélectionnez le **Mode IA** pour distinguer les agents ouverts de ceux qui semblent travailler. Orexin garde le Mac éveillé pendant le travail de Claude Code, de Codex et d’autres agents. Après environ deux minutes d’inactivité interactive, le mode IA autorise à nouveau la veille, puis la bloque dès la reprise. Les autres tâches peuvent toujours empêcher la veille.
- Les commandes par lots reconnues, dont `claude -p` et `codex exec`, empêchent la veille jusqu’à leur arrêt. Ajoutez des noms de processus ou de scripts pour obtenir le même comportement.
- Une fois le moteur d’arrière-plan enregistré et autorisé, macOS peut le relancer après un plantage. Les réglages précisent les autorisations de localisation et Bluetooth propres au moteur.
- Les règles réagissent aux événements système. Orexin évite de renvoyer les données inchangées, réduit les doublons dans l’historique d’alimentation et supprime les anciens journaux des tâches sorties de l’historique.

## 1.1.2 — 2026-12-03

- Consommation de processeur et de mémoire réduite lorsqu’Orexin reste dans la barre des menus : les fenêtres masquées ne se rafraîchissent plus et la synchronisation ignore l’historique et les messages inchangés.
- L’exécution des commandes et l’interface de contrôle locale n’interrogent plus en boucle et ne bloquent plus de fil d’exécution pendant l’attente.
- Le socket de contrôle local se trouve désormais dans `~/Library/Application Support/Orexin/Control/`, où un autre compte ne peut pas le réserver. Après une mise à jour sur place depuis la 1.1.1, Orexin continue d’utiliser un cœur 1.1.1 encore actif.
- Correction d’une situation de concurrence où le battement de vie et un changement de mode pouvaient modifier en même temps la connexion au service auxiliaire capot fermé.
- Le code source utilise désormais le mode de langage Swift 6 et tous les modules portent le nom Orexin.

## 1.1.1 — 2026-11-16

- Le cœur en arrière-plan gère les modes, sessions, règles automatiques, commandes et plans d’exécution après la fermeture de l’interface.
- Correction d’un problème qui pouvait empêcher la réouverture de l’interface pendant l’exécution du cœur.
- Pendant le travail capot fermé, le cœur vérifie le réglage de prévention de la veille et le réactive s’il est désactivé. Un réglage déjà activé avant le travail reste inchangé tant qu’Orexin ne l’a pas modifié.
- Ajout d’une autorisation automatique facultative par trousseau, désactivée par défaut. Le mot de passe n’est enregistré qu’après authentification et vérification réussies.
- Correction du retour d’état pour la veille immédiate. Un cœur occupé refuse la demande sans arrêter le travail en cours.

## 1.1.0 — 2026-11-04

### Nouveautés

- Deux panneaux de barre des menus sont disponibles : cockpit et bande horizontale. Choisissez-les dans Apparence et parcourez les raccourcis avec les flèches.
- Les thèmes Tron, Zima Blue et Blade Runner 2049 proposent de nouvelles images qui changent aléatoirement, avec une animation propre à chaque scène.

### Améliorations

- Les modes de travail deviennent « Mode éveillé » et « Mode normal ». Réglez l’écran, le capot, l’économiseur et le maintien déverrouillé selon vos besoins. « Session de travail » devient « Configuration de veille active ».
- Les pages des modes, de la configuration, des déclencheurs, de la fin automatique et des préférences ont été réorganisées ; les boutons, interrupteurs et états sont harmonisés.

### Corrections

- Après une session à luminosité minimale, une nouvelle session d’éveil rétablit la luminosité normale.
- Après la restauration de l’écran, la demande de travail utilise la luminosité normale afin que l’ancien réglage ne l’assombrisse pas à nouveau.
- Correction des boutons d’autorisation Wi-Fi et Bluetooth lorsque l’accès a déjà été accordé ou refusé.

## 1.0.5 · Hotfix 4 — 2026-11-02

### Corrections

- Correction de la restauration par clavier lorsque macOS omet le drapeau de verrouillage pour une session console active et connectée.
- Détection d’Échap et des touches de luminosité dans le processus de l’interface, puis transmission au service en arrière-plan. Correction du contrôle des autorisations de surveillance de l’entrée et de la synchronisation des indications ; le travail continue après la restauration.

## 1.0.5 · Hotfix 3 — 2026-10-31

### Nouveautés

- Ajout du rétablissement par Échap ou touches de luminosité, activé par défaut : en mode bureau à luminosité minimale, la luminosité précédente est rétablie sans arrêter le travail. Sélectionner de nouveau la luminosité minimale pour assombrir.

### Améliorations

- Synchronisation de l’état de rétablissement et des indications de permission de surveillance de l’entrée entre le service et l’interface, en conservant le rétablissement au réveil.

## 1.0.5 · Hotfix 2 — 2026-10-28

### Améliorations

- Le maintien du bureau, de l’écran et la prévention de l’économiseur ne demandent aucun mot de passe. Le travail déverrouillé temporaire réutilise une autorisation valide et la vérifie séparément après un changement de processus.
- Les erreurs d’autorisation et de démarrage suivent la langue choisie, y compris les anciennes notifications anglaises conservées, sans modifier l’historique enregistré.

### Corrections

- L’interface redémarre automatiquement le service déconnecté, se reconnecte avec temporisation et rétablit ses demandes de travail toujours valides avec l’approbation système existante. Les commandes et plans ne sont pas rejoués ; les arrêts explicites sont respectés.
- Une coupure temporaire du service capot fermé permet de rétablir le bail d’alimentation existant. Les refus de stratégie et autorisations expirées restent des échecs ; le démarrage à froid rétablit la protection par mot de passe.

## 1.0.5 · Hotfix 1 — 2026-10-28

### Améliorations

- Clarification des messages du mode bureau et d’autorisation. Ajout du libellé HotFix 1 et du classement des correctifs stables pour la recherche de mises à jour.

### Corrections

- Correction des erreurs indiquant à tort que le service auxiliaire n’est pas autorisé. La disponibilité dépend désormais de la connexion signée réelle ; une nouvelle tentative permet de rétablir une connexion défaillante.
- Le verrouillage de l’écran à l’inactivité est suspendu lorsque la mise en veille de l’écran est empêchée. Le maintien du bureau visible et la prévention de l’économiseur d’écran sont prioritaires, sans modifier les règles enregistrées.

## 1.0.5 — 2026-10-27

### Améliorations

- La fermeture du capot ou la sélection explicite de la luminosité minimale réactive l’assombrissement. Les préréglages sont conservés, y compris dans le service autonome en arrière-plan.

### Corrections

- Correction du retour à une luminosité nulle après ouverture du capot, réveil de l’écran ou déverrouillage pendant le travail en arrière-plan. La luminosité précédente est rétablie et les tâches continuent.

## 1.0.4 — 2026-10-26

### Améliorations

- L’autorisation d’accessibilité affiche son état et ouvre les Réglages Système. Le pointeur indique pourquoi son déplacement est en attente ou suspendu.
- Éditeur de règles réorganisé : champs étiquetés, options avancées repliables, actions Enregistrer et Annuler fixes, et moins de bordures et de zones de défilement imbriquées.

### Corrections

- Correction des options de session écrasées par la politique d’écran. Le blocage de l’économiseur peut être désactivé séparément ; son activation sélectionne une politique compatible.

## 1.0.3 — 2026-10-25

### Nouveautés

- Ajout de « Messages et alertes », qui conserve les messages de mise à jour, d’anomalie du service, d’expiration des demandes, d’avertissement de fin de session et de protection thermique.
- Prise en charge des fenêtres d’alerte et des notifications macOS pour les événements importants, sans répéter les rappels ni afficher tardivement des alertes dont la cause a disparu.

### Améliorations

- Recherche de mises à jour après le lancement, puis toutes les 6 heures. Chaque version n’est signalée qu’une fois ; le téléchargement et l’installation restent manuels.
- Mise à jour des instructions d’utilisation et des captures d’écran en chinois et en anglais.

## 1.0.2 — 2026-10-22

### Corrections

- Correction de l’impossibilité de fermer la fenêtre principale et le panneau d’accès rapide, ainsi que de l’indisponibilité du menu « Fermer » et de `⌘W`. La barre des menus et les tâches en arrière-plan restent actives après la fermeture des fenêtres.

## 1.0.1 — 2026-10-18

### Corrections

- Correction du clignotement chaque seconde du panneau de la barre des menus pendant le travail, des images rémanentes du texte et des sauts de mise en page.

## 1.0.0 · Initial Release — 2026-10-18

Première version stable.

### Nouveautés

- Ajout d’un service de tâches indépendant en arrière-plan : les commandes et les plans d’exécution continuent de fonctionner après la fermeture de l’interface.
- Ajout des plans d’exécution JSON, avec dépendances, exécution séquentielle ou parallèle, limite de concurrence, branches en cas d’échec et journaux pour chaque élément.
- Possibilité d’annuler les commandes d’un plan qui n’ont pas encore démarré. Les commandes déjà lancées continuent de s’exécuter, et le redémarrage du service ne relance pas les tâches.

### Améliorations

- Harmonisation des boutons, des sélecteurs et des interrupteurs ; correction de la mise en page des cartes, des filtres et des journaux ; amélioration de l’affichage dans les fenêtres étroites et de l’utilisation au clavier.

### Corrections

- Correction du problème empêchant la CLI intégrée au paquet d’installation de démarrer le service en arrière-plan.

## 0.3.0 Preview 1 — 2026-10-18

Le nom du fichier ZIP d’origine contient `0.3.1`. L’application fournie est la version `0.3.0 Preview.1` (build 38).

### Nouveautés

- Ajout de règles avancées avec conditions imbriquées, priorités, maintien des conditions pendant une durée donnée, délai de réactivation et simulations.
- Ajout de l’analyse de l’alimentation pour consulter les assertions d’alimentation du système, les processus sources identifiables et la chronologie des événements.
- Ajout des profils de travail et de l’importation/exportation JSON, avec aperçu des différences, fusion ou remplacement. Les règles et scripts importés doivent être activés localement.
- La CLI prend en charge les profils de travail, la simulation des règles, les requêtes sur l’alimentation et l’importation/exportation de configurations.

### Améliorations

- Correction de l’alignement et de la mise en page dans les fenêtres étroites sur la page de gestion des tâches, ainsi que des erreurs de compilation avec Xcode 26.3.

## 0.2.0 Preview — 2026-10-14

### Nouveautés

- Ajout de la gestion de tâches en parallèle, avec un code de sortie, des journaux et un état de maintien en éveil propres à chaque tâche.
- Ajout de la CLI intégrée `orexin`, qui permet d’exécuter des commandes, d’enregistrer des tâches externes, d’envoyer des signaux de présence et d’interroger l’état.
- La fin d’une tâche n’affecte pas les autres. Lorsque toutes les tâches ont réussi et qu’aucune autre source ne maintient le Mac éveillé, un compte à rebours de 60 secondes avant la mise en veille peut démarrer.
- Possibilité de libérer le maintien en éveil tâche par tâche ou pour toutes les tâches, sans interrompre les commandes en cours d’exécution.

### Améliorations

- Ajustement de la mise en page des tâches et ajout des textes manquants dans les sept langues.

## 0.1.0 Preview — 2026-10-12

Première version de prévisualisation publique.

### Nouveautés

- Modes de travail en arrière-plan et sur le bureau, sessions programmées ou conditionnelles, réglage de la luminosité et extinction de l’écran.
- Déclenchement automatique, tâches de commande, protection thermique et contre la batterie faible, et historique local d’exécution.
- Panneau dans la barre des menus, trois thèmes, sept langues et sons de clic facultatifs.
- Recherche de mises à jour des versions de prévisualisation.
- Publication sous licence GPL-3.0-only.

### Corrections

- Correction des demandes répétées de mise en veille après la fin d’une session programmée et du décalage horizontal lors du passage entre certaines pages.
