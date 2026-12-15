# Fonctionnalités Avancées sous Flutter

**Date :** 15/12/2026  
**Thèmes abordés :** Micro, Caméra, GPS Location, Maps, Bluetooth (BT), NFC

---

## 🎯 But (Objectif pédagogique)
Être capable d'intégrer des fonctionnalités matérielles et natives avancées dans une application mobile Flutter.

---

## 🛠️ T.A.F. (Travail À Faire)
Conception et réalisation d'une application Flutter regroupant les différents modules matériels selon l'architecture d'interface illustrée ci-dessous.

### 1. Initialisation du projet
Exécuter la commande suivante dans le terminal pour créer le projet :

```bash
flutter create advanced_fun_app --org com.YourName
```

*(Remplacez `YourName` par votre nom ou identifiant d'organisation).*

---

## 📱 Architecture de l'Interface Utilisateur (UI)

L'application doit intégrer deux composants principaux de navigation :

1. **Menu latéral (`Drawer`) :**
   * En-tête contenant un avatar / profil utilisateur.
   * Liste des rubriques de navigation vers chaque fonctionnalité :
     * **Micro** (Enregistrement / reconnaissance audio)
     * **Caméra** (Capture photo / vidéo)
     * **GPS** (Géolocalisation)
     * **Maps** (Affichage cartographique)
     * **BT** (Bluetooth)
     * **NFC** (Communication en champ proche)

2. **Barre de navigation inférieure (`BNB` - BottomNavigationBar) :**
   * Permet un accès rapide aux écrans principaux de l'application en bas de l'écran.

### Schéma récapitulatif de l'écran

```text
+-----------------------------------+
| [≡]  AppBar                       |
+-------------------+---------------+
|   Drawer          |               |
|  +-------------+  |               |
|  |    ( O )    |  |               |
|  |   -------   |  |               |
|  +-------------+  |   Contenu     |
|  - Micro          |   de la       |
|  - Camera         |   page        |
|  - GPS            |   active      |
|  - Maps           |               |
|  - BT             |               |
|  - NFC            |               |
+-------------------+---------------+
| [ --- ]  [ --- ]  [ --- ]  [ --- ]|  <-- BNB (BottomNavigationBar)
+-----------------------------------+
```

---

## 📦 Packages Flutter recommandés pour chaque module

| Fonctionnalité | Packages populaires sur `pub.dev` |
| :--- | :--- |
| **Permissions** | `permission_handler` |
| **Micro** | `record`, `audioplayers`, `speech_to_text` |
| **Caméra** | `camera`, `image_picker` |
| **GPS Location** | `geolocator`, `location` |
| **Maps** | `google_maps_flutter`, `flutter_map` |
| **Bluetooth (BT)** | `flutter_blue_plus` |
| **NFC** | `nfc_manager` |