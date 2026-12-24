# Notas del prototipo de dibujo libre (fase 1)

Objetivo: medir qué tan preciso y fluido es el dibujo a mano alzada anclado a tiempo/precio antes de construir la barra.

Leyenda: **[código]** se deduce del código o de la documentación de MQL5; **[medir]** queda pendiente de la prueba en MT5. Las mediciones de cada trazo salen en la pestaña **Expertos** con el input *Registrar mediciones* activo.

## 1. Cómo funciona el trazo

1. Con `P` el lápiz se activa. Mientras está activo se desactiva `CHART_DRAG_TRADE_LEVELS`, para que un trazo que pase por una línea de SL/TP no la arrastre. Se restaura al salir.
2. En cada `CHARTEVENT_MOUSE_MOVE` con el bit 1 de `sparam` activo se captura el píxel y **se ancla de inmediato** a tiempo/precio. Si llega un tick y el gráfico se desplaza a mitad del trazo, los puntos ya capturados no se mueven.
3. Al primer punto se desactiva `CHART_MOUSE_SCROLL`. Se restaura al soltar, con `Esc`, al pulsar `P` de nuevo y en `OnDeinit` (también si se quita el indicador a mitad de trazo).
4. La vista previa son segmentos `DTB_PV_<n>`, creados punto a punto. El redibujado se limita a uno cada 15 ms.
5. Al soltar: RDP en píxeles (iterativo, sin recursión) → segmentos `DTB_FH_<id>_<n>`, sin rayos, no seleccionables y sin tooltip. La vista previa se borra.
6. La visibilidad es `OBJPROP_TIMEFRAMES` con todas las banderas de los periodos de duración ≤ el actual.
7. El id del trazo se deduce de los nombres de los objetos que ya hay en el gráfico (el máximo + 1). Así la pila de deshacer sobrevive a cambios de temporalidad, recompilaciones y reinicios de MT5, sin guardar estado aparte.

## 2. ¿`ChartXYToTimePrice` redondea el tiempo a la vela?

**[código]** Sí: la documentación y el uso habitual indican que devuelve la **hora de apertura de la vela** bajo el píxel. Con zoom alto (32 px por vela) eso agrupa 32 píxeles horizontales en un mismo tiempo, y un trazo diagonal se convierte en escalones verticales.

Por eso hay dos modos, en el input **Anclaje en el tiempo**:

- **Nativo**: el tiempo tal cual lo devuelve MT5.
- **Fraccional** (por defecto): `tiempo de vela + fracción × PeriodSeconds()`. La fracción es la distancia en píxeles entre el ratón y la vela (`ChartTimePriceToXY` de la vela devuelta) dividida entre la separación entre velas (`1 << CHART_SCALE`). Si MT5 redondeó a la vela de la derecha, la fracción sale negativa y se recalcula desde la vela anterior. En la zona futura, a la derecha de la última vela, se usa `tiempo - PeriodSeconds()`.

La sonda que se registra tras cada trazo lo confirma o lo desmiente:

```
DTB sonda: separación=32 px | 128 px leídos -> 4 tiempos distintos (0 fuera de la rejilla) | x(vela)=... x(media vela)=... x(vela siguiente)=...
```

- *tiempos distintos ≈ número de velas* → MT5 redondea. Si sale *≈ píxeles*, no redondea y el modo fraccional sobra.
- *x(media vela)* a medio camino entre *x(vela)* y *x(vela siguiente)* → MT5 **dibuja** los tiempos fraccionales interpolados y el modo fraccional funciona. Si *x(media vela) = x(vela)*, MT5 también redondea al dibujar y el fraccional no aporta nada.

La línea de cada trazo incluye el **error máximo** entre el píxel dibujado y el píxel donde MT5 coloca el punto anclado:

```
DTB trazo: EURUSD PERIOD_H1 escala=5 anclaje=DTB_ANCHOR_FRACTION | puntos 240 -> 18 | segmentos 17 en 3 ms | error máx x=0 y=1 px | segmentos totales 340
```

Lo esperado: nativo con `x` hasta la mitad de la separación (16 px con escala 5) y fraccional con `x` de 0-1 px. En `y` de 0-1 px en ambos modos, porque el precio no se redondea.

