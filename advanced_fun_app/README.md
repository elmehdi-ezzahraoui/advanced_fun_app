# advanced_fun_app

Application Flutter réalisée dans le cadre du TP **Fonctionnalités Avancées sous Flutter** : intégration du **Microphone**, de la **Caméra**, du **GPS**, des **Cartes (Maps)**, du **Bluetooth Low Energy (BT)** et du **NFC**, avec une navigation combinant un **Drawer** (6 fonctionnalités + accueil) et une **BottomNavigationBar** à 4 onglets.

---

## Arborescence du projet

```text
advanced_fun_app/
├── pubspec.yaml
├── android/app/
│   ├── build.gradle.kts
│   └── src/main/AndroidManifest.xml
├── ios/Runner/Info.plist
├── lib/
│   ├── main.dart
│   ├── models/app_feature.dart
│   ├── widgets/
│   │   ├── app_drawer.dart
│   │   └── feature_shared_widgets.dart
│   └── screens/
│       ├── home_screen.dart
│       ├── micro_screen.dart
│       ├── camera_screen.dart
│       ├── gps_screen.dart
│       ├── maps_screen.dart
│       ├── bt_screen.dart
│       └── nfc_screen.dart
└── test/widget_test.dart
```

---

## Guide fichier par fichier : ce qu'il faut comprendre

### 1. Configuration et permissions

#### `pubspec.yaml`
- **Rôle** : déclare l'identité du projet, la version du SDK Dart (`^3.13.4`) et les dépendances externes.
- **Packages clés à retenir** :
  - `permission_handler` : gestion unifiée des permissions Android/iOS au runtime.
  - `record` + `audioplayers` + `path_provider` : enregistrement audio depuis le micro, lecture du fichier et accès au dossier temporaire.
  - `camera` : aperçu caméra en direct et capture photo.
  - `geolocator` : accès aux coordonnées GPS (ponctuel et flux continu).
  - `flutter_map` + `latlong2` : carte interactive OpenStreetMap sans clé API payante.
  - `flutter_blue_plus` : scan et connexion aux périphériques Bluetooth Low Energy (BLE).
  - `nfc_manager` : détection de disponibilité et lecture de tags NFC / NDEF.

#### `android/app/src/main/AndroidManifest.xml`
- **Rôle** : déclare au système Android toutes les permissions dont l'application peut avoir besoin avant même l'exécution.
- **Éléments à comprendre** :
  - `<uses-permission>` pour `INTERNET`, `RECORD_AUDIO`, `CAMERA`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `NFC` et Bluetooth (`BLUETOOTH`, `BLUETOOTH_ADMIN` limités à Android 11 via `android:maxSdkVersion="30"`, et `BLUETOOTH_SCAN` / `BLUETOOTH_CONNECT` pour Android 12+).
  - `android:usesPermissionFlags="neverForLocation"` sur `BLUETOOTH_SCAN` indique qu'on scanne le BLE sans déduire la position géographique via le Bluetooth.
  - `<uses-feature ... android:required="false" />` permet d'installer l'application même si l'appareil (ou l'émulateur) ne possède pas un capteur précis (ex. NFC ou BLE).

#### `android/app/build.gradle.kts`
- **Rôle** : configuration de compilation Android (Gradle Kotlin DSL).
- **Éléments à comprendre** :
  - `namespace` et `applicationId` valent `"com.mehdi.advanced_fun_app"` (générés par `--org com.mehdi`).
  - `minSdk = 24` (Android 7.0) : nécessaire pour compatibilité avec les plugins natifs récents (`camera`, `record`, `flutter_blue_plus`, `nfc_manager`).

#### `ios/Runner/Info.plist`
- **Rôle** : configuration iOS.
- **Éléments à comprendre** : Apple exige une chaîne explicative (`*UsageDescription`) pour chaque matériel sensible (`NSMicrophoneUsageDescription`, `NSCameraUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSBluetoothAlwaysUsageDescription`, `NFCReaderUsageDescription`), sinon iOS bloque ou ferme l'application à l'accès au capteur.

---

### 2. Noyau applicatif et navigation

