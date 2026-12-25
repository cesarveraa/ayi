# Ayi

App para comparar cómo llegar en minibús, bus, teleférico o taxi: cuánto tarda, cuánto cuesta y cuánto CO₂ emite cada opción. Se puede probar en [cesarveraa.github.io/ayi](https://cesarveraa.github.io/ayi/).

![Un viaje en teleférico con transbordo, comparado con taxi, bus y minibús](docs/ayi.png)

## Qué hace

- Se elige la salida y el destino en el mapa o en una lista.
- Muestra cada forma de llegar, con sus transbordos y lo que se camina.
- Combina medios de transporte cuando así se llega más rápido.
- Permite dibujar líneas nuevas parada por parada. Quedan guardadas en el dispositivo y entran en la comparación.

La ciudad, las líneas y las tarifas son inventadas. Están en [`datos/ciudad.json`](datos/ciudad.json) y se pueden cambiar por otras.

## Historia

Ayi nació en junio de 2024, con Google Maps y Firebase, y se presentó en FUNCTEC. La idea siguió en [ChaskiRoute](https://github.com/cesarveraa/chaskiroute), la versión web, y después en [Bolmi](https://github.com/cesarveraa/bolmi), con apps para pasajeros y conductores.

En 2026 se rehizo para que funcione sin cuentas, claves ni internet. Se agregaron los viajes combinados, el mapa propio y las pruebas. El logo, que es un bus y también una A, viene de la primera versión.

## Cómo correrla

Con [Flutter](https://docs.flutter.dev/get-started/install):

```bash
git clone https://github.com/cesarveraa/ayi.git
cd ayi
flutter run
```

Las pruebas se corren con `flutter test`.

## Cómo está hecha

| Archivo | Qué hay |
| --- | --- |
| [`ruta.dart`](lib/ruta.dart) | La búsqueda con Dijkstra, los precios y las emisiones |
| [`ciudad.dart`](lib/ciudad.dart) | Paradas, líneas y tarifas |
| [`mapa.dart`](lib/mapa.dart) | El mapa, dibujado con código |
| [`panel.dart`](lib/panel.dart) | Las opciones y los pasos de cada viaje |

Los tiempos suman la caminata, una espera promedio y el recorrido a velocidad constante. El CO₂ sale del consumo del vehículo, repartido entre sus pasajeros.

## Límites

- No sirve para viajar en una ciudad real: no usa calles, horarios ni tráfico.
- Se probó en el navegador. Todavía falta probar esta versión en un teléfono Android.

## Equipo

La versión de 2024 la hicimos Cesar Vera y Christian Mendoza. La versión de 2026 es de Cesar Vera.

Letra: [Dosis](https://fonts.google.com/specimen/Dosis), con licencia OFL.

## Contacto

Cesar Vera: [LinkedIn](https://www.linkedin.com/in/cesar-mateo-vera) o [cesar.vera.andrade@gmail.com](mailto:cesar.vera.andrade@gmail.com).
