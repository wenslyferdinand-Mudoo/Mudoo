# Configuration Firebase pour Mudoo

Guide complet pour configurer Firebase Authentication dans l'application Mudoo.

---

## Étape 1 : Créer un projet Firebase

1. Allez sur [Firebase Console](https://console.firebase.google.com/)
2. Cliquez sur **"Créer un projet"**
3. Nom du projet : `mudoo-music` (ou votre nom préféré)
4. Désactivez **"Google Analytics"** (optionnel pour l'authentification)
5. Cliquez sur **"Créer"**

---

## Étape 2 : Configurer Android

### 2.1 Enregistrer l'application Android

1. Dans Firebase Console, cliquez sur l'icône **Android** (</>)
2. Remplissez les informations :
   - **Package name** : `com.mudoo.music` (ou vérifiez dans `android/app/build.gradle` -> `applicationId`)
   - **Nom de l'application** : Mudoo
   - **Certificat SHA-1** (optionnel pour Google Sign-In)

### 2.2 Obtenir le SHA-1

```bash
# Dans le terminal, exécutez :
cd android
./gradlew signingReport

# Ou sur Windows PowerShell:
.\gradlew signingReport
```

Prenez le SHA-1 du certificat `debug` pour le développement.

### 2.3 Télécharger google-services.json

1. Cliquez sur **"Télécharger google-services.json"**
2. Déplacez le fichier dans :
   ```
   c:\Users\Wensly Ferdinand\Documents\mudoo\android\app\google-services.json
   ```

### 2.4 Configurer Android build.gradle

**Fichier :** `android/build.gradle` (niveau projet)
```gradle
buildscript {
    dependencies {
        // ... autres dépendances
        classpath 'com.google.gms:google-services:4.4.2'
    }
}
```

**Fichier :** `android/app/build.gradle` (niveau app)
```gradle
plugins {
    id "com.android.application"
    id "kotlin-android"
    id "dev.flutter.flutter-gradle-plugin"
    id "com.google.gms.google-services"  // AJOUTER CETTE LIGNE
}

dependencies {
    implementation platform('com.google.firebase:firebase-bom:33.7.0')
    implementation 'com.google.firebase:firebase-auth'
}
```

---

## Étape 3 : Configurer iOS

### 3.1 Enregistrer l'application iOS

1. Dans Firebase Console, cliquez sur l'icône **iOS** (</>)
2. Remplissez les informations :
   - **Bundle ID** : `com.mudoo.music` (vérifiez dans `ios/Runner.xcodeproj/project.pbxproj` -> `PRODUCT_BUNDLE_IDENTIFIER`)
   - **Nom de l'application** : Mudoo
   - **App Store ID** : (laissez vide pour le développement)

### 3.2 Télécharger GoogleService-Info.plist

1. Cliquez sur **"Télécharger GoogleService-Info.plist"**
2. Déplacez le fichier dans :
   ```
   c:\Users\Wensly Ferdinand\Documents\mudoo\ios\Runner\GoogleService-Info.plist
   ```

### 3.3 Configurer iOS dans Xcode

1. Ouvrez le projet iOS dans Xcode :
   ```bash
   cd ios
   open Runner.xcworkspace
   ```

2. Dans Xcode, faites un clic droit sur `Runner` → **"Add Files to 'Runner'..."**
3. Sélectionnez `GoogleService-Info.plist`
4. Cochez **"Copy items if needed"**

---

## Étape 4 : Activer les méthodes d'authentification

Dans Firebase Console :

1. Allez dans **Authentication** (menu latéral gauche)
2. Cliquez sur l'onglet **"Méthode de connexion"**
3. Activez chaque méthode :

### Email/Mot de passe
- Activez **"Fournisseur Email/Mot de passe"**
- Option : Activez **"Lien dans l'e-mail (connexion sans mot de passe)"** si vous voulez

### Google
- Activez **"Google"**
- Email support : votre email
- Cochez le projet support
- Cliquez sur **"Enregistrer"**

### Apple
- Activez **"Apple"**
- Configurez dans votre [Apple Developer Account](https://developer.apple.com/)
- Activez "Sign in with Apple" dans les capacités Xcode

### Téléphone
- Activez **"Téléphone"**
- Vous pouvez configurer les numéros de test
- Suivez les instructions pour le reCAPTCHA

---

## Étape 5 : Configuration Web (optionnel)

1. Dans Firebase Console, cliquez sur **Web** (</>)
2. Donnez un surnom : `Mudoo Web`
3. Copiez la configuration Firebase :
```javascript
const firebaseConfig = {
  apiKey: "VOTRE_API_KEY",
  authDomain: "VOTRE_PROJET.firebaseapp.com",
  projectId: "VOTRE_PROJET",
  storageBucket: "VOTRE_PROJET.appspot.com",
  messagingSenderId: "XXXXXXXXXXXX",
  appId: "1:XXXXXXXXXXXX:web:XXXXXXXXXXXX"
};
```
4. Créez le fichier `lib/firebase_options.dart` (généré automatiquement avec `flutterfire configure`)

---

## Étape 6 : Configuration Windows (optionnel)

Firebase Auth n'est pas officiellement supporté sur Windows, mais vous pouvez utiliser l'authentification REST API ou désactiver Firebase sur Windows.

---

## Vérification finale

1. **Nettoyez le projet** :
   ```bash
   flutter clean
   flutter pub get
   ```

2. **Rebuild Android** :
   ```bash
   cd android
   ./gradlew clean
   cd ..
   flutter build apk --debug
   ```

3. **Testez l'application** :
   - Créez un compte avec email/password
   - Testez la connexion Google
   - Vérifiez les utilisateurs dans Firebase Console → Authentication → Users

---

## Dépannage courant

### Erreur : "Default FirebaseApp is not initialized"
- Vérifiez que `google-services.json` est au bon endroit
- Assurez-vous que le plugin `com.google.gms.google-services` est appliqué dans `app/build.gradle`

### Erreur : "API key not valid"
- Vérifiez le package name dans Firebase Console correspond à `android/app/build.gradle`
- Vérifiez le SHA-1 si vous utilisez Google Sign-In

### Erreur : "Sign in with Apple not working"
- Assurez-vous d'avoir un compte Apple Developer payant
- Vérifiez que "Sign in with Apple" est activé dans Xcode capabilities

---

## Fichiers créés/modifiés

```
mudoo/
├── android/
│   ├── app/
│   │   ├── build.gradle          # MODIFIÉ
│   │   └── google-services.json  # NOUVEAU
│   └── build.gradle              # MODIFIÉ
├── ios/
│   └── Runner/
│       └── GoogleService-Info.plist  # NOUVEAU
└── FIREBASE_SETUP.md             # CE FICHIER
```

---

## Prochaines étapes

1. Lancez l'application et testez l'inscription
2. Vérifiez que les utilisateurs apparaissent dans Firebase Console
3. Configurez Firestore pour stocker les données utilisateur supplémentaires (préférences, genres favoris, etc.)
