#ifndef DTB_DIAGNOSTICS_MQH
#define DTB_DIAGNOSTICS_MQH

#include "Anchor.mqh"
#include "StrokeStore.mqh"

// Mide si MT5 redondea el tiempo a la vela, al leer píxeles y al dibujar.
void LogTimeResolution(const int x, const int y)
  {
   const int barSpacing = 1 << (int)ChartGetInteger(0, CHART_SCALE);
   const int span = 4 * barSpacing;
   int distinctTimes = 0;
   int offGrid = 0;
   datetime lastTime = 0;
   double price = 0.0;
   for(int i = 0; i < span; i++)
     {
      datetime time;
      if(!PixelToAnchor(x + i, y, DTB_ANCHOR_NATIVE, time, price))
         continue;
      if(time != lastTime)
        {
         distinctTimes++;
         lastTime = time;
         // Solo en la zona con historial: a la derecha de la última vela no hay hora de apertura con que comparar.
         if(time <= iTime(_Symbol, _Period, 0) && iBarShift(_Symbol, _Period, time, true) < 0)
            offGrid++;
        }
     }

   const datetime bar = iTime(_Symbol, _Period, iBarShift(_Symbol, _Period, lastTime) + 5);
   int barX, halfX, nextX, unusedY;
   if(!ChartTimePriceToXY(0, 0, bar, price, barX, unusedY) ||
      !ChartTimePriceToXY(0, 0, bar + PeriodSeconds() / 2, price, halfX, unusedY) ||
      !ChartTimePriceToXY(0, 0, bar + PeriodSeconds(), price, nextX, unusedY))
      return;
   PrintFormat("DTB sonda: separación=%d px | %d px leídos -> %d tiempos distintos (%d fuera de la rejilla) | "
               "x(vela)=%d x(media vela)=%d x(vela siguiente)=%d",
               barSpacing, span, distinctTimes, offGrid, barX, halfX, nextX);
  }

// Error entre el píxel dibujado y el píxel donde MT5 coloca el punto anclado.
void LogStroke(const StrokePoint &points[], const bool &keep[], const int count, const int kept,
               const int segments, const ulong milliseconds, const ENUM_DTB_ANCHOR mode)
  {
   double maxX = 0.0, maxY = 0.0;
   for(int i = 0; i < count; i++)
     {
      int x, y;
      if(!keep[i] || !ChartTimePriceToXY(0, 0, points[i].time, points[i].price, x, y))
         continue;
      maxX = MathMax(maxX, MathAbs(x - points[i].x));
      maxY = MathMax(maxY, MathAbs(y - points[i].y));
     }
   PrintFormat("DTB trazo: %s %s escala=%d anclaje=%s | puntos %d -> %d | segmentos %d en %I64u ms | "
               "error máx x=%.0f y=%.0f px | segmentos totales %d",
               _Symbol, EnumToString((ENUM_TIMEFRAMES)_Period), (int)ChartGetInteger(0, CHART_SCALE),
               EnumToString(mode), count, kept, segments, milliseconds, maxX, maxY, CountStrokeSegments());
   LogTimeResolution(points[0].x, points[0].y);
  }

#endif