## 3. Comportamiento en distintas situaciones

| Situación | Expectativa | |
|-----------|-------------|---|
| Zoom alto (escala 4-5) | Nativo: escalones. Fraccional: trazo fiel | [medir] |
| Zoom bajo (escala 0-1) | Ambos modos casi idénticos (1-2 px por vela) | [medir] |
| Desplazar el gráfico tras dibujar | El trazo se mueve con las velas | [medir] |
| Tick a mitad de trazo con autodesplazamiento | Los puntos no saltan (se anclan al capturar) | [código] |
| Cambiar a una temporalidad menor | Se ve, más estirado en horizontal | [medir] |
| Cambiar a una temporalidad mayor | No se ve (por diseño) | [código] |
| Huecos de fin de semana y velas que faltan | MT5 dibuja por índice de vela, no por tiempo lineal. El modo fraccional nunca pasa del final de la propia vela (`fracción < 1`) y usa la vela anterior real (`iBarShift`), así que no debería caer dentro del hueco. Al cambiar a una temporalidad menor, un tramo que cruce el hueco puede verse con otra pendiente | [medir] |
| Escalado de Windows > 100 % | Las coordenadas del ratón y de `ChartXYToTimePrice` deberían ser las mismas (píxeles físicos) | [medir] |

## 4. Rendimiento

- **[código]** Un trazo genera 1 objeto por segmento simplificado. Con 2 px de tolerancia, un trazo típico (100-300 puntos capturados) debería quedar en unos 10-40 segmentos. El valor real aparece como `puntos N -> M` en el registro.
- **[código]** Unos 50 trazos son entre 500 y 2000 objetos `OBJ_TREND`. MT5 maneja miles de objetos, pero el costo de redibujar crece con ellos.
- **[código]** `ObjectsTotal`/`ObjectName` son llamadas síncronas. Calcular el siguiente id y deshacer recorren los objetos del gráfico, y su tiempo crece con el número de segmentos. El `en X ms` del registro incluye ese recorrido.
- **[medir]** Fluidez de la vista previa en trazos largos y con unos 50 trazos en el gráfico.

Si 50 trazos se notan lentos, las opciones para la fase siguiente son: subir la tolerancia por defecto, guardar el id siguiente en una variable global del terminal en vez de recorrer objetos, o dibujar la vista previa en un `CCanvas` en lugar de con objetos.

## 5. Teclado

**Hallazgo de la primera prueba en MT5:** `P` y el lápiz funcionan, pero `Ctrl+Z` no borraba el trazo. Lo más probable es que MT5 intercepte `Ctrl+Z` como atajo propio y el `CHARTEVENT_KEYDOWN` nunca llegue al indicador, o llegue sin la Z.

Cambios:
- Deshacer pasa a la **`Z` sola**, sin Ctrl, Shift ni Alt, y **solo con el lápiz activo**. Fuera del modo lápiz, la `Z` queda libre para MT5 y otros programas.
- `Ctrl+Z` sigue como alternativa, en cualquier modo, por si en alguna versión de MT5 llega.
- `P` también exige que no haya modificadores, para no chocar con `Ctrl+P` (imprimir) ni otros atajos.
- No se usan `Backspace` ni `Delete`: MT5 los usa para borrar objetos seleccionados.

**Diagnóstico:** con *Registrar mediciones* activo, cada `CHARTEVENT_KEYDOWN` se registra así:

```
DTB tecla: código=90 flags=0x002C repeticiones=1 ctrl=no shift=no alt=no lápiz=sí
DTB: deshacer -> trazo borrado
```

- `código`: tecla virtual de Windows (`P`=80, `Z`=90, `Esc`=27, `Ctrl`=17).
- `flags`: el `sparam` del evento, con los bits del `lParam` de `WM_KEYDOWN`: 0-7 código de escaneo, `0x2000` Alt, `0x4000` repetición.
- `ctrl`/`shift`: `TERMINAL_KEYSTATE_CONTROL`/`SHIFT` en el momento del evento.

Si al pulsar `Ctrl+Z` solo aparece `código=17` (Ctrl) y no hay ninguna línea con `código=90`, MT5 se queda con el atajo.

