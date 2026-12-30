#ifndef DTB_ANCHOR_MQH
#define DTB_ANCHOR_MQH

// false si el píxel está fuera de la ventana principal del gráfico.
// ChartXYToTimePrice ya devuelve un tiempo distinto por píxel: no hace falta interpolar.
bool PixelToAnchor(const int x, const int y, datetime &time, double &price)
  {
   int subWindow = 0;
   return ChartXYToTimePrice(0, x, y, subWindow, time, price) && subWindow == 0;
  }

#endif
