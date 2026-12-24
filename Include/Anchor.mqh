#ifndef DTB_ANCHOR_MQH
#define DTB_ANCHOR_MQH

enum ENUM_DTB_ANCHOR
  {
   DTB_ANCHOR_NATIVE,     // Tiempo que devuelve MT5
   DTB_ANCHOR_FRACTION    // Tiempo fraccional dentro de la vela
  };

datetime PreviousBarTime(const datetime time)
  {
   if(time > iTime(_Symbol, _Period, 0))
      return time - PeriodSeconds();
   const int shift = iBarShift(_Symbol, _Period, time);
   const datetime previous = iTime(_Symbol, _Period, shift + 1);
   return previous > 0 ? previous : time - PeriodSeconds();
  }

// Reparte los píxeles sobrantes respecto a la vela como una fracción del periodo.
datetime FractionalTime(const int x, const datetime time, const double price)
  {
   int anchorX, anchorY;
   if(!ChartTimePriceToXY(0, 0, time, price, anchorX, anchorY))
      return time;
   const int barSpacing = 1 << (int)ChartGetInteger(0, CHART_SCALE);
   double fraction = (double)(x - anchorX) / barSpacing;
   datetime base = time;
   // MT5 puede haber redondeado a la vela de la derecha.
   if(fraction < 0.0)
     {
      base = PreviousBarTime(time);
      fraction += 1.0;
     }
   fraction = MathMax(0.0, MathMin(fraction, 0.999));
   return base + (datetime)(fraction * PeriodSeconds());
  }

// false si el píxel está fuera de la ventana principal del gráfico.
bool PixelToAnchor(const int x, const int y, const ENUM_DTB_ANCHOR mode, datetime &time, double &price)
  {
   int subWindow = 0;
   if(!ChartXYToTimePrice(0, x, y, subWindow, time, price) || subWindow != 0)
      return false;
   if(mode == DTB_ANCHOR_FRACTION)
      time = FractionalTime(x, time, price);
   return true;
  }

#endif
