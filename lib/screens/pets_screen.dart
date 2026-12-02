import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:login_rive_animation/screens/login_screen.dart';
import 'package:login_rive_animation/services/pet_api.dart';
import 'package:rive/rive.dart' hide Image;
import 'package:login_rive_animation/screens/settings_screen.dart';
import 'package:login_rive_animation/screens/pet_form_screen.dart';

class PetsScreen extends StatefulWidget {
  const PetsScreen({super.key});

  @override
  State<PetsScreen> createState() => _PetsScreenState();
}

class _PetsScreenState extends State<PetsScreen> {
  late Future<List<dynamic>> _future; // la petición actual
  String _search = ''; // texto del buscador
  String _especie = 'Todas'; // chip seleccionado
  static const _especies = ['Todas', 'Perro', 'Gato'];

  @override
  void initState() {
    super.initState();
    _future = _loadPets();
  }

  Future<List<dynamic>> _loadPets() async {
    final results = await Future.wait([
      PetApi.getPets(),
      Future.delayed(const Duration(milliseconds: 1500)),
    ]);
    return results[0] as List<dynamic>;
  }

  void _reload() {
    setState(() {
      _future = _loadPets();
    });
  }

  List<dynamic> _filter(List<dynamic> pets) {
    return pets.where((p) {
      final nombre = (p['nombre'] ?? '').toString().toLowerCase();
      final coincideNombre = nombre.contains(_search.toLowerCase());
      final coincideEspecie = _especie == 'Todas' || p['especie'] == _especie;
      return coincideNombre && coincideEspecie;
    }).toList();
  }

  Future<void> _openForm([Map<String, dynamic>? pet]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PetFormScreen(pet: pet)),
    );
    if (saved == true) _reload(); // recarga la lista si se guardó
  }

  // DELETE con confirmación
  Future<void> _delete(Map<String, dynamic> pet) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar mascota'),
        content: Text('¿Seguro que quieres eliminar a ${pet['nombre']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await PetApi.deletePet(pet['mascotaId']);
      _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ServerUnavailableException
                ? 'Servidor no disponible'
                : 'No se pudo eliminar: $e',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mascotas de Spring Boot'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Configuración',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Nueva mascota'),
      ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: SearchBar(
              hintText: 'Buscar por nombre',
              leading: const Icon(Icons.search),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: _especies
                  .map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(e),
                        selected: _especie == e,
                        onSelected: (_) => setState(() => _especie = e),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),

          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: RiveAnimation.asset(
                            'assets/loading.riv',
                            artboard: 'Cat playing animation',
                            animations: ['Cat playing animation'],
                            fit: BoxFit.contain,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text('Cargando mascotas...'),
                      ],
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return _ErrorView(
                    offline: snapshot.error is ServerUnavailableException,
                    message: '${snapshot.error}',
                    onRetry: _reload,
                  );
                }

                final pets = _filter(snapshot.data ?? []);
                if (pets.isEmpty) {
                  return const Center(
                    child: Text('No se encontraron mascotas'),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220, // ancho máx. de cada tarjeta
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.62, // más alta que ancha
                  ),
                  itemCount: pets.length,
                  itemBuilder: (context, i) => _PetCard(
                    pet: pets[i],
                    onEdit: () => _openForm(pets[i]),
                    onDelete: () => _delete(pets[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PetCard extends StatelessWidget {
  const _PetCard({
    required this.pet,
    required this.onEdit,
    required this.onDelete,
  });

  final dynamic pet;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final edad = (pet['edad'] as num?)?.toInt() ?? 0;
    final peso = (pet['peso'] as num?)?.toDouble() ?? 0;
    final owner = pet['owner'];
    final esSenior = edad >= 8; // equivalente a "Poco stock"
    final color = esSenior ? Colors.orange : Colors.green;

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Imagen
          Expanded(
            child: Image.network(
              pet['imageUrl'] ?? '',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.pets, size: 48, color: Colors.grey),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nombre
                Text(
                  '${pet['nombre']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                // Espy Re + raza
                Text(
                  '${pet['especie']} · ${pet['raza']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                if (owner != null)
                  Text(
                    'Dueño: ${owner['nombre']} ${owner['apellido']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    // Peso
                    Text(
                      '${peso.toStringAsFixed(1)} kg',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    // Indicador de la edad del perro
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        esSenior ? 'Senior' : '$edad años',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: esSenior
                              ? Colors.orange.shade800
                              : Colors.green.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, size: 20),
                tooltip: 'Editar',
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: Colors.red,
                ),
                tooltip: 'Eliminar',
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.offline,
    required this.message,
    required this.onRetry,
  });

  final bool offline;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            offline
                ? SizedBox(
                    width: 300,
                    height: 260,
                    child: RiveAnimation.asset(
                      'assets/server-error.riv',
                      animations: const ['Untitled 1'],
                      fit: BoxFit.contain,
                    ),
                  )
                : const Icon(Icons.error_outline, size: 72, color: Colors.grey),
            const SizedBox(height: 12),
            Text(
              offline ? 'Servidor no disponible' : 'Algo salió mal',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              offline
                  ? 'No pudimos conectar con el servidor. '
                        'Revisa que Spring Boot esté encendido.'
                  : message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
