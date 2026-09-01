import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/user_model.dart';

class EditProfileScreen extends StatefulWidget {
  final UserModel user;

  const EditProfileScreen({
    super.key,
    required this.user,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late TextEditingController _nomController;
  late TextEditingController _emailController;
  late TextEditingController _telephoneController;
  late TextEditingController _universiteController;

  File? _selectedImage;
  String? _currentPhotoUrl;

  bool _isLoadingData = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController();
    _emailController = TextEditingController();
    _telephoneController = TextEditingController();
    _universiteController = TextEditingController();

    _loadUserDataFromFirestore();
  }

  /// Charge les données fraîches directement depuis Firestore
  Future<void> _loadUserDataFromFirestore() async {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _nomController.text = data['nom'] ?? widget.user.nom;
        _emailController.text = data['email'] ?? widget.user.email;
        _telephoneController.text = data['telephone'] ?? widget.user.telephone;
        _universiteController.text = data['universite'] ?? widget.user.universite;
        _currentPhotoUrl = data['photoUrl'] ?? widget.user.photoUrl;
      } else {
        _initFromModel();
      }
    } catch (_) {
      _initFromModel();
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingData = false;
        });
      }
    }
  }

  void _initFromModel() {
    _nomController.text = widget.user.nom;
    _emailController.text = widget.user.email;
    _telephoneController.text = widget.user.telephone;
    _universiteController.text = widget.user.universite;
    _currentPhotoUrl = widget.user.photoUrl;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _emailController.dispose();
    _telephoneController.dispose();
    _universiteController.dispose();
    super.dispose();
  }

  // ============================================================
  // CHOISIR UNE PHOTO
  // ============================================================

  Future<void> _pickImage() async {
    if (_isSaving || _isUploadingPhoto) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = File(image.path);
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        'Impossible de sélectionner la photo : $e',
        error: true,
      );
    }
  }

  // ============================================================
  // UPLOAD PHOTO FIREBASE STORAGE
  // ============================================================

  Future<String> _uploadProfilePhoto(File imageFile, String uid) async {
    final Reference storageRef = FirebaseStorage.instance
        .ref()
        .child('profile_photos')
        .child(uid)
        .child('profile.jpg');

    final SettableMetadata metadata = SettableMetadata(
      contentType: 'image/jpeg',
      cacheControl: 'no-cache',
    );

    final UploadTask uploadTask = storageRef.putFile(imageFile, metadata);
    final TaskSnapshot snapshot = await uploadTask;

    if (snapshot.state != TaskState.success) {
      throw Exception('L\'envoi de la photo a échoué.');
    }

    return await snapshot.ref.getDownloadURL();
  }

  // ============================================================
  // SAUVEGARDER LE PROFIL DANS FIRESTORE
  // ============================================================

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final String nom = _nomController.text.trim();
      final String email = _emailController.text.trim();
      final String telephone = _telephoneController.text.trim();
      final String universite = _universiteController.text.trim();

      final User? currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Aucun utilisateur connecté.');
      }

      String? photoUrl = _currentPhotoUrl;

      // 1. Upload de la photo dans Firebase Storage
      if (_selectedImage != null) {
        setState(() {
          _isUploadingPhoto = true;
        });

        photoUrl = await _uploadProfilePhoto(_selectedImage!, currentUser.uid);
        await currentUser.updatePhotoURL(photoUrl);
      }

      // 2. Mise à jour groupée dans Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .update({
        'nom': nom,
        'email': email,
        'telephone': telephone,
        'universite': universite,
        'photoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 3. Modification de l'email dans Firebase Auth si nécessaire
      bool emailVerificationSent = false;
      if (currentUser.email != email) {
        await currentUser.verifyBeforeUpdateEmail(email);
        emailVerificationSent = true;
      }

      if (!mounted) return;

      String successMessage = _selectedImage != null
          ? 'Profil et photo mis à jour avec succès.'
          : 'Informations mises à jour avec succès.';

      if (emailVerificationSent) {
        successMessage +=
            '\nUn e-mail de confirmation a été envoyé à $email.';
      }

      _showMessage(successMessage);
      Navigator.pop(context, true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message = 'Erreur Auth : ${e.message}';
      if (e.code == 'requires-recent-login') {
        message = 'Veuillez vous reconnecter avant de modifier votre email.';
      }
      _showMessage(message, error: true);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showMessage(
        'Erreur Firebase (${e.code}) : ${e.message}',
        error: true,
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _isUploadingPhoto = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : Colors.green,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (_isLoadingData) {
      return Scaffold(
        appBar: AppBar(title: const Text('Modifier mon profil')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier mon profil'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Informations personnelles',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Modifiez les informations de votre compte GoCampus.',
              style: TextStyle(
                color: colors.onSurface.withOpacity(0.55),
              ),
            ),
            const SizedBox(height: 25),

            // PHOTO DE PROFIL
            Center(
              child: Stack(
                children: [
                  _buildProfilePhoto(),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colors.surface,
                            width: 3,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: _isSaving ? null : _pickImage,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Modifier ma photo'),
              ),
            ),

            if (_isUploadingPhoto) ...[
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'Envoi de la photo...',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],

            const SizedBox(height: 25),

            // NOM
            _buildField(
              controller: _nomController,
              label: 'Nom',
              hint: 'Votre nom complet',
              icon: Icons.person_outline_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer votre nom.';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // EMAIL
            _buildField(
              controller: _emailController,
              label: 'Email',
              hint: 'Votre adresse email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer votre email.';
                }
                if (!value.contains('@')) {
                  return 'Adresse email invalide.';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // TELEPHONE
            _buildField(
              controller: _telephoneController,
              label: 'Téléphone',
              hint: 'Votre numéro de téléphone',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer votre numéro.';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // UNIVERSITE
            _buildField(
              controller: _universiteController,
              label: 'Université',
              hint: 'Votre université (ex: ESIBA, UL...)',
              icon: Icons.school_outlined,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer votre université.';
                }
                return null;
              },
            ),

            const SizedBox(height: 30),

            // BOUTON DE SAUVEGARDE
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveProfile,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _isSaving
                      ? _isUploadingPhoto
                          ? 'Envoi de la photo...'
                          : 'Enregistrement...'
                      : 'Enregistrer dans la base de données',
                ),
              ),
            ),
            const SizedBox(height: 15),

            // BANNER EMAIL
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: colors.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Les modifications apportées ici seront synchronisées en temps réel sur votre compte GoCampus.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurface.withOpacity(0.65),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // WIDGET PHOTO DE PROFIL
  // ============================================================

  Widget _buildProfilePhoto() {
    if (_selectedImage != null) {
      return CircleAvatar(
        radius: 65,
        backgroundImage: FileImage(_selectedImage!),
      );
    }

    if (_currentPhotoUrl != null && _currentPhotoUrl!.trim().isNotEmpty) {
      return CircleAvatar(
        radius: 65,
        backgroundImage: NetworkImage(_currentPhotoUrl!),
        onBackgroundImageError: (_, __) {},
      );
    }

    return const CircleAvatar(
      radius: 65,
      child: Icon(
        Icons.person_rounded,
        size: 65,
      ),
    );
  }

  // ============================================================
  // WIDGET CHAMP DE TEXTE
  // ============================================================

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
      ),
    );
  }
}