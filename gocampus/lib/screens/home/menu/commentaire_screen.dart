import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CommentaireScreen extends StatefulWidget {
  const CommentaireScreen({super.key});

  @override
  State<CommentaireScreen> createState() => _CommentaireScreenState();
}

class _CommentaireScreenState extends State<CommentaireScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    final commentaire = _controller.text.trim();

    if (commentaire.isEmpty) {
      _showMessage('Veuillez écrire un commentaire.', error: true);
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      _showMessage('Vous devez être connecté pour envoyer un commentaire.', error: true);
      return;
    }

    setState(() {
      _isSending = true;
    });

    try {
      // 1. Récupération optionnelle des infos de l'utilisateur dans Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();

      final userData = userDoc.data();
      final String userName = userData?['nom'] ?? currentUser.displayName ?? 'Utilisateur Anonyme';
      final String userEmail = userData?['email'] ?? currentUser.email ?? '';

      // 2. Enregistrement du commentaire dans Firestore
      await FirebaseFirestore.instance.collection('comments').add({
        'userId': currentUser.uid,
        'userName': userName,
        'userEmail': userEmail,
        'comment': commentaire,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _controller.clear();
      if (!mounted) return;
      _showMessage('Merci pour votre commentaire !');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Erreur lors de l\'envoi : $e', error: true);
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Commentaires'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Votre avis nous intéresse',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Partagez vos suggestions, remarques ou problèmes.',
              style: TextStyle(
                color: colors.onSurface.withOpacity(0.55),
              ),
            ),
            const SizedBox(height: 25),
            TextField(
              controller: _controller,
              enabled: !_isSending,
              maxLines: 7,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Écrivez votre commentaire...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSending ? null : _envoyer,
                icon: _isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send),
                label: Text(
                  _isSending ? 'Envoi en cours...' : 'Envoyer le commentaire',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}