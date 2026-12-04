import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:login_rive_animation/app_colors.dart';
import 'package:login_rive_animation/screens/login_screen.dart';
import 'package:login_rive_animation/services/pet_api.dart';
import 'package:rive/rive.dart' hide Image;
import 'package:supabase_flutter/supabase_flutter.dart' as supa;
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
      Future.delayed(const Duration(milliseconds: 2000)),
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
              await supa.Supabase.instance.client.auth.signOut();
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Saludo
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Text(
              '¡Hola,👋🏻!',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800, color: AppColors.ink),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('Mascotas registradas:'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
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
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 200,
                            height: 200,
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
                    childAspectRatio: 0.6, // más alta que ancha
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
    final esAdulto = edad >= 8; //Edad
    final esPerro = pet['especie'] == 'Perro';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Imagen con esquinas redondeadas
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network(
                  pet['imageUrl'] ?? '',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.background,
                    child: const Icon(
                      Icons.pets,
                      size: 48,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            //Etiqueta especie
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _Tag(
                  text: '${pet['especie']}',
                  color: esPerro ? AppColors.blue : AppColors.pink,
                  textColor: AppColors.ink,
                ),
                _Tag(
                  text: esAdulto ? 'Adulto' : '$edad años',
                  color: esAdulto ? AppColors.peach : Colors.white,
                  textColor: AppColors.ink,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${pet['nombre']}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontSize: 17),
            ),
            // Raza + peso
            Text(
              '${pet['raza']} · ${peso.toStringAsFixed(1)} kg',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            if (owner != null)
              Text(
                'Dueño: ${owner['nombre']} ${owner['apellido']}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            const SizedBox(height: 4),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _RoundIcon(icon: Icons.edit, tooltip: 'Editar', onTap: onEdit),
                const SizedBox(width: 6),
                _RoundIcon(
                  icon: Icons.delete_outline,
                  tooltip: 'Eliminar',
                  onTap: onDelete,
                  color: Colors.red.shade400,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.text,
    required this.color,
    required this.textColor,
  });

  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: textColor,
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color = AppColors.ink,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(side: BorderSide(color: AppColors.pink)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, size: 18, color: color),
          ),
        ),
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            offline
                ? SizedBox(
                    width: 240,
                    height: 200,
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
