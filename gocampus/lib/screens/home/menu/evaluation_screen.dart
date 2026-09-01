import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class EvaluationScreen extends StatefulWidget {
  const EvaluationScreen({super.key});

  @override
  State<EvaluationScreen> createState() => _EvaluationScreenState();
}

class _EvaluationScreenState extends State<EvaluationScreen> {
  int _note = 0;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  // Envoi de l'évaluation vers Firebase Firestore
  Future<void> _submitEvaluation() async {
    if (_note == 0) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      await FirebaseFirestore.instance.collection('evaluations').add({
        'userId': user?.uid ?? 'anonymous',
        'userEmail': user?.email ?? '',
        'rating': _note,
        'comment': _commentController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Merci pour votre évaluation !'),
          backgroundColor: Colors.green,
        ),
      );

      // Ferme l'écran après confirmation
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'envoi : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Évaluez-nous'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              const Icon(
                Icons.star_rounded,
                size: 80,
                color: Colors.amber,
              ),

              const SizedBox(height: 20),

              const Text(
                'Que pensez-vous de GoCampus ?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Votre évaluation nous aide à améliorer l’application.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.onSurface.withOpacity(0.55),
                ),
              ),

              const SizedBox(height: 30),

              // Système de sélection par étoiles
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) {
                    final star = index + 1;

                    return IconButton(
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _note = star;
                              });
                            },
                      icon: Icon(
                        star <= _note
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 42,
                        color: Colors.amber,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 10),

              Text(
                _note == 0 ? 'Sélectionnez une note' : '$_note / 5',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 30),

              // Champ de texte pour le commentaire
              TextField(
                controller: _commentController,
                maxLines: 4,
                enabled: !_isSubmitting,
                decoration: InputDecoration(
                  hintText: 'Laissez un commentaire ou une suggestion (optionnel)...',
                  hintStyle: TextStyle(
                    color: colors.onSurface.withOpacity(0.4),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(15),
                ),
              ),

              const SizedBox(height: 35),

              // Bouton d'envoi
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: (_note == 0 || _isSubmitting)
                      ? null
                      : _submitEvaluation,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Envoyer mon évaluation',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}