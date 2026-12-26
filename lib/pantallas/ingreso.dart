import 'package:flutter/material.dart';

import '../estado.dart';
import '../estilo.dart';
import '../servidor.dart';

/// Crear una cuenta o entrar a la que ya existe.
class Ingreso extends StatefulWidget {
  const Ingreso({super.key, required this.nueva});

  final bool nueva;

  @override
  State<Ingreso> createState() => _IngresoState();
}

class _IngresoState extends State<Ingreso> {
  final _formulario = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  late bool _nueva = widget.nueva;
  bool _seVe = false;
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_enviando || !_formulario.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _error = null;
    });
    final estado = ConEstado.leer(context), navegador = Navigator.of(context);
    try {
      if (_nueva) {
        await estado.registrarse(_nombre.text.trim(), _correo.text.trim(), _clave.text);
      } else {
        await estado.entrar(_correo.text.trim(), _clave.text);
      }
      navegador.popUntil((r) => r.isFirst);
    } on Aviso catch (a) {
      if (mounted) setState(() => _error = a.texto);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Logo(alto: 30)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formulario,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(_nueva ? 'Crear cuenta' : 'Iniciar sesión', style: textos.headlineMedium),
                    const SizedBox(height: 6),
                    Text(_nueva ? 'Con una cuenta puedes registrar las líneas que conoces.' : 'Entra con tu correo.'),
                    const SizedBox(height: 24),
                    if (_nueva) ...[
                      TextFormField(
                        controller: _nombre,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.name],
                        decoration: const InputDecoration(labelText: 'Nombre'),
                        validator: (v) => v!.trim().length < 2 ? 'Escribe tu nombre' : null,
                      ),
                      const SizedBox(height: 18),
                    ],
                    TextFormField(
                      controller: _correo,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Correo'),
                      validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v!.trim()) ? null : 'Escribe un correo válido',
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _clave,
                      obscureText: !_seVe,
                      autofillHints: [_nueva ? AutofillHints.newPassword : AutofillHints.password],
                      onFieldSubmitted: (_) => _enviar(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        helperText: _nueva ? 'Al menos 8 caracteres' : null,
                        suffixIcon: IconButton(
                          tooltip: _seVe ? 'Ocultar contraseña' : 'Ver contraseña',
                          icon: Icon(_seVe ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _seVe = !_seVe),
                        ),
                      ),
                      validator: (v) => v!.isEmpty ? 'Escribe tu contraseña' : (_nueva && v.length < 8 ? 'Usa al menos 8 caracteres' : null),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(_error!, style: textos.bodyMedium!.copyWith(color: Theme.of(context).colorScheme.error)),
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(onPressed: _enviando ? null : _enviar, child: Text(_enviando ? 'Un momento…' : (_nueva ? 'Crear cuenta' : 'Iniciar sesión'))),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(_nueva ? '¿Ya tienes una cuenta?' : '¿No tienes una cuenta?'),
                        TextButton(
                          onPressed: () => setState(() {
                            _nueva = !_nueva;
                            _error = null;
                          }),
                          child: Text(_nueva ? 'Iniciar sesión' : 'Registrarse'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
