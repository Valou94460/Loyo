# Loyo

Application iOS gratuite de gestion locative pour propriétaires bailleurs particuliers.
Données sur l'appareil et dans l'iCloud privé de l'utilisateur, sans serveur.

<p align="center">
  <img src="docs/screenshots/accueil.png" width="230">
  <img src="docs/screenshots/biens.png" width="230">
  <img src="docs/screenshots/finances.png" width="230">
</p>

<p align="center"><sub>Maquettes des écrans — voir <a href="docs/screenshots/README.md">tous les aperçus</a>.</sub></p>

## Prérequis

- Mac avec Xcode 26 (SDK iOS 18 minimum)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) : `brew install xcodegen`
- Compte Apple Developer (obligatoire pour CloudKit)

## Démarrer

```bash
cp Config/Local.xcconfig.example Config/Local.xcconfig   # renseigner Team ID et identifiant d'app
xcodegen generate
open Loyo.xcodeproj
```

L'identifiant d'app (`LOYO_BUNDLE_ID`) détermine le conteneur CloudKit `iCloud.<identifiant>`.
Si CloudKit n'est pas disponible (pas de compte iCloud, signature absente), l'app fonctionne en local.

### Données de démo (Debug)

Réglages → Développement → **Mode démo**, ou argument de lancement `-demo` (décoché par défaut dans le schéma).
La démo utilise une base locale séparée, jamais envoyée sur iCloud.

## Tests

- Calculs (`Packages/LoyoCore`, Swift Testing) : `scripts/test-core.sh` — aussi exécutés en CI Linux.
- App (SwiftData, génération des échéances) : `⌘U` dans Xcode.

## Organisation

| Dossier | Contenu |
|---|---|
| `Packages/LoyoCore` | Calculs purs : montants, dates, échéances, prorata, statuts, imputation |
| `Models` | Entités SwiftData (schéma versionné, compatible CloudKit) |
| `Services` | Persistance, génération des échéances, données de démo |
| `Features` | Écrans par onglet |
| `Shared` | Design system (couleurs, cartes, pastilles de statut), composants, formatage |
| `Resources` | Icône, couleurs, String Catalog |
| `docs/PLAN.md` | Plan technique et décisions |
