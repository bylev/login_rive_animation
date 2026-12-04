import 'package:flutter/material.dart';
import 'package:login_rive_animation/services/pet_api.dart';

class PetFormScreen extends StatefulWidget {
  const PetFormScreen({super.key, this.pet});

  final Map<String, dynamic>? pet;

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final _nombre = TextEditingController(
    text: '${widget.pet?['nombre'] ?? ''}',
  );
  late final _raza = TextEditingController(
    text: '${widget.pet?['raza'] ?? ''}',
  );
  late final _edad = TextEditingController(
    text: '${widget.pet?['edad'] ?? ''}',
  );
  late final _peso = TextEditingController(
    text: '${widget.pet?['peso'] ?? ''}',
  );
  late final _ownerId = TextEditingController(
    text: '${widget.pet?['ownerId'] ?? ''}',
  );
  late final _imageUrl = TextEditingController(
    text: '${widget.pet?['imageUrl'] ?? ''}',
  );
  late String _especie = widget.pet?['especie'] ?? 'Perro';
  late String _sexo = widget.pet?['sexo'] ?? 'Macho';
  bool _saving = false;

  bool get _isEdit => widget.pet != null;

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obligatorio' : null;

  String? _int(String? v) =>
      int.tryParse(v ?? '') == null ? 'Escribe un número entero' : null;

  String? _double(String? v) =>
      double.tryParse(v ?? '') == null ? 'Escribe un número (ej. 4.5)' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final data = {
      'nombre': _nombre.text.trim(),
      'especie': _especie,
      'raza': _raza.text.trim(),
      'sexo': _sexo,
      'edad': int.parse(_edad.text),
      'peso': double.parse(_peso.text),
      'ownerId': int.parse(_ownerId.text),
      'imageUrl': _imageUrl.text.trim().isEmpty ? null : _imageUrl.text.trim(),
    };

    try {
      if (_isEdit) {
        await PetApi.updatePet(widget.pet!['mascotaId'], data);
      } else {
        await PetApi.createPet(data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ServerUnavailableException
                ? 'Servidor no disponible'
                : 'Error al guardar: $e',
          ),
        ),
      );
    }
  }

  Widget _field(
    TextEditingController c,
    String label, {
    String? Function(String?)? validator,
    TextInputType? type,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> onChanged,
  ) {
    final items = {...options, value}.toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        items: items
            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
            .toList(),
        onChanged: (v) => onChanged(v!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Editar mascota' : 'Nueva mascota')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _field(_nombre, 'Nombre', validator: _required),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _dropdown('Especie', _especie, [
                          'Perro',
                          'Gato',
                        ], (v) => setState(() => _especie = v)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _dropdown('Sexo', _sexo, [
                          'Macho',
                          'Hembra',
                        ], (v) => setState(() => _sexo = v)),
                      ),
                    ],
                  ),
                  _field(_raza, 'Raza', validator: _required),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _field(
                          _edad,
                          'Edad (años)',
                          validator: _int,
                          type: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _field(
                          _peso,
                          'Peso (kg)',
                          validator: _double,
                          type: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  _field(
                    _ownerId,
                    'ID del dueño (3 a 7)',
                    validator: _int,
                    type: TextInputType.number,
                  ),
                  _field(
                    _imageUrl,
                    'URL de imagen (Supabase, opcional)',
                    type: TextInputType.url,
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isEdit ? 'Guardar cambios' : 'Crear mascota'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nombre.dispose();
    _raza.dispose();
    _edad.dispose();
    _peso.dispose();
    _ownerId.dispose();
    _imageUrl.dispose();
    super.dispose();
  }
}
