#ifndef DTB_ICONS_MQH
#define DTB_ICONS_MQH

#include <Canvas\Canvas.mqh>

// Iconos vectoriales sobre una rejilla de 16x16 unidades, centrada en (cx, cy).
// unit = píxeles por unidad, así escalan con el DPI sin archivos de imagen ni fuentes de símbolos.
class CIcons
  {
private:
   CCanvas          *m_canvas;
   double            m_cx;
   double            m_cy;
   double            m_unit;

   int               X(const double gx) const { return (int)MathRound(m_cx + (gx - 8.0) * m_unit); }
   int               Y(const double gy) const { return (int)MathRound(m_cy + (gy - 8.0) * m_unit); }
   int               Size(const double g) const { return (int)MathMax(1.0, MathRound(g * m_unit)); }

   // LineThick dibuja de 1 px cuando el grosor es 2: se duplica la línea para que no quede fina.
   void              Line(const double gx1, const double gy1, const double gx2, const double gy2,
                          const double thickness, const uint clr) const
     {
      const int x1 = X(gx1), y1 = Y(gy1), x2 = X(gx2), y2 = Y(gy2);
      const int size = Size(thickness);
      if(size >= 3)
        {
         m_canvas.LineThick(x1, y1, x2, y2, clr, size, STYLE_SOLID, LINE_END_ROUND);
         return;
        }
      m_canvas.LineWu(x1, y1, x2, y2, clr);
      if(size == 2)
        {
         if(MathAbs(x2 - x1) > MathAbs(y2 - y1))
            m_canvas.LineWu(x1, y1 + 1, x2, y2 + 1, clr);
         else
            m_canvas.LineWu(x1 + 1, y1, x2 + 1, y2, clr);
        }
     }

   void              Polygon(const double &gx[], const double &gy[], const uint clr) const
     {
      const int n = ArraySize(gx);
      int x[], y[];
      ArrayResize(x, n);
      ArrayResize(y, n);
      for(int i = 0; i < n; i++)
        {
         x[i] = X(gx[i]);
         y[i] = Y(gy[i]);
        }
      m_canvas.FillPolygon(x, y, clr);
      m_canvas.PolygonWu(x, y, clr);
     }

   void              Curve(const double x0, const double y0, const double qx, const double qy,
                           const double x1, const double y1, const double thickness, const uint clr) const
     {
      const int steps = 10;
      double px = x0, py = y0;
      for(int i = 1; i <= steps; i++)
        {
         const double t = (double)i / steps;
         const double nx = (1 - t) * (1 - t) * x0 + 2 * (1 - t) * t * qx + t * t * x1;
         const double ny = (1 - t) * (1 - t) * y0 + 2 * (1 - t) * t * qy + t * t * y1;
         Line(px, py, nx, ny, thickness, clr);
         px = nx;
         py = ny;
        }
     }

   void              Dot(const double gx, const double gy, const double radius, const uint clr) const
     {
      const int r = Size(radius);
      m_canvas.FillCircle(X(gx), Y(gy), r, clr);
      m_canvas.CircleWu(X(gx), Y(gy), r, clr);
     }

public:
                     CIcons(): m_canvas(NULL), m_cx(0), m_cy(0), m_unit(1) {}

   void              Begin(CCanvas *canvas, const int cx, const int cy, const double size)
     {
      m_canvas = canvas;
      m_cx = cx;
      m_cy = cy;
      m_unit = size / 16.0;
     }

   void              Cursor(const uint clr) const
     {
      const double gx[] = {5.0, 5.0, 7.8, 9.8, 11.6, 9.7, 13.2};
      const double gy[] = {2.5, 14.0, 11.2, 15.0, 14.1, 10.3, 10.3};
      Polygon(gx, gy, clr);
     }

   void              Pencil(const uint clr) const
     {
      Line(5.6, 11.4, 12.0, 5.0, 3.2, clr);
      Line(12.9, 4.1, 13.6, 3.4, 3.2, clr);
      const double gx[] = {2.6, 3.9, 5.6};
      const double gy[] = {14.4, 10.6, 12.3};
      Polygon(gx, gy, clr);
     }

   void              Rectangle(const uint clr) const
     {
      const double t = 1.8;
      Line(3.0, 4.5, 13.0, 4.5, t, clr);
      Line(13.0, 4.5, 13.0, 11.5, t, clr);
      Line(13.0, 11.5, 3.0, 11.5, t, clr);
      Line(3.0, 11.5, 3.0, 4.5, t, clr);
      Dot(3.0, 4.5, 1.4, clr);
      Dot(13.0, 11.5, 1.4, clr);
     }

   void              Eraser(const uint clr) const
     {
      const double t = 1.6;
      Line(10.3, 3.0, 14.5, 7.2, t, clr);
      Line(14.5, 7.2, 6.7, 15.0, t, clr);
      Line(6.7, 15.0, 2.5, 10.8, t, clr);
      Line(2.5, 10.8, 10.3, 3.0, t, clr);
      const double gx[] = {6.4, 10.6, 6.7, 2.5};
      const double gy[] = {6.9, 11.1, 15.0, 10.8};
      Polygon(gx, gy, clr);
     }

   void              Undo(const uint clr) const
     {
      const double cx = 9.0, cy = 9.5, r = 5.0;
      const double startDeg = 150.0, endDeg = -90.0;
      const int steps = 14;
      double px = cx + r * MathCos(startDeg * M_PI / 180.0);
      double py = cy - r * MathSin(startDeg * M_PI / 180.0);
      const double tipX = px, tipY = py;
      for(int i = 1; i <= steps; i++)
        {
         const double a = (startDeg + (endDeg - startDeg) * i / steps) * M_PI / 180.0;
         const double nx = cx + r * MathCos(a);
         const double ny = cy - r * MathSin(a);
         Line(px, py, nx, ny, 1.8, clr);
         px = nx;
         py = ny;
        }
      // Punta de flecha tangente al arco, apuntando hacia donde "vuelve".
      const double a0 = startDeg * M_PI / 180.0;
      const double dx = -MathSin(a0), dy = -MathCos(a0);
      const double gx[] = {tipX + dx * 3.2, tipX - dy * 2.6, tipX + dy * 2.6};
      const double gy[] = {tipY + dy * 3.2, tipY + dx * 2.6, tipY - dx * 2.6};
      Polygon(gx, gy, clr);
     }

   void              Eye(const bool open, const uint clr) const
     {
      Curve(1.8, 8.5, 8.0, 1.8, 14.2, 8.5, 1.6, clr);
      Curve(1.8, 8.5, 8.0, 15.2, 14.2, 8.5, 1.6, clr);
      Dot(8.0, 8.5, 2.3, clr);
      if(!open)
         Line(3.0, 14.0, 13.0, 3.0, 1.8, clr);
     }

   void              Trash(const uint clr) const
     {
      const double t = 1.6;
      Line(2.8, 4.6, 13.2, 4.6, t, clr);
      Line(6.3, 4.4, 6.6, 2.6, t, clr);
      Line(6.6, 2.6, 9.4, 2.6, t, clr);
      Line(9.4, 2.6, 9.7, 4.4, t, clr);
      Line(4.3, 6.2, 5.2, 14.2, t, clr);
      Line(11.7, 6.2, 10.8, 14.2, t, clr);
      Line(5.2, 14.2, 10.8, 14.2, t, clr);
      Line(6.9, 7.6, 7.1, 12.2, 1.2, clr);
      Line(9.1, 7.6, 8.9, 12.2, 1.2, clr);
     }

   void              Fill(const uint clr) const
     {
      const double t = 1.6;
      Line(3.0, 3.5, 13.0, 3.5, t, clr);
      Line(13.0, 3.5, 13.0, 12.5, t, clr);
      Line(13.0, 12.5, 3.0, 12.5, t, clr);
      Line(3.0, 12.5, 3.0, 3.5, t, clr);
      const double gx[] = {3.0, 13.0, 13.0, 3.0};
      const double gy[] = {8.0, 8.0, 12.5, 12.5};
      Polygon(gx, gy, clr);
     }

   void              Extend(const uint clr) const
     {
      Line(3.0, 3.5, 3.0, 12.5, 1.8, clr);
      Line(3.0, 8.0, 12.0, 8.0, 1.8, clr);
      const double gx[] = {14.2, 10.6, 10.6};
      const double gy[] = {8.0, 5.0, 11.0};
      Polygon(gx, gy, clr);
     }

   void              Grip(const uint clr) const
     {
      for(int row = 0; row < 2; row++)
         for(int col = 0; col < 3; col++)
            Dot(4.5 + col * 3.5, 6.0 + row * 4.0, 0.9, clr);
     }
  };

// Rectángulo relleno con esquinas redondeadas y bordes suavizados.
void FillRoundRect(CCanvas &canvas, const int x1, const int y1, const int x2, const int y2, const int radius, const uint clr)
  {
   const int r = (int)MathMax(0, MathMin(radius, MathMin((x2 - x1) / 2, (y2 - y1) / 2)));
   if(r == 0)
     {
      canvas.FillRectangle(x1, y1, x2, y2, clr);
      return;
     }
   canvas.FillRectangle(x1 + r, y1, x2 - r, y2, clr);
   canvas.FillRectangle(x1, y1 + r, x2, y2 - r, clr);
   const int cx[] = {x1 + r, x2 - r, x1 + r, x2 - r};
   const int cy[] = {y1 + r, y1 + r, y2 - r, y2 - r};
   for(int i = 0; i < 4; i++)
     {
      canvas.FillCircle(cx[i], cy[i], r, clr);
      canvas.CircleWu(cx[i], cy[i], r, clr);
     }
  }

#endif
