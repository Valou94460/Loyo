# Loyo — Plan technique

Statut : **validé** (étape 1). Avancement : étape 2 (socle) livrée — voir §8.

---

## Principe n° 1 : la simplicité

L'app s'adresse à des particuliers, pas à des professionnels de l'immobilier. Chaque écran est jugé à cette aune.

- **Une seule action principale par écran**, en gros bouton en bas (« Continuer », « Encaisser », « Envoyer »).
- **Des assistants, pas des formulaires** : une question à la fois, en français courant (« Combien demandez-vous chaque mois ? »), avec une barre de progression et un brouillon enregistré automatiquement (« Plus tard » reprend où l'on s'est arrêté).
- **Rien n'est saisi deux fois** : bailleur, bien, locataire, loyer et DPE sont repris des fiches ; un document se pré-remplit tout seul.
- **On ne montre que ce qui concerne l'utilisateur** : les clauses « le cas échéant » disparaissent quand elles ne s'appliquent pas (colocation si un seul locataire, encadrement du loyer hors zone concernée, inventaire si logement vide…).
- **La loi est vérifiée pour lui** : contrôle en direct (dépôt de garantie, DPE F/G, plafonds d'honoraires…), expliqué en une phrase sous le champ, jamais par un renvoi à un article.
- **Valeurs par défaut sûres** : tout champ a une proposition raisonnable ; les réglages avancés restent repliés.

---

## Feuille de route

| Version | Contenu | Difficulté |
|---|---|---|
| **V1 : lancement** | Biens, locataires, loyers, quittances et reçus, révision IRL, rappels, export | Faible |
| **V2 : gestion complète** | Régularisation des charges, dépenses avec photo des factures, états des lieux avec photos et signature sur l'écran | Moyenne |
| **V3 : argent et fiscalité** | Aide à la déclaration (location nue, puis meublée), simulations de rendement et de revente | Élevée : règles à revoir chaque année |
| **V4 : parité avec Rentila** | Modèles de baux, connexion bancaire, location saisonnière, Android | Très élevée : juriste, prestataire agréé, coûts mensuels |

Conséquences sur ce plan :
- **Le modèle de données reste complet dès la V1** (`LoyoSchemaV1`, 21 entités) : les entités des versions suivantes (états des lieux, régularisations, dépenses…) existent mais ne sont pas encore exposées. Cela évite des migrations CloudKit, où seuls les ajouts sont permis une fois en production.
- **La publicité et l'abonnement « Loyo sans publicité » (19,99 € par an) font partie de la V1** : c'est le modèle de financement de l'app dès sa sortie. Toutes les fonctions restent gratuites ; l'abonnement ne retire que la publicité.
- **En V1, l'onglet Documents** propose quittances, reçus, courrier de révision IRL et relance amiable, et range les documents. L'état des lieux arrive en V2 et la rédaction de baux en V4 (le modèle `docs/modeles/Contrat_de_location_logement_vide.docx` en sera la base, après relecture par un juriste).
- **V4, points d'architecture à trancher le moment venu** : la connexion bancaire passe par un prestataire agréé (DSP2), avec un abonnement et sans doute un serveur, ce qui rompt le principe « aucun serveur » ; Android est incompatible avec SwiftData + CloudKit et demandera une autre synchronisation.

---

## 0. Décisions d'architecture structurantes

| # | Décision | Pourquoi |
|---|----------|----------|
| D1 | **Deux couches** : un Swift Package local `LoyoCore` (Foundation seule, aucun SwiftUI/SwiftData) pour tous les calculs purs, et la cible iOS pour SwiftData, PDF, UI, pub. | Les calculs à enjeu (argent, IRL, fiscalité, plafonnement pub) sont testés isolément, vite, sans simulateur — et même sur un runner Linux en CI. |
| D2 | **Montants en centimes `Int`** (type `Money` dans LoyoCore), jamais de `Double`. Arrondi au centime « demi vers le haut ». Taux en points de base (`375` = 3,75 %), IRL en centièmes (`14577` = 145,77). | Aucune erreur d'arrondi ; types simples, parfaitement supportés par CloudKit. |
| D3 | **Énumérations stockées en `String`** (`kindRaw`) + propriété calculée typée. | Compatibles `#Predicate`, robustes aux ajouts de cas, sans casse CloudKit. |
| D4 | **Règles CloudKit** : toutes les propriétés ont une valeur par défaut ou sont optionnelles, toutes les relations sont optionnelles avec inverse explicite, aucun `.unique`, aucune règle `.deny`. `VersionedSchema` + `SchemaMigrationPlan` dès la v1. | Une fois en production, le schéma CloudKit n'accepte que des ajouts : il faut le figer soigneusement maintenant. |
| D5 ✅ | **Pièces jointes** dans une entité `Attachment` avec `@Attribute(.externalStorage) var data: Data?` (synchronisée par CloudKit sous forme d'asset). Images recompressées (JPEG, 2 000 px max). PDF générés **non stockés** par défaut (régénérables à la demande), sauf documents signés. | Évite de gérer à la main un conteneur iCloud Drive (conflits, téléchargements à la demande) tout en respectant « fichiers synchronisés iCloud ». |
| D6 | **Échéances générées à la volée**, de façon idempotente : à l'ouverture de l'app et en tâche de fond (`BGAppRefreshTask`), jusqu'au mois courant + 1. Clé applicative `periodKey = "2026-12"` par bail ; fusion des doublons après synchronisation (on garde celle qui porte des paiements). | Pas de contrainte `unique` possible avec CloudKit ; deux appareils peuvent générer la même échéance. |
| D7 | **Imputation** : entité de liaison `Allocation` (paiement ↔ échéance ↔ montant). Le statut d'une échéance est **calculé** (à venir / payé / partiel / en retard / impayé), pas stocké. | Un paiement peut solder plusieurs échéances et une échéance recevoir plusieurs paiements ; pas d'état incohérent après sync. |
| D8 | **Lots** : relation réflexive `Property.parent` / `Property.lots` (un bien de type « immeuble » contient des lots, qui sont eux-mêmes des biens). Pas d'entité `Lot` distincte. | Un bail pointe toujours vers un `Property` ; aucune logique dupliquée. |
| D9 | **Paramètres fiscaux versionnés par année** (`Resources/Tax/2025.json`, `2026.json`) : seuils, abattements, numéros de ligne 2044. | Mise à jour annuelle sans toucher au code. |
| D10 | **Widget** : l'app écrit un instantané JSON (montants agrégés, sans noms) dans l'App Group ; le widget le lit. | Le widget n'ouvre pas la base SwiftData/CloudKit (évite accès concurrents et lenteurs). |
| D11 | **Préférences** : `@AppStorage` pour les réglages propres à l'appareil (Face ID, compteurs pub) ; `NSUbiquitousKeyValueStore` pour les préférences à synchroniser (jour d'échéance par défaut, envoi auto des quittances). | Pas de pollution du modèle SwiftData. |
| D12 ✅ | **Projet Xcode généré par XcodeGen** (`project.yml` versionné). | Diffs lisibles, pas de conflits `.pbxproj`, et je peux produire le projet sans Mac. Outil de développement uniquement, pas une dépendance de l'app. |

---

## 1. Arborescence

```
Loyo/
├─ project.yml                    # XcodeGen (D12)
├─ Config/
│  ├─ Debug.xcconfig              # ID AdMob de test
│  ├─ Release.xcconfig            # ID AdMob réels (non versionnés → Secrets.xcconfig ignoré par git)
│  └─ Loyo.entitlements           # iCloud/CloudKit, App Group, Push (requis par CloudKit)
├─ Packages/
│  └─ LoyoCore/                   # D1 — Foundation seule
│     ├─ Sources/LoyoCore/
│     │  ├─ Money/                # Money, arrondis, formatage « 1 234,56 € »
│     │  ├─ Calendar/             # Period, jj/mm/aaaa, jours ouvrés, fin de mois
│     │  ├─ Rent/                 # RentScheduleCalculator, ProrataCalculator, DueStatusResolver, AllocationEngine
│     │  ├─ IRL/                  # IRLRevisionCalculator, DPE freeze rules
│     │  ├─ Charges/              # ChargeSettlementCalculator
│     │  ├─ Tax/                  # Form2044Builder, MicroFoncierComparator, MicroBICComparator, TaxParameters
│     │  ├─ Loan/                 # AmortizationSchedule
│     │  ├─ Yield/                # rendement brut/net, cash-flow
│     │  └─ Ads/                  # AdFrequencyPolicy (plafonnement pur, horloge injectée)
│     └─ Tests/LoyoCoreTests/     # Swift Testing
├─ App/
│  ├─ LoyoApp.swift
│  ├─ AppContainer.swift          # ModelContainer (CloudKit), injection des services
│  └─ RootView.swift              # onboarding / verrou / TabView
├─ Models/                        # SwiftData (§2) + LoyoSchemaV1, migration plan
├─ Services/
│  ├─ PDFService/                 # PDFRenderer commun + un générateur par document
│  ├─ RentScheduler/              # pont SwiftData ↔ LoyoCore, dédoublonnage
│  ├─ IRLService/                 # table embarquée + saisie manuelle
│  ├─ TaxService/
│  ├─ NotificationService/
│  ├─ MailService/                # MFMailCompose + feuille de partage
│  ├─ ScanService/                # VisionKit
│  ├─ AdManager/                  # @Observable singleton, BannerAdView, NativeAdCard, consentement UMP/ATT
│  ├─ StoreService/               # StoreKit 2, abonnement annuel « sans publicité »
│  ├─ SecurityService/            # LocalAuthentication
│  ├─ ExportService/              # JSON, CSV, ZIP
│  └─ DemoData/                   # #if DEBUG
├─ Features/
│  ├─ Dashboard/  Properties/  Tenants/  Leases/  Payments/  Expenses/
│  ├─ Documents/  Inspections/  Inventory/  Taxes/  Settings/  Onboarding/
├─ Shared/
│  ├─ Components/                 # MoneyField, DateField, SignaturePad, AttachmentPicker, EmptyState…
│  ├─ Extensions/
│  └─ Formatters/
├─ Resources/
│  ├─ IRL.json
│  ├─ Tax/2025.json, 2026.json
│  ├─ PDFTemplates/               # textes juridiques (FR), clauses
│  ├─ Localizable.xcstrings
│  ├─ PrivacyInfo.xcprivacy
│  └─ Assets.xcassets
├─ Widget/                        # WidgetKit
├─ Tests/                         # tests de la cible iOS (mapping SwiftData, dédoublonnage, PDF smoke tests)
├─ StoreKit/Loyo.storekit         # configuration StoreKit locale pour tests
└─ docs/  (PLAN.md, privacy-policy.md, app-store.md, app-ads.txt)
```

---

## 2. Modèle de données final (SwiftData, `LoyoSchemaV1`)

Champs communs aux entités principales : `id: UUID`, `createdAt`, `updatedAt`, `isArchived` (archivage plutôt que suppression).
Montants = `Int` centimes. Relations : toutes optionnelles côté Swift ; « → » = to-one, « ⇉ » = to-many. Règle de suppression indiquée entre crochets.

### Acteurs
**Landlord (Bailleur)** — `kindRaw` (particulier/SCI), `displayName`, `companyName?`, `siren?`, `street`, `postalCode`, `city`, `email`, `phone`, `signature: Attachment?`, `logo: Attachment?`
⇉ `properties` [nullify]

**Tenant (Locataire)** — `civilityRaw`, `firstName`, `lastName`, `birthDate?`, `birthPlace?`, `email`, `phone`, `previousAddress`, `notes`
⇉ `leases` (n-n) [nullify] · ⇉ `guarantors` [cascade] · ⇉ `attachments` (pièces du dossier, typées) [cascade]
Complétude du dossier = calculée à partir de la liste des pièces autorisées (décret n° 2015-1437) : identité, domicile, activité, ressources.

**Guarantor (Garant)** — `kindRaw` (personne physique / Visale / organisme), `firstName`, `lastName`, `organizationName?`, `visaleNumber?`, `email`, `phone`, `street`, `postalCode`, `city`
→ `tenant` · → `lease?` · ⇉ `attachments` [cascade]

### Patrimoine
**Property (Bien)** — `name`, `kindRaw` (appartement, maison, parking, local, garage, immeuble), `street`, `postalCode`, `city`, `surface` (m², `Double`), `rooms`, `isFurnished`, `acquisitionDate?`, `acquisitionPrice`, `notaryFees`, `dpeClassRaw?` (A–G), `dpeDate?`, `isRentControlled` (zone d'encadrement), `notes`
→ `owner: Landlord?` · → `parent: Property?` · ⇉ `lots` [nullify] · ⇉ `leases` [cascade] · ⇉ `expenses` [cascade] · ⇉ `loans` [cascade] · ⇉ `documents` [cascade] · ⇉ `interventions` [cascade] · ⇉ `photos` [cascade]

**Loan (Prêt)** — `bankName`, `principal`, `rateBasisPoints`, `durationMonths`, `startDate`, `monthlyPayment` (saisie ou calculée), `insuranceMonthly`, `fees`
→ `property`. Tableau d'amortissement **calculé** par LoyoCore (non stocké) → alimente la ligne 250 de la 2044.

### Location
**Lease (Bail)** — `kindRaw` (vide, meublé, mobilité, étudiant, parking, autre / commercial — suivi des loyers sans modèle de bail PDF), `startDate`, `durationMonths`, `rentAmount` (HC), `chargesAmount`, `chargesModeRaw` (provision/forfait), `depositAmount`, `dueDay` (1–28), `paymentTimingRaw` (à échoir / terme échu), `paymentMethodRaw`, `irlQuarterKey` (« 2025-T2 »), `irlValue`, `revisionMonthDay`, `statusRaw` (actif/préavis/terminé), `noticeDate?`, `endDate?`, `referenceRent?` / `rentSupplement?` (encadrement), `notes`
→ `property` · ⇉ `tenants` (n-n) · ⇉ `guarantors` · ⇉ `dues` [cascade] · ⇉ `revisions` [cascade] · ⇉ `settlements` [cascade] · ⇉ `inspections` [cascade] · ⇉ `inventoryItems` [cascade] · ⇉ `documents` [nullify]

**RentDue (Échéance)** — `periodKey` (« 2026-12 »), `periodStart`, `periodEnd`, `dueDate`, `rentAmount`, `chargesAmount`, `isProrated`, `isDeclaredUnpaid`, `receiptNumber?`
→ `lease` · ⇉ `allocations` [cascade] · ⇉ `reminders` [cascade]
Calculés : `totalDue`, `paidAmount`, `status`.

**Payment (Paiement)** — `amount`, `date`, `methodRaw`, `payerName`, `note`
⇉ `allocations` [cascade]

**Allocation (Imputation)** — `amount` → `payment` · → `due`

**RentRevision (Révision)** — `effectiveDate`, `oldRent`, `newRent`, `oldIRLKey`, `oldIRLValue`, `newIRLKey`, `newIRLValue`, `statusRaw` (proposée/appliquée/abandonnée), `wasFrozenByDPE` → `lease`

**ChargeSettlement (Régularisation)** — `periodStart`, `periodEnd`, `provisionsReceived`, `actualCharges`, `balance` (calculé et figé à la validation), `statusRaw` → `lease` · ⇉ `expenses` (dépenses récupérables prises en compte)

**Reminder (Relance)** — `levelRaw` (amiable/ferme/mise en demeure), `date`, `sentToGuarantor`, `amountClaimed` → `due` (+ possibilité de regrouper plusieurs échéances via `dues` n-n)

### Dépenses & travaux
**Expense (Dépense)** — `label`, `categoryRaw`, `amount`, `date`, `supplier`, `isRecoverable`, `taxYear` (dérivé de la date, modifiable)
→ `property` · → `lease?` · → `receipt: Attachment?` · → `settlement?` · → `intervention?`
Catégories (mappées sur la 2044 via `Tax/AAAA.json`) : frais de gestion / honoraires (l. 221), assurance PNO et loyers impayés (l. 223), travaux de réparation, entretien, amélioration (l. 224), charges récupérables non récupérées au départ du locataire (l. 225), taxe foncière hors TEOM (l. 227), provisions de copropriété (l. 229) et régularisation N-1 (l. 230), intérêts et frais d'emprunt (l. 250), charges récupérables (eau, TEOM, entretien parties communes… non déductibles, utilisées pour la régularisation), dépenses non déductibles (construction, agrandissement, capital). *Numéros de ligne à revérifier chaque année.*

**Intervention (Travaux)** — `title`, `details`, `contractorName`, `contractorPhone`, `estimatedCost`, `actualCost`, `statusRaw` (à faire/en cours/terminé), `date` → `property` · ⇉ `photos` · → `expense?` (créée à la clôture)

### Documents & états des lieux
**Attachment (Pièce jointe)** — `data` (externalStorage), `fileName`, `mimeType`, `kindRaw` (photo, identité, justificatif de revenus, facture, signature, PDF…), `createdAt`. Inverses optionnels vers chaque propriétaire possible.

**Document** — `kindRaw` (bail, quittance, reçu, avis d'échéance, état des lieux, inventaire, diagnostic, assurance, courrier, attestation, autre), `title`, `date`, `expiryDate?`, `isSigned` → `file: Attachment?` · → `property?` · → `tenant?` · → `lease?`

**Inspection (État des lieux)** — `kindRaw` (entrée/sortie), `date`, `generalComment`, `meterReadings` (eau, électricité, gaz — champs dédiés), `keysCount`, `landlordSignature`/`tenantSignature: Attachment?`, `signedAt?` → `lease` · → `entryInspection?` (pour la sortie) · ⇉ `rooms` [cascade]
**InspectionRoom** — `name`, `sortIndex` ⇉ `items` [cascade]
**InspectionItem** — `name`, `conditionRaw` (neuf/bon/usé/mauvais), `comment`, `sortIndex` ⇉ `photos`
(`sortIndex` obligatoire : CloudKit ne préserve pas l'ordre des relations.)

**InventoryItem (Inventaire meublé)** — `roomName`, `label`, `quantity`, `conditionRaw`, `isMandatoryItem`, `sortIndex` → `lease` (ou `property` pour le modèle de base). Liste minimale pré-remplie selon le décret n° 2015-981 du 31 juillet 2015.

**IRLIndex** — `quarterKey`, `year`, `quarter`, `value`, `publishedOn?`, `isUserEntered`. Amorcé depuis `IRL.json`, complété manuellement (dédoublonnage par `quarterKey`).

---

## 3. Écrans

**Barre d'onglets** : Accueil · Biens · Finances · Documents · Réglages

### Premier lancement
1. Onboarding — 3 écrans (gratuit et illimité / vos données restent dans votre iCloud / quittances en un geste). *Aucune pub.*
2. Assistant premier bail — Bailleur → Bien → Locataire → Bail (loyer, charges, jour d'échéance, IRL) → **aperçu de la première quittance PDF** (effet « waouh »). Possibilité de passer.
3. Consentement — formulaire UMP, puis pré-écran explicatif, puis invite ATT.

### Accueil
- Cartes : encaissé / attendu du mois, impayés en cours, cash-flow du mois.
- Alertes (retards, révision à faire, fin de bail, DPE G/F, diagnostic/assurance expirés).
- Prochaines échéances : balayage « Encaissé » (1 geste) ou toucher → feuille de paiement pré-remplie → « Valider » (2 gestes) → proposition d'envoi de la quittance.
- Graphique 12 mois (attendu vs encaissé) ; accès au bilan fiscal de l'année.
- Une carte native « Sponsorisé » au maximum.

### Biens (sélecteur Biens | Locataires)
- Liste des biens (bannière) → **Fiche bien** : infos, DPE, bail en cours, loyers, dépenses, prêts, travaux, documents, rendement brut/net, lots.
- Formulaires : bien, prêt, travaux.
- Liste des locataires (bannière) → **Fiche locataire** : coordonnées, dossier (pièces + complétude, scan), garants, baux, historique de paiements.
- **Bail** : assistant de création (bien, locataires, garants, conditions financières, IRL) → **Fiche bail** : échéances, révisions, régularisations, relances, états des lieux, inventaire, documents, préavis/fin de bail (solde de tout compte, restitution du dépôt).

### Finances (sélecteur Échéances | Paiements | Dépenses | Bilan)
- Échéances par mois, filtres (statut, bien) (bannière) → **détail échéance** : imputations, quittance / reçu partiel, avis d'échéance, relances.
- Feuille de saisie paiement (total/partiel, imputation automatique sur les plus anciennes échéances, modifiable).
- Quittances groupées (période → ZIP).
- Paiements (bannière). Dépenses (bannière) + formulaire + scan du justificatif.
- Bilan : journal recettes/dépenses par bien et par année, 2044 ligne à ligne, comparateur micro-foncier / réel, récapitulatif micro-BIC / LMNP, exports CSV/PDF.
- Révision IRL (depuis la fiche bail ou l'alerte) : calcul, blocage DPE F/G, courrier PDF.
- Régularisation des charges : sélection des dépenses récupérables, solde, décompte PDF.

### Documents (sélecteur **Rédiger** | Mes documents)
**Rédiger** est la rubrique ouverte par défaut : de grandes cartes, une par document (chacune arrive avec la version indiquée), et en tête le brouillon en cours (« Reprendre : bail — T2 Croix-Rousse, étape 4 sur 6 »). *Aucune pub dans toute la rubrique.*
- **Contrat de location** (vide ou meublé) — *V4* — assistant en 6 étapes : 1. Logement (choix du bien, tout est repris de sa fiche) · 2. Locataire(s) et garant · 3. Loyer et charges · 4. Dates et durée · 5. Clauses (les cas « le cas échéant » ne sont posés que s'ils s'appliquent) · 6. Vérification. Contrôles en direct : dépôt de garantie (1 mois vide / 2 mois meublé), DPE G interdit, gel du loyer F/G, encadrement du loyer (loyer de référence demandé seulement dans les communes concernées), plafonds d'honoraires. Résultat : PDF conforme au contrat type (décret 2015-587), notice d'information et annexes jointes automatiquement, puis signature et envoi. Le bail créé alimente directement le suivi des loyers.
- **État des lieux** (entrée ou sortie) — *V2* — pièce par pièce, pièces proposées selon le type de bien ; pour chaque élément, l'état en un toucher (Neuf / Bon / Usé / Mauvais), une photo et un commentaire facultatifs ; relevés des compteurs et remise des clés. L'état des lieux de sortie part de celui d'entrée : seules les différences sont à saisir, et la comparaison est générée. Fonctionne hors ligne.
- **Inventaire du mobilier** (meublé) — *V2* — liste pré-remplie avec les éléments obligatoires du décret 2015-981.
- **Quittance de loyer** et reçu — *V1* — en un geste depuis un paiement, ou ici pour une période choisie.
- **Révision du loyer** — *V1* — calcul IRL fait par l'app, courrier prêt à envoyer.
- **Autres courriers** — relance amiable (*V1*) ; attestation de loyer, restitution du dépôt de garantie, solde de tout compte (*V2*).
- **Fin de chaque assistant** : aperçu du PDF, puis « Envoyer par e-mail » ou « Partager » (*V1*) ; à partir de la V2, coche « Vérifié » et signature au doigt de chaque partie sur l'iPhone (PencilKit). Le document signé est rangé automatiquement dans *Mes documents* et sur la fiche du bail.

**Mes documents** : bibliothèque filtrable (type, bien, locataire, expirant bientôt) (bannière), scanner (VisionKit).

Raccourcis : « Rédiger un document » depuis la fiche d'un bien, d'un locataire ou d'un bail, avec le document déjà pré-rempli.

### Réglages
Profil bailleur(s), signature, logo, jour d'échéance par défaut, envoi auto des quittances, notifications, Face ID / Touch ID, table IRL, export complet (JSON + PDF), suppression de toutes les données, confidentialité et consentement pub (rouvrir UMP), abonnement « Loyo sans publicité » (souscrire, gérer, restaurer), mentions légales, données de démo (Debug).

### Autres surfaces
Écran de verrouillage biométrique (sans pub) · Widget petit (encaissé/attendu) et moyen (+ nombre et montant des impayés).

---

## 4. Publicité — matrice d'emplacement

| Surface | Bannière | Natif | Interstitiel | Récompensée |
|---|---|---|---|---|
| Listes (biens, locataires, échéances, paiements, dépenses, documents) | ✅ | — | — | — |
| Accueil | — | ✅ (1 max) | — | — |
| Après génération/envoi d'un PDF | — | — | ✅ (≥ 5 min d'écart, ≤ 3/jour, jamais au lancement) | — |
| Réglages → « Masquer 24 h » (voir règles ci-dessous) | — | — | — | ✅ |
| Saisie, signature, état des lieux, verrou, onboarding, aperçus PDF | ❌ | ❌ | ❌ | ❌ |

**Deux façons d'être tranquille :**
- **Abonnement « Loyo sans publicité »** — 19,99 € par an, renouvelable automatiquement, résiliable à tout moment depuis les réglages de l'App Store. Il retire toute la publicité sur tous les appareils du même compte Apple (« Restaurer »). Seul moyen de supprimer la publicité durablement.
- **Vidéo récompensée « Masquer 24 h »** — une vidéo regardée en entier = 24 h sans bannière, sans carte sponsorisée ni interstitiel. Pour qu'elle rapporte plus qu'elle ne coûte et ne remplace pas l'abonnement : non cumulable (pas de 48 h avec deux vidéos), une fois par jour au maximum, proposée seulement depuis les Réglages ou quand les 24 h se terminent, jamais au lancement ; chaque proposition rappelle l'abonnement à côté. Si l'annonceur ne fournit pas de vidéo, rien n'est accordé.

`AdFrequencyPolicy` (LoyoCore, horloge injectée, testé) décide ; `AdManager` exécute. Aucune donnée métier n'atteint le SDK (pas de ciblage par mots-clés, pas de `contentURL`).

---

## 5. Points juridiques et fiscaux intégrés (à revérifier avant publication)

- **Quittance** (art. 21 loi 89) : gratuite, détaille loyer et charges ; paiement partiel → **reçu**, pas de quittance.
- **Révision IRL** : nécessite une clause au bail ; **non rétroactive** — si le bailleur ne la demande pas dans l'année suivant la date de révision, il y renonce pour cette année. Le rappel et le courrier en tiennent compte.
- **DPE** : gel des loyers des logements F et G (révision, relocation, renouvellement) ; logements G interdits à la location depuis le 1ᵉʳ janvier 2025 (nouveaux baux et renouvellements), F à partir de 2028 → alerte bloquante.
- **Dépôt de garantie** : 1 mois HC (vide), 2 mois (meublé), interdit en bail mobilité ; restitution sous 1 ou 2 mois, majoration de 10 % du loyer mensuel par mois de retard → contrôles dans le formulaire de bail et dans le solde de tout compte.
- **Encadrement des loyers** : champs loyer de référence / complément de loyer, saisis manuellement (pas de base embarquée en V1).
- **Micro-foncier** : recettes ≤ 15 000 €, abattement 30 %. **Réel** : déficit foncier imputable sur le revenu global dans la limite de 10 700 € (hors intérêts d'emprunt).
- **Meublé** : micro-BIC location meublée longue durée (abattement et seuil selon l'année) ; LMNP réel : récapitulatif uniquement, mention de la réintégration des amortissements dans la plus-value.
- Mentions systématiques : « ne remplace pas un conseil juridique / fiscal ».

---

## 6. Contraintes et risques identifiés

1. **Compilation iOS** : cet environnement de travail est sous Linux, sans Xcode. Le code iOS sera compilé et testé sur ton Mac (ou en CI macOS). `LoyoCore` pourrait être testé ici si l'accès au serveur de téléchargement Swift est autorisé dans l'environnement.
2. **CloudKit** : nécessite un compte Apple Developer payant, un conteneur `iCloud.<bundle-id>` et le déploiement du schéma en production avant publication. Résolution de conflits « dernier écrit gagne » → D6/D7 limitent les effets.
3. **AdMob** : nécessite un compte AdMob, les ID d'app et de blocs, et un site web pour `app-ads.txt` (une page GitHub Pages suffit).
4. **iOS 18 minimum** (validé) : SwiftData nettement plus fiable qu'en iOS 17.
5. **Modèles juridiques** : je rédige des modèles fidèles au décret n° 2015-587, mais une relecture par un professionnel avant publication reste recommandée.

---

## 7. Décisions validées

| Sujet | Décision |
|---|---|
| Build | XcodeGen (`project.yml`), compilation sur Mac avec Xcode 26 |
| Nom | Loyo |
| iOS minimum | 18 |
| Onglet financier | « Finances » : Échéances, Paiements, Dépenses, Bilan |
| Bail commercial | Suivi des loyers uniquement, pas de modèle PDF |
| Pièces jointes | SwiftData `externalStorage`, synchronisé par CloudKit |
| Sans publicité ✅ | Abonnement annuel renouvelable `fr.loyo.noads.yearly` à 19,99 € par an (remplace l'achat unique à 6,99 €) |
| Direction artistique ✅ | Épurée : fond gris très clair (noir en mode sombre), cartes blanches à fin liseré, un seul bleu d'accent (`#2563EB`), couleurs vives réservées aux statuts, police système, aucun dégradé ni texture |
| Feuille de route ✅ | V1 lancement · V2 gestion complète · V3 argent et fiscalité · V4 parité avec Rentila (voir « Feuille de route ») |
| Publicité ✅ | Dès la V1, avec l'abonnement « Loyo sans publicité » |
| Simplicité | Principe n° 1 : assistants en une question à la fois, pré-remplissage depuis les fiches, contrôles juridiques automatiques |
| Rédaction de documents | Rubrique « Rédiger » dans l'onglet Documents : contrat de location (vide / meublé), état des lieux, inventaire, quittance, révision, courriers — PDF, signature sur l'iPhone, envoi |
| Identifiant d'app | Provisoire `fr.loyo.app`, à remplacer dans `Config/Local.xcconfig` |

## 8. Avancement

**V1 : lancement**
- [x] 1. Plan
- [x] 2. Socle : projet XcodeGen, SwiftData + CloudKit (schéma v1 complet, 21 entités), onglets, design system, données de démo, tableau de bord en lecture
- [ ] 3. Biens, locataires, baux (saisie, modification, archivage, fiches détaillées)
- [ ] 4. Loyers et paiements, quittances et reçus PDF, envoi par e-mail
- [ ] 5. Révision IRL (calcul, blocage DPE F/G, courrier) et rappels (notifications d'échéance et de retard, relance amiable)
- [ ] 6. Export : CSV et PDF des loyers, sauvegarde complète (JSON + PDF)
- [ ] 7. Publicité, vidéo récompensée « Masquer 24 h » et abonnement « Loyo sans publicité »
- [ ] 8. Finitions de lancement : Face ID, accessibilité, Privacy Manifest, politique de confidentialité, fiche App Store

**V2 : gestion complète**
- [ ] Dépenses avec photo des factures (scanner), prêts et travaux, cash-flow sur l'accueil
- [ ] Régularisation annuelle des charges et décompte PDF
- [ ] États des lieux d'entrée et de sortie avec photos, comparaison, inventaire du mobilier, signature sur l'écran
- [ ] Bibliothèque de documents, courriers (attestation, dépôt de garantie, solde de tout compte), widget

**V3 : argent et fiscalité**
- [ ] Aide à la déclaration 2044 (location nue), puis récapitulatif micro-BIC / LMNP (meublé), paramètres fiscaux par année
- [ ] Simulations de rendement et de revente

**V4 : parité avec Rentila**
- [ ] Modèles de baux relus par un juriste (assistant de rédaction et signature)
- [ ] Connexion bancaire (prestataire agréé)
- [ ] Location saisonnière
- [ ] Android
