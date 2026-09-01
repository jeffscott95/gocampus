
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  // ============================================================
  // FORMULAIRE & CONTRÔLEURS
  // ============================================================

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final TextEditingController _phoneController =
      TextEditingController();

  // ============================================================
  // VARIABLES D'ÉTAT
  // ============================================================

  String? _selectedUniversity;

  bool _isLoading = false;

  bool _obscurePassword = true;

  // ============================================================
  // LISTE DES UNIVERSITÉS ET ÉCOLES
  // ============================================================

  final List<String> _universities = const [
    'Université de Lomé',
    'Université de Kara',
    'ESIBA',
    'ESGIS',
    'IAI-Togo',
    'UCAO-UUT',
    'INFA de Tové',
    'ESA',
    'ISDI',
    'Autre',
  ];

  // ============================================================
  // INSCRIPTION
  // ============================================================

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final String nom = _nameController.text.trim();
      final String email = _emailController.text.trim();
      final String password = _passwordController.text.trim();
      final String telephone = _phoneController.text.trim();
      final String? universite = _selectedUniversity;

      // ========================================================
      // 1. CRÉATION DU COMPTE FIREBASE AUTH
      // ========================================================

      final UserCredential userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;

      if (user == null) {
        throw Exception(
          'Impossible de récupérer l’utilisateur Firebase.',
        );
      }

      // ========================================================
      // 2. NOM D'AFFICHAGE
      // ========================================================

      await user.updateDisplayName(nom);

      // ========================================================
      // 3. CRÉATION DU PROFIL DANS FIRESTORE
      // ========================================================

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'nom': nom,
        'email': email,
        'telephone': telephone,
        'universite': universite,

        // Photo par défaut
        'photoUrl': '',

        // Mode par défaut
        'modeActuel': 'convoyé',

        // Permissions
        'peutConvoyer': true,
        'peutEtreConvoye': true,

        // Disponibilité
        'disponible': false,

        // Administration
        'isAdmin': false,

        // Dates
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      // ========================================================
      // 4. MESSAGE DE SUCCÈS
      // ========================================================

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Compte créé avec succès !',
          ),
          backgroundColor: const Color(0xFF00C853),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      // ========================================================
      // 5. RETOUR À LA PAGE PRÉCÉDENTE
      //
      // Firebase Auth connecte automatiquement l'utilisateur
      // après createUserWithEmailAndPassword().
      // ========================================================

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message =
              'Cette adresse email est déjà utilisée.';
          break;

        case 'invalid-email':
          message =
              'Cette adresse email est invalide.';
          break;

        case 'weak-password':
          message =
              'Le mot de passe doit contenir au moins 6 caractères.';
          break;

        case 'operation-not-allowed':
          message =
              'L’authentification Email/Mot de passe n’est pas activée dans Firebase.';
          break;

        case 'network-request-failed':
          message =
              'Problème de connexion Internet.';
          break;

        case 'too-many-requests':
          message =
              'Trop de tentatives. Veuillez patienter quelques instants.';
          break;

        default:
          message =
              e.message ??
              'Impossible de créer le compte.';
      }

      _showError(message);
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showError(
        'Erreur Firestore : ${e.message ?? 'Erreur inconnue.'}',
      );
    } catch (e, stackTrace) {
      debugPrint(
        'ERREUR INSCRIPTION : $e',
      );

      debugPrint(
        'STACK TRACE : $stackTrace',
      );

      if (!mounted) return;

      _showError(
        'Une erreur inattendue est survenue.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE D'ERREUR
  // ============================================================

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();

    super.dispose();
  }

  // ============================================================
  // INTERFACE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),

      appBar: AppBar(
        title: const Text(
          'Créer un compte',
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black87,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          child: Form(
            key: _formKey,

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                // ==================================================
                // ICÔNE
                // ==================================================

                Center(
                  child: Container(
                    width: 72,
                    height: 72,

                    decoration: BoxDecoration(
                      color: colors.primary.withValues(
                        alpha: 0.12,
                      ),
                      shape: BoxShape.circle,
                    ),

                    child: Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 36,
                      color: colors.primary,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ==================================================
                // TITRE
                // ==================================================

                Text(
                  'Rejoignez GoCampus',
                  textAlign: TextAlign.center,

                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'Remplissez vos informations pour commencer.',
                  textAlign: TextAlign.center,

                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 28),

                // ==================================================
                // NOM COMPLET
                // ==================================================

                _buildInputLabel(
                  'Nom complet',
                  theme,
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _nameController,

                  textCapitalization:
                      TextCapitalization.words,

                  textInputAction:
                      TextInputAction.next,

                  decoration:
                      _buildInputDecoration(
                    hintText:
                        'Ex : Jean Dupont',
                    prefixIcon:
                        Icons.person_outline_rounded,
                  ),

                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Entrez votre nom complet.';
                    }

                    if (value.trim().length < 3) {
                      return 'Le nom doit contenir au moins 3 caractères.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // ==================================================
                // EMAIL
                // ==================================================

                _buildInputLabel(
                  'Adresse email',
                  theme,
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller: _emailController,

                  keyboardType:
                      TextInputType.emailAddress,

                  textInputAction:
                      TextInputAction.next,

                  decoration:
                      _buildInputDecoration(
                    hintText:
                        'exemple@email.com',
                    prefixIcon:
                        Icons.email_outlined,
                  ),

                  validator: (value) {
                    final String email =
                        value?.trim() ?? '';

                    if (email.isEmpty) {
                      return 'Entrez votre adresse email.';
                    }

                    final RegExp regex =
                        RegExp(
                      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                    );

                    if (!regex.hasMatch(email)) {
                      return 'Entrez une adresse email valide.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // ==================================================
                // MOT DE PASSE
                // ==================================================

                _buildInputLabel(
                  'Mot de passe',
                  theme,
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller:
                      _passwordController,

                  obscureText:
                      _obscurePassword,

                  textInputAction:
                      TextInputAction.next,

                  decoration:
                      _buildInputDecoration(
                    hintText:
                        'Minimum 6 caractères',

                    prefixIcon:
                        Icons.lock_outline_rounded,

                    suffixIcon:
                        IconButton(
                      onPressed: () {
                        setState(() {
                          _obscurePassword =
                              !_obscurePassword;
                        });
                      },

                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),

                  validator: (value) {
                    if (value == null ||
                        value.isEmpty) {
                      return 'Entrez un mot de passe.';
                    }

                    if (value.length < 6) {
                      return 'Minimum 6 caractères.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // ==================================================
                // TÉLÉPHONE
                // ==================================================

                _buildInputLabel(
                  'Numéro de téléphone',
                  theme,
                ),

                const SizedBox(height: 8),

                TextFormField(
                  controller:
                      _phoneController,

                  keyboardType:
                      TextInputType.phone,

                  textInputAction:
                      TextInputAction.done,

                  decoration:
                      _buildInputDecoration(
                    hintText:
                        'Ex : +228 90 00 00 00',
                    prefixIcon:
                        Icons.phone_outlined,
                  ),

                  validator: (value) {
                    final String phone =
                        value?.trim() ?? '';

                    if (phone.isEmpty) {
                      return 'Entrez votre numéro de téléphone.';
                    }

                    final RegExp phoneRegExp =
                        RegExp(
                      r'^\+?[0-9\s\-]{8,15}$',
                    );

                    if (!phoneRegExp.hasMatch(phone)) {
                      return 'Entrez un numéro valide.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 18),

                // ==================================================
                // UNIVERSITÉ
                // ==================================================

                _buildInputLabel(
                  'Université',
                  theme,
                ),

                const SizedBox(height: 8),

                DropdownButtonFormField<String>(
                  value: _selectedUniversity,

                  isExpanded: true,

                  decoration:
                      _buildInputDecoration(
                    hintText:
                        'Choisissez votre université',
                    prefixIcon:
                        Icons.school_outlined,
                  ),

                  items:
                      _universities.map(
                    (university) {
                      return DropdownMenuItem<
                          String>(
                        value: university,

                        child: Text(
                          university,
                          overflow:
                              TextOverflow.ellipsis,
                        ),
                      );
                    },
                  ).toList(),

                  onChanged: (value) {
                    setState(() {
                      _selectedUniversity =
                          value;
                    });
                  },

                  validator: (value) {
                    if (value == null ||
                        value.isEmpty) {
                      return 'Choisissez votre université.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 24),

                // ==================================================
                // INFORMATION MODES
                // ==================================================

                Container(
                  padding:
                      const EdgeInsets.all(14),

                  decoration: BoxDecoration(
                    color: Colors.white,

                    borderRadius:
                        BorderRadius.circular(14),

                    border: Border.all(
                      color:
                          Colors.grey.shade200,
                    ),
                  ),

                  child: Row(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Icon(
                        Icons.swap_horiz_rounded,
                        color:
                            colors.primary,
                        size: 26,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          'Votre compte peut être utilisé comme Convoyeur ou comme Convoyé. Vous pourrez changer de mode depuis la page d’accueil.',

                          style: theme
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                            color:
                                Colors.black87,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // ==================================================
                // BOUTON INSCRIPTION
                // ==================================================

                ElevatedButton(
                  onPressed:
                      _isLoading
                          ? null
                          : _register,

                  style:
                      ElevatedButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(
                      vertical: 16,
                    ),

                    backgroundColor:
                        const Color(
                      0xFF00C853,
                    ),

                    foregroundColor:
                        Colors.white,

                    elevation: 0,

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        14,
                      ),
                    ),
                  ),

                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,

                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'CRÉER MON COMPTE',

                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LABEL
  // ============================================================

  Widget _buildInputLabel(
    String label,
    ThemeData theme,
  ) {
    return Text(
      label,

      style:
          theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    );
  }

  // ============================================================
  // INPUT DECORATION
  // ============================================================

  InputDecoration _buildInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,

      prefixIcon:
          Icon(prefixIcon),

      suffixIcon:
          suffixIcon,

      filled: true,

      fillColor:
          Colors.white,

      contentPadding:
          const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 16,
      ),

      border:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide:
            BorderSide(
          color:
              Colors.grey.shade300,
        ),
      ),

      enabledBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide:
            BorderSide(
          color:
              Colors.grey.shade200,
        ),
      ),

      focusedBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(14),

        borderSide:
            BorderSide(
          color:
              Theme.of(context)
                  .colorScheme
                  .primary,

          width: 1.5,
        ),
      ),
    );
  }
}

