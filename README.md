# Essentiel

Application pour les [groupes de partage Essentiel](https://www.saintemadeleinevilleurbanne.fr/groupe-essentiel/).

Cette application est développée et maintenue bénévolement pour la paroisse Sainte Madeleine des Charpennes de Villeurbanne.

<a href='https://play.google.com/store/apps/details?id=lemrapp.essentiel&hl=fr&gl=FR&pcampaignid=pcampaignidMKT-Other-global-all-co-prtnr-py-PartBadge-Mar2515-1'><img alt='Disponible sur Google Play' src='https://play.google.com/intl/en_us/badges/static/images/badges/fr_badge_web_generic.png' style="height: 97px; width:250px;"/></a>

## Aperçu

<img src="deployment/google_play/screenshots/phone/screen-0.png" alt="Preview" style="height: 530px; width:212px;"/>

Cette application est basée sur le kit de développement [Flutter](https://flutter.dev/),
dans le but de faciliter le développement et d'être multi-plateforme.

Les listes de questions et de catégories affichées dans le jeu
proviennent de la feuille de calcul disponible [ici](https://docs.google.com/spreadsheets/d/1cR8lE6eCvDrgUXAVD1bmm36j6v5MtOEurSOAEfrTcCI/edit#gid=0).

## Application Web

L'application est également disponible en version web, accessible directement depuis votre navigateur sans installation :

**Plateformes supportées:**
- **Mobile** : iOS Safari 17.2+, Chrome Mobile, Firefox Mobile
- **Desktop** : Chrome 120+, Firefox 121+, Safari 17.2+, Edge 120+
- **Tablette** : Optimisé pour les tailles d'écran intermédiaires

**Fonctionnalités:**
- ✅ Toutes les fonctionnalités de l'application mobile
- ✅ Responsive design adapté aux mobiles, tablettes et ordinateurs
- ✅ Support des gestes tactiles sur mobile (swipe, tap, pull-to-refresh)
- ✅ Support de la souris et du clavier sur desktop
- ✅ Mode hors ligne avec mise en cache des cartes
- ✅ Installation en tant que PWA (Progressive Web App)

**Déploiement local:**

Pour tester l'application web en local avec le backend API :

```bash
# 1. Démarrer les services backend et frontend avec Docker Compose
docker compose -f compose.yaml -f compose-dev.yaml up --build

# L'application web sera accessible sur http://localhost:8080
```

**Configuration:**
- Frontend : Nginx servant l'application Flutter web compilée
- Backend API : Serveur Go sur port interne, proxyfié par Nginx
- Redis : Cache pour les données Google Sheets

**Pour les développeurs:**
- Guide de test web : [docs/testing-web.md](docs/testing-web.md)
- Documentation backend API : [backend-api/README.md](backend-api/README.md)
- Configuration environnement : Voir `.env.example` pour les variables requises

## Services Backend (Docker Compose)

Le projet inclut désormais une API backend qui sert de proxy sécurisé pour accéder aux données Google Sheets depuis l'application web.

### Démarrer les services avec Docker Compose

```bash
# Copier le fichier de configuration d'environnement
cp .env.example .env

# Éditer .env avec vos identifiants Google Service Account
# - BACKEND_API_IMAGE: Image Docker à utiliser (optionnel, par défaut: ghcr.io/lemra-org/essentiel-backend-api:latest)
# - GOOGLE_SERVICE_ACCOUNT_JSON: JSON complet du compte de service
# - GOOGLE_SPREADSHEET_ID: ID de la feuille de calcul

# Démarrer tous les services (télécharge l'image depuis ghcr.io)
docker-compose up -d

# Voir les logs
docker-compose logs -f backend-api

# Arrêter les services
docker-compose down
```

**Note**: Docker Compose utilise l'image pré-construite depuis GitHub Container Registry (ghcr.io), publiée automatiquement par la CI/CD. Aucune construction locale n'est nécessaire.

L'API backend sera accessible sur http://localhost:8080 avec les endpoints:
- `GET /api/categories` - Liste des catégories
- `GET /api/questions` - Liste des questions
- `GET /healthz` - Vérification de santé

Voir [backend-api/README.md](backend-api/README.md) pour plus de détails sur l'API backend.

## Compiler le projet

- Installer Flutter:
  - soit conformément aux instructions officielles disponibles sur [cette page](https://docs.flutter.dev/get-started/install)
  - soit, si vous utilisez le gestionnaire de versions [`asdf`](https://asdf-vm.com/), à l'aide de cette commande: `asdf install`
- Installer les outils nécessaires pour Flutter (comme le SDK Android)
- Aucun identifiant n'est nécessaire : l'application lit les cartes via l'API backend. Les identifiants Google ne sont utilisés que par le backend (voir [backend-api/README.md](backend-api/README.md)). Par défaut, les environnements `dev` et `prod` appellent `https://jeu.essentiel-app.com` ; en `dev`, pour utiliser un backend local depuis un émulateur Android :
```bash
flutter run --dart-define BACKEND_API_URL=http://10.0.2.2:8080
```
- Connecter un périphérique (virtuel ou physique) à l'ordinateur, puis lancer la commande `flutter run [-t lib/environments/<mon_environnement.dart>]`

```bash
flutter run [-t lib/environments/<mon_environnement.dart>]
```

### APK de la CI

Pour tester une version sur un téléphone, télécharger l'artefact `android-apk-*` du workflow « Build » (PR ou `main`). L'application s'installe à côté de l'application publiée :

| Construit depuis | Nom affiché | Identifiant |
|---|---|---|
| `main` | Essentiel (main) | `lemrapp.essentiel.ci` |
| la PR n° 123 | Essentiel (PR #123) | `lemrapp.essentiel.ci` |

Tous les APK de la CI partagent le même identifiant : en installer un remplace le précédent. Android refuse d'installer un APK dont le code de version est inférieur à celui en place (par exemple une branche en retard sur `main`) : désinstaller alors la version de la CI.

Ces APK sont signés avec `android/ci-release.keystore`, une clé volontairement publique : ne jamais s'en servir pour publier. La clé de production n'est utilisée que par la release.

Si un ancien APK de debug de la CI (identifiant `lemrapp.essentiel`) est encore installé, le désinstaller avant d'installer l'application publiée.

### Compiler avec Docker

Le `Dockerfile` à la racine compile les trois parties du projet, sans SDK installé sur la machine :

```bash
# Application web (cible par défaut)
docker build -t essentiel-frontend .

# API backend
docker build --target backend -t essentiel-backend-api .

# Android : APK et AAB écrits dans ./dist
docker build --platform linux/amd64 --target android --output type=local,dest=dist .
```

Le build Android utilise `lib/environments/prod.dart`
et la clé de debug, publique : ces fichiers servent aux tests, pas à la distribution. L'en-tête du `Dockerfile` explique comment signer avec la clé de release.


## Publier l'application

### Android

Le Play Store Google recommande la publication d'App Bundles pour optimiser le téléchargement des apps par les utilisateurs.
Pour créer un App Bundle, lancer la commande ci-après:

```bash
flutter build appbundle [-t lib/environments/<mon_environnement.dart>]
```

À la fin de cette opération qui ne dure que quelques minutes, un fichier `build/app/outputs/bundle/release/app-release.aab` devrait être créé.
Ce fichier devra ensuite être publié via l'interface Web du Google Play Store.

### iOS

Instructions à venir...

## Licence

    GNU AFFERO GENERAL PUBLIC LICENSE
    Version 3, 19 November 2007
