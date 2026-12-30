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

## Fase 2: barra flotante

### 1. Decisiones de diseño (revisables)

- **Un estilo activo compartido** por el lápiz y el rectángulo. Clic en una ranura lo sustituye entero.
- **Relleno y extensión:** se añadieron dos botones pequeños bajo los grosores (rellenar y extender a la derecha); sin ellos no habría forma de cambiar esas opciones de una ranura. Shift+clic guarda en la ranura el estilo completo, incluidas estas dos opciones.
- **Grosores** de 1, 2 y 4 px. **Paleta:** azul, verde, rojo, amarillo, morado y gris.
- **Botones de herramienta:** seleccionan; las teclas alternan (pulsar `P` con el lápiz activo vuelve al cursor). `Esc` cancela lo que esté en curso y vuelve al cursor.
- **Deshacer (`Z`) funciona en cualquier modo**, también con el cursor, porque ahora la barra está siempre presente.
- **Ocultar** vuelve al cursor; activar una herramienta de dibujo o deshacer vuelve a mostrar los dibujos.
- **Al quitar el indicador** (o cerrar el gráfico) con los dibujos ocultos, se vuelven a mostrar: sin el indicador no habría forma de recuperarlos. También se borran las variables globales de ese gráfico.
- **Extender a la derecha:** la marca se guarda en `OBJPROP_ZORDER = 1` del rectángulo (los dibujos no son seleccionables, así que no afecta a los clics). Al cargar, la pestaña Expertos dice si la build admite `OBJPROP_RAY_RIGHT` en `OBJ_RECTANGLE`.
- **Desplazamiento sobre la barra:** con el ratón encima de la barra se bloquea el desplazamiento del gráfico, para que arrastrarla no mueva el gráfico.
- **Resaltado del borrador** en magenta.

### 2. Pruebas manuales de la fase 2

Prepara un gráfico H1 con el indicador cargado. Abre la pestaña **Expertos**: al cargar debe aparecer la línea `DTB: OBJ_RECTANGLE admite|no admite OBJPROP_RAY_RIGHT`. Cópiala.

**Barra**

1. La barra aparece en el borde izquierdo, por debajo del panel de un clic, sin taparlo. Quita el indicador, oculta el panel de un clic (propiedades del gráfico > Mostrar trading de un clic) y vuelve a ponerlo: la barra queda más arriba.
2. Arrastra la barra desde el encabezado (los puntos de arriba): se mueve, el gráfico no se desplaza y no se dibuja nada. Suelta cerca de los bordes: no sale del gráfico.
3. Clic en el encabezado sin arrastrar: la barra se contrae a un icono. Arrastra el icono: se mueve. Clic en el icono: se expande.
4. Pasa el ratón por cada botón: aparece un tooltip con el nombre y la tecla. Lleva la barra al borde derecho: el tooltip sale a la izquierda.
5. Con el lápiz activo, haz clic y arrastra sobre los botones de la barra: no empieza ningún trazo.
6. Cambia de temporalidad, recompila y reinicia MT5: la barra conserva la posición, el estado contraído, la herramienta y el estilo.
7. Quita el indicador y vuelve a ponerlo: la barra vuelve a la posición inicial (se borraron las variables de ese gráfico).
8. Con el escalado de Windows al 150 % o 200 % (o en una pantalla 4K), la barra se ve nítida y proporcionada, los clics caen en el botón correcto y el tooltip se lee bien.

**Lápiz**

9. Pulsa `P` (o el botón) y dibuja una curva. La vista previa se ve suave y el trazo final igual. El gráfico no se desplaza mientras el lápiz está activo.
10. `P` otra vez o `Esc`: vuelve el cursor y el gráfico se desplaza con normalidad.

**Rectángulo**

11. Pulsa `B` y arrastra de esquina a esquina: vista previa en vivo con el estilo activo. Al soltar queda el rectángulo detrás de las velas.
12. Un clic sin arrastre no crea nada. `Esc` a mitad del arrastre lo cancela.
13. Con la ranura 2 (relleno) dibuja un rectángulo: va relleno. Cambia a M15 y a H4: se ve en ambas.
14. Activa "extender a la derecha" y dibuja un rectángulo que termine antes de la última vela: llega hasta el borde derecho (con rayo) o hasta la última vela. Espera a una vela nueva: sigue llegando hasta la última.

**Estilos**

15. Clic en cada ranura: el estilo activo cambia (anillo blanco en la ranura) y el siguiente trazo o rectángulo lo usa.
16. Elige un color y un grosor de la paleta y haz Shift+clic en la ranura 1: la ranura cambia. Abre otro gráfico con el indicador: la ranura 1 también ha cambiado.

**Borrador**

17. Pulsa `E` y pasa el ratón sobre un trazo, sobre el borde de un rectángulo y dentro de un rectángulo: cada uno se resalta en magenta y recupera su color al salir.
18. Clic sobre cada uno: se borra entero (todos los segmentos del trazo). Un clic en una zona vacía no borra nada.
19. Comprueba que el borrador no toca dibujos nativos de MT5 ni los objetos `RVP` del perfil de volumen.

**Deshacer**

20. Dibuja un trazo y un rectángulo y pulsa `Z` dos veces: se borran en orden inverso.
21. Borra un trazo con el borrador y pulsa `Z`: vuelve con el mismo color, grosor y forma.
22. Dibuja en H1, cambia a H4 y pulsa `Z`: no borra el trazo de H1, que no se ve en H4.
23. Recompila y pulsa `Z`: deshace las creaciones anteriores (los borrados de antes de recompilar ya no se pueden recuperar).

**Ocultar/mostrar**

24. Pulsa `H`: todos los dibujos desaparecen y el ojo aparece tachado y resaltado. Cambia de temporalidad y recompila: siguen ocultos.
25. Pulsa `H` otra vez: vuelven con su visibilidad original (los trazos de H1 siguen sin verse en H4).
26. Con todo oculto, pulsa `P`: los dibujos vuelven a verse.

**Borrar todo**

27. Primer clic en la papelera: se pone roja. Espera más de 3 segundos: vuelve a su color sin borrar nada.
28. Dos clics seguidos: se borran todos los dibujos de la barra, y solo esos. `Z`: vuelven todos.

**Convivencia con el perfil de volumen**

29. Carga el perfil de volumen (`PerfilVolumenRango`) en el mismo gráfico. Pulsa `R` con el cursor de la barra activo: la barra no cambia y el perfil traza con normalidad.
30. Traza un perfil y luego usa borrar todo de la barra: el perfil (objetos `RVP`) sigue ahí.
31. Tras trazar un perfil y usar la barra, el gráfico vuelve a desplazarse con el ratón al volver al cursor.

**SL/TP (pendiente de la fase 1)**

32. Con una posición abierta y el lápiz activo, dibuja encima de la línea de SL/TP: no debe moverse. Vuelve al cursor: la línea se puede arrastrar otra vez.

**Rendimiento**

33. Dibuja unos 50 trazos y 30 rectángulos. ¿Notas lentitud al dibujar, al pasar el borrador por encima, al desplazar el gráfico, al cambiar de temporalidad, al ocultar/mostrar y al borrar todo y deshacerlo? Con *Registrar mediciones* activo, copia el `objetos totales` del último trazo.

Pásame la línea del rayo del rectángulo, las pruebas que fallen y lo que se vea raro en la barra (con una captura si puedes).
