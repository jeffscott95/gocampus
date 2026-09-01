import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../auth/auth_screen.dart';
import '../home/home_screen.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
  });

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isChecking = false;
  bool _isSending = false;
  bool _isRedirecting = false;

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    // Vérification périodique toutes les 3 secondes
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) {
        _verifierEmail();
      },
    );
  }

  // ============================================================
  // VÉRIFIER SI L'EMAIL EST VALIDÉ
  // ============================================================

  Future<void> _verifierEmail() async {
    if (_isChecking || _isRedirecting) return;

    final User? user = _auth.currentUser;

    if (user == null) {
      _timer?.cancel();
      return;
    }

    setState(() {
      _isChecking = true;
    });

    try {
      // Recharge le statut de l'utilisateur Firebase
      await user.reload();

      final User? utilisateurActualise = _auth.currentUser;

      if (utilisateurActualise == null) return;

      if (utilisateurActualise.emailVerified) {
        _isRedirecting = true;
        _timer?.cancel();

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const HomeScreen(),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      debugPrint('Erreur vérification email : $e');
    } finally {
      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }

  // ============================================================
  // RENVOYER L'EMAIL DE VÉRIFICATION
  // ============================================================

  Future<void> _renvoyerEmail() async {
    if (_isSending) return;

    final User? user = _auth.currentUser;

    if (user == null) {
      _afficherErreur('Utilisateur introuvable.');
      return;
    }

    if (user.emailVerified) {
      _allerAccueil();
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      await user.sendEmailVerification();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Email de vérification envoyé. Vérifiez votre boîte mail.',
          ),
          duration: Duration(seconds: 4),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;
      switch (e.code) {
        case 'too-many-requests':
          message =
              'Trop de demandes. Veuillez patienter avant de renvoyer un email.';
          break;
        case 'network-request-failed':
          message = 'Problème de connexion Internet.';
          break;
        default:
          message = e.message ??
              'Impossible d’envoyer l’email de vérification.';
      }

      _afficherErreur(message);
    } catch (e) {
      if (!mounted) return;
      _afficherErreur('Impossible d’envoyer l’email de vérification.');
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  // ============================================================
  // DÉCONNEXION / ANNULATION
  // ============================================================

  Future<void> _seDeconnecter() async {
    _timer?.cancel();
    await _auth.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const AuthScreen(),
      ),
      (route) => false,
    );
  }

  void _allerAccueil() {
    _timer?.cancel();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const HomeScreen(),
      ),
      (route) => false,
    );
  }

  void _afficherErreur(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ============================================================
  // INTERFACE UTILISATEUR
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final User? user = _auth.currentUser;
    final String email = user?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vérification email'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: _seDeconnecter,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 30),

              // Icône
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.mark_email_unread_outlined,
                  size: 50,
                  color: colors.primary,
                ),
              ),

              const SizedBox(height: 30),

              // Titre
              Text(
                'Vérifiez votre adresse email',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 15),

              // Message
              Text(
                'Nous avons envoyé un email de vérification à votre adresse :',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurface.withOpacity(0.65),
                ),
              ),

              const SizedBox(height: 12),

              // Email
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: colors.primary.withOpacity(0.15),
                  ),
                ),
                child: Text(
                  email,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Instructions
              Text(
                'Ouvrez votre boîte mail et cliquez sur le lien de vérification envoyé par Firebase.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: colors.onSurface.withOpacity(0.65),
                ),
              ),

              const SizedBox(height: 35),

              // Bouton Manuel
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isChecking ? null : _verifierEmail,
                  icon: _isChecking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: Text(
                    _isChecking
                        ? 'VÉRIFICATION...'
                        : 'J’AI VÉRIFIÉ MON EMAIL',
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // Bouton Renvoyer
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isSending ? null : _renvoyerEmail,
                  icon: _isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.email_outlined),
                  label: Text(
                    _isSending
                        ? 'ENVOI EN COURS...'
                        : 'RENVOYER L’EMAIL',
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Conseil
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colors.onSurface.withOpacity(0.08),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Si vous ne trouvez pas le message, regardez également dans vos spams ou courriers indésirables.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.4,
                          color: colors.onSurface.withOpacity(0.60),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 35),

              // Indicateur automatique
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 8,
                    height: 8,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Vérification automatique...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurface.withOpacity(0.45),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // Bouton Annuler / Se déconnecter sous forme de texte
              TextButton(
                onPressed: _seDeconnecter,
                child: const Text('Utiliser un autre compte'),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}