#### `lib/main.dart`
- **Rôle** : point d'entrée (`main()`) et coquille de navigation principale (`MainShell`).
- **Éléments à comprendre** :
  - `AdvancedFunApp` configure `MaterialApp` avec Material 3 (`useMaterial3: true`).
  - `MainShell` (`StatefulWidget`) orchestre l'état global de navigation :
    - `_currentSection` (`AppSection`) : page actuellement affichée.
    - `_lastMedia`, `_lastLocation`, `_lastWireless` : mémorisent le dernier sous-écran visité dans chaque groupe de la `BottomNavigationBar`.
    - `_sharedPosition` (`Position?`) : permet de partager la position obtenue dans `GpsScreen` vers `MapsScreen`.
  - `Scaffold` combine :
    - `AppBar` (avec bouton menu automatique pour ouvrir le `Drawer` et bouton `Home`),
    - `Drawer` (`AppDrawer`),
    - `SegmentedButton` en haut de la zone de contenu pour basculer au sein d'un binôme (`Micro | Camera`, `GPS | Maps`, `BT | NFC`),
    - `BottomNavigationBar` (`type: BottomNavigationBarType.fixed`) avec 4 onglets : `Accueil`, `Média`, `Position`, `Sans fil`.
  - **Pourquoi recréer l'écran actif dans `_buildBody()` ?** Les capteurs lourds (Caméra, Micro, BLE, NFC, GPS) sont libérés via `dispose()` dès qu'on change d'écran, évitant les conflits matériels et la consommation inutile de batterie.

#### `lib/models/app_feature.dart`
- **Rôle** : source unique de vérité (modèle) décrivant les sections et les 6 modules.
- **Éléments à comprendre** :
  - `enum AppSection` : liste toutes les vues (`home`, `micro`, `camera`, `gps`, `maps`, `bt`, `nfc`).
  - `FeatureMeta` et la liste constante `appFeatures` regroupent titre, sous-titre, icône, couleur et index BNB (`bnbIndex`) de chaque module dans l'ordre exact du tableau.
  - `featureMetaFor()` et `bnbIndexForSection()` évitent de dupliquer des `switch`/`if` dans les autres fichiers.

#### `lib/widgets/app_drawer.dart`
- **Rôle** : menu latéral (`Drawer`) conforme au schéma du tableau.
- **Éléments à comprendre** :
  - En-tête personnalisé avec un `CircleAvatar` et les informations utilisateur (`Mehdi` / `Fonctionnalités Avancées`). Cliquer sur l'en-tête ramène à `Accueil`.
  - Liste des 6 fonctionnalités générée dynamiquement à partir de `appFeatures` via `.map(...)` et des `ListTile`.
  - `Navigator.of(context).pop()` ferme toujours le `Drawer` avant d'appeler `onSelectSection(...)`.

