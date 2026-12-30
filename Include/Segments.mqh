#ifndef DTB_SEGMENTS_MQH
#define DTB_SEGMENTS_MQH

#include "Defines.mqh"

bool CreateSegment(const string name, const StrokePoint &from, const StrokePoint &to,
                   const color lineColor, const int width)
  {
   if(!ObjectCreate(0, name, OBJ_TREND, 0, from.time, from.price, to.time, to.price))
     {
      PrintFormat("DTB: no se pudo crear %s (error %d)", name, GetLastError());
      return false;
     }
   ObjectSetInteger(0, name, OBJPROP_COLOR, lineColor);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   // Fuera de la lista de objetos (Ctrl+B): el borrador y borrar todo los sustituyen.
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   // "\n" suprime la etiqueta emergente.
   ObjectSetString(0, name, OBJPROP_TOOLTIP, "\n");
   return true;
  }

#endif
