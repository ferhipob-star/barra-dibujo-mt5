#ifndef DTB_DEFINES_MQH
#define DTB_DEFINES_MQH

// Todo objeto del indicador empieza por DTB_: nunca se tocan los dibujos del usuario.
#define DTB_FREEHAND_PREFIX "DTB_FH_"
#define DTB_PREVIEW_PREFIX  "DTB_PV_"

struct StrokePoint
  {
   int               x;
   int               y;
   datetime          time;
   double            price;
  };

#endif
