import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:login_rive_animation/screens/login_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _formatDate(DateTime? d) {
    if (d == null) return 'Desconocida';
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
  }

  String _providerName(User user) {
    final ids = user.providerData.map((p) => p.providerId);
    if (ids.contains('google.com')) return 'Google';
    if (ids.contains('password')) return 'Correo y contraseña';
    return ids.isEmpty ? 'Desconocido' : ids.join(', ');
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    // Borra todo el historial para no poder regresar con "atrás"
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: user == null
          ? const Center(child: Text('No hay sesión activa'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            // Foto
                            CircleAvatar(
                              radius: 44,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              backgroundImage: user.photoURL != null
                                  ? NetworkImage(user.photoURL!)
                                  : null,
                              child: user.photoURL == null
                                  ? Text(
                                      (user.email ?? '?')[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontSize: 36,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              user.displayName ?? 'Usuario',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              user.email ?? 'Sin correo',
                              style: TextStyle(color: Colors.grey.shade700),
                            ),
                            const Divider(height: 32),
                            _InfoRow(
                              icon: Icons.fingerprint,
                              label: 'UID',
                              value: user.uid,
                              copyable: true,
                            ),
                            _InfoRow(
                              icon: Icons.calendar_today,
                              label: 'Cuenta creada',
                              value: _formatDate(user.metadata.creationTime),
                            ),
                            _InfoRow(
                              icon: Icons.login,
                              label: 'Último acceso',
                              value: _formatDate(user.metadata.lastSignInTime),
                            ),
                            _InfoRow(
                              icon: Icons.verified_user,
                              label: 'Proveedor',
                              value: _providerName(user),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Logout
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.red,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => _logout(context),
                      icon: const Icon(Icons.logout),
                      label: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.copyable = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontSize: 13)),
      subtitle: SelectableText(
        value,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: copyable
          ? IconButton(
              icon: const Icon(Icons.copy, size: 18),
              tooltip: 'Copiar',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('UID copiado')));
              },
            )
          : null,
    );
  }
}
