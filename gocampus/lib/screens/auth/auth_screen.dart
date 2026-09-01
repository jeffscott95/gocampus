
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../home/home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // ============================================================
  // ÉTAT
  // ============================================================

  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscurePassword = true;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // ============================================================
  // CONTRÔLEURS
  // ============================================================

  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _phoneController =
      TextEditingController();

  // ============================================================
  // UNIVERSITÉ
  // ============================================================

  String? _selectedUniversity;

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
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // ============================================================
  // SOUMISSION
  // ============================================================

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      final String email =
          _emailController.text.trim();

      final String password =
          _passwordController.text.trim();

      // ========================================================
      // CONNEXION
      // ========================================================

      if (_isLogin) {
        final UserCredential credential =
            await FirebaseAuth.instance
                .signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        final User? user = credential.user;

        if (user == null) {
          throw Exception(
            'Utilisateur introuvable.',
          );
        }

        // ------------------------------------------------------
        // Connexion réussie
        // AUCUNE vérification email
        // ------------------------------------------------------

        if (!mounted) return;

        _goToHome();
        return;
      }

      // ========================================================
      // INSCRIPTION
      // ========================================================

      final String nom =
          _nameController.text.trim();

      final String telephone =
          _phoneController.text.trim();

      final UserCredential credential =
          await FirebaseAuth.instance
              .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = credential.user;

      if (user == null) {
        throw Exception(
          'Impossible de récupérer l’utilisateur.',
        );
      }

      // --------------------------------------------------------
      // NOM FIREBASE
      // --------------------------------------------------------

      await user.updateDisplayName(nom);

      // --------------------------------------------------------
      // PROFIL FIRESTORE
      // --------------------------------------------------------

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'nom': nom,
        'email': email,
        'telephone': telephone,
        'universite': _selectedUniversity,
        'photoUrl': '',
        'modeActuel': 'convoyé',
        'peutConvoyer': true,
        'peutEtreConvoye': true,
        'disponible': false,
        'isAdmin': false,
        'createdAt':
            FieldValue.serverTimestamp(),
        'updatedAt':
            FieldValue.serverTimestamp(),
      });

      // --------------------------------------------------------
      // INSCRIPTION TERMINÉE
      // DIRECTEMENT VERS HOME
      // --------------------------------------------------------

      if (!mounted) return;

      _goToHome();

    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      _showError(
        _getAuthErrorMessage(
          e.code,
          e.message,
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showError(
        e.message ??
            'Erreur avec Firebase.',
      );
    } catch (e, stackTrace) {
      debugPrint(
        'ERREUR AUTH : $e',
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
  // NAVIGATION HOME
  // ============================================================

  void _goToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) =>
            const HomeScreen(),
      ),
      (route) => false,
    );
  }

  // ============================================================
  // GOOGLE
  // ============================================================

  Future<void> _signInWithGoogle() async {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'La connexion Google sera disponible prochainement.',
        ),
      ),
    );
  }

  // ============================================================
  // APPLE
  // ============================================================

  Future<void> _signInWithApple() async {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'La connexion Apple sera disponible prochainement.',
        ),
      ),
    );
  }

  // ============================================================
  // ERREURS FIREBASE AUTH
  // ============================================================

  String _getAuthErrorMessage(
    String code,
    String? defaultMessage,
  ) {
    switch (code) {
      case 'user-not-found':
        return 'Aucun compte ne correspond à cet email.';

      case 'wrong-password':
        return 'Email ou mot de passe incorrect.';

      case 'invalid-credential':
        return 'Email ou mot de passe incorrect.';

      case 'invalid-email':
        return 'Adresse email invalide.';

      case 'email-already-in-use':
        return 'Cette adresse email est déjà utilisée.';

      case 'weak-password':
        return 'Le mot de passe doit contenir au moins 6 caractères.';

      case 'operation-not-allowed':
        return 'La connexion Email/Mot de passe n’est pas activée dans Firebase.';

      case 'network-request-failed':
        return 'Problème de connexion Internet.';

      case 'too-many-requests':
        return 'Trop de tentatives. Veuillez patienter quelques instants.';

      case 'user-disabled':
        return 'Ce compte a été désactivé.';

      default:
        return defaultMessage ??
            'Une erreur est survenue.';
    }
  }

  // ============================================================
  // MESSAGE ERREUR
  // ============================================================

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration:
            const Duration(seconds: 4),
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(10),
        ),
      ),
    );
  }

  // ============================================================
  // INTERFACE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final ThemeData theme =
        Theme.of(context);

    final ColorScheme colors =
        theme.colorScheme;

    return Scaffold(
      backgroundColor:
          const Color(0xFFF8F9FA),

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 20,
            ),

            child: Form(
              key: _formKey,

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.stretch,

                children: [

                  // ==================================================
                  // LOGO
                  // ==================================================

                  Center(
                    child: Container(
                      width: 76,
                      height: 76,

                      decoration:
                          BoxDecoration(
                        color: colors.primary
                            .withOpacity(0.12),
                        shape:
                            BoxShape.circle,
                      ),

                      child: Icon(
                        _isLogin
                            ? Icons
                                .lock_outline_rounded
                            : Icons
                                .person_add_alt_1_rounded,

                        size: 38,

                        color:
                            colors.primary,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  // ==================================================
                  // TITRE
                  // ==================================================

                  Text(
                    _isLogin
                        ? 'Connexion'
                        : 'Créer un compte',

                    textAlign:
                        TextAlign.center,

                    style: theme
                        .textTheme
                        .headlineSmall
                        ?.copyWith(
                      fontWeight:
                          FontWeight.bold,
                      color:
                          Colors.black87,
                    ),
                  ),

                  const SizedBox(
                    height: 6,
                  ),

                  Text(
                    _isLogin
                        ? 'Bienvenue sur GoCampus ! Connectez-vous.'
                        : 'Rejoignez la communauté GoCampus.',

                    textAlign:
                        TextAlign.center,

                    style: theme
                        .textTheme
                        .bodyMedium
                        ?.copyWith(
                      color:
                          Colors.black54,
                    ),
                  ),

                  const SizedBox(
                    height: 24,
                  ),

                  // ==================================================
                  // TOGGLE
                  // ==================================================

                  Container(
                    height: 52,

                    padding:
                        const EdgeInsets.all(4),

                    decoration:
                        BoxDecoration(
                      color:
                          const Color(0xFFF0F2F5),

                      borderRadius:
                          BorderRadius.circular(16),
                    ),

                    child: Stack(
                      children: [

                        AnimatedAlign(
                          duration:
                              const Duration(
                            milliseconds: 250,
                          ),

                          curve:
                              Curves.decelerate,

                          alignment: _isLogin
                              ? Alignment.centerLeft
                              : Alignment.centerRight,

                          child:
                              FractionallySizedBox(
                            widthFactor: 0.5,

                            child: Container(
                              decoration:
                                  BoxDecoration(
                                color:
                                    Colors.white,

                                borderRadius:
                                    BorderRadius.circular(
                                  12,
                                ),

                                boxShadow: [
                                  BoxShadow(
                                    color: Colors
                                        .black
                                        .withOpacity(
                                      0.08,
                                    ),
                                    blurRadius: 6,
                                    offset:
                                        const Offset(
                                      0,
                                      2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        Row(
                          children: [

                            Expanded(
                              child:
                                  GestureDetector(
                                behavior:
                                    HitTestBehavior
                                        .opaque,

                                onTap: () {
                                  if (!_isLogin) {
                                    setState(() {
                                      _isLogin =
                                          true;
                                      _formKey
                                          .currentState
                                          ?.reset();
                                    });
                                  }
                                },

                                child: Center(
                                  child: Text(
                                    'Connexion',

                                    style:
                                        TextStyle(
                                      fontWeight:
                                          _isLogin
                                              ? FontWeight.bold
                                              : FontWeight.w600,

                                      color:
                                          _isLogin
                                              ? Colors.black87
                                              : Colors.grey.shade600,

                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            Expanded(
                              child:
                                  GestureDetector(
                                behavior:
                                    HitTestBehavior
                                        .opaque,

                                onTap: () {
                                  if (_isLogin) {
                                    setState(() {
                                      _isLogin =
                                          false;
                                      _formKey
                                          .currentState
                                          ?.reset();
                                    });
                                  }
                                },

                                child: Center(
                                  child: Text(
                                    'Créer un compte',

                                    style:
                                        TextStyle(
                                      fontWeight:
                                          !_isLogin
                                              ? FontWeight.bold
                                              : FontWeight.w600,

                                      color:
                                          !_isLogin
                                              ? Colors.black87
                                              : Colors.grey.shade600,

                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 24,
                  ),

                  // ==================================================
                  // NOM
                  // ==================================================

                  if (!_isLogin) ...[
                    _buildLabel(
                      'Nom complet',
                      theme,
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    TextFormField(
                      controller:
                          _nameController,

                      textCapitalization:
                          TextCapitalization
                              .words,

                      textInputAction:
                          TextInputAction.next,

                      decoration:
                          _buildInputDecoration(
                        hintText:
                            'Ex : Jean Dupont',
                        prefixIcon:
                            Icons
                                .person_outline_rounded,
                      ),

                      validator: (value) {
                        if (value == null ||
                            value.trim()
                                .length <
                                3) {
                          return 'Entrez votre nom complet.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(
                      height: 18,
                    ),
                  ],

                  // ==================================================
                  // EMAIL
                  // ==================================================

                  _buildLabel(
                    'Adresse email',
                    theme,
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  TextFormField(
                    controller:
                        _emailController,

                    keyboardType:
                        TextInputType
                            .emailAddress,

                    textInputAction:
                        TextInputAction.next,

                    decoration:
                        _buildInputDecoration(
                      hintText:
                          'exemple@email.com',
                      prefixIcon:
                          Icons
                              .email_outlined,
                    ),

                    validator: (value) {
                      final String email =
                          value?.trim() ??
                              '';

                      if (email.isEmpty) {
                        return 'Entrez votre email.';
                      }

                      if (!RegExp(
                        r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                      ).hasMatch(email)) {
                        return 'Adresse email invalide.';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(
                    height: 18,
                  ),

                  // ==================================================
                  // MOT DE PASSE
                  // ==================================================

                  _buildLabel(
                    'Mot de passe',
                    theme,
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  TextFormField(
                    controller:
                        _passwordController,

                    obscureText:
                        _obscurePassword,

                    textInputAction:
                        _isLogin
                            ? TextInputAction.done
                            : TextInputAction.next,

                    decoration:
                        _buildInputDecoration(
                      hintText:
                          'Minimum 6 caractères',

                      prefixIcon:
                          Icons
                              .lock_outline_rounded,

                      suffixIcon:
                          IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons
                                  .visibility_outlined
                              : Icons
                                  .visibility_off_outlined,
                        ),

                        onPressed: () {
                          setState(() {
                            _obscurePassword =
                                !_obscurePassword;
                          });
                        },
                      ),
                    ),

                    validator: (value) {
                      if (value == null ||
                          value.length <
                              6) {
                        return 'Minimum 6 caractères requis.';
                      }

                      return null;
                    },

                    onFieldSubmitted:
                        (_) {
                      if (_isLogin &&
                          !_isLoading) {
                        _submitForm();
                      }
                    },
                  ),

                  // ==================================================
                  // TÉLÉPHONE + UNIVERSITÉ
                  // ==================================================

                  if (!_isLogin) ...[
                    const SizedBox(
                      height: 18,
                    ),

                    _buildLabel(
                      'Numéro de téléphone',
                      theme,
                    ),

                    const SizedBox(
                      height: 8,
                    ),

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
                            '+228 90 00 00 00',
                        prefixIcon:
                            Icons
                                .phone_outlined,
                      ),

                      validator: (value) {
                        final String phone =
                            value?.trim() ??
                                '';

                        if (phone.isEmpty) {
                          return 'Entrez votre numéro.';
                        }

                        if (!RegExp(
                          r'^\+?[0-9\s\-]{8,15}$',
                        ).hasMatch(phone)) {
                          return 'Numéro invalide.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(
                      height: 18,
                    ),

                    _buildLabel(
                      'Université / École',
                      theme,
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    DropdownButtonFormField<
                        String>(
                      value:
                          _selectedUniversity,

                      isExpanded: true,

                      decoration:
                          _buildInputDecoration(
                        hintText:
                            'Sélectionnez votre établissement',
                        prefixIcon:
                            Icons
                                .school_outlined,
                      ),

                      items:
                          _universities
                              .map(
                        (university) {
                          return DropdownMenuItem<
                              String>(
                            value:
                                university,

                            child: Text(
                              university,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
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
                        if (value ==
                                null ||
                            value.isEmpty) {
                          return 'Veuillez faire un choix.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(
                      height: 24,
                    ),
                  ],

                  const SizedBox(
                    height: 8,
                  ),

                  // ==================================================
                  // BOUTON PRINCIPAL
                  // ==================================================

                  ElevatedButton(
                    onPressed:
                        _isLoading
                            ? null
                            : _submitForm,

                    style:
                        ElevatedButton.styleFrom(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        vertical: 16,
                      ),

                      backgroundColor:
                          const Color(
                        0xFF00C853,
                      ),

                      foregroundColor:
                          Colors.white,

                      disabledBackgroundColor:
                          const Color(
                        0xFF00C853,
                      ).withOpacity(
                        0.6,
                      ),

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
                              strokeWidth:
                                  2.5,
                              color:
                                  Colors.white,
                            ),
                          )
                        : Text(
                            _isLogin
                                ? 'SE CONNECTER'
                                : 'S’INSCRIRE',

                            style:
                                const TextStyle(
                              fontSize: 16,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                  ),

                  const SizedBox(
                    height: 24,
                  ),

                  // ==================================================
                  // SÉPARATEUR
                  // ==================================================

                  Row(
                    children: [

                      Expanded(
                        child: Divider(
                          color:
                              Colors.grey.shade300,
                        ),
                      ),

                      Padding(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 12,
                        ),

                        child: Text(
                          'OU CONTINUER AVEC',

                          style:
                              TextStyle(
                            fontSize: 12,
                            fontWeight:
                                FontWeight.w600,
                            color:
                                Colors.grey.shade600,
                          ),
                        ),
                      ),

                      Expanded(
                        child: Divider(
                          color:
                              Colors.grey.shade300,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  // ==================================================
                  // GOOGLE / APPLE
                  // ==================================================

                  Row(
                    children: [

                      Expanded(
                        child:
                            OutlinedButton(
                          onPressed:
                              _signInWithGoogle,

                          style:
                              OutlinedButton
                                  .styleFrom(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              vertical: 12,
                            ),

                            backgroundColor:
                                Colors.white,

                            side:
                                BorderSide(
                              color: Colors
                                  .grey
                                  .shade300,
                            ),

                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                14,
                              ),
                            ),
                          ),

                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment
                                    .center,

                            children: [
                              _buildGoogleLogo(),

                              const SizedBox(
                                width: 10,
                              ),

                              const Text(
                                'Google',

                                style:
                                    TextStyle(
                                  color:
                                      Colors.black87,
                                  fontWeight:
                                      FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(
                        width: 12,
                      ),

                      Expanded(
                        child:
                            OutlinedButton(
                          onPressed:
                              _signInWithApple,

                          style:
                              OutlinedButton
                                  .styleFrom(
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              vertical: 12,
                            ),

                            backgroundColor:
                                Colors.black,

                            side:
                                const BorderSide(
                              color:
                                  Colors.black,
                            ),

                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius
                                      .circular(
                                14,
                              ),
                            ),
                          ),

                          child: const Row(
                            mainAxisAlignment:
                                MainAxisAlignment
                                    .center,

                            children: [

                              Icon(
                                Icons.apple,
                                color:
                                    Colors.white,
                                size: 22,
                              ),

                              SizedBox(
                                width: 8,
                              ),

                              Text(
                                'Apple',

                                style:
                                    TextStyle(
                                  color:
                                      Colors.white,
                                  fontWeight:
                                      FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LABEL
  // ============================================================

  Widget _buildLabel(
    String label,
    ThemeData theme,
  ) {
    return Text(
      label,

      style:
          theme.textTheme.titleSmall?.copyWith(
        fontWeight:
            FontWeight.bold,

        color:
            Colors.black87,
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

  // ============================================================
  // LOGO GOOGLE
  // ============================================================

  Widget _buildGoogleLogo() {
    return SizedBox(
      width: 20,
      height: 20,

      child: CustomPaint(
        painter:
            _GoogleLogoPainter(),
      ),
    );
  }
}

// ================================================================
// GOOGLE LOGO PAINTER
// ================================================================

class _GoogleLogoPainter
    extends CustomPainter {
  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final double w =
        size.width;

    final double h =
        size.height;

    final Paint paint =
        Paint()
          ..style =
              PaintingStyle.stroke
          ..strokeWidth =
              w * 0.22;

    paint.color =
        const Color(0xFF4285F4);

    canvas.drawArc(
      Rect.fromLTWH(
        0,
        0,
        w,
        h,
      ),
      -0.5,
      2.0,
      false,
      paint,
    );

    paint.color =
        const Color(0xFF34A853);

    canvas.drawArc(
      Rect.fromLTWH(
        0,
        0,
        w,
        h,
      ),
      1.5,
      1.6,
      false,
      paint,
    );

    paint.color =
        const Color(0xFFFBBC05);

    canvas.drawArc(
      Rect.fromLTWH(
        0,
        0,
        w,
        h,
      ),
      3.1,
      1.2,
      false,
      paint,
    );

    paint.color =
        const Color(0xFFEA4335);

    canvas.drawArc(
      Rect.fromLTWH(
        0,
        0,
        w,
        h,
      ),
      4.3,
      1.4,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) {
    return false;
  }
}

