# Ayi

App para comparar cómo llegar por La Paz y El Alto en minibús, PumaKatari, teleférico o taxi: cuánto tarda, cuánto cuesta y cuánto CO₂ emite cada opción.

![Mapa principal, ruta en teleférico, registro de una línea y tema oscuro](docs/ayi.jpg)

## Qué hace

- Busca el viaje desde tu ubicación o desde cualquier plaza, zona, avenida o punto del mapa.
- Compara los cuatro transportes y también los combina, con cada tramo, transbordo y caminata.
- Permite registrar las líneas que conoces, parada por parada. Las usas enseguida y las demás personas las ven cuando se aprueban.
- Se puede usar sin cuenta. Solo hace falta una para registrar líneas.
- Funciona sin conexión con las líneas que quedaron guardadas en el teléfono.
- Tiene tema claro y oscuro.

## Cómo correrla

Con [Flutter](https://docs.flutter.dev/get-started/install) 3.44 o posterior:

```bash
git clone https://github.com/cesarveraa/ayi.git
cd ayi
flutter run
```

Así abre con una red de ejemplo inventada, sin servidor.

### Con el servidor

Ayi usa el mismo servidor que [ChaskiRoute](https://github.com/cesarveraa/chaskiroute). Para tener cuentas y recorridos reales de OpenStreetMap, enciéndelo con Docker:

```bash
git clone https://github.com/cesarveraa/chaskiroute.git
cd chaskiroute
python3 datos/descargar_osm.py
docker compose up --build
```

Después pasa su dirección al abrir la app. Desde el emulador de Android, tu computadora es `10.0.2.2`:

```bash
flutter run --dart-define=SERVIDOR=http://10.0.2.2:8000
```

Las pruebas se corren con `flutter test`.

## Cómo está hecha

| Archivo | Qué hay |
| --- | --- |
| [`red.dart`](lib/red.dart) | La búsqueda en el teléfono, con RAPTOR, los precios y las emisiones |
| [`servidor.dart`](lib/servidor.dart) | Los pedidos al servidor |
| [`estado.dart`](lib/estado.dart) | La sesión, las líneas guardadas y el cambio entre servidor y teléfono |
| [`lugares.dart`](lib/lugares.dart) | El buscador de lugares, que no necesita conexión |
| [`pantallas/`](lib/pantallas) | Cada pantalla de la app |

La búsqueda del teléfono y la del servidor hacen el mismo cálculo, y una prueba comprueba que den los mismos viajes.

## Límites

- Los tiempos son estimados: no hay horarios, tráfico ni datos en tiempo real.
- El taxi se calcula en línea recta con un rodeo promedio.
- Los recorridos de OpenStreetMap pueden estar incompletos o desactualizados.
- Sin conexión, el mapa de fondo solo muestra las partes que ya se vieron.
- Todavía no se puede recuperar una contraseña olvidada.
- Se probó en un emulador de Android. Falta probarla en un teléfono.

## Historia

Ayi nació en junio de 2024, con Google Maps y Firebase, y se presentó en FUNCTEC. La idea siguió en [ChaskiRoute](https://github.com/cesarveraa/chaskiroute), la versión web, y después en [Bolmi](https://github.com/cesarveraa/bolmi), con apps para pasajeros y conductores.

En 2026 se rehizo con las pantallas y los colores de la primera versión, sobre mapas abiertos. Se agregaron el servidor compartido, los viajes combinados, la búsqueda sin conexión y las pruebas.

## Equipo

La versión de 2024 la hicimos Cesar Vera, Christian Mendoza y Jhulianna Tarqui. La versión de 2026 es de Cesar Vera.

Mapa, lugares y recorridos: © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright), con licencia ODbL. Letra: [Dosis](https://fonts.google.com/specimen/Dosis), con licencia OFL.

## Contacto

Cesar Vera: [LinkedIn](https://www.linkedin.com/in/cesar-mateo-vera) o [cesar.vera.andrade@gmail.com](mailto:cesar.vera.andrade@gmail.com).
