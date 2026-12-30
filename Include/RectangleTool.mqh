#ifndef DTB_RECTANGLE_TOOL_MQH
#define DTB_RECTANGLE_TOOL_MQH

#include "Anchor.mqh"
#include "DrawingIndex.mqh"

#define DTB_RECT_MIN_DRAG_PX 5
#define DTB_RECT_PREVIEW     "DTB_PV_RC"

// Rectángulo de esquina a esquina con vista previa en vivo.
class CRectangleTool
  {
private:
   bool              m_drawing;
   bool              m_raySupported;
   int               m_startX;
   int               m_startY;
   int               m_endX;
   int               m_endY;
   datetime          m_startTime;
   datetime          m_endTime;
   double            m_startPrice;
   double            m_endPrice;
   DrawStyle         m_style;

   void              ApplyStyle(const string name, const DrawStyle &style) const
     {
      ObjectSetInteger(0, name, OBJPROP_COLOR, style.lineColor);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, style.width);
      ObjectSetInteger(0, name, OBJPROP_FILL, style.fill);
      // Detrás de las velas: MT5 no admite transparencia en objetos del gráfico.
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, OBJ_ALL_PERIODS);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, style.extend ? DTB_ZORDER_EXTEND : 0);
      if(m_raySupported)
         ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, style.extend);
      ObjectSetString(0, name, OBJPROP_TOOLTIP, "\n");
     }

   bool              CreateRectangle(const string name, const DrawStyle &style) const
     {
      datetime rightTime = MathMax(m_startTime, m_endTime);
      if(style.extend && !m_raySupported)
         rightTime = MathMax(rightTime, iTime(_Symbol, _Period, 0));
      if(!ObjectCreate(0, name, OBJ_RECTANGLE, 0, MathMin(m_startTime, m_endTime), m_startPrice, rightTime, m_endPrice))
        {
         PrintFormat("DTB: no se pudo crear %s (error %d)", name, GetLastError());
         return false;
        }
      ApplyStyle(name, style);
      return true;
     }

public:
                     CRectangleTool(): m_drawing(false), m_raySupported(false), m_startX(0), m_startY(0),
                        m_endX(0), m_endY(0), m_startTime(0), m_endTime(0), m_startPrice(0.0), m_endPrice(0.0) {}

   // ObjectSet* es asíncrono; la lectura posterior (síncrona) dice si la propiedad existe de verdad.
   void              ProbeRaySupport()
     {
      const string probe = DTB_PREVIEW_PREFIX + "PROBE";
      // Sin historial cargado iTime devuelve 0: se usa la hora del servidor.
      const datetime time = iTime(_Symbol, _Period, 1) > 0 ? iTime(_Symbol, _Period, 1) : TimeCurrent();
      const double price = iClose(_Symbol, _Period, 1) > 0.0 ? iClose(_Symbol, _Period, 1) : 1.0;
      m_raySupported = false;
      if(ObjectCreate(0, probe, OBJ_RECTANGLE, 0, time, price, time, price))
        {
         ObjectSetInteger(0, probe, OBJPROP_TIMEFRAMES, OBJ_NO_PERIODS);
         ObjectSetInteger(0, probe, OBJPROP_RAY_RIGHT, true);
         long value = 0;
         m_raySupported = ObjectGetInteger(0, probe, OBJPROP_RAY_RIGHT, 0, value) && value != 0;
         ObjectDelete(0, probe);
        }
      PrintFormat("DTB: OBJ_RECTANGLE %s OBJPROP_RAY_RIGHT en esta build (%d)",
                  m_raySupported ? "admite" : "no admite", TerminalInfoInteger(TERMINAL_BUILD));
     }

   bool              RaySupported() const { return m_raySupported; }
   bool              IsDrawing() const { return m_drawing; }

   void              Begin(const int x, const int y, const DrawStyle &style)
     {
      Cancel();
      if(!PixelToAnchor(x, y, m_startTime, m_startPrice))
         return;
      m_style = style;
      m_startX = m_endX = x;
      m_startY = m_endY = y;
      m_endTime = m_startTime;
      m_endPrice = m_startPrice;
      m_drawing = true;
     }

   void              Extend(const int x, const int y)
     {
      // Fuera de la ventana principal se conserva la última esquina válida.
      if(!m_drawing || !PixelToAnchor(x, y, m_endTime, m_endPrice))
         return;
      m_endX = x;
      m_endY = y;
      if(ObjectFind(0, DTB_RECT_PREVIEW) < 0)
         CreateRectangle(DTB_RECT_PREVIEW, m_style);
      else
        {
         ObjectMove(0, DTB_RECT_PREVIEW, 0, MathMin(m_startTime, m_endTime), m_startPrice);
         ObjectMove(0, DTB_RECT_PREVIEW, 1, MathMax(m_startTime, m_endTime), m_endPrice);
        }
      ChartRedraw();
     }

   // Un clic sin arrastre (menos de DTB_RECT_MIN_DRAG_PX) no crea nada. Devuelve el id o -1.
   long              Commit(CDrawingIndex *index)
     {
      long id = -1;
      const bool dragged = MathAbs(m_endX - m_startX) >= DTB_RECT_MIN_DRAG_PX ||
                           MathAbs(m_endY - m_startY) >= DTB_RECT_MIN_DRAG_PX;
      if(m_drawing && dragged)
        {
         const long candidate = index.NextId();
         string names[1];
         names[0] = StringFormat("%s%I64d", DTB_RECT_PREFIX, candidate);
         if(CreateRectangle(names[0], m_style))
           {
            index.Register(candidate, DTB_KIND_RECT, names);
            id = candidate;
           }
        }
      Cancel();
      ChartRedraw();
      return id;
     }

   void              Cancel()
     {
      ObjectDelete(0, DTB_RECT_PREVIEW);
      m_drawing = false;
     }

   // Sin OBJPROP_RAY_RIGHT, los rectángulos extendidos siguen a la última vela.
   void              OnNewBar(const CDrawingIndex *index) const
     {
      if(m_raySupported)
         return;
      const datetime lastBar = iTime(_Symbol, _Period, 0);
      for(int i = index.Total() - 1; i >= 0; i--)
        {
         CDrawing *drawing = index.At(i);
         if(drawing.kind != DTB_KIND_RECT || !drawing.extend || drawing.Count() == 0)
            continue;
         const int point = drawing.time1[0] > drawing.time2[0] ? 0 : 1;
         if((point == 0 ? drawing.time1[0] : drawing.time2[0]) >= lastBar)
            continue;
         ObjectMove(0, drawing.names[0], point, lastBar, point == 0 ? drawing.price1[0] : drawing.price2[0]);
         if(point == 0)
            drawing.time1[0] = lastBar;
         else
            drawing.time2[0] = lastBar;
         drawing.maxTime = lastBar;
        }
     }
  };

#endif
