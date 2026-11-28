# Instrucciones del proyecto

## Contexto

HAI Cube es la app nativa (Swift, SwiftUI y RealityKit) del proyecto HAIcube de HAI Technology: un avatar 3D interactivo (persona o mascota) creado a partir de una foto, que luego se podrá proyectar como holograma en un cubo con IA. Nace del proyecto de título de Angel (`Proyectos_HAITechnology ET.docx`, abril 2024). Se empieza solo por iOS (iOS 17 o superior, identificador `com.haitechnology.haicube`, Team de firma `KXJFC458KX`). Trabaja una sola persona, Angel, que está aprendiendo a programar: explica con palabras simples y en español.

Este repositorio es la carpeta donde está este archivo (la que contiene `HAICube.xcodeproj`). Las rutas de `git add` se escriben desde aquí, por ejemplo `HAICube/DogAvatar.swift`. Inicia Claude Code siempre en esta carpeta.

## 1. Reglas de seguridad y privacidad

- Nunca leas, edites ni subas `Secrets.xcconfig` ni `.env`. Nunca escribas llaves, tokens ni contraseñas en el código. Si más adelante hace falta una llave (por ejemplo de una API de IA), va en `Secrets.xcconfig` (fuera del repositorio) y se lee a través de `Info.plist`; se deja una plantilla `Secrets.example.xcconfig`.
- Las fotos de personas, de mascotas y de familiares (incluidos fallecidos) son datos personales sensibles. No las subas al repositorio ni las dejes en el código, en pruebas, en la bitácora, en commits ni en la memoria de Claude. Los ejemplos de prueba son siempre inventados o imágenes libres de derechos. Cualquier archivo local de pruebas va en `PruebasLocales/`, que está en `.gitignore`.
- El análisis de fotos (Vision, Core ML) se hace en el dispositivo. Ninguna foto ni rasgo extraído se envía a un servicio externo sin preguntar antes a Angel. Si algún día se agrega un servidor o una API de terceros, se propone antes, con qué datos viajarían y cómo se pide el consentimiento.
- Las fotos y avatares de los usuarios se guardan solo en el teléfono, salvo que Angel decida otra cosa de forma explícita. Hay que tener en cuenta la ley chilena de protección de datos personales.
- No se nombra a otras apps ni empresas de la competencia en el código, la documentación, la bitácora ni los commits.

## 2. Alcance

El objetivo actual es un MVP de avatar 3D: foto, análisis en el dispositivo, avatar de plantilla personalizado, interacción y modo cubo de 4 vistas. Si te pido algo fuera de eso, avísame antes de hacerlo. Los módulos nuevos (voz con IA, avatar de persona, formato USDZ desde Blender, hardware del cubo, etc.) se proponen antes de construirlos. Las plantillas 3D definitivas se modelan en Blender y se exportan a USDZ; el avatar procedural actual es solo un marcador de posición. La arquitectura está en `ARQUITECTURA.md`.

## 3. Al empezar una sesión

- Lee `bitacora.md` y `ARQUITECTURA.md` para saber qué se hizo antes.
- Ejecuta `git status`.

## 4. Modo guiado (obligatorio)

Avanza paso a paso, nunca todo de golpe. Estoy aprendiendo.

- Ante un pedido nuevo, antes de escribir código: repite el objetivo en una frase; si quedan decisiones abiertas (cómo se ve, cómo se comporta, qué datos usa), haz de 1 a 3 preguntas cortas, cada una con una opción recomendada, y espera la respuesta antes de editar.
- Si el pedido es grande, divídelo en pasos numerados (máximo 5) y haz solo el paso 1. Empieza cada respuesta con "Paso N de M: <título>".
- Un paso por respuesta: una función pequeña que se pueda probar en el iPhone. No pases al siguiente paso hasta que responda.
- Explica en simple qué hace el código nuevo y por qué lo escribiste así. Muestra el fragmento clave (máximo 20 líneas), con comentarios en español.
- Cierra cada paso con "Sugerencias": 2 o 3 mejoras posibles, con letra (A, B, C), una línea de beneficio por cada una y la que recomiendas marcada. Termina con una sola pregunta: "¿Cuál seguimos?".
- Excepción: si mi mensaje empieza con "Rápido:", puedes hacer varios pasos seguidos sin preguntar. Mantén el commit sugerido y la bitácora.

## 5. Cómo trabajar

- Toca solo los archivos necesarios y dime cuáles tocaste.
- Interfaz en español y comentarios del código en español.
- Swift con `SWIFT_VERSION = 5.0`, destino mínimo iOS 17. Para 3D se usa `ARView` en modo no-AR de RealityKit (la vista `RealityView` exige iOS 18). SceneKit está en desuso: no se usa en código nuevo. Los archivos nuevos dentro de la carpeta `HAICube/` se incluyen solos en el proyecto (carpeta sincronizada): no edites `project.pbxproj`.
- Cada nombre de archivo debe ser único en todo el proyecto.
- Diseño: la letra crece con el tamaño de texto del sistema (estilos de fuente del sistema, no tamaños fijos). Los botones tienen al menos 44 pt de zona táctil. Los componentes de interfaz reutilizables (botones, pastillas, avisos) se crean una sola vez en `HAICube/Componentes/` y no se redefinen por pantalla.
- No agregues librerías ni paquetes de terceros sin preguntar. Se prefieren los frameworks de Apple (RealityKit, Vision, Core ML, ARKit, Model I/O).
- Si un cambio necesita permisos de iOS (cámara, fotos, micrófono), avisa antes y explica qué texto de justificación se pondrá en la configuración del proyecto.
- Compilar y probar: Angel abre el proyecto en Xcode y lo ejecuta en su iPhone conectado. Claude puede comprobar que compila con `xcodebuild` para el Simulador, pero no ve el iPhone: lo que se ve en pantalla me lo cuenta Angel.
- No ejecutes `git commit`, `git push`, `git pull`, `git reset` ni `git checkout`. Esas acciones las hago yo en la terminal.

## 6. Al terminar CADA paso que cambie archivos, sin que te lo pidan

Cierra la respuesta siempre con estas partes, en este orden:

1. Qué cambié: de 1 a 3 líneas simples.
2. Cómo probarlo: 1 línea; di qué buscar en la pantalla del iPhone.
3. Commit sugerido: un bloque listo para pegar en la terminal, con las rutas desde esta carpeta.

```bash
git add <archivos que cambiaron, separados por espacio>
git commit -m "<tipo>: <qué se hizo, en español, máximo 72 caracteres>"
git push
```

4. Sugerencias: las del modo guiado (punto 4), con la pregunta final.

Tipos: feat (función nueva), fix (arreglo), docs (textos y README), style (diseño), refactor (ordenar código), chore (configuración). Si el paso produjo cambios sin relación entre sí, entrega un bloque de commit por cada uno. Incluye siempre `bitacora.md` en el `git add`. Si en la respuesta no cambiaste archivos, no incluyas el commit sugerido.

## 7. Bitácora

Cada paso agrega una línea en `bitacora.md` con este formato: `- <mensaje del commit> | archivos: ... | motivo: ...`. Así, en la próxima sesión, sabes qué se hizo sin que te lo cuente.
