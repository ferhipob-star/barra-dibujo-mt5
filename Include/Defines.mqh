#ifndef DTB_DEFINES_MQH
#define DTB_DEFINES_MQH

// Todo objeto del indicador empieza por DTB_: nunca se tocan los dibujos del usuario.
#define DTB_PREFIX          "DTB_"
#define DTB_FREEHAND_PREFIX "DTB_FH_"
#define DTB_RECT_PREFIX     "DTB_RC_"
#define DTB_PREVIEW_PREFIX  "DTB_PV_"
#define DTB_TOOLBAR_NAME    "DTB_UI_BAR"

// Marca en OBJPROP_ZORDER de un rectángulo extendido a la derecha (los dibujos no son seleccionables).
#define DTB_ZORDER_EXTEND   1

// Quién mantiene bloqueado el desplazamiento del gráfico.
#define DTB_LOCK_TOOL       1
#define DTB_LOCK_TOOLBAR    2

enum ENUM_DTB_TOOL
  {
   DTB_TOOL_CURSOR,
   DTB_TOOL_PEN,
   DTB_TOOL_RECT,
   DTB_TOOL_ERASER
  };

enum ENUM_DTB_KIND
  {
   DTB_KIND_FREEHAND,
   DTB_KIND_RECT
  };

struct StrokePoint
  {
   int               x;
   int               y;
   datetime          time;
   double            price;
  };

struct DrawStyle
  {
   color             lineColor;
   int               width;
   bool              fill;
   bool              extend;
  };

#endif
