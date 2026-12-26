import 'package:flutter/material.dart';

import '../estado.dart';
import '../estilo.dart';
import 'ingreso.dart';

class Bienvenida extends StatelessWidget {
  const Bienvenida({super.key});

  @override
  Widget build(BuildContext context) {
    final estado = ConEstado.de(context);
    void ir(bool nueva) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Ingreso(nueva: nueva)));
    final conServidor = estado.servidor.hay;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(30, 56, 30, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      Text('Bienvenido a AYI', style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 64),
                      const Logo(alto: 110),
                      const SizedBox(height: 64),
                      const Text(
                        'Compara cómo llegar en minibús, PumaKatari, teleférico o taxi: cuánto tarda, cuánto cuesta y cuánto CO₂ emite.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),
                      if (conServidor) ...[
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(onPressed: () => ir(true), child: const Text('Registrarse con correo electrónico')),
                        ),
                        const SizedBox(height: 10),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: conServidor ? FilledButton.styleFrom(backgroundColor: const Color(0xFF616161), foregroundColor: Colors.white) : null,
                          onPressed: estado.marcarEntrada,
                          child: Text(conServidor ? 'Continuar sin iniciar sesión' : 'Comenzar'),
                        ),
                      ),
                      if (conServidor) ...[
                        const SizedBox(height: 18),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('¿Ya tienes una cuenta?'),
                            TextButton(onPressed: () => ir(false), child: const Text('Iniciar sesión')),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: IconButton(tooltip: 'Cambiar tema', icon: const Icon(Icons.brightness_6), onPressed: estado.cambiarTema),
            ),
          ],
        ),
      ),
    );
  }
}
