#ifndef DTB_FREEHAND_MQH
#define DTB_FREEHAND_MQH

#include "Anchor.mqh"
#include "ChartLock.mqh"
#include "Diagnostics.mqh"
#include "Geometry.mqh"
#include "StrokeStore.mqh"

#define DTB_REDRAW_INTERVAL_MS 15
#define DTB_PREVIEW_MIN_PX     2

struct FreehandSettings
  {
   color             lineColor;
   int               width;
   double            simplifyPx;
   bool              debugLog;
  };

class CFreehand
  {
private:
   FreehandSettings  m_settings;
   CChartLock        m_scrollLock;
   CChartLock        m_tradeLevelsLock;
   StrokePoint       m_points[];
   int               m_count;
   int               m_previewFrom;
   bool              m_active;
   bool              m_drawing;
   bool              m_buttonWasDown;
   ulong             m_lastRedraw;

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

   void              Begin(const int x, const int y)
     {
      m_count = 0;
      if(!AddPoint(x, y))
         return;
      m_drawing = true;
      m_previewFrom = 0;
     }

   void              Extend(const int x, const int y)
     {
      if(!AddPoint(x, y))
         return;
      // La vista previa solo avanza cada DTB_PREVIEW_MIN_PX: con un segmento por píxel se ve dentada.
      const int dx = m_points[m_count - 1].x - m_points[m_previewFrom].x;
      const int dy = m_points[m_count - 1].y - m_points[m_previewFrom].y;
      if(dx * dx + dy * dy < DTB_PREVIEW_MIN_PX * DTB_PREVIEW_MIN_PX)
         return;
      CreateSegment(DTB_PREVIEW_PREFIX + IntegerToString(m_count), m_points[m_previewFrom],
                    m_points[m_count - 1], m_settings.lineColor, m_settings.width);
      m_previewFrom = m_count - 1;
      const ulong now = GetTickCount64();
      if(now - m_lastRedraw >= DTB_REDRAW_INTERVAL_MS)
        {
         ChartRedraw();
         m_lastRedraw = now;
        }
     }

   void              Discard()
     {
      ObjectsDeleteAll(0, DTB_PREVIEW_PREFIX);
      m_drawing = false;
      m_count = 0;
     }

   void              Commit()
     {
      if(m_count > 1)
        {
         const ulong start = GetTickCount64();
         bool keep[];
         const int kept = SimplifyStroke(m_points, m_count, m_settings.simplifyPx, keep);
         const int segments = SaveStroke(m_points, keep, m_count, m_settings.lineColor, m_settings.width);
         if(m_settings.debugLog)
            LogStroke(m_points, keep, m_count, kept, segments, GetTickCount64() - start);
        }
      Discard();
      ChartRedraw();
     }

public:
                     CFreehand():
                        m_scrollLock(CHART_MOUSE_SCROLL), m_tradeLevelsLock(CHART_DRAG_TRADE_LEVELS),
                        m_count(0), m_previewFrom(0), m_active(false), m_drawing(false), m_buttonWasDown(false),
                        m_lastRedraw(0) {}

   void              Configure(const FreehandSettings &settings) { m_settings = settings; }

   void              ToggleMode()
     {
      if(m_active)
        {
         ExitMode();
         return;
        }
      m_active = true;
      // Evita que arrastrar sobre un nivel de SL/TP lo modifique mientras se dibuja.
      m_tradeLevelsLock.Lock();
      // Con el desplazamiento activo, el gráfico se movía unos píxeles al empezar cada trazo.
      m_scrollLock.Lock();
      if(m_settings.debugLog)
         Print("DTB: lápiz activado");
     }

   // Cancela el trazo en curso, sale del modo y restaura el gráfico.
   void              ExitMode()
     {
      const bool wasActive = m_active;
      m_active = false;
      Discard();
      m_scrollLock.Release();
      m_tradeLevelsLock.Release();
      ChartRedraw();
      if(wasActive && m_settings.debugLog)
         Print("DTB: lápiz desactivado");
     }

   void              OnMouse(const int x, const int y, const bool buttonDown)
     {
      const bool pressed = buttonDown && !m_buttonWasDown;
      m_buttonWasDown = buttonDown;
      if(!m_active)
         return;
      if(pressed)
         Begin(x, y);
      else
         if(m_drawing && buttonDown)
            Extend(x, y);
         else
            if(m_drawing)
               Commit();
     }

   bool              IsActive() const { return m_active; }

   void              Undo()
     {
      if(m_drawing)
         return;
      const bool deleted = DeleteLastVisibleStroke();
      if(deleted)
         ChartRedraw();
      if(m_settings.debugLog)
         Print(deleted ? "DTB: deshacer -> trazo borrado" : "DTB: deshacer -> no hay trazos visibles");
     }
  };

#endif
