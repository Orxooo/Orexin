<p align="center">
  <img src="../../Assets/README/cover.png" width="100%" alt="Orexin : une éclipse bleu nuit et des arcs ambrés. Restez éveillé. Reposez-vous à temps.">
</p>

# Orexin

[简体中文](README.zh-Hans.md) · [繁體中文](README.zh-Hant.md) · [English](../../README.md) · [日本語](README.ja.md) · **Français** · [Deutsch](README.de.md) · [Español](README.es.md)

[![Version](https://img.shields.io/github/v/release/Orxooo/Orexin?color=56d7df&label=release)](https://github.com/Orxooo/Orexin/releases/latest)
![macOS 15+](https://img.shields.io/badge/macOS-15%2B-8ba6b8)
[![CI](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml/badge.svg?branch=main)](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml)
[![GPL-3.0-only](https://img.shields.io/badge/license-GPL--3.0--only-b7c8d6)](../../LICENSE)

**Gardez votre Mac éveillé pendant que Claude Code ou Codex travaille, même capot fermé.**

Orexin se loge dans la barre des menus de macOS. Le mode IA suit l’activité de vos agents. Vous pouvez aussi maintenir le Mac éveillé jusqu’à la fin d’une compilation ou d’un téléchargement.

[Télécharger la dernière version](https://github.com/Orxooo/Orexin/releases/latest) · [Historique des versions](../changelogs/fr.md) · [Manuel d’utilisation](https://github.com/Orxooo/Orexin/wiki)

![Orexin 1.3.0 · Liquid Glass](../../Assets/README/orexin-1.3.0-en.png)

## 1.3.0 · Liquid Glass

Choisissez **Apparence → Liquid Glass** pour suivre le mode clair ou sombre du Mac. Orexin utilise le rendu natif de Liquid Glass à partir de macOS 26 et des matériaux translucides sous macOS 15.

Le journal prépare les entrées en arrière-plan et réutilise les lignes inchangées. Les alertes se chargent au fil du défilement. Les animations s’arrêtent hors écran ou quand l’app est inactive.

## Mode IA

1. Dans **Modes de travail**, choisissez **Mode IA**. Orexin affiche les agents détectés et signale ceux qui semblent actifs. Si une session de travail est en cours, terminez-la au préalable.
2. Cliquez sur **Personnaliser** dans la carte pour ajouter des noms de processus ou de scripts sans chemin, par exemple `my-agent, worker.py`. Ces outils et les commandes ponctuelles reconnues comme `codex exec` et `claude -p` maintiennent le Mac éveillé jusqu’à la fin du processus.
3. Passez en **Mode éveillé** pour reprendre la main ou en **Mode normal** pour lever les demandes de maintien en éveil d’Orexin. Si vous fermez l’interface, le service en arrière-plan continue à surveiller les agents.

**Agents intégrés** · Codex · Claude Code · Gemini CLI · Cursor Agent · Copilot CLI · OpenCode · Aider · Amp

Orexin vérifie les processus toutes les cinq secondes environ. Il estime leur activité sur votre Mac à partir des arguments de lancement, de l’utilisation du processeur, des sous-processus et des dates de modification des fichiers de session. Après deux minutes d’inactivité, un agent interactif cesse d’empêcher la mise en veille. La protection reprend dès que l’activité revient. Une longue attente réseau peut sembler inactive. Pour une exécution continue, choisissez le mode éveillé.

Le mode IA respecte les réglages du capot et du verrouillage. Si vous activez **Rester déverrouillé pendant le travail** et enregistrez votre mot de passe, Orexin peut désactiver automatiquement la demande de mot de passe au réveil pendant l’activité détectée.

## Fonctionnalités

- **Commandes manuelles.** Le mode éveillé garde le Mac actif. Réglez l’écran, le capot, l’économiseur et le maintien déverrouillé selon vos besoins. Le mode normal libère le maintien actif d’Orexin.
- **Contrôle de l’écran :** choisissez la luminosité minimale ou normale, le délai du système ou l’extinction immédiate. Après une session à luminosité minimale, une nouvelle session d’éveil rétablit la luminosité normale.
- **Sessions de travail :** mettez fin à une session après une durée donnée, à une heure précise, à la fermeture d’une application ou d’un processus, ou à la fin d’un téléchargement.
- **Commandes et plans d’exécution :** exécutez des commandes en parallèle et consultez leurs codes de sortie et leurs journaux. Définissez en JSON les dépendances, les limites d’exécution simultanée et les branches à suivre en cas d’échec.
- **Règles automatiques et profils :** déclenchez le travail selon l’alimentation, les écrans, les périphériques, les applications, le réseau ou l’heure. Les conditions imbriquées, les simulations et l’importation/exportation de configurations sont pris en charge.
- **Protections et alertes :** activez, si nécessaire, la protection contre la batterie faible et la surchauffe, et consultez les alertes de service, les avertissements de fin de session et les rappels de mise à jour. Les notifications système et les fenêtres d’alerte dans l’application sont prises en charge. Les mises à jour s’installent manuellement.

Quatre thèmes sont disponibles, dont Liquid Glass, Tron, Zima Blue et Blade Runner 2049. L’application est disponible en chinois simplifié, chinois traditionnel, anglais, japonais, français, allemand et espagnol. Consultez la [liste des fonctionnalités](../FEATURES.md) pour en savoir plus.

## Premiers pas

Nécessite un **Mac avec puce Apple Silicon et macOS 15 ou une version ultérieure**.

1. Téléchargez le paquet Apple Silicon (dont le nom se termine par `-arm64.zip`) depuis la [page des versions](https://github.com/Orxooo/Orexin/releases/latest), décompressez-le et déplacez `Orexin.app` dans Applications.
2. Choisissez un mode de travail. Pour travailler capot fermé, autorisez le service auxiliaire dans les préférences et activez **Continuer à fonctionner capot fermé**.
3. Pour recevoir les notifications système, autorisez-les dans **Messages et alertes**, puis envoyez une alerte de test.

Le paquet est **signé avec un certificat Apple Development et n’a pas encore été notarié avec Developer ID**. Si macOS bloque le premier lancement, vérifiez la provenance du téléchargement, puis suivez les indications dans Confidentialité et sécurité. Il n’est pas nécessaire de désactiver SIP ni de désactiver Gatekeeper à l’échelle du système.

Pour vérifier le téléchargement, placez le fichier ZIP et le fichier `SHA256SUMS.txt` de la version dans le même répertoire :

```sh
shasum -a 256 -c SHA256SUMS.txt
```

### Mise à niveau

Attendez la fin des commandes et des plans d’exécution, mettez fin à toutes les demandes de maintien en éveil, puis arrêtez le service de tâches en arrière-plan :

```sh
/Applications/Orexin.app/Contents/Helpers/orexin service-stop
```

Quittez ensuite Orexin, remplacez l’application et relancez-la. Ignorez l’étape `service-stop` si votre ancienne version ne propose pas cette commande. Les préférences, l’historique et les journaux sont conservés ; les anciennes tâches ne sont pas relancées.

### Précautions d’utilisation

- L’option « Rester déverrouillé pendant le travail » nécessite l’authentification du compte. Elle désactive la demande de mot de passe à la sortie de veille pendant la session et rétablit la protection immédiate à la fin du travail. Dans Préférences → Noyau et autorisation, « Mémoriser le mot de passe pour l’autorisation automatique » est désactivé par défaut. Lorsqu’il est activé, Orexin enregistre le mot de passe dans le trousseau macOS local uniquement après authentification et vérification réussies, sans synchronisation iCloud. La désactivation supprime le mot de passe enregistré. Sans mot de passe enregistré, chaque nouvelle session le demande ; un mot de passe enregistré refusé est supprimé et une nouvelle tentative manuelle est proposée. Orexin ne déverrouille pas un Mac déjà verrouillé.
- Une luminosité de 0 % n’équivaut pas à la mise en veille de l’écran. L’extinction de l’écran peut affecter les captures d’écran ou l’automatisation de l’interface qui en dépendent.
- Le retour au mode Normal libère uniquement les demandes de maintien en éveil d’Orexin. D’autres applications peuvent encore empêcher la veille.
- La protection thermique repose sur les niveaux de pression thermique de macOS, pas sur des températures en degrés Celsius. Le refroidissement ne relance pas automatiquement le travail arrêté.
- Si le service auxiliaire se déconnecte et que le travail s’arrête, passez en mode Normal, puis redémarrez le cœur dans Préférences → Noyau et autorisation avant de reprendre.
- Après avoir modifié les notifications des sessions ou des règles, ou autorisé les notifications système pour la première fois, redémarrez le cœur pour appliquer ces réglages.

## Gestion des tâches et CLI

Le noyau en arrière-plan gère les modes de travail manuels, les sessions programmées, les règles automatiques, les commandes et les plans d’exécution. Ils continuent après la fermeture de l’interface. Les raccourcis clavier et la distribution AppleScript restent des points d’entrée de l’interface et nécessitent son processus. Après un redémarrage du noyau, le travail précédent n’est pas relancé ; les tâches inachevées sont signalées comme ayant perdu le contact.

La CLI est intégrée au paquet de l’application et ne nécessite aucune installation supplémentaire :

```sh
orexin=/Applications/Orexin.app/Contents/Helpers/orexin
"$orexin" service-start
"$orexin" run --title Build -- make
"$orexin" list --json
```

Par défaut, la fin d’une commande libère la demande de maintien en éveil de cette tâche. Ajoutez `--after sleep` pour lancer un compte à rebours de 60 secondes avant la mise en veille après une réussite. Toutes les demandes qui se chevauchent doivent réussir, et aucune autre session ni règle ne doit encore demander le maintien en éveil. Libérer une demande ne met pas fin à sa commande.

L’autorisation de l’option « Rester déverrouillé pendant le travail » doit d’abord être accordée dans l’interface ; la CLI n’affiche pas de boîte de dialogue de mot de passe. Consultez le [guide de la CLI](../CLI.md) et le [guide des plans d’exécution](../EXECUTION-PLANS.md) pour les options, l’intégration de tâches externes et le format des plans.

## Compiler à partir des sources

Nécessite **Xcode 26+ et Swift 6**.

```sh
git clone https://github.com/Orxooo/Orexin.git
cd Orexin
swift test --arch arm64 --scratch-path /tmp/orexin-test-build
./scripts/build-app.sh
```

Les compilations locales utilisent le canal Dev par défaut. Pour une version stable, définissez `OREXIN_BUILD_CHANNEL=stable` et indiquez la version publique avec `OREXIN_VERSION`.

L’application est générée dans `/tmp/orexin-dist/Orexin.app` et utilise par défaut une signature ad hoc. Le fonctionnement capot fermé exige que l’application et le service auxiliaire soient signés avec le même certificat de développeur Apple :

```sh
OREXIN_SIGN_IDENTITY='Nom du certificat ou SHA-1' ./scripts/build-app.sh
```

Utilisez `OREXIN_BUILD_DIR` et `OREXIN_OUTPUT_DIR` pour définir les répertoires de compilation et de sortie. La CI est configurée avec Xcode 26.3 sur macOS 15 / 26 ; les résultats sont disponibles dans [Actions](https://github.com/Orxooo/Orexin/actions/workflows/compatibility.yml).

## Documentation et retours

- [Profils de travail](../WORK-CONFIGURATION.md) · [Dictionnaire AppleScript](../../Resources/Orexin.sdef) · [Sécurité](../../SECURITY.md)
- [Signaler un problème](https://github.com/Orxooo/Orexin/issues/new/choose) · [Discussions](https://github.com/Orxooo/Orexin/discussions) · [Signalement privé de vulnérabilités](https://github.com/Orxooo/Orexin/security/advisories/new)
- [Guide de contribution](../../.github/CONTRIBUTING.md) · [Code de conduite](../../.github/CODE_OF_CONDUCT.md)

L’historique et les journaux locaux sont stockés dans `~/Library/Application Support/Orexin/`. Les anciennes données de WakeMac ne sont ni migrées ni supprimées automatiquement. Vérifiez que les journaux ne contiennent pas d’informations privées avant de les partager.

## Licence

[GPL-3.0-only](../../LICENSE) · © 2026 Orxooo. Les licences des ressources tierces sont indiquées dans [NOTICE](../../NOTICE).
