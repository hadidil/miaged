import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'add_clothing_screen.dart';
import 'firestore_store.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user, required this.store});

  final User user;
  final FirestoreStore store;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _birthdayText = TextEditingController();
  final _address = TextEditingController();
  final _postalCode = TextEditingController();
  final _city = TextEditingController();
  late Future<void> _profile = _loadProfile();
  DateTime? _birthday;
  bool _busy = false;

  Future<void> _loadProfile() async {
    final data = await widget.store.loadProfile(widget.user.uid);
    if (!mounted) return;
    _birthday = DateTime.tryParse(data['birthday']?.toString() ?? '');
    _birthdayText.text = _birthday == null ? '' : _displayDate(_birthday!);
    _address.text = data['address']?.toString() ?? '';
    _postalCode.text = data['postalCode']?.toString() ?? '';
    _city.text = data['city']?.toString() ?? '';
  }

  @override
  void dispose() {
    _password.dispose();
    _birthdayText.dispose();
    _address.dispose();
    _postalCode.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final firstDate = DateTime(1900);
    final date = _birthday;
    final initialDate =
        date != null && !date.isBefore(firstDate) && !date.isAfter(today)
        ? date
        : DateTime(today.year - 20, today.month, today.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: today,
      helpText: 'Date de naissance',
    );
    if (!mounted || picked == null) return;
    _birthday = picked;
    _birthdayText.text = _displayDate(picked);
  }

  Future<bool> _changePassword(String newPassword) async {
    try {
      await widget.user.updatePassword(newPassword);
      return true;
    } on FirebaseAuthException catch (error) {
      if (error.code != 'requires-recent-login') rethrow;
      if (!mounted) return false;
      var password = '';
      final current = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirmez votre identité'),
          content: TextField(
            autofocus: true,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
            onChanged: (text) => password = text,
            onSubmitted: (text) => Navigator.of(context).pop(text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(password),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      );
      if (current == null || current.isEmpty || !mounted) return false;
      await widget.user.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: widget.user.email!,
          password: current,
        ),
      );
      await widget.user.updatePassword(newPassword);
      return true;
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await widget.store.saveProfile(
        widget.user.uid,
        birthday: _birthday?.toIso8601String().split('T').first ?? '',
        address: _address.text.trim(),
        postalCode: _postalCode.text,
        city: _city.text.trim(),
      );
      if (!mounted) return;
      final newPassword = _password.text;
      if (newPassword.isEmpty) {
        _message('Profil enregistré.');
      } else if (await _changePassword(newPassword)) {
        if (!mounted) return;
        _password.clear();
        _message('Profil et mot de passe enregistrés.');
      } else if (mounted) {
        _message('Profil enregistré. Mot de passe inchangé.');
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final reason = switch (error.code) {
        'weak-password' => 'Choisissez un mot de passe plus robuste.',
        'invalid-credential' ||
        'wrong-password' => 'Le mot de passe actuel est incorrect.',
        'network-request-failed' => 'Vérifiez votre connexion Internet.',
        _ => 'La modification du mot de passe a échoué.',
      };
      _message('Profil enregistré. $reason');
    } on FirebaseException {
      if (mounted) _message('Impossible d’enregistrer le profil. Réessayez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await FirebaseAuth.instance.signOut();
    } on FirebaseException {
      if (mounted) _message('Impossible de vous déconnecter. Réessayez.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openAddClothing() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AddClothingScreen(store: widget.store, uid: widget.user.uid),
      ),
    );
    if (mounted && saved == true) _message('Vêtement ajouté au catalogue.');
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Chargement du profil',
            ),
          );
        }
        final unavailable = snapshot.hasError;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (unavailable) ...[
              const Text('Impossible de charger votre profil.'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () => setState(() => _profile = _loadProfile()),
                child: const Text('Réessayer'),
              ),
            ] else
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      initialValue: widget.user.email ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Login',
                        suffixIcon: Icon(Icons.lock_outline),
                      ),
                      readOnly: true,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: const InputDecoration(
                        labelText: 'Password',
                        hintText: '••••••••',
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        helperText:
                            'À renseigner pour changer le mot de passe.',
                        helperMaxLines: 2,
                      ),
                      validator: (value) =>
                          value != null && value.isNotEmpty && value.length < 6
                          ? 'Saisissez au moins 6 caractères.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _birthdayText,
                      readOnly: true,
                      enabled: !_busy,
                      onTap: _pickBirthday,
                      decoration: const InputDecoration(
                        labelText: 'Anniversaire',
                        hintText: 'JJ/MM/AAAA',
                        suffixIcon: Icon(Icons.calendar_today_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      enabled: !_busy,
                      keyboardType: TextInputType.streetAddress,
                      textInputAction: TextInputAction.next,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Adresse',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _postalCode,
                      enabled: !_busy,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 20,
                      decoration: const InputDecoration(
                        labelText: 'Code postal',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _city,
                      enabled: !_busy,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 100,
                      decoration: const InputDecoration(
                        labelText: 'Ville',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _busy ? null : _save,
                      child: const Text('Valider'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _busy ? null : _openAddClothing,
              child: const Text('Ajouter un vêtement'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : _signOut,
              child: const Text('Se déconnecter'),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(
                  semanticsLabel: 'Opération en cours',
                ),
              ),
          ],
        );
      },
    );
  }
}

String _displayDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';
