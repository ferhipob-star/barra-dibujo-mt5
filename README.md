# Barra de Dibujo MT5

Indicador gratuito para MetaTrader 5: una barra flotante con dibujo libre, rectángulos, borrador, deshacer y estilos predefinidos. Más adelante llegarán la herramienta de posición con riesgo (SL/TP, R:R y lotaje por % de riesgo) y el FVG asistido. Es un **indicador** (no un EA), así que convive con un EA en el mismo gráfico.

## Estado

**Versión 1.10 (fase 2).** Barra flotante con lápiz, rectángulo, borrador, estilos, deshacer, ocultar/mostrar y borrar todo. Todavía no hay herramienta de posición ni FVG.

## Instalación

1. En MT5: **Archivo > Abrir carpeta de datos**, y entra en `MQL5\Indicators`.
2. Clona el repositorio ahí:
   ```powershell
   git clone https://github.com/ferhipob-star/barra-dibujo-mt5.git DrawingToolbar
   ```
3. Compila (ver abajo) y arrastra **DrawingToolbar** desde el Navegador al gráfico.

La barra aparece en el borde izquierdo, por debajo del panel de trading de un clic. Se arrastra desde su encabezado (los puntos de arriba) y un clic en el encabezado la contrae a un solo icono; otro clic la expande.

## Herramientas y teclas

| Botón | Tecla | Acción |
|-------|-------|--------|
| Cursor | `Esc` | Sin herramienta: el gráfico se usa con normalidad. `Esc` también cancela el dibujo en curso |
| Lápiz | `P` | Mantén pulsado el botón izquierdo y dibuja. Al soltar, el trazo se simplifica y se guarda |
| Rectángulo | `B` | Clic y arrastre de esquina a esquina. Un clic sin arrastre (menos de 5 px) no crea nada |
| Borrador | `E` | Clic sobre un trazo o rectángulo de la barra para borrarlo entero. Se resalta en magenta al pasar por encima |
| Deshacer | `Z` | Deshace la última creación o borrado visible en esta temporalidad |
| Ocultar/mostrar | `H` | Oculta todos los dibujos de la barra y los vuelve a mostrar. El ojo tachado indica que están ocultos |
| Borrar todo | | Primer clic: el botón se pone rojo 3 segundos. Segundo clic dentro de ese tiempo: borra todos los dibujos. Se puede deshacer con `Z` |

- Pulsar otra vez la tecla de la herramienta activa vuelve al cursor.
- Las teclas solo actúan sin Ctrl, Shift ni Alt, y se pueden cambiar en los parámetros.
- La `R` queda libre a propósito para el indicador de perfil de volumen.
- Mientras hay una herramienta activa se bloquean el desplazamiento del gráfico con el ratón y el arrastre de los niveles SL/TP. Se restauran al volver al cursor y al quitar el indicador.
- Activar una herramienta de dibujo o deshacer vuelve a mostrar los dibujos ocultos. Ocultar vuelve al cursor.

## Estilos

La barra tiene un estilo activo, compartido por el lápiz y el rectángulo: color (6 de la paleta), grosor (1, 2 o 4 px), relleno y extensión a la derecha (estos dos solo afectan a los rectángulos).

Las 3 ranuras guardan un estilo completo:

| Ranura | Por defecto |
|--------|-------------|
| 1 | Azul (`DodgerBlue`), 2 px, sin relleno |
| 2 | Verde (`0,170,110`), 2 px, relleno |
| 3 | Rojo (`220,60,60`), 2 px, relleno |

- **Clic** en una ranura: aplica su estilo.
- **Shift+clic** en una ranura: guarda en ella el estilo activo (color, grosor, relleno y extensión).
- La ranura que coincide con el estilo activo aparece con un anillo blanco.

Las ranuras se guardan en variables globales del terminal y son comunes a todos los gráficos. La posición de la barra, si está contraída, la herramienta y el estilo activos se guardan por gráfico, y se borran al quitar el indicador del gráfico.

## Dibujos

- Todos los objetos llevan el prefijo `DTB_`: la barra nunca toca tus dibujos nativos ni los de otros indicadores.
- Los trazos son segmentos `OBJ_TREND` (`DTB_FH_<id>_<n>`). Se ven en la temporalidad donde se dibujaron y en las menores.
- Los rectángulos son `OBJ_RECTANGLE` (`DTB_RC_<id>`), detrás de las velas y visibles en todas las temporalidades.
- No aparecen en la lista de objetos (Ctrl+B): se gestionan con el borrador y borrar todo.
- Se guardan con el gráfico como objetos normales de MT5 y sobreviven a cambios de temporalidad, recompilaciones y reinicios.

