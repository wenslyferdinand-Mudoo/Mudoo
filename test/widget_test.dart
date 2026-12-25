// cspell:disable
// ============================================================
// MUDOO — Tests Widget Complets
// ============================================================
// 8 groupes de tests (~60 tests) couvrant :
//   1. Smoke Tests       — démarrage et rendu de base
//   2. AppLocalizations  — traductions 4 langues (unitaires)
//   3. ThemeModeNotifier — gestion du thème (unitaires)
//   4. LocaleNotifier    — gestion des locales (unitaires)
//   5. Navigation        — BottomNavigationBar de MainScreen
//   6. Profil Header     — nom, initiales, bio, stats, onglets
//   7. Édition Profil    — modal, champs, sauvegarde
//   8. Paramètres        — apparence, langue, déconnexion
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mudoo/localization/app_localizations.dart';
import 'package:mudoo/main.dart';
import 'package:mudoo/providers/locale_provider.dart';
import 'package:mudoo/providers/theme_provider.dart';
import 'package:mudoo/ui/screens/main_screen.dart';
import 'package:mudoo/ui/screens/profile_screen.dart';
import 'package:mudoo/ui/screens/settings_screen.dart';
import 'package:mudoo/ui/theme/app_theme.dart';
import 'package:mudoo/models/audio_track.dart';
import 'package:mudoo/ui/screens/playlist_detail_screen.dart';
import 'package:mudoo/ui/widgets/common/playing_indicator.dart';

// ════════════════════════════════════════════════════════════
// HELPER — testable MaterialApp + ProviderScope
// ════════════════════════════════════════════════════════════

