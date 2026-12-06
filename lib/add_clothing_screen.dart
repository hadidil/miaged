import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'clothing_classifier.dart';
import 'clothing_photo.dart';
import 'firestore_store.dart';
import 'vetement.dart';

class AddClothingScreen extends StatefulWidget {
  const AddClothingScreen({super.key, required this.store, required this.uid});

  final FirestoreStore store;
  final String uid;

  @override
  State<AddClothingScreen> createState() => _AddClothingScreenState();
}

class _AddClothingScreenState extends State<AddClothingScreen> {
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _title = TextEditingController();
  final _category = TextEditingController();
  final _size = TextEditingController();
  final _brand = TextEditingController();
  final _price = TextEditingController();
  Uint8List? _photo;
  String? _photoError;
  String? _classificationError;
  String? _saveError;
  bool _preparingPhoto = false;
  bool _classifying = false;
  bool _saving = false;

  bool get _busy => _preparingPhoto || _classifying || _saving;

  @override
  void dispose() {
    _title.dispose();
    _category.dispose();
    _size.dispose();
    _brand.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _preparingPhoto = true;
      _photoError = null;
    });
    try {
      final selected = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxClothingPhotoDimension.toDouble(),
        maxHeight: maxClothingPhotoDimension.toDouble(),
        requestFullMetadata: false,
      );
      if (!mounted || selected == null) return;
      setState(() {
        _photo = null;
        _category.clear();
        _classificationError = null;
        _saveError = null;
      });
      if (await selected.length() > 20 * 1024 * 1024) {
        throw const FormatException('Photo trop volumineuse.');
      }
      final photo = await compressClothingPhoto(await selected.readAsBytes());
      if (!mounted) return;
      setState(() => _photo = photo);
    } catch (error) {
      debugPrint('Préparation de la photo impossible (${error.runtimeType}).');
      if (mounted) {
        setState(
          () => _photoError = 'Impossible de lire ou de compresser cette photo. Choisissez une autre image.',
        );
      }
      return;
    } finally {
      if (mounted) setState(() => _preparingPhoto = false);
    }
    await _classifyPhoto();
  }

  Future<void> _classifyPhoto() async {
    final photo = _photo;
    if (_busy || photo == null) return;
    setState(() {
      _classifying = true;
      _classificationError = null;
      _category.clear();
    });
    try {
      final category = await classifyClothing(photo)
          .timeout(const Duration(seconds: 35));
      if (mounted) _category.text = category;
    } catch (error) {
      debugPrint('Classification impossible (${error.runtimeType}).');
      if (mounted) {
        setState(
          () => _classificationError = switch (error) {
            ClothingClassificationException(:final message) => message,
            TimeoutException() => 'La classification a pris trop de temps.',
            _ => 'Classification indisponible. Vérifiez la connexion ou la configuration Firebase.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _classifying = false);
    }
  }

  Future<void> _save() async {
    final photo = _photo;
    final category = _category.text;
    if (_busy || photo == null || !clothingCategories.contains(category)) {
      return;
    }
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.store.addClothing(
        ownerUid: widget.uid,
        title: _title.text.trim(),
        category: category,
        size: _size.text.trim(),
        brand: _brand.text.trim(),
        price: int.parse(_price.text),
        image: photo,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on FirebaseException catch (error) {
      debugPrint('Enregistrement du vêtement refusé (${error.code}).');
      if (mounted) {
        setState(
          () => _saveError = 'Impossible d’enregistrer le vêtement. Réessayez.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajouter un vêtement')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (photo != null) ...[
                    Image.memory(
                      photo,
                      height: 180,
                      fit: BoxFit.contain,
                      semanticLabel: 'Photo du vêtement',
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton(
                    onPressed: _busy ? null : _pickPhoto,
                    child: Text(
                      photo == null ? 'Choisir une photo' : 'Changer la photo',
                    ),
                  ),
                  if (_preparingPhoto)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(
                        semanticsLabel: 'Préparation de la photo',
                      ),
                    ),
                  if (_photoError case final message?) _errorMessage(message),
                  const SizedBox(height: 16),
                  _textField(_title, 'Titre', maxClothingTitleLength),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _category,
                    readOnly: true,
                    canRequestFocus: false,
                    enableInteractiveSelection: false,
                    decoration: InputDecoration(
                      labelText: 'Catégorie',
                      helperText: _classifying
                          ? 'Classification en cours…'
                          : photo == null
                          ? 'Définie automatiquement à partir de la photo.'
                          : null,
                      suffixIcon: const Icon(Icons.lock_outline),
                    ),
                  ),
                  if (_classifying)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(
                        semanticsLabel: 'Classification en cours',
                      ),
                    ),
                  if (_classificationError case final message?) ...[
                    _errorMessage(message),
                    TextButton(
                      onPressed: _busy ? null : _classifyPhoto,
                      child: const Text('Relancer la classification'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  _textField(_size, 'Taille', maxClothingSizeLength),
                  const SizedBox(height: 12),
                  _textField(_brand, 'Marque', maxClothingBrandLength),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _price,
                    enabled: !_saving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: maxClothingPrice.toString().length,
                    decoration: const InputDecoration(
                      labelText: 'Prix',
                      suffixText: '€',
                      counterText: '',
                    ),
                    validator: (value) {
                      final price = int.tryParse(value ?? '');
                      if (price == null ||
                          price < 1 ||
                          price > maxClothingPrice) {
                        return 'Saisissez un prix entier supérieur à zéro.';
                      }
                      return null;
                    },
                  ),
                  if (_saveError case final message?) _errorMessage(message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _busy || photo == null || _category.text.isEmpty
                        ? null
                        : _save,
                    child: Text(_saving ? 'Enregistrement…' : 'Valider'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label,
    int maxLength,
  ) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      maxLength: maxLength,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label, counterText: ''),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return 'Ce champ est obligatoire.';
        if (text.runes.length > maxLength) {
          return 'Limite de $maxLength caractères.';
        }
        return null;
      },
    );
  }

  Widget _errorMessage(String message) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );
}
