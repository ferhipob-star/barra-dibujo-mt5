#ifndef DTB_TOOL_MANAGER_MQH
#define DTB_TOOL_MANAGER_MQH

#include "ChartLock.mqh"
#include "DrawingIndex.mqh"
#include "Eraser.mqh"
#include "Freehand.mqh"
#include "History.mqh"
#include "RectangleTool.mqh"
#include "Styles.mqh"

// Máquina de estados de la herramienta activa: reparte los gestos del ratón sobre el gráfico
// a la herramienta y bloquea el desplazamiento y los niveles de trading mientras hay una activa.
class CToolManager
  {
private:
   ENUM_DTB_TOOL     m_tool;
   CFreehand         m_freehand;
   CRectangleTool    m_rectangle;
   CEraser           m_eraser;
   CDrawingIndex    *m_index;
   CHistory         *m_history;
   CStyles          *m_styles;
   CChartLock       *m_scrollLock;
   CChartLock       *m_tradeLevelsLock;

public:
                     CToolManager(): m_tool(DTB_TOOL_CURSOR), m_index(NULL), m_history(NULL), m_styles(NULL),
                        m_scrollLock(NULL), m_tradeLevelsLock(NULL) {}

   void              Init(CDrawingIndex *index, CHistory *history, CStyles *styles, CChartLock *scrollLock,
                          CChartLock *tradeLevelsLock, const double simplifyPx, const bool debugLog)
     {
      m_index = index;
      m_history = history;
      m_styles = styles;
      m_scrollLock = scrollLock;
      m_tradeLevelsLock = tradeLevelsLock;
      m_freehand.Configure(simplifyPx, debugLog);
      m_rectangle.ProbeRaySupport();
     }

   ENUM_DTB_TOOL     Tool() const { return m_tool; }
   bool              IsBusy() const { return m_freehand.IsDrawing() || m_rectangle.IsDrawing(); }

   void              Select(const ENUM_DTB_TOOL tool)
     {
      CancelGesture();
      m_eraser.ClearHover();
      m_tool = tool;
      if(tool == DTB_TOOL_CURSOR)
        {
         m_scrollLock.Release(DTB_LOCK_TOOL);
         m_tradeLevelsLock.Release(DTB_LOCK_TOOL);
        }
      else
        {
         // Con el desplazamiento activo, el gráfico se movía unos píxeles al empezar cada trazo;
         // sin bloquear los niveles, un trazo sobre el SL/TP lo arrastraría.
         m_scrollLock.Lock(DTB_LOCK_TOOL);
         m_tradeLevelsLock.Lock(DTB_LOCK_TOOL);
        }
      ChartRedraw();
     }

   void              CancelGesture()
     {
      m_freehand.Cancel();
      m_rectangle.Cancel();
      ChartRedraw();
     }

   void              ClearHover() { m_eraser.ClearHover(); }

   void              OnPress(const int x, const int y)
     {
      if(m_tool == DTB_TOOL_PEN)
         m_freehand.Begin(x, y, m_styles.Current());
      else
         if(m_tool == DTB_TOOL_RECT)
            m_rectangle.Begin(x, y, m_styles.Current());
         else
            if(m_tool == DTB_TOOL_ERASER)
               EraseAt(x, y);
     }

   void              OnDrag(const int x, const int y)
     {
      if(m_freehand.IsDrawing())
         m_freehand.Extend(x, y);
      else
         if(m_rectangle.IsDrawing())
            m_rectangle.Extend(x, y);
     }

   void              OnRelease()
     {
      long id = -1;
      if(m_freehand.IsDrawing())
         id = m_freehand.Commit(m_index);
      else
         if(m_rectangle.IsDrawing())
            id = m_rectangle.Commit(m_index);
      if(id > 0)
         m_history.PushCreate(id);
     }

   void              OnHover(const int x, const int y)
     {
      if(m_tool == DTB_TOOL_ERASER)
         m_eraser.Hover(m_index, x, y);
     }

   // Clic que llegó sin pulsación previa: solo el borrador actúa con un clic suelto.
   void              OnClick(const int x, const int y)
     {
      if(m_tool == DTB_TOOL_ERASER)
         EraseAt(x, y);
     }

   bool              EraseAt(const int x, const int y)
     {
      m_eraser.ClearHover();
      CDrawing *drawing = m_eraser.HitTest(m_index, x, y);
      if(drawing == NULL)
         return false;
      m_history.Erase(m_index, drawing);
      ChartRedraw();
      return true;
     }

   void              OnNewBar() { m_rectangle.OnNewBar(m_index); }

   void              Shutdown()
     {
      CancelGesture();
      m_eraser.ClearHover();
      m_scrollLock.Release(DTB_LOCK_TOOL);
      m_tradeLevelsLock.Release(DTB_LOCK_TOOL);
     }
  };

#endif
