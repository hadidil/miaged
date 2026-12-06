import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'firestore_store.dart';
import 'profile_screen.dart';
import 'vetement.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.user});

  final User user;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  static const _titles = ['MIAGED', 'Panier', 'Mon profil'];
  late final _store = FirestoreStore(FirebaseFirestore.instance);
  late Stream<List<Vetement>> _catalogue = _store.clothes();
  int _tab = 0;

  Widget _buildTab() {
    if (_tab == 2) {
      return ProfileScreen(user: widget.user, store: _store);
    }

    return StreamBuilder<List<Vetement>>(
      stream: _catalogue,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (_tab == 1) {
            return const _ShopMessage(
              'Impossible de charger les vêtements du panier.',
            );
          }
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Le catalogue est indisponible.'),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      setState(() => _catalogue = _store.clothes()),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          );
        }
        final clothes = snapshot.data;
        if (clothes == null) {
          return const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Chargement des vêtements',
            ),
          );
        }
        if (_tab == 1) {
          return _Cart(clothes: clothes, store: _store, uid: widget.user.uid);
        }
        return _Catalogue(
          clothes: clothes,
          onOpen: (clothing) => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => _ClothingDetail(
                clothing: clothing,
                addToCart: () => _store.addToCart(widget.user.uid, clothing.id),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_tab])),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _tab == 2 ? 560 : 760),
            child: _buildTab(),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (index) => setState(() => _tab = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.store), label: 'Acheter'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Panier',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

class _Catalogue extends StatelessWidget {
  const _Catalogue({required this.clothes, required this.onOpen});

  final List<Vetement> clothes;
  final ValueChanged<Vetement> onOpen;

  @override
  Widget build(BuildContext context) {
    if (clothes.isEmpty) {
      return const _ShopMessage('Aucun vêtement dans le catalogue.');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: clothes.length,
      itemBuilder: (context, index) {
        final clothing = clothes[index];
        return Card(
          clipBehavior: Clip.antiAlias,
          child: _ClothingTile(
            clothing,
            onTap: () => onOpen(clothing),
            trailing: const Icon(Icons.chevron_right),
          ),
        );
      },
    );
  }
}

class _ClothingDetail extends StatefulWidget {
  const _ClothingDetail({required this.clothing, required this.addToCart});

  final Vetement clothing;
  final Future<void> Function() addToCart;

  @override
  State<_ClothingDetail> createState() => _ClothingDetailState();
}

class _ClothingDetailState extends State<_ClothingDetail> {
  bool _adding = false;

  Future<void> _addToCart() async {
    setState(() => _adding = true);
    try {
      await widget.addToCart();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vêtement ajouté au panier.')),
      );
    } on FirebaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajout impossible. Réessayez.')),
      );
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clothing = widget.clothing;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.onPrimary,
          ),
          icon: const BackButtonIcon(),
          label: const Text('Retour'),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ClothingPhoto(clothing, height: 240, fit: BoxFit.contain),
                const SizedBox(height: 16),
                Text(clothing.title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('Catégorie : ${clothing.category}'),
                const SizedBox(height: 4),
                Text('Taille : ${clothing.size}'),
                const SizedBox(height: 4),
                Text('Marque : ${clothing.brand}'),
                const SizedBox(height: 4),
                Text('Prix : ${_price(context, clothing.price)}'),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _adding ? null : _addToCart,
                  icon: _adding
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.shopping_bag_outlined),
                  label: Text(
                    _adding ? 'Ajout en cours…' : 'Ajouter au panier',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Cart extends StatefulWidget {
  const _Cart({required this.clothes, required this.store, required this.uid});

  final List<Vetement> clothes;
  final FirestoreStore store;
  final String uid;

  @override
  State<_Cart> createState() => _CartState();
}

class _CartState extends State<_Cart> {
  late final Stream<List<String>> _cart = widget.store.cartIds(widget.uid);
  final _removing = <String>{};

  Future<void> _remove(String id) async {
    setState(() => _removing.add(id));
    try {
      await widget.store.removeFromCart(widget.uid, id);
    } on FirebaseException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Retrait impossible. Réessayez.')),
      );
    } finally {
      if (mounted) setState(() => _removing.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: _cart,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _ShopMessage('Impossible de charger votre panier.');
        }
        final ids = snapshot.data;
        if (ids == null) {
          return const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Chargement du panier',
            ),
          );
        }
        final catalogue = {for (final item in widget.clothes) item.id: item};
        final total = ids.fold(
          0,
          (subtotal, id) => subtotal + (catalogue[id]?.price ?? 0),
        );
        return Column(
          children: [
            Expanded(
              child: ids.isEmpty
                  ? const _ShopMessage('Votre panier est vide.')
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: ids.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final id = ids[index];
                        final item = catalogue[id];
                        final removeButton = IconButton(
                          onPressed: _removing.contains(id)
                              ? null
                              : () => _remove(id),
                          tooltip: item == null
                              ? 'Retirer le vêtement indisponible'
                              : 'Retirer ${item.title} du panier',
                          icon: const Icon(Icons.close),
                        );
                        return item == null
                            ? ListTile(
                                title: const Text('Vêtement indisponible'),
                                trailing: removeButton,
                              )
                            : _ClothingTile(item, trailing: removeButton);
                      },
                    ),
            ),
            const Divider(height: 1),
            ListTile(
              title: const Text('Total général'),
              trailing: Text(_price(context, total)),
            ),
          ],
        );
      },
    );
  }
}

class _ClothingPhoto extends StatelessWidget {
  const _ClothingPhoto(
    this.clothing, {
    this.width,
    required this.height,
    this.fit = BoxFit.cover,
  });

  final Vetement clothing;
  final double? width;
  final double height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.memory(
      clothing.image,
      width: width,
      height: height,
      fit: fit,
      semanticLabel: clothing.title,
      errorBuilder: (context, _, _) => SizedBox(
        width: width,
        height: height,
        child: const Center(
          child: Icon(
            Icons.broken_image_outlined,
            semanticLabel: 'Photo indisponible',
          ),
        ),
      ),
    );
  }
}

class _ClothingTile extends StatelessWidget {
  const _ClothingTile(this.clothing, {required this.trailing, this.onTap});

  final Vetement clothing;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      isThreeLine: true,
      leading: _ClothingPhoto(clothing, width: 56, height: 56),
      title: Text(clothing.title, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Taille ${clothing.size}'),
          Text(_price(context, clothing.price)),
        ],
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

class _ShopMessage extends StatelessWidget {
  const _ShopMessage(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

String _price(BuildContext context, int euros) =>
    '${MaterialLocalizations.of(context).formatDecimal(euros)}\u00a0€';
