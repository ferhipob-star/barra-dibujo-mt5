#ifndef DTB_FREEHAND_MQH
#define DTB_FREEHAND_MQH

#include "Anchor.mqh"
#include "Diagnostics.mqh"
#include "DrawingIndex.mqh"
#include "Geometry.mqh"
#include "Segments.mqh"
#include "Visibility.mqh"

#define DTB_REDRAW_INTERVAL_MS 15
#define DTB_PREVIEW_MIN_PX     2

// Trazo a mano alzada: vista previa en vivo y, al soltar, segmentos DTB_FH_<id>_<n>.
class CFreehand
  {
private:
   StrokePoint       m_points[];
   int               m_count;
   int               m_previewFrom;
   bool              m_drawing;
   ulong             m_lastRedraw;
   DrawStyle         m_style;
   double            m_simplifyPx;
   bool              m_debugLog;

   bool              AddPoint(const int x, const int y)
     {
      if(m_count > 0 && m_points[m_count - 1].x == x && m_points[m_count - 1].y == y)
         return false;
      StrokePoint point;
      point.x = x;
      point.y = y;
      // Se ancla al capturar: el gráfico puede moverse con un tick a mitad del trazo.
      if(!PixelToAnchor(x, y, point.time, point.price))
         return false;
      ArrayResize(m_points, m_count + 1, 512);
      m_points[m_count++] = point;
      return true;
     }

   int               SaveSegments(const long id, const bool &keep[], string &names[]) const
     {
      const long visibility = VisibilityUpToCurrentPeriod();
      int segments = 0;
      int previous = 0;
      for(int i = 1; i < m_count; i++)
        {
         if(!keep[i])
            continue;
         if(m_points[i].time != m_points[previous].time || m_points[i].price != m_points[previous].price)
           {
            const string name = StringFormat("%s%I64d_%d", DTB_FREEHAND_PREFIX, id, segments);
            if(CreateSegment(name, m_points[previous], m_points[i], m_style.lineColor, m_style.width))
              {
               ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, visibility);
               ArrayResize(names, segments + 1, 64);
               names[segments++] = name;
              }
           }
         previous = i;
        }
      return segments;
     }

public:
                     CFreehand(): m_count(0), m_previewFrom(0), m_drawing(false), m_lastRedraw(0),
                        m_simplifyPx(2.0), m_debugLog(false) {}

   void              Configure(const double simplifyPx, const bool debugLog)
     {
      m_simplifyPx = simplifyPx;
      m_debugLog = debugLog;
     }

   bool              IsDrawing() const { return m_drawing; }

   void              Begin(const int x, const int y, const DrawStyle &style)
     {
      Cancel();
      m_style = style;
      if(AddPoint(x, y))
         m_drawing = true;
     }

   void              Extend(const int x, const int y)
     {
      if(!m_drawing || !AddPoint(x, y))
         return;
      // La vista previa solo avanza cada DTB_PREVIEW_MIN_PX: con un segmento por píxel se ve dentada.
      const int dx = m_points[m_count - 1].x - m_points[m_previewFrom].x;
      const int dy = m_points[m_count - 1].y - m_points[m_previewFrom].y;
      if(dx * dx + dy * dy < DTB_PREVIEW_MIN_PX * DTB_PREVIEW_MIN_PX)
         return;
      CreateSegment(DTB_PREVIEW_PREFIX + "FH_" + IntegerToString(m_count), m_points[m_previewFrom],
                    m_points[m_count - 1], m_style.lineColor, m_style.width);
      m_previewFrom = m_count - 1;
      const ulong now = GetTickCount64();
      if(now - m_lastRedraw >= DTB_REDRAW_INTERVAL_MS)
        {
         ChartRedraw();
         m_lastRedraw = now;
        }
     }

   // Simplifica todos los puntos capturados y guarda el trazo. Devuelve su id, o -1.
   long              Commit(CDrawingIndex *index)
     {
      long id = -1;
      if(m_drawing && m_count > 1)
        {
         const ulong start = GetTickCount64();
         bool keep[];
         const int kept = SimplifyStroke(m_points, m_count, m_simplifyPx, keep);
         const long candidate = index.NextId();
         string names[];
         const int segments = SaveSegments(candidate, keep, names);
         if(segments > 0)
           {
            index.Register(candidate, DTB_KIND_FREEHAND, names);
            id = candidate;
           }
         if(m_debugLog)
            LogStroke(m_points, keep, m_count, kept, segments, GetTickCount64() - start, index.CountObjects());
        }
      Cancel();
      ChartRedraw();
      return id;
     }

   void              Cancel()
     {
      ObjectsDeleteAll(0, DTB_PREVIEW_PREFIX + "FH_");
      m_drawing = false;
      m_count = 0;
      m_previewFrom = 0;
     }
  };

#endif
