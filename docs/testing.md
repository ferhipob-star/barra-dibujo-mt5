# Pruebas y hallazgos

Este documento recoge cómo se probó cada fase en MT5, qué se midió y qué decisiones salieron de ahí.

## Fase 1: prototipo de dibujo libre

Objetivo: medir qué tan preciso y fluido es el dibujo a mano alzada anclado a tiempo/precio antes de construir la barra.

### 1. Cómo funciona el trazo

1. Con el lápiz activo se desactivan `CHART_DRAG_TRADE_LEVELS` (para que un trazo que pase por una línea de SL/TP no la arrastre) y `CHART_MOUSE_SCROLL`. Ambos se restauran al salir de la herramienta y en `OnDeinit`.
2. En cada `CHARTEVENT_MOUSE_MOVE` con el bit 1 de `sparam` activo se captura el píxel y **se ancla de inmediato** a tiempo/precio. Si llega un tick y el gráfico se desplaza a mitad del trazo, los puntos ya capturados no se mueven.
3. La vista previa son segmentos `DTB_PV_<n>`. Un punto nuevo solo se añade a la vista previa si se aleja al menos 2 px del último añadido; el redibujado se limita a uno cada 15 ms.
4. Al soltar: Ramer-Douglas-Peucker en píxeles (iterativo, sin recursión) sobre **todos** los puntos capturados → segmentos `DTB_FH_<id>_<n>`, sin rayos, no seleccionables y sin tooltip. La vista previa se borra.
5. La visibilidad es `OBJPROP_TIMEFRAMES` con todas las banderas de los periodos de duración ≤ el actual.

### 2. Anclaje en el tiempo

La duda inicial era si `ChartXYToTimePrice` redondea el tiempo a la apertura de la vela. Se probaron dos modos: el nativo y uno fraccional (tiempo de vela + fracción del periodo). La sonda demostró que MT5 **ya devuelve un tiempo distinto por píxel**, así que el modo fraccional no aportaba nada y se eliminó en la fase 2.

### 3. Teclado

- `Ctrl+Z` no llega nunca al indicador: MT5 se queda con el atajo. Deshacer es la `Z` sola.
- Las teclas del indicador solo actúan sin Ctrl, Shift ni Alt, para no chocar con atajos de MT5 (`Ctrl+P`, etc.).
- No se usan `Backspace` ni `Delete`: MT5 los usa para borrar objetos seleccionados.

### 4. Pruebas manuales de la fase 1

Gráfico H1 de un par mayor, con el indicador cargado y *Registrar mediciones* activo.

**Funcionamiento básico**

1. Pulsa `P` y dibuja una curva. ¿Se ve la vista previa en vivo y fluida? Al soltar, ¿el trazo queda igual que la vista previa?
2. Mientras dibujas, ¿el gráfico se queda quieto?
3. Pulsa `Esc` a mitad de un trazo: la vista previa desaparece, el lápiz se desactiva y el gráfico vuelve a desplazarse con el ratón.
4. Quita el indicador (Ctrl+I > Eliminar) a mitad de un trazo: ¿el gráfico vuelve a desplazarse?
5. Con el lápiz desactivado, arrastra el gráfico: debe desplazarse con normalidad.
6. Con el lápiz activo, dibuja 3 trazos y pulsa `Z` 3 veces: se borran del último al primero.
7. Pulsa `P` con el foco en el gráfico: ¿se abre algo de MT5? Prueba también `P` mientras escribes en otro campo.
8. Con una posición abierta y el lápiz activo, dibuja encima de la línea de SL/TP: no debe moverse.

**Precisión**

9. Zoom al máximo (escala 5). Dibuja una diagonal lenta en cada modo de anclaje y compara.
10. Repite con el zoom al mínimo.
11. Desplaza el gráfico a izquierda y derecha y cambia el zoom: el trazo debe seguir pegado a las mismas velas y precios.
12. Dibuja en H1 y cambia a M15 y luego a H4: en M15 se ve, en H4 no. Vuelve a H1: sigue ahí.
13. Dibuja un trazo que cruce un fin de semana. Cambia a M5 y a M1: ¿el tramo del hueco se ve razonable?
14. Dibuja en la zona futura, a la derecha de la última vela. Espera nuevas velas: ¿el trazo se queda en su sitio?
15. Recompila el indicador y cierra y abre MT5: los trazos siguen ahí y `Z` todavía los borra.

**Rendimiento**

16. Dibuja unos 50 trazos de longitud variada. ¿Notas lentitud en la vista previa, al soltar, al desplazar el gráfico o al cambiar de temporalidad?

### 5. Resultados de la fase 1

Pruebas hechas por Fer en MT5:

- Pruebas 1 a 7 y 9 a 16 correctas. La 8 (SL/TP) queda pendiente porque no había una posición abierta.
- **Anclaje:** el modo nativo tiene un error máximo de 1 px con el zoom al máximo; el fraccional, de 12 a 16 px, y dibuja escalones. La sonda confirma que `ChartXYToTimePrice` ya devuelve un tiempo distinto por píxel. → Se elimina el modo fraccional.
- **Desplazamiento:** sin bloquear el desplazamiento durante todo el modo, el gráfico se movía un poco al empezar el trazo. Bloqueándolo queda quieto. → El bloqueo queda activo mientras haya una herramienta de dibujo activa.
- **Teclado:** MT5 nunca entrega `Ctrl+Z` al indicador; la `Z` sola sí funciona. → Se quita `Ctrl+Z`.
- **Rendimiento:** 50 trazos en M15 sin lentitud perceptible; 16 ms por trazo (es la resolución de `GetTickCount`, así que el tiempo real puede ser menor).
- **Estético:** la vista previa se veía pixelada y el trazo final más suave. → La vista previa ahora exige 2 px de distancia entre puntos.