#### `lib/widgets/feature_shared_widgets.dart`
- **Rôle** : widgets réutilisables partagés entre les écrans.
- **Éléments à comprendre** :
  - `StatusBanner` : encart uniforme pour afficher un état, une info ou une erreur (avec bouton d'action optionnel comme *Paramètres* ou *Réessayer*).
  - `InfoMetricTile` : ligne clé/valeur réutilisée pour afficher les métriques GPS de manière homogène.

---

### 3. Écrans de l'application

#### `lib/screens/home_screen.dart`
- **Rôle** : tableau de bord affiché sur l'onglet `Accueil`.
- **Éléments à comprendre** :
  - `GridView.builder` avec `shrinkWrap: true` et `NeverScrollableScrollPhysics()` imbriqué dans un `ListView` pour afficher les 6 cartes cliquables.
  - `_checkAllPermissions()` : vérifie le statut (`Permission.*.status`) uniquement sur Android/iOS grâce au garde `kIsWeb` + `defaultTargetPlatform` afin d'éviter une erreur sur Web/Desktop.

#### `lib/screens/micro_screen.dart`
- **Rôle** : enregistrement audio, mesure du niveau sonore en direct et lecture audio.
- **Éléments à comprendre** :
  - `AudioRecorder` (`record`) : vérifie la permission, puis démarre l'enregistrement (`_recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path)`).
  - Sur mobile/desktop, `getTemporaryDirectory()` (`path_provider`) fournit un chemin de fichier valide (`.m4a`).
  - `onAmplitudeChanged(...)` fournit un flux (`Stream<Amplitude>`) en dBFS converti en valeur normalisée `[0, 1]` pour la `LinearProgressIndicator`.
  - `Timer.periodic` met à jour le chronomètre (`_recordDuration`) tant que l'enregistrement n'est pas en pause.
  - `AudioPlayer` (`audioplayers`) utilise `UrlSource(path)` sur Web et `DeviceFileSource(path)` sur les plateformes natives.
  - **Important** : `dispose()` annule tous les abonnements (`Timer`, `StreamSubscription`) et libère `_recorder` et `_player`.

#### `lib/screens/camera_screen.dart`
- **Rôle** : aperçu caméra en temps réel, changement d'objectif, flash et capture photo.
- **Éléments à comprendre** :
  - `availableCameras()` liste les caméras disponibles sur l'appareil.
  - `CameraController` doit être initialisé (`await controller.initialize()`) avant d'afficher `CameraPreview(controller)`, et l'ancien contrôleur doit être libéré (`dispose()`) avant d'en créer un nouveau lors d'un changement de caméra.
  - **Gestion tolérante du flash** : `controller.setFlashMode(...)` est isolé dans son propre `try/catch` car certaines caméras (webcams navigateur, caméras frontales) lèvent `CameraException(torchModeNotSupported)`. Cela permet à l'aperçu de fonctionner même sans flash.
  - `takePicture()` retourne un `XFile` affiché via `Image.network` (Web) ou `Image.file` (natif).

#### `lib/screens/gps_screen.dart`
- **Rôle** : géolocalisation par GPS (lecture unique et suivi continu).
- **Éléments à comprendre** :
  - `_ensureLocationPermission()` vérifie d'abord que le GPS matériel est activé (`Geolocator.isLocationServiceEnabled()`), puis gère `LocationPermission` (`denied`, `deniedForever`).
  - `Geolocator.getCurrentPosition()` récupère une position ponctuelle (`Position`).
  - `Geolocator.getPositionStream(...)` ouvre un flux continu qui notifie l'écran dès que l'utilisateur se déplace de `distanceFilter: 5` mètres.
  - `widget.onPositionUpdated(pos)` et `widget.onOpenMaps()` synchronisent la position avec l'écran `Maps`.

#### `lib/screens/maps_screen.dart`
- **Rôle** : carte interactive basée sur OpenStreetMap (`flutter_map`).
- **Éléments à comprendre** :
  - `MapController` permet de déplacer/zoomer la carte par programme (`_mapController.move(point, _zoom)`).
  - `FlutterMap` utilise `MapOptions` (`initialCenter`, `initialZoom`, `onTap`) et empile des couches (`children`) :
    - `TileLayer` charge les tuiles OpenStreetMap (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) avec `userAgentPackageName`.
    - `MarkerLayer` affiche le point GPS bleu (`_gpsPoint`) et les marqueurs rouges posés par l'utilisateur (`_customMarkers`).
  - Les coordonnées utilisent le type `LatLng` du package `latlong2`.

#### `lib/screens/bt_screen.dart`
- **Rôle** : scan et connexion Bluetooth Low Energy (`flutter_blue_plus`).
- **Éléments à comprendre** :
  - `FlutterBluePlus.isSupported` vérifie la compatibilité matérielle avant d'écouter `adapterState`, `isScanning` et `scanResults`.
  - Sur Android 12+, `_ensureBtPermissions()` demande `bluetoothScan`, `bluetoothConnect` et `locationWhenInUse`.
  - Les résultats (`ScanResult`) sont triés par puissance du signal (`rssi`, du plus fort au plus faible).
  - `device.connect(license: License.nonprofit)` établit la connexion BLE (paramètre `license` requis par `flutter_blue_plus` v2.x), puis `device.discoverServices()` compte les services GATT exposés par l'appareil.
  - `dispose()` annule les écouteurs et stoppe le scan si nécessaire.

#### `lib/screens/nfc_screen.dart`
- **Rôle** : détection et lecture de tags NFC / messages NDEF (`nfc_manager` v4).
- **Éléments à comprendre** :
  - `_isMobilePlatform` protège l'accès à `NfcManager.instance`, car `nfc_manager` lève un `UnsupportedError` sur Desktop/Web.
  - `checkAvailability()` retourne l'état (`NfcAvailability.enabled`, `disabled`, `unsupported`).
  - `startSession(...)` active l'écoute sur les standards `iso14443`, `iso15693`, `iso18092` et appelle `onDiscovered(NfcTag tag)` dès qu'un badge approche.
  - `_parseTag(tag)` extrait :
    - Sur Android : `NfcTagAndroid.from(tag)` pour l'UID (converti en hexadécimal `AA:BB:CC:...`) et `techList`, puis `NdefAndroid.from(tag)` pour les enregistrements NDEF.
    - Sur iOS : `NdefIos.from(tag)` pour les messages NDEF.
  - `_decodePayload()` décode les octets NDEF en texte UTF-8 lisible en ignorant l'en-tête de langue d'un enregistrement texte NDEF.

---

### 4. Tests

#### `test/widget_test.dart`
- **Rôle** : test automatisé de l'interface et de la navigation (`flutter_test`).
- **Éléments à comprendre** :
  - `testWidgets` monte l'application dans un environnement simulé sans appareil physique.
  - Vérifie que la `BottomNavigationBar` contient bien 4 onglets.
  - Simule l'ouverture du `Drawer` (`Open navigation menu`), vérifie la présence du `CircleAvatar` et des 6 libellés (`Micro`, `Camera`, `GPS`, `Maps`, `BT`, `NFC`), navigue vers `NFC` puis revient sur `Accueil`.

---

## Commandes utiles

```powershell
# Installer / mettre à jour les dépendances
flutter pub get

# Vérifier la qualité statique du code
flutter analyze

# Lancer les tests unitaires / widgets
flutter test

# Exécuter l'application sur un appareil ou émulateur
flutter run
```
