import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/trajet_service.dart';

class PublierTrajetScreen extends StatefulWidget {
  final UserModel user;

  const PublierTrajetScreen({
    super.key,
    required this.user,
  });

  @override
  State<PublierTrajetScreen> createState() => _PublierTrajetScreenState();
}

class _PublierTrajetScreenState extends State<PublierTrajetScreen> {
  final _formKey = GlobalKey<FormState>();

  // ============================================================
  // CONTRÔLEURS
  // ============================================================

  final TextEditingController _departController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _descriptionVehiculeController =
      TextEditingController();
  final TextEditingController _couleurController = TextEditingController();
  final TextEditingController _immatriculationController = TextEditingController();
  final TextEditingController _prixController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  // ============================================================
  // SERVICE
  // ============================================================

  final TrajetService _trajetService = TrajetService();

  // ============================================================
  // VARIABLES
  // ============================================================

  String _modeDeplacement = 'voiture';
  int _places = 1;
  DateTime? _dateDepart;
  TimeOfDay? _heureDepart;
  bool _loading = false;

  String _typeTrajet = 'aller';

  String get _universite {
    return widget.user.universite.trim();
  }

  int get _maxPlaces {
    switch (_modeDeplacement) {
      case 'voiture':
        return 3;
      case 'moto':
        return 1;
      case 'autre':
        return 20;
      default:
        return 3;
    }
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _destinationController.text = _universite;
  }

  // ============================================================
  // CHANGER ALLER / RETOUR
  // ============================================================

  void _changerTypeTrajet(String type) {
    if (_typeTrajet == type) return;

    setState(() {
      _typeTrajet = type;

      if (type == 'aller') {
        if (_departController.text == _universite) {
          _departController.text = _destinationController.text == _universite
              ? ''
              : _destinationController.text;
        }
        _destinationController.text = _universite;
      } else {
        if (_destinationController.text == _universite) {
          _destinationController.text = _departController.text == _universite
              ? ''
              : _departController.text;
        }
        _departController.text = _universite;
      }
    });
  }

  // ============================================================
  // CHANGER MODE
  // ============================================================

  void _changerMode(String? value) {
    if (value == null) return;

    setState(() {
      _modeDeplacement = value;
      if (_places > _maxPlaces) {
        _places = _maxPlaces;
      }
    });
  }

  // ============================================================
  // VÉRIFICATION DATE + HEURE (ANTI-PASSÉ)
  // ============================================================

  bool _estDateHeureValide({bool afficherErreur = true}) {
    if (_dateDepart == null || _heureDepart == null) {
      return false;
    }

    final maintenant = DateTime.now();

    final dateHeureChoisie = DateTime(
      _dateDepart!.year,
      _dateDepart!.month,
      _dateDepart!.day,
      _heureDepart!.hour,
      _heureDepart!.minute,
    );

    // Marge de 2 minutes pour éviter les problèmes de latence
    if (dateHeureChoisie.isBefore(maintenant.add(const Duration(minutes: 2)))) {
      if (afficherErreur && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Vous ne pouvez pas publier un trajet dans le passé.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }

    return true;
  }

  // ============================================================
  // CHOISIR LA DATE
  // ============================================================

  Future<void> _choisirDate() async {
    final maintenant = DateTime.now();
    final aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );

    final date = await showDatePicker(
      context: context,
      firstDate: aujourdHui,
      lastDate: aujourdHui.add(const Duration(days: 365)),
      initialDate: _dateDepart ?? aujourdHui,
    );

    if (date == null) return;

    setState(() {
      _dateDepart = date;
    });

    // Si une heure était déjà choisie, on revalide
    if (_heureDepart != null && !_estDateHeureValide()) {
      setState(() {
        _heureDepart = null;
      });
    }
  }

  // ============================================================
  // CHOISIR L'HEURE
  // ============================================================

