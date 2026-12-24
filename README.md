# Barra de Dibujo MT5

Indicador gratuito para MetaTrader 5: una barra flotante con dibujo libre, rectángulos, herramienta de posición con riesgo (SL/TP, R:R y lotaje por % de riesgo), FVG asistido y estilos predefinidos. Es un **indicador** (no un EA), así que convive con un EA en el mismo gráfico.

## Estado

**Prototipo (fase 1).** Por ahora solo trae el dibujo libre a mano alzada, para validar la precisión y la fluidez del anclaje a tiempo/precio. Todavía no hay barra.

| Tecla | Acción |
|-------|--------|
| `P`   | Activa o desactiva el lápiz |
| `Z`   | Con el lápiz activo, borra el último trazo visible en esta temporalidad |
| `Esc` | Cancela el trazo en curso y sale del lápiz |

`Ctrl+Z` queda como alternativa para deshacer, pero MT5 suele interceptarlo antes de que llegue al indicador.

Con el lápiz activo, mantén pulsado el botón izquierdo y dibuja. Al soltar, el trazo se simplifica y se guarda como segmentos de tendencia anclados a tiempo/precio. Se ve en la temporalidad donde se dibujó y en las menores.

Todos los objetos llevan el prefijo `DTB_`: el indicador nunca toca tus dibujos nativos. Los trazos se guardan con el gráfico como objetos normales de MT5.

## Parámetros

| Parámetro | Por defecto | Descripción |
|-----------|-------------|-------------|
| Color del lápiz | DodgerBlue | |
| Grosor (1-5) | 2 | |
| Tolerancia de simplificación (px) | 2.0 | Ramer-Douglas-Peucker en píxeles; 0 desactiva la simplificación |
| Anclaje en el tiempo | Fraccional | `Nativo`: el tiempo que devuelve MT5. `Fraccional`: posición dentro de la vela |
| Bloquear desplazamiento en todo el modo lápiz | No | Si el gráfico se mueve unos píxeles al empezar un trazo, actívalo |
| Registrar mediciones | Sí | Escribe en la pestaña Expertos los datos de cada trazo y cada tecla pulsada (solo en el prototipo) |

## Instalación

1. En MT5: **Archivo > Abrir carpeta de datos**, y entra en `MQL5\Indicators`.
2. Clona el repositorio ahí:
   ```powershell
   git clone https://github.com/ferhipob-star/barra-dibujo-mt5.git DrawingToolbar
   ```
3. Compila (ver abajo) y arrastra **DrawingToolbar** desde el Navegador al gráfico.

## Compilación

Desde MetaEditor: abre `DrawingToolbar.mq5` y pulsa **F7**.

Desde la línea de comandos (ajusta la ruta de instalación de MT5):

```powershell
& "C:\Program Files\HFM Metatrader 5\MetaEditor64.exe" /compile:"$PWD\DrawingToolbar.mq5" /log:"$PWD\build.log"
```

El resultado queda en `build.log` (UTF-16). MetaEditor devuelve código de salida 1 incluso cuando compila bien: revisa la línea `Result:`.

## Estructura

```
DrawingToolbar.mq5      punto de entrada: inputs, teclado y eventos del ratón
Include/
  Defines.mqh           prefijos de objetos y estructura de punto
  Geometry.mqh          simplificación Ramer-Douglas-Peucker
  Anchor.mqh            píxel -> tiempo/precio (modos nativo y fraccional)
  Segments.mqh          creación de segmentos OBJ_TREND
  StrokeStore.mqh       guardar, visibilidad por temporalidad y deshacer
  ChartLock.mqh         bloqueo y restauración de propiedades del gráfico
  Freehand.mqh          máquina de estados del lápiz y vista previa
  Diagnostics.mqh       mediciones del prototipo
docs/prototype-notes.md hallazgos y pruebas de esta fase
```