## Parámetros

| Parámetro | Por defecto | Descripción |
|-----------|-------------|-------------|
| Tolerancia de simplificación del lápiz (px) | 2.0 | Ramer-Douglas-Peucker en píxeles; 0 desactiva la simplificación |
| Lápiz, Rectángulo, Borrador, Deshacer, Ocultar/mostrar | P, B, E, Z, H | Una letra o una cifra |
| Salir al cursor | Esc | `Esc` o una letra o cifra |
| Registrar mediciones | No | Escribe en la pestaña Expertos los datos de cada trazo y cada tecla |

## Limitaciones conocidas

- **Deshacer tras reiniciar:** la pila de deshacer vive en memoria. Tras recompilar, cambiar de temporalidad o reiniciar MT5 solo se pueden deshacer creaciones (se reconstruyen desde los nombres de los objetos); los borrados de antes ya no se pueden recuperar.
- **Deshacer solo lo visible:** se deshace la acción más reciente cuyo dibujo se ve en la temporalidad actual. Borrar todo siempre se puede deshacer.
- **Sin transparencia:** MT5 no admite transparencia en los objetos del gráfico. Los rectángulos rellenos van detrás de las velas para no taparlas.
- **Extender a la derecha:** si la build de MT5 no admite `OBJPROP_RAY_RIGHT` en rectángulos, el borde derecho se mueve a la última vela en cada vela nueva. La pestaña Expertos indica al cargar qué modo se usa.
- **Ctrl+Z:** MT5 no entrega `Ctrl+Z` a los indicadores; deshacer es la `Z` sola.
- **Desplazamiento compartido:** si otro indicador también desactiva `CHART_MOUSE_SCROLL` y ambos se solapan en el tiempo, el último en soltar restaura el valor que leyó al empezar.
- Con una herramienta de la barra activa, el gesto de otro indicador sobre el gráfico (por ejemplo, trazar el perfil de volumen con la `R`) también dibuja con la barra. Vuelve al cursor antes.

## Compilación

Desde MetaEditor: abre `DrawingToolbar.mq5` y pulsa **F7**.

Desde la línea de comandos (ajusta la ruta de instalación de MT5):

```powershell
& "C:\Program Files\HFM Metatrader 5\MetaEditor64.exe" /compile:"$PWD\DrawingToolbar.mq5" /log:"$PWD\build.log"
```

El resultado queda en `build.log` (UTF-16). MetaEditor devuelve código de salida 1 incluso cuando compila bien: revisa la línea `Result:`.

Los fuentes van en UTF-8 con BOM (MetaEditor lee mal las tildes sin él) y finales de línea CRLF.

## Estructura

```
DrawingToolbar.mq5      punto de entrada: inputs y reparto de eventos
Include/
  App.mqh               coordina los módulos y decide quién atiende cada evento
  Toolbar.mqh           barra con CCanvas: dibujo, hit-testing, arrastre y tooltips
  Icons.mqh             iconos vectoriales dibujados por código
  ToolManager.mqh       herramienta activa y bloqueo del gráfico
  Freehand.mqh          lápiz: vista previa y guardado de trazos
  RectangleTool.mqh     rectángulo de esquina a esquina
  Eraser.mqh            hit-testing en píxeles y resaltado
  History.mqh           pila de deshacer con copias de las propiedades
  DrawingIndex.mqh      índice en memoria de los dibujos
  Visibility.mqh        visibilidad por temporalidad y ocultar/mostrar
  Styles.mqh            estilo activo, paleta, grosores y ranuras
  Settings.mqh          variables globales del terminal
  ChartLock.mqh         bloqueo y restauración de propiedades del gráfico
  Anchor.mqh            píxel -> tiempo/precio
  Geometry.mqh          simplificación Ramer-Douglas-Peucker
  Segments.mqh          creación de segmentos OBJ_TREND
  Diagnostics.mqh       mediciones opcionales
  Defines.mqh           prefijos, enums y estructuras comunes
docs/testing.md         pruebas y hallazgos de cada fase
```
