// cspell:disable
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'main_screen.dart';

/// ============================================
/// SPLASH SCREEN - MUDOO
/// ============================================
/// Écran d'accueil avec animation et vérification permissions
/// Material 3 Design - Semi-futuriste

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _glowAnimation;

  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startInitializationSequence();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.5,
          end: 1.1,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.1,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.elasticOut)),
        weight: 60,
      ),
    ]).animate(_animationController);

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _glowAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeInOut),
      ),
    );

    _animationController.forward();
  }

  Future<void> _startInitializationSequence() async {
    // Attendre que l'animation de logo démarre
    await Future.delayed(const Duration(milliseconds: 500));

    // Vérifier les permissions audio
    await _checkAudioPermissions();

    // Attendre la fin de l'animation puis naviguer
    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted) {
      _navigateToHome();
    }
  }

  Future<void> _checkAudioPermissions() async {
    setState(() {
      _statusMessage = AppLocalizations.of(context).scanningMusic;
    });

    // Permission de stockage pour accéder aux fichiers audio
    final storageStatus = await Permission.storage.request();
    final audioStatus = await Permission.audio.request();
    final mediaLibrary = await Permission.mediaLibrary.request();

    // Pour Android 13+ (API 33+)
    final photos = await Permission.photos.request();
    final videos = await Permission.videos.request();

    final allGranted =
        storageStatus.isGranted ||
        audioStatus.isGranted ||
        mediaLibrary.isGranted ||
        photos.isGranted ||
        videos.isGranted;

    setState(() {
      _statusMessage = allGranted
          ? AppLocalizations.of(context).welcomeMessage
          : 'Permissions requises';
    });

    if (!allGranted) {
      // Afficher un message mais continuer quand même
      // L'utilisateur pourra accorder les permissions plus tard
      await Future.delayed(const Duration(milliseconds: 1000));
    }
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            const MainScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: context.isDarkMode
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo avec animations
              AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: _buildLogo(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 48),

              // Texte de statut avec fade
              AnimatedBuilder(
                animation: _fadeAnimation,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: Text(
                      _statusMessage,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.adaptiveMutedText,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  );
                },
              ),

              const SizedBox(height: 64),

              // Indicateur de progression
              AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return Container(
                    width: 120,
                    height: 3,
                    decoration: BoxDecoration(
                      color: context.adaptiveOutline,
                      borderRadius: BorderRadius.circular(
                        MudooTheme.radiusFull,
                      ),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: _animationController.value,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: MudooTheme.accentGradient,
                          borderRadius: BorderRadius.circular(
                            MudooTheme.radiusFull,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: MudooTheme.accent.withValues(
                                alpha: _glowAnimation.value * 0.5,
                              ),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 140,
      height: 140,
      decoration: BoxDecoration(
        gradient: MudooTheme.accentGradient,
        borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: MudooTheme.accent.withValues(alpha: 0.4),
            blurRadius: 30,
            spreadRadius: 5,
          ),
          BoxShadow(
            color: MudooTheme.secondaryAccent.withValues(alpha: 0.2),
            blurRadius: 50,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Icône play principale
            const Icon(Icons.play_arrow_rounded, size: 80, color: Colors.white),
            // Petits cercles décoratifs (effet néon)
            Positioned(
              top: 16,
              right: 16,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: MudooTheme.tertiaryAccent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: MudooTheme.tertiaryAccent.withValues(alpha: 0.6),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 20,
              left: 20,
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: MudooTheme.secondaryAccent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: MudooTheme.secondaryAccent.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