## 6. Decisiones tomadas en el prototipo (revisables)

- **Deshacer** borra el trazo más reciente **visible en la temporalidad actual**, no el último globalmente. Así no se elimina a ciegas un trazo que no se está viendo.
- **CHART_EVENT_MOUSE_MOVE** se activa en `OnInit` y no se desactiva al salir, porque un EA del mismo gráfico puede necesitarlo.
- Al quitar el indicador, los trazos terminados **siempre** se conservan, sea cual sea el motivo de `OnDeinit`, no solo con `REASON_CHARTCHANGE` y `REASON_RECOMPILE`. Así funciona la persistencia v1 ("se guardan con el gráfico"). Solo se limpia la vista previa.
- `OBJPROP_HIDDEN` no se activa: los trazos aparecen en la lista de objetos (Ctrl+B), y el usuario puede borrarlos desde ahí.
- La versión es `1.00` porque el Market exige el formato `xxx.yyy` (`0.10` daba la advertencia 68).

## 7. Pruebas manuales en MT5

Prepara un gráfico H1 de un par mayor, con el indicador cargado y *Registrar mediciones* activo. Abre la pestaña **Expertos** de la caja de herramientas.

**Funcionamiento básico**
1. Pulsa `P` y dibuja una curva. ¿Se ve la vista previa en vivo y fluida? Al soltar, ¿el trazo queda igual que la vista previa?
2. Mientras dibujas, ¿el gráfico se queda quieto? ¿Se mueve unos píxeles justo al empezar? Si es así, repite con *Bloquear desplazamiento en todo el modo lápiz* = true.
3. Pulsa `Esc` a mitad de un trazo: la vista previa desaparece, el lápiz se desactiva y el gráfico vuelve a desplazarse con el ratón.
4. Quita el indicador (Ctrl+I > Eliminar) a mitad de un trazo: ¿el gráfico vuelve a desplazarse?
5. Con el lápiz desactivado, arrastra el gráfico: debe desplazarse con normalidad.
6. Con el lápiz activo, dibuja 3 trazos y pulsa `Z` 3 veces: se borran del último al primero y cada pulsación deja una línea `DTB: deshacer`. Sal del lápiz y pulsa `Z`: no debe borrar nada. Pulsa también `Ctrl+Z` y copia las líneas `DTB tecla` que aparezcan, o di si no aparece ninguna.
7. Pulsa `P` con el foco en el gráfico: ¿se abre algo de MT5, como la navegación rápida? Prueba también `P` mientras escribes en otro campo (por ejemplo, en la ventana de nueva orden).
8. Con una posición abierta y el lápiz activo, dibuja encima de la línea de SL/TP: no debe moverse.

**Precisión**
9. Zoom al máximo (escala 5). Dibuja una diagonal lenta en modo **Fraccional** y otra en modo **Nativo**. ¿Cuál se ve mejor? Copia las dos líneas `DTB trazo` y la `DTB sonda`.
10. Repite con el zoom al mínimo.
11. Desplaza el gráfico a izquierda y derecha y cambia el zoom: el trazo debe seguir pegado a las mismas velas y precios.
12. Dibuja en H1 y cambia a M15 y luego a H4: en M15 se ve, en H4 no. Vuelve a H1: sigue ahí.
13. Dibuja un trazo que cruce un fin de semana (en H1 o M15). Cambia a M5 y a M1: ¿el tramo del hueco se ve razonable?
14. Dibuja en la zona futura, a la derecha de la última vela. Espera unos ticks y nuevas velas: ¿el trazo se queda en su sitio?
15. Recompila el indicador y cierra y abre MT5: los trazos siguen ahí y, con el lápiz activo, `Z` todavía los borra.

**Rendimiento**
16. Dibuja unos 50 trazos de longitud variada. ¿Notas lentitud en la vista previa, al soltar, al desplazar el gráfico o al cambiar de temporalidad? Copia el `segmentos totales` y el `en X ms` del último trazo.

Pásame las líneas `DTB` del registro de las pruebas 6, 9, 10 y 16, y qué modo de anclaje se ve mejor.
