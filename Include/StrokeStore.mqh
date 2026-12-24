#ifndef DTB_STROKE_STORE_MQH
#define DTB_STROKE_STORE_MQH

#include "Segments.mqh"

// Los trazos viven en los objetos del gráfico (DTB_FH_<id>_<n>): la pila de deshacer
// se deduce de sus nombres y sobrevive a cambios de temporalidad y reinicios.

long VisibilityUpToCurrentPeriod()
  {
   const ENUM_TIMEFRAMES periods[] =
     {
      PERIOD_M1, PERIOD_M2, PERIOD_M3, PERIOD_M4, PERIOD_M5, PERIOD_M6, PERIOD_M10,
      PERIOD_M12, PERIOD_M15, PERIOD_M20, PERIOD_M30, PERIOD_H1, PERIOD_H2, PERIOD_H3,
      PERIOD_H4, PERIOD_H6, PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1, PERIOD_MN1
     };
   const long flags[] =
     {
      OBJ_PERIOD_M1, OBJ_PERIOD_M2, OBJ_PERIOD_M3, OBJ_PERIOD_M4, OBJ_PERIOD_M5, OBJ_PERIOD_M6,
      OBJ_PERIOD_M10, OBJ_PERIOD_M12, OBJ_PERIOD_M15, OBJ_PERIOD_M20, OBJ_PERIOD_M30,
      OBJ_PERIOD_H1, OBJ_PERIOD_H2, OBJ_PERIOD_H3, OBJ_PERIOD_H4, OBJ_PERIOD_H6,
      OBJ_PERIOD_H8, OBJ_PERIOD_H12, OBJ_PERIOD_D1, OBJ_PERIOD_W1, OBJ_PERIOD_MN1
     };
   long mask = 0;
   for(int i = 0; i < ArraySize(periods); i++)
      if(PeriodSeconds(periods[i]) <= PeriodSeconds())
         mask |= flags[i];
   return mask;
  }

long CurrentPeriodFlag()
  {
   const long upToCurrent = VisibilityUpToCurrentPeriod();
   // Los periodos están ordenados por bit, así que el actual es el bit más alto.
   long flag = 1;
   while((flag << 1) <= upToCurrent)
      flag <<= 1;
   return flag;
  }

long StrokeIdFromName(const string name)
  {
   if(StringFind(name, DTB_FREEHAND_PREFIX) != 0)
      return -1;
   // StringToInteger se detiene en el '_' que separa el número de segmento.
   return StringToInteger(StringSubstr(name, StringLen(DTB_FREEHAND_PREFIX)));
  }

long NextStrokeId()
  {
   long highest = 0;
   for(int i = ObjectsTotal(0, 0, OBJ_TREND) - 1; i >= 0; i--)
      highest = MathMax(highest, StrokeIdFromName(ObjectName(0, i, 0, OBJ_TREND)));
   return highest + 1;
  }

int CountStrokeSegments()
  {
   int segments = 0;
   for(int i = ObjectsTotal(0, 0, OBJ_TREND) - 1; i >= 0; i--)
      if(StrokeIdFromName(ObjectName(0, i, 0, OBJ_TREND)) >= 0)
         segments++;
   return segments;
  }

// Devuelve el número de segmentos creados.
int SaveStroke(const StrokePoint &points[], const bool &keep[], const int count,
               const color lineColor, const int width)
  {
   const long id = NextStrokeId();
   const long visibility = VisibilityUpToCurrentPeriod();
   int segments = 0;
   int previous = 0;
   for(int i = 1; i < count; i++)
     {
      if(!keep[i])
         continue;
      if(points[i].time != points[previous].time || points[i].price != points[previous].price)
        {
         const string name = StringFormat("%s%I64d_%d", DTB_FREEHAND_PREFIX, id, segments);
         if(CreateSegment(name, points[previous], points[i], lineColor, width))
           {
            ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, visibility);
            segments++;
           }
        }
      previous = i;
     }
   return segments;
  }

// Borra el trazo más reciente visible en la temporalidad actual, para no
// eliminar a ciegas uno que el usuario no está viendo.
bool DeleteLastVisibleStroke()
  {
   const long currentFlag = CurrentPeriodFlag();
   long lastId = -1;
   for(int i = ObjectsTotal(0, 0, OBJ_TREND) - 1; i >= 0; i--)
     {
      const string name = ObjectName(0, i, 0, OBJ_TREND);
      const long id = StrokeIdFromName(name);
      if(id > lastId && (ObjectGetInteger(0, name, OBJPROP_TIMEFRAMES) & currentFlag) != 0)
         lastId = id;
     }
   if(lastId < 0)
      return false;
   // El '_' final evita que el trazo 1 arrastre al 10, 11...
   ObjectsDeleteAll(0, StringFormat("%s%I64d_", DTB_FREEHAND_PREFIX, lastId));
   return true;
  }

#endif
