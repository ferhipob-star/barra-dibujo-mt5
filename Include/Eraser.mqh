#ifndef DTB_ERASER_MQH
#define DTB_ERASER_MQH

#include "DrawingIndex.mqh"
#include "Visibility.mqh"

#define DTB_ERASER_MARGIN_PX   4
#define DTB_ERASER_HIGHLIGHT   clrMagenta
#define DTB_ERASER_HOVER_MS    30

// Hit-testing geométrico en píxeles sobre el índice; no depende de CHARTEVENT_OBJECT_CLICK.
class CEraser
  {
private:
   CDrawing         *m_hover;
   ulong             m_lastHoverTest;

   static double     DistanceToSegment(const double px, const double py, const double ax, const double ay,
                                       const double bx, const double by)
     {
      const double dx = bx - ax;
      const double dy = by - ay;
      const double lengthSquared = dx * dx + dy * dy;
      double t = 0.0;
      if(lengthSquared > 0.0)
         t = MathMax(0.0, MathMin(1.0, ((px - ax) * dx + (py - ay) * dy) / lengthSquared));
      const double ex = px - (ax + t * dx);
      const double ey = py - (ay + t * dy);
      return MathSqrt(ex * ex + ey * ey);
     }

   // Caja del dibujo en píxeles, ampliada en margin; false si no se puede convertir.
   static bool       PixelBox(const CDrawing *drawing, const int margin, int &left, int &top, int &right, int &bottom)
     {
      int x1, y1, x2, y2;
      if(!ChartTimePriceToXY(0, 0, drawing.minTime, drawing.maxPrice, x1, y1) ||
         !ChartTimePriceToXY(0, 0, drawing.maxTime, drawing.minPrice, x2, y2))
         return false;
      if(drawing.kind == DTB_KIND_RECT && drawing.extend)
         x2 = MathMax(x2, (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS));
      left = MathMin(x1, x2) - margin;
      right = MathMax(x1, x2) + margin;
      top = MathMin(y1, y2) - margin;
      bottom = MathMax(y1, y2) + margin;
      return true;
     }

   static bool       HitsStroke(const CDrawing *drawing, const int x, const int y)
     {
      const int margin = drawing.width + DTB_ERASER_MARGIN_PX;
      int left, top, right, bottom;
      if(!PixelBox(drawing, margin, left, top, right, bottom) || x < left || x > right || y < top || y > bottom)
         return false;
      for(int i = drawing.Count() - 1; i >= 0; i--)
        {
         int ax, ay, bx, by;
         if(!ChartTimePriceToXY(0, 0, drawing.time1[i], drawing.price1[i], ax, ay) ||
            !ChartTimePriceToXY(0, 0, drawing.time2[i], drawing.price2[i], bx, by))
            continue;
         if(DistanceToSegment(x, y, ax, ay, bx, by) < margin)
            return true;
        }
      return false;
     }

   // edgeOnly: solo el borde (más o menos DTB_ERASER_MARGIN_PX); si no, también el interior.
   static bool       HitsRectangle(const CDrawing *drawing, const int x, const int y, const bool edgeOnly)
     {
      int left, top, right, bottom;
      if(!PixelBox(drawing, DTB_ERASER_MARGIN_PX, left, top, right, bottom) ||
         x < left || x > right || y < top || y > bottom)
         return false;
      if(!edgeOnly)
         return true;
      const int inner = 2 * DTB_ERASER_MARGIN_PX;
      return x < left + inner || x > right - inner || y < top + inner || y > bottom - inner;
     }

public:
                     CEraser(): m_hover(NULL), m_lastHoverTest(0) {}

   // Primero los trazos y bordes, después el interior de los rectángulos; el más reciente gana.
   CDrawing         *HitTest(const CDrawingIndex *index, const int x, const int y) const
     {
      const long periodFlag = CurrentPeriodFlag();
      for(int pass = 0; pass < 2; pass++)
         for(int i = index.Total() - 1; i >= 0; i--)
           {
            CDrawing *drawing = index.At(i);
            if(drawing.Count() == 0 || (drawing.mask & periodFlag) == 0)
               continue;
            const bool hit = drawing.kind == DTB_KIND_FREEHAND ? (pass == 0 && HitsStroke(drawing, x, y))
                                                                 : HitsRectangle(drawing, x, y, pass == 0);
            if(hit)
               return drawing;
           }
      return NULL;
     }

   // Resalta el dibujo bajo el ratón cambiando su color temporalmente.
   void              Hover(const CDrawingIndex *index, const int x, const int y)
     {
      const ulong now = GetTickCount64();
      if(now - m_lastHoverTest < DTB_ERASER_HOVER_MS)
         return;
      m_lastHoverTest = now;
      CDrawing *hit = HitTest(index, x, y);
      if(hit == m_hover)
         return;
      ClearHover();
      if(hit != NULL)
        {
         hit.SetColor(DTB_ERASER_HIGHLIGHT);
         m_hover = hit;
        }
      ChartRedraw();
     }

   // Hay que llamarlo antes de borrar o guardar un dibujo, para que conserve su color original.
   void              ClearHover()
     {
      if(m_hover == NULL)
         return;
      if(CheckPointer(m_hover) != POINTER_INVALID)
         m_hover.SetColor(m_hover.lineColor);
      m_hover = NULL;
     }
  };

#endif
