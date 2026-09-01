import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../models/user_model.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;

  const ProfileScreen({
    super.key,
    required this.user,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  File? _selectedImage;
  bool _isUploading = false;

  final ImagePicker _picker = ImagePicker();

  // ============================================================
  // CHOISIR UNE IMAGE
  // ============================================================

  Future<void> _showImagePickerModal() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (modalContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Galerie'),
                onTap: () {
                  Navigator.pop(modalContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Caméra'),
                onTap: () {
                  Navigator.pop(modalContext);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // UPLOAD PHOTO
  // ============================================================

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );

      if (pickedFile == null) return;

      setState(() {
        _selectedImage = File(pickedFile.path);
        _isUploading = true;
      });

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_photos')
          .child(widget.user.uid)
          .child('profile.jpg');

      await storageRef.putFile(_selectedImage!);
      final downloadUrl = await storageRef.getDownloadURL();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .update({
        'photoUrl': downloadUrl,
      });

      if (!mounted) return;

      setState(() {
        _isUploading = false;
        _selectedImage = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo de profil mise à jour.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la mise à jour : $e'),
        ),
      );
    }
  }

  // ============================================================
  // MODIFIER LES INFORMATIONS
  // ============================================================

  Future<void> _openEditProfile(UserModel currentUser) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          user: currentUser,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon profil'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(widget.user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          UserModel user = widget.user;

          if (snapshot.hasData && snapshot.data != null) {
            final doc = snapshot.data!;
            if (doc.exists && doc.data() != null) {
              user = UserModel.fromFirestore(doc);
            }
          }

          final String? photoUrl = user.photoUrl;

          // Helper local pour la source de l'image de profil
          ImageProvider? profileImageProvider;
          if (_selectedImage != null) {
            profileImageProvider = FileImage(_selectedImage!);
          } else if (photoUrl != null && photoUrl.isNotEmpty) {
            profileImageProvider = NetworkImage(photoUrl);
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 15),

                // ==================================================
                // PHOTO DE PROFIL
                // ==================================================
                Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 58,
                      backgroundColor: colors.primary.withOpacity(0.12),
                      backgroundImage: profileImageProvider,
                      child: profileImageProvider == null
                          ? Icon(
                              Icons.person_rounded,
                              size: 58,
                              color: colors.primary,
                            )
                          : null,
                    ),
                    if (_isUploading)
                      Positioned.fill(
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black38,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Material(
                        color: colors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: _isUploading ? null : _showImagePickerModal,
                          customBorder: const CircleBorder(),
                          child: const Padding(
                            padding: EdgeInsets.all(10),
                            child: Icon(
                              Icons.camera_alt_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                Text(
                  user.nom.isEmpty ? 'Utilisateur' : user.nom,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  user.email,
                  style: TextStyle(
                    color: colors.onSurface.withOpacity(0.55),
                  ),
                ),

                const SizedBox(height: 25),

                // ==================================================
                // BOUTON MODIFIER
                // ==================================================
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => _openEditProfile(user),
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('Modifier mes informations'),
                  ),
                ),

                const SizedBox(height: 30),

                // ==================================================
                // CARTES D'INFORMATIONS
                // ==================================================
                _infoCard(
                  context,
                  Icons.person_outline_rounded,
                  'Nom',
                  user.nom,
                ),
                _infoCard(
                  context,
                  Icons.email_outlined,
                  'Email',
                  user.email,
                ),
                _infoCard(
                  context,
                  Icons.phone_outlined,
                  'Téléphone',
                  user.telephone,
                ),
                _infoCard(
                  context,
                  Icons.school_outlined,
                  'Université',
                  user.universite,
                ),
                _infoCard(
                  context,
                  Icons.swap_horiz_rounded,
                  'Mode actuel',
                  user.modeActuel == 'convoyeur' ? 'Convoyeur' : 'Convoyé',
                ),
                _infoCard(
                  context,
                  Icons.two_wheeler_rounded,
                  'Peut convoyer',
                  user.peutConvoyer ? 'Oui' : 'Non',
                ),
                _infoCard(
                  context,
                  Icons.person_pin_circle_outlined,
                  'Peut être convoyé',
                  user.peutEtreConvoye ? 'Oui' : 'Non',
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // CARTE INFORMATION
  // ============================================================

  Widget _infoCard(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: colors.primary,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurface.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value.isEmpty ? 'Non renseigné' : value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}