/// Construit un [MaterialApp] minimaliste avec [child] comme home.
/// Fournit [ProviderScope], thème sombre/clair et localisation Mudoo.
Widget buildTestApp({
  required Widget child,
  Locale locale = const Locale('fr'),
  ThemeMode themeMode = ThemeMode.dark,
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      locale: locale,
      themeMode: themeMode,
      theme: MudooTheme.lightTheme,
      darkTheme: MudooTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

// ════════════════════════════════════════════════════════════
// MAIN
// ════════════════════════════════════════════════════════════

void main() {
  group('Playlist playback indicators', () {
    testWidgets('membership keeps its fallback before audio initialization', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          child: const PlaylistMembershipBars(
            trackIds: {'track-1'},
            inactive: Text('Playlist inactive'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Playlist inactive'), findsOneWidget);
      expect(find.byType(PlayingBarsIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('artwork overlay stays hidden before audio initialization', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          child: const CurrentTrackPlayingOverlay(trackId: 'track-1'),
        ),
      );
      expect(find.byType(PlayingBarsIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('playlist detail renders a track before audio initialization', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(
          child: PlaylistDetailScreen(
            title: 'Playlist test',
            icon: Icons.queue_music,
            color: Colors.teal,
            tracks: [
              AudioTrack(
                id: 'track-1',
                path: '/music/track.mp3',
                title: 'Track test',
                artist: 'Artist test',
                album: 'Album test',
                durationMs: 60000,
              ),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Track test'), findsOneWidget);
      expect(find.byType(PlayingBarsIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  setUp(() {
    // SharedPreferences vide — évite MissingPluginException dans les notifiers
    SharedPreferences.setMockInitialValues({});
  });

  // ──────────────────────────────────────────────────────────
  // 1. SMOKE TESTS
  // ──────────────────────────────────────────────────────────
  group('1 — Smoke Tests', () {
    testWidgets('MudooApp démarre dans ProviderScope sans crash', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MudooApp(
            initializeAudioService: false,
            homeOverride: MainScreen(),
          ),
        ),
      );
      // Avance les transitions sans attendre les animations périodiques.
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MaterialApp), findsOneWidget);
    });

    testWidgets('MudooApp affiche MainScreen comme écran principal', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MudooApp(
            initializeAudioService: false,
            homeOverride: MainScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MainScreen), findsOneWidget);
    });

    testWidgets('MainScreen se rend sans erreur avec ProviderScope', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const MainScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(Scaffold), findsWidgets);
    });

    testWidgets('ProfileScreen seul se rend sans erreur', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ProfileScreen), findsOneWidget);
    });
  });

  // ──────────────────────────────────────────────────────────
  // 2. APPL10N — Traductions 4 langues (tests unitaires)
  // ──────────────────────────────────────────────────────────
  group('2 — AppLocalizations', () {
    test('supportedLocales contient exactement 4 langues (en/fr/ht/es)', () {
      expect(AppLocalizations.supportedLocales.length, equals(4));
      final codes = AppLocalizations.supportedLocales.map(
        (l) => l.languageCode,
      );
      expect(codes, containsAll(['en', 'fr', 'ht', 'es']));
    });

    test('EN — traductions de base correctes', () {
      final l = AppLocalizations(const Locale('en'));
      expect(l.appName, equals('Mudoo'));
      expect(l.home, equals('Home'));
      expect(l.library, equals('Library'));
      expect(l.profile, equals('Profile'));
      expect(l.settings, equals('Settings'));
      expect(l.save, equals('Save'));
      expect(l.cancel, equals('Cancel'));
      expect(l.confirm, equals('Confirm'));
      expect(l.darkTheme, equals('Dark theme'));
      expect(l.lightTheme, equals('Light theme'));
      expect(l.logout, equals('Logout'));
      expect(l.appearance, equals('Appearance'));
      expect(l.language, equals('Language'));
    });

    test('FR — traductions de base correctes', () {
      final l = AppLocalizations(const Locale('fr'));
      expect(l.appName, equals('Mudoo'));
      expect(l.home, equals('Accueil'));
      expect(l.library, equals('Bibliothèque'));
      expect(l.profile, equals('Profil'));
      expect(l.settings, equals('Paramètres'));
      expect(l.save, equals('Sauvegarder'));
      expect(l.cancel, equals('Annuler'));
      expect(l.confirm, equals('Confirmer'));
      expect(l.darkTheme, equals('Thème sombre'));
      expect(l.lightTheme, equals('Thème clair'));
      expect(l.logout, equals('Déconnexion'));
      expect(l.appearance, equals('Apparence'));
      expect(l.language, equals('Langue'));
    });

    test('HT — clés principales non vides', () {
      final l = AppLocalizations(const Locale('ht'));
      expect(l.appName, equals('Mudoo'));
      expect(l.home, isNotEmpty);
      expect(l.profile, isNotEmpty);
      expect(l.settings, isNotEmpty);
      expect(l.save, isNotEmpty);
      expect(l.cancel, isNotEmpty);
    });

    test('ES — clés principales non vides', () {
      final l = AppLocalizations(const Locale('es'));
      expect(l.appName, equals('Mudoo'));
      expect(l.home, isNotEmpty);
      expect(l.profile, isNotEmpty);
      expect(l.settings, isNotEmpty);
      expect(l.save, isNotEmpty);
      expect(l.cancel, isNotEmpty);
    });

    test('Fallback vers EN pour locale inconnue (xx)', () {
      final l = AppLocalizations(const Locale('xx'));
      expect(l.appName, equals('Mudoo'));
      expect(l.home, equals('Home'));
      expect(l.save, equals('Save'));
    });

    test('isRtl retourne false pour toutes les langues supportées', () {
      for (final code in ['en', 'fr', 'ht', 'es']) {
        expect(
          AppLocalizations.isRtl(code),
          isFalse,
          reason: '$code ne doit pas être RTL',
        );
      }
    });

    test('duplicatesFound(5) contient "5" dans le message', () {
      final l = AppLocalizations(const Locale('en'));
      expect(l.duplicatesFound(5), contains('5'));
    });

    test('duplicatesFound FR contient "5"', () {
      final l = AppLocalizations(const Locale('fr'));
      expect(l.duplicatesFound(5), contains('5'));
    });

    test('FR — clés spécifiques au profil correctes', () {
      final l = AppLocalizations(const Locale('fr'));
      expect(l.tabStatistics, equals('Statistiques'));
      expect(l.history, equals('Historique'));
      expect(l.appearance, equals('Apparence'));
      expect(l.personalInfo, equals('Informations personnelles'));
      expect(l.account, equals('Compte'));
      expect(l.preferencesSaved, equals('Préférences sauvegardées'));
    });
  });

  // ──────────────────────────────────────────────────────────
  // 3. THEMEMODENOTIFIER — tests unitaires
  // ──────────────────────────────────────────────────────────
  group('3 — ThemeModeNotifier', () {
    test('État initial est ThemeMode.dark', () {
      final n = ThemeModeNotifier();
      expect(n.state, equals(ThemeMode.dark));
    });

    test('isDark retourne true par défaut', () {
      final n = ThemeModeNotifier();
      expect(n.isDark, isTrue);
    });

    testWidgets('setLight → ThemeMode.light, isDark = false', (tester) async {
      final n = ThemeModeNotifier();
      await tester
          .pump(); // laisse _loadFromPrefs() s'exécuter (prefs vides → dark)
      await n.setLight();
      expect(n.state, equals(ThemeMode.light));
      expect(n.isDark, isFalse);
    });

    testWidgets('setDark → ThemeMode.dark, isDark = true', (tester) async {
      final n = ThemeModeNotifier();
      await tester.pump();
      await n.setLight();
      await n.setDark();
      expect(n.state, equals(ThemeMode.dark));
      expect(n.isDark, isTrue);
    });

    testWidgets('toggle : dark → light → dark', (tester) async {
      final n = ThemeModeNotifier();
      await tester.pump();
      expect(n.state, ThemeMode.dark);
      await n.toggle();
      expect(n.state, ThemeMode.light);
      await n.toggle();
      expect(n.state, ThemeMode.dark);
    });
  });

  // ──────────────────────────────────────────────────────────
  // 4. LOCALENOTIFIER — tests unitaires
  // ──────────────────────────────────────────────────────────
  group('4 — LocaleNotifier', () {
    test('État initial est Locale("ht")', () {
      final n = LocaleNotifier();
      expect(n.state.languageCode, equals('ht'));
    });

    test('isFrench false par défaut', () {
      final n = LocaleNotifier();
      expect(n.isFrench, isFalse);
    });

    testWidgets('setEnglish → en, isEnglish true', (tester) async {
      final n = LocaleNotifier();
      await tester.pump();
      await n.setEnglish();
      expect(n.state.languageCode, equals('en'));
      expect(n.isEnglish, isTrue);
    });

    testWidgets('setHaitianCreole → ht, isHaitianCreole true', (tester) async {
      final n = LocaleNotifier();
      await tester.pump();
      await n.setHaitianCreole();
      expect(n.state.languageCode, equals('ht'));
      expect(n.isHaitianCreole, isTrue);
    });

    testWidgets('setSpanish → es, isSpanish true', (tester) async {
      final n = LocaleNotifier();
      await tester.pump();
      await n.setSpanish();
      expect(n.state.languageCode, equals('es'));
      expect(n.isSpanish, isTrue);
    });

    testWidgets('setFrench depuis en → fr, isFrench true', (tester) async {
      final n = LocaleNotifier();
      await tester.pump();
      await n.setEnglish();
      await n.setFrench();
      expect(n.state.languageCode, equals('fr'));
      expect(n.isFrench, isTrue);
    });

    testWidgets('setLocale(Locale("es")) → currentCode = "es"', (tester) async {
      final n = LocaleNotifier();
      await tester.pump();
      await n.setLocale(const Locale('es'));
      expect(n.currentCode, equals('es'));
    });

    testWidgets('setLocale avec la même valeur — état inchangé', (
      tester,
    ) async {
      final n = LocaleNotifier();
      await tester.pump();
      await n.setFrench();
      final before = n.state;
      await n.setLocale(const Locale('fr')); // no-op
      expect(n.state, equals(before));
    });
  });

  // ──────────────────────────────────────────────────────────
  // 5. NAVIGATION — MainScreen BottomNavigationBar
  // ──────────────────────────────────────────────────────────
  group('5 — Navigation MainScreen', () {
    testWidgets('Barre nav inférieure — 3 labels FR visibles', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const MainScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Accueil'), findsOneWidget);
      expect(find.text('Bibliothèque'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
    });

    testWidgets('Onglet Home sélectionné par défaut — icône home_rounded', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const MainScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    });

    testWidgets('Taper sur "Bibliothèque" → icône library_music_rounded', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const MainScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Bibliothèque'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byIcon(Icons.library_music_rounded), findsWidgets);
    });

    testWidgets('Taper sur "Profil" → ProfileScreen visible', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const MainScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Profil'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('Navigation Home→Library→Profile→Home sans erreur', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const MainScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Bibliothèque'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Profil'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Accueil'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    });

    testWidgets('Barre nav EN — labels anglais "Home", "Library", "Profile"', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestApp(child: const MainScreen(), locale: const Locale('en')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });

  // ──────────────────────────────────────────────────────────
  // 6. ÉCRAN PROFIL — Header, Stats, Onglets
  // ──────────────────────────────────────────────────────────
  group('6 — Écran Profil — Header & Stats', () {
    Widget profileApp({Locale locale = const Locale('fr')}) =>
        buildTestApp(child: const ProfileScreen(), locale: locale);

    testWidgets('ProfileScreen contient une SliverAppBar', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SliverAppBar), findsOneWidget);
    });

    testWidgets('Nom par défaut "Wensly Ferdinand" visible', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Wensly Ferdinand'), findsOneWidget);
    });

    testWidgets('Initiales "WF" dans l\'avatar', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('WF'), findsOneWidget);
    });

    testWidgets('Bio par défaut affichée dans le header', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Passionné de musique Compas & Gospel'), findsOneWidget);
    });

    testWidgets('"Membre depuis 2026" affiché', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Membre 2026'), findsOneWidget);
    });

    testWidgets("Icône edit_rounded présente dans les actions de l'AppBar", (
      tester,
    ) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
    });

    testWidgets('Stat "156" (temps d\'écoute) affichée', (tester) async {
      await tester.pumpWidget(profileApp());
      // Let the counter finish, then scroll until the sliver is actually built
      // and visible. A fixed drag distance is viewport/device dependent.
      await tester.pump(const Duration(milliseconds: 1800));
      await tester.dragUntilVisible(
        find.text('156h'),
        find.byType(CustomScrollView),
        const Offset(0, -100),
      );
      await tester.pump();
      expect(find.text('156h'), findsOneWidget);
    });

    testWidgets('Stat "2.4K" (chansons) affichée', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 1800));
      await tester.dragUntilVisible(
        find.text('2.4K'),
        find.byType(CustomScrollView),
        const Offset(0, -100),
      );
      await tester.pump();
      expect(find.text('2.4K'), findsOneWidget);
    });

    testWidgets('Série d’écoute affichée dans le header', (tester) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('12 jours'), findsOneWidget);
    });

    testWidgets('4 onglets présents (Statistiques/Historique/Paramètres/EQ)', (
      tester,
    ) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Stats'), findsOneWidget);
      expect(find.text('Historique'), findsOneWidget);
      expect(find.text('Succès'), findsOneWidget);
      expect(find.text('EQ'), findsOneWidget);
    });

    testWidgets('Onglet Statistiques actif par défaut — stat "247" visible', (
      tester,
    ) async {
      await tester.pumpWidget(profileApp());
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 1500));
      // Le compteur de jours d'écoute est animé depuis sa valeur de démonstration.
      expect(find.text('247'), findsOneWidget);
    });

    testWidgets(
      'Onglet Historique affiche un artiste de l’historique de démonstration (Zenglen)',
      (tester) async {
        await tester.pumpWidget(profileApp());
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text('Historique').first);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Zenglen'), findsOneWidget);
      },
    );

    testWidgets('Onglet EN — labels des tabs en anglais', (tester) async {
      await tester.pumpWidget(profileApp(locale: const Locale('en')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Stats'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Success'), findsOneWidget);
    });
  });

  // ──────────────────────────────────────────────────────────
  // 7. ÉDITION DU PROFIL — Modal bottom sheet
  // ──────────────────────────────────────────────────────────
  group('7 — Édition du profil', () {
    testWidgets('Taper Edit ouvre le modal bottom sheet', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Changer la photo'), findsOneWidget);
    });

    testWidgets('Modal affiche le titre "Informations personnelles"', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Informations personnelles'), findsOneWidget);
    });

    testWidgets('Modal contient le champ "Nom complet"', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Nom complet'), findsOneWidget);
    });

    testWidgets('Modal contient le champ "Bio"', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Bio'), findsOneWidget);
    });

    testWidgets('Modal contient le bouton "Sauvegarder"', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Sauvegarder'), findsOneWidget);
    });

    testWidgets('Modifier le nom met à jour le header et les initiales', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      // Ouvrir le modal
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      // Trouver le TextField du nom via son label et modifier
      final nameField = find.ancestor(
        of: find.text('Nom complet'),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(nameField);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(nameField);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(nameField, 'Jean Baptiste');
      // Sauvegarder
      await tester.tap(find.text('Sauvegarder'));
      await tester.pump(const Duration(milliseconds: 500));
      // Nouveau nom et nouvelles initiales JB attendus
      expect(
        find.descendant(
          of: find.byType(FlexibleSpaceBar),
          matching: find.text('Jean Baptiste'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(FlexibleSpaceBar),
          matching: find.text('JB'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Modifier la bio met à jour le header', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byIcon(Icons.edit_rounded));
      await tester.pump(const Duration(milliseconds: 500));
      final bioField = find.ancestor(
        of: find.text('Bio'),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(bioField);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(bioField);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(bioField, 'Nouvelle bio de test');
      await tester.tap(find.text('Sauvegarder'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.descendant(
          of: find.byType(FlexibleSpaceBar),
          matching: find.text('Nouvelle bio de test'),
        ),
        findsOneWidget,
      );
    });

    testWidgets("Taper sur l'icône caméra de l'avatar ouvre le modal", (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      // La caméra est affichée sur l'avatar (badge circulaire)
      await tester.tap(find.byIcon(Icons.camera_alt_rounded).first);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Changer la photo'), findsOneWidget);
    });
  });

  // ──────────────────────────────────────────────────────────
  // 8. PARAMÈTRES — Onglet Settings
  // ──────────────────────────────────────────────────────────
  group('8 — Onglet Paramètres', () {
    /// Navigate to the Settings tab (index 2).
    Future<void> goSettings(WidgetTester t) async {
      // SettingsScreen is a distinct route in the production UI, not a profile tab.
      await t.pumpWidget(buildTestApp(child: const SettingsScreen()));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(SettingsScreen), findsOneWidget);
    }

    testWidgets('Onglet Paramètres affiche la section "Apparence"', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('APPARENCE'), findsOneWidget);
    });

    testWidgets('Section "Langue" présente dans le widget tree', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('LANGUE'), findsOneWidget);
    });

    testWidgets('Section "Notifications" présente', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('NOTIFICATIONS'), findsOneWidget);
    });

    testWidgets('Les 4 langues sont affichées dans le sélecteur de langue', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      // SingleChildScrollView construit tous ses enfants → find.text() cherche
      // dans tout l'arbre widget, y compris les zones non visibles.
      expect(find.textContaining('Français'), findsWidgets);
      expect(find.textContaining('English'), findsWidgets);
      expect(find.textContaining('Kreyòl'), findsWidgets);
      expect(find.textContaining('Español'), findsWidgets);
    });

    testWidgets('"Thème sombre" visible (mode dark par défaut)', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('Thème sombre'), findsNWidgets(2));
    });

    testWidgets('Toggle thème dark → light : label devient "Thème clair"', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      // S'assurer que le premier Switch est visible avant interaction
      final themeSwitch = find.byType(Switch).first;
      await tester.ensureVisible(themeSwitch);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(themeSwitch);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Thème clair'), findsNWidgets(2));
    });

    testWidgets('Section "Compte" présente dans le widget tree', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('COMPTE'), findsOneWidget);
    });

    testWidgets('Section "À propos" présente dans le widget tree', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('À PROPOS'), findsOneWidget);
    });

    testWidgets('"Déconnexion" présente dans le widget tree', (tester) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      expect(find.text('Déconnexion'), findsOneWidget);
    });

    testWidgets('Taper "Déconnexion" ouvre AlertDialog de confirmation', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      // Amener le bouton Déconnexion dans la zone visible
      await tester.ensureVisible(find.text('Déconnexion'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Déconnexion'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('déconnecter'), findsOneWidget);
    });

    testWidgets('Dialog Déconnexion — "Annuler" ferme le dialog', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestApp(child: const ProfileScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      await goSettings(tester);
      await tester.ensureVisible(find.text('Déconnexion'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Déconnexion'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Annuler'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets(
      'Paramètres EN — sections "Appearance" et "Language" en anglais',
      (tester) async {
        await tester.pumpWidget(
          buildTestApp(
            child: const SettingsScreen(),
            locale: const Locale('en'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('APPEARANCE'), findsOneWidget);
        expect(find.text('LANGUAGE'), findsOneWidget);
      },
    );
  });
}
