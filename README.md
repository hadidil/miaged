# MIAGED

Application Android réalisée avec Flutter pour le TP2 MIAGE–EMSI. Elle utilise Firebase Authentication, Cloud Firestore et Firebase AI Logic sur le projet `miaged-tp2-d8048`.

## Installation sur Android

L’APK de correction fonctionne à partir d’Android 7.0 (API 24). Connecter un appareil en débogage USB ou lancer un émulateur, puis exécuter la commande suivante depuis le dossier de l’APK.

```powershell
adb install -r app-debug.apk
```

Depuis les sources, utiliser Flutter 3.47.7 avec Dart 3.13.5 et le SDK Android. Exécuter `flutter pub get`, puis `flutter run`. La commande `flutter build apk --debug` crée `build/app/outputs/flutter-apk/app-debug.apk`.

## Comptes de démonstration

Les deux comptes de correction peuvent se connecter et consulter les 12 articles de démonstration.

| Compte | Identifiant (Login) | Mot de passe |
| --- | --- | --- |
| 1 | `miaged-m5-demo-1-a746cc@example.com` | `M5!a9-0CeBF-2jSH10uCAnbhke` |
| 2 | `miaged-m5-demo-2-a746cc@example.com` | `M5!a9-3JVQ2IfwbZBLYqHIgKjv` |

## Fonctionnalités

- **US#1 — Connexion** par adresse e-mail et mot de passe masqué, avec validation des champs et gestion des identifiants refusés.
- **US#2 et US#3 — Catalogue Firestore** et fiche avec photo, titre, catégorie, taille, marque et prix. La fiche permet d’ajouter le vêtement au panier.
- **US#4 — Panier personnel** avec retrait individuel et mise à jour du total.
- **US#5 — Profil** avec identifiant en lecture seule, changement de mot de passe, anniversaire, adresse, code postal numérique et ville. Le bouton de déconnexion renvoie à la connexion.
- **US#6 — Ajout d’un vêtement** depuis le profil. La photo est compressée en JPEG (250 Kio maximum). Firebase AI Logic renseigne la catégorie en lecture seule. Le formulaire permet de relancer la classification et de publier un vêtement avec un prix entier positif.

## Tester la classification sur un autre appareil

Le projet utilise `gemini-3.5-flash-lite` via Gemini Developer API sur le forfait Spark. App Check applique la protection de base pour Firebase AI Logic. La protection contre le rejeu est désactivée pour cet APK de débogage. **Le test de classification Gemini en conditions réelles reste à faire.** [Configuration de Firebase AI Logic](https://firebase.google.com/docs/ai-logic/get-started) · [Configuration d’App Check](https://firebase.google.com/docs/ai-logic/app-check)

1. Se connecter sur l’appareil de correction et lancer `adb logcat -s DebugAppCheckProvider` sur l’ordinateur relié à cet appareil.
2. Sélectionner une photo depuis **Profil → Ajouter un vêtement**. Transmettre en privé au propriétaire le jeton App Check généré par cette installation et affiché dans Logcat.
3. Le propriétaire ajoute ce jeton dans **Firebase Console → App Check → Apps → `com.example.miaged` → Manage debug tokens**. Il peut le révoquer après la correction. [Fournisseur de débogage Android](https://firebase.google.com/docs/app-check/android/debug-provider)
4. Appuyer sur **Relancer la classification**, vérifier la catégorie en lecture seule et compléter le formulaire. Appuyer sur **Valider** puis vérifier que le vêtement apparaît dans **Acheter**.

## Catalogue de démonstration

Pour réimporter les 12 articles, charger `scripts/` dans Google Cloud Shell et lancer la commande suivante depuis son dossier parent. [Google Cloud Shell](https://docs.cloud.google.com/shell/docs/launching-cloud-shell)

```bash
MIAGED_ACCESS_TOKEN="$(gcloud auth print-access-token)" node scripts/seed_catalogue.mjs miaged-tp2-d8048
```

## Crédits des photos du catalogue

Les annonces, marques, tailles et prix sont des données de démonstration. Les photos proviennent d’Unsplash. [Licence Unsplash](https://unsplash.com/license)

| Article | Photo |
| --- | --- |
| T-shirt blanc | [Unsplash](https://unsplash.com/photos/a-plain-white-t-shirt-hangs-on-a-wooden-hanger-8ACmRoleM24) |
| Pull en maille crème | [Unsplash](https://unsplash.com/photos/a-cream-colored-knitted-sweater-hanging-indoors-k8ZHLmyZvvo) |
| Jean droit bleu | [Unsplash](https://unsplash.com/photos/blue-denim-jeans-q55U-6C2C5Y) |
| Veste en jean délavé | [Unsplash](https://unsplash.com/photos/denim-jacket-keffiyeh-and-bag-hanging-on-a-wooden-rack-6TZhwBUgGOw) |
| Robe vert menthe | [Unsplash](https://unsplash.com/photos/a-green-dress-hanging-on-a-clothes-rack-7tDTX5PU5mw) |
| T-shirt noir | [Unsplash](https://unsplash.com/photos/black-crew-neck-t-shirt-on-clothes-hanger-DjCo6_Rr4nE) |
| Chemise blanche | [Unsplash](https://unsplash.com/photos/white-dress-shirt-hanging-on-clothes-hanger-e8sbQNYEwX8) |
| Veste noire | [Unsplash](https://unsplash.com/photos/black-jacket-hanging-on-rope-during-daytime-qq-YDhd3bbg) |
| Manteau camel | [Unsplash](https://unsplash.com/photos/brown-and-white-coat-hanged-on-rack-my5cwTzhmNI) |
| Chemise en coton | [Unsplash](https://unsplash.com/photos/white-button-up-shirt-on-clothes-hanger-hMMXhKSZk7k) |
| Sweat à capuche noir | [Unsplash](https://unsplash.com/photos/a-black-hoodie-hanging-on-a-rack-next-to-a-refrigerator-kHrjpILOLm0) |
| Jean brut | [Unsplash](https://unsplash.com/photos/blue-denim-jeans-on-white-textile-YeGao3uk8kI) |