  Future<void> _choisirHeure() async {
    final heure = await showTimePicker(
      context: context,
      initialTime: _heureDepart ?? TimeOfDay.now(),
    );

    if (heure == null) return;

    setState(() {
      _heureDepart = heure;
    });

    // Vérification immédiate
    if (!_estDateHeureValide()) {
      setState(() {
        _heureDepart = null;
      });
    }
  }

  // ============================================================
  // PUBLIER
  // ============================================================

  Future<void> _publier() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_universite.isEmpty) {
      _message('Votre université n’est pas renseignée dans votre profil.');
      return;
    }

    if (_dateDepart == null) {
      _message('Veuillez choisir la date du trajet.');
      return;
    }

    if (_heureDepart == null) {
      _message('Veuillez choisir l’heure du trajet.');
      return;
    }

    // ← Blocage des trajets dans le passé
    if (!_estDateHeureValide()) {
      return;
    }

    if (_typeTrajet == 'aller') {
      if (_departController.text.trim().isEmpty) {
        _message('Veuillez indiquer votre point de départ.');
        return;
      }
      _destinationController.text = _universite;
    } else {
      if (_destinationController.text.trim().isEmpty) {
        _message('Veuillez indiquer votre destination.');
        return;
      }
      _departController.text = _universite;
    }

    setState(() {
      _loading = true;
    });

    try {
      final dateComplete = DateTime(
        _dateDepart!.year,
        _dateDepart!.month,
        _dateDepart!.day,
        _heureDepart!.hour,
        _heureDepart!.minute,
      );

      final prix = double.tryParse(
        _prixController.text.trim().replaceAll(',', '.'),
      );

      if (prix == null || prix < 0) {
        throw Exception('Le prix indiqué est invalide.');
      }

      await _trajetService.publierTrajet(
        depart: _departController.text.trim(),
        destination: _destinationController.text.trim(),
        latitudeDepart: 0,
        longitudeDepart: 0,
        latitudeDestination: 0,
        longitudeDestination: 0,
        dateDepart: dateComplete,
        heureDepart: _heureDepart!.format(context),
        placesTotales: _places,
        prix: prix,
        modeDeplacement: _modeDeplacement,
        descriptionVehicule: _descriptionVehiculeController.text.trim(),
        couleurVehicule: _couleurController.text.trim(),
        immatriculation: _immatriculationController.text.trim(),
        description: _descriptionController.text.trim(),
      );

      if (!mounted) return;

      _message(
        'Trajet ${_typeTrajet == 'aller' ? 'ALLER' : 'RETOUR'} publié avec succès !',
        success: true,
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      _message(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _message(String message, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    _departController.dispose();
    _destinationController.dispose();
    _descriptionVehiculeController.dispose();
    _couleurController.dispose();
    _immatriculationController.dispose();
    _prixController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ============================================================
  // BOUTON ALLER / RETOUR
  // ============================================================

  Widget _typeButton(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? colors.primary.withOpacity(0.12) : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colors.primary : colors.outline.withOpacity(0.3),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? colors.primary : colors.onSurfaceVariant,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? colors.primary : colors.onSurface,
              ),
            ),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final bool estAller = _typeTrajet == 'aller';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Proposer un trajet'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Votre trajet',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choisissez d’abord le sens de votre trajet.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 25),

              // ALLER / RETOUR
              Row(
                children: [
                  Expanded(
                    child: _typeButton(
                      context,
                      icon: Icons.arrow_forward_rounded,
                      title: 'ALLER',
                      subtitle: 'Vers mon université',
                      selected: _typeTrajet == 'aller',
                      onTap: () => _changerTypeTrajet('aller'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _typeButton(
                      context,
                      icon: Icons.arrow_back_rounded,
                      title: 'RETOUR',
                      subtitle: 'Depuis mon université',
                      selected: _typeTrajet == 'retour',
                      onTap: () => _changerTypeTrajet('retour'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // UNIVERSITÉ
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.school_outlined, color: colors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Votre université',
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurface.withOpacity(0.55),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _universite.isEmpty
                                ? 'Université non renseignée'
                                : _universite,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // DÉPART
              TextFormField(
                controller: _departController,
                enabled: estAller,
                decoration: InputDecoration(
                  labelText: 'Départ',
                  hintText: estAller ? 'Ex : Adidogomé' : 'Votre université',
                  prefixIcon: const Icon(Icons.my_location_rounded),
                  suffixIcon: !estAller ? const Icon(Icons.lock_outline) : null,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indiquez le lieu de départ.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              // DESTINATION
              TextFormField(
                controller: _destinationController,
                enabled: !estAller,
                decoration: InputDecoration(
                  labelText: 'Destination',
                  hintText: estAller ? 'Votre université' : 'Ex : Lomé Centre',
                  prefixIcon: const Icon(Icons.location_on_rounded),
                  suffixIcon: estAller ? const Icon(Icons.lock_outline) : null,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indiquez la destination.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 25),

              // MOYEN DE DÉPLACEMENT
              Text(
                'Moyen de déplacement',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _modeDeplacement,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.directions_car),
                ),
                items: const [
                  DropdownMenuItem(value: 'voiture', child: Text('🚗 Voiture')),
                  DropdownMenuItem(value: 'moto', child: Text('🏍️ Moto')),
                  DropdownMenuItem(value: 'autre', child: Text('🚌 Autre')),
                ],
                onChanged: _changerMode,
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descriptionVehiculeController,
                decoration: const InputDecoration(
                  labelText: 'Description du moyen',
                  hintText: 'Ex : Toyota Corolla',
                  prefixIcon: Icon(Icons.directions_car_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Décrivez votre moyen de déplacement.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _couleurController,
                decoration: const InputDecoration(
                  labelText: 'Couleur',
                  hintText: 'Ex : Noir',
                  prefixIcon: Icon(Icons.palette_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indiquez la couleur.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _immatriculationController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Immatriculation',
                  hintText: 'Ex : TG-1234-AB',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indiquez l’immatriculation.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 25),

              // PLACES
              Text(
                'Places disponibles',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _modeDeplacement == 'voiture'
                    ? 'Voiture : maximum 3 places'
                    : _modeDeplacement == 'moto'
                        ? 'Moto : maximum 1 place'
                        : 'Autre : choisissez le nombre de places',
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  IconButton(
                    onPressed:
                        _places > 1 ? () => setState(() => _places--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '$_places',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _places < _maxPlaces
                        ? () => setState(() => _places++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // DATE
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month),
                title: Text(
                  _dateDepart == null
                      ? 'Choisir la date'
                      : '${_dateDepart!.day.toString().padLeft(2, '0')}/'
                          '${_dateDepart!.month.toString().padLeft(2, '0')}/'
                          '${_dateDepart!.year}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _choisirDate,
              ),

              // HEURE
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.access_time),
                title: Text(
                  _heureDepart == null
                      ? 'Choisir l’heure'
                      : _heureDepart!.format(context),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _choisirHeure,
              ),

              const SizedBox(height: 20),

              // PRIX
              TextFormField(
                controller: _prixController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Prix',
                  hintText: 'Ex : 500',
                  suffixText: 'FCFA',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Indiquez le prix.';
                  }
                  final prix = double.tryParse(
                    value.replaceAll(',', '.').trim(),
                  );
                  if (prix == null || prix < 0) {
                    return 'Prix invalide.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // DESCRIPTION
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description du trajet',
                  hintText: 'Informations supplémentaires...',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),

              const SizedBox(height: 30),

              // RÉSUMÉ
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.tertiary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Résumé',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _typeTrajet == 'aller'
                          ? 'ALLER : Départ → $_universite'
                          : 'RETOUR : $_universite → Destination',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // BOUTON
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _publier,
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Publier le trajet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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