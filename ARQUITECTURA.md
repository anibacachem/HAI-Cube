# Arquitectura

App iOS 17+ en SwiftUI. El 3D usa RealityKit con `ARView` en modo no-AR. Todo el análisis de fotos ocurre en el dispositivo.

## Flujo

Foto (PhotosPicker) → `SubjectAnalyzer` (Vision segmenta al sujeto y calcula su color promedio y su proporción ancho/alto) → `AvatarModel.tint`, `AvatarModel.secondaryTint` (segundo color: patas, pecho y hocico) y `AvatarModel.aspect` → `DogAvatar` se repinta y ajusta el largo y grosor del cuerpo → `AvatarView` lo muestra y anima.

## Archivos (carpeta `HAICube/`)

| Archivo | Qué hace |
|---|---|
| `HAICubeApp.swift` | Punto de entrada de la app. |
| `ContentView.swift` | Pantalla principal: botón de foto, interruptor del modo cubo, mensajes de estado. |
| `AvatarModel.swift` | Estado compartido del avatar: color, giro (`yaw`) y momento del último salto. Lo leen todas las vistas 3D. |
| `AvatarView.swift` | Vista 3D (`ARView` no-AR). Cámara, luz, gestos (arrastrar gira, tocar salta). `yawOffset` permite ver el mismo avatar desde otro lado. |
| `DogAvatar.swift` | Perro de la plantilla y su animación: respiración, cabeceo, cola, salto. Carga `Modelos/PerroBase.usdz` y tiñe las piezas por nombre; si el archivo falta, usa un perro procedural de respaldo. |
| `Modelos/PerroBase.usdz` | Perro modelado en Blender: 13 piezas con nombre (Cuerpo, Cabeza, Hocico, Oreja_I/D, Pata_*, Cola, etc.) y 4 materiales (`Perro_Primario`, `Perro_Hocico`, `Perro_Acento`, `Perro_Oscuro`). |
| `CubeModeView.swift` | Modo cubo: 4 vistas del avatar en cruz, orientadas al centro, para simular la pirámide invertida. |
| `SubjectAnalyzer.swift` | Segmentación del sujeto con Vision y color dominante. |

## Decisiones

- `ARView` no-AR en vez de `RealityView`, porque `RealityView` en iOS exige iOS 18 y el mínimo es iOS 17.
- Avatar de plantilla parametrizada: no existe una API de Apple que convierta una sola foto en un modelo 3D fiel. La foto controla color y, más adelante, proporciones y patrón del pelaje.
- Las plantillas definitivas se modelarán en Blender y se exportarán a USDZ, manteniendo la misma interfaz que `DogAvatar` (`apply(tint:)`, `update(time:yaw:jumpStart:)`).

## Pendiente

- Más plantillas de mascota en Blender (gato, etc.). El proyecto es solo de mascotas: no habrá plantilla de persona.
- Proporciones más finas desde la foto (blendshapes en Blender: orejas, hocico).
- Voz y asistente con IA.
