#ifndef DTB_APP_MQH
#define DTB_APP_MQH

#include "ChartLock.mqh"
#include "DrawingIndex.mqh"
#include "History.mqh"
#include "Settings.mqh"
#include "Styles.mqh"
#include "ToolManager.mqh"
#include "Toolbar.mqh"
#include "Visibility.mqh"

#define DTB_KEY_ALT_FLAG     0x2000
#define DTB_KEY_REPEAT_FLAG  0x4000
#define DTB_MOUSE_LEFT       1
#define DTB_MOUSE_SHIFT      4
#define DTB_CLICK_ECHO_MS    400

struct AppConfig
  {
   double            simplifyPx;
   bool              debugLog;
   string            keyPen;
   string            keyRect;
   string            keyEraser;
   string            keyUndo;
   string            keyHide;
   string            keyCancel;
  };

enum ENUM_DTB_CAPTURE
  {
   DTB_CAPTURE_NONE,
   DTB_CAPTURE_TOOLBAR,
   DTB_CAPTURE_CHART
  };

// Coordina los módulos: recibe los eventos ya repartidos por OnChartEvent y decide quién los atiende.
class CDrawingApp
  {
private:
   CSettings         m_settings;
   CStyles           m_styles;
   CDrawingIndex     m_index;
   CHistory          m_history;
   CVisibility       m_visibility;
   CChartLock        m_scrollLock;
   CChartLock        m_tradeLevelsLock;
   CToolManager      m_tools;
   CToolbar          m_toolbar;
   bool              m_debugLog;
   int               m_keyPen;
   int               m_keyRect;
   int               m_keyEraser;
   int               m_keyUndo;
   int               m_keyHide;
   int               m_keyCancel;
   bool              m_buttonDown;
   ENUM_DTB_CAPTURE  m_capture;
   ulong             m_lastRelease;
   datetime          m_lastBar;

   // "ESC" o una sola letra/cifra; devuelve el código de tecla virtual de Windows, o -1.
   static int        KeyCode(const string text)
     {
      string key = text;
      StringTrimLeft(key);
      StringTrimRight(key);
      StringToUpper(key);
      if(key == "ESC" || key == "ESCAPE")
         return 27;
      if(StringLen(key) != 1)
         return -1;
      const ushort code = StringGetCharacter(key, 0);
      return (code >= 'A' && code <= 'Z') || (code >= '0' && code <= '9') ? (int)code : -1;
     }

   static string     KeyLabel(const string text)
     {
      string key = text;
      StringTrimLeft(key);
      StringTrimRight(key);
      StringToUpper(key);
      return key == "ESCAPE" || key == "ESC" ? "Esc" : key;
     }

   void              RefreshToolbar()
     {
      m_toolbar.SetState(m_tools.Tool(), m_visibility.IsHidden());
      m_toolbar.Render();
     }

   // Cualquier edición vuelve a mostrar los dibujos ocultos.
   void              EnsureVisible()
     {
      if(m_visibility.IsHidden())
         m_visibility.Show(GetPointer(m_index));
     }

   void              SelectTool(const ENUM_DTB_TOOL tool)
     {
      if(tool != DTB_TOOL_CURSOR)
         EnsureVisible();
      m_tools.Select(tool);
      m_settings.ChartSet("tool", tool);
      if(m_debugLog)
         PrintFormat("DTB: herramienta %s", EnumToString(tool));
     }

   void              ToggleTool(const ENUM_DTB_TOOL tool)
     {
      SelectTool(m_tools.Tool() == tool ? DTB_TOOL_CURSOR : tool);
     }

   void              Undo()
     {
      if(m_tools.IsBusy())
         return;
      EnsureVisible();
      m_tools.ClearHover();
      const bool undone = m_history.Undo(GetPointer(m_index));
      ChartRedraw();
      if(m_debugLog)
         Print(undone ? "DTB: deshacer" : "DTB: deshacer -> nada visible que deshacer");
     }

   void              ToggleVisibility()
     {
      m_tools.ClearHover();
      if(m_visibility.IsHidden())
         m_visibility.Show(GetPointer(m_index));
      else
        {
         // Dibujar con todo oculto no tiene sentido: se vuelve al cursor.
         if(m_tools.Tool() != DTB_TOOL_CURSOR)
            SelectTool(DTB_TOOL_CURSOR);
         m_visibility.Hide(GetPointer(m_index));
        }
      ChartRedraw();
     }

   void              ClearAll()
     {
      m_tools.CancelGesture();
      m_tools.ClearHover();
      const int removed = m_history.ClearAll(GetPointer(m_index));
      m_visibility.Detect(GetPointer(m_index));
      ChartRedraw();
      if(m_debugLog)
         PrintFormat("DTB: borrar todo -> %d dibujos", removed);
     }

   void              Execute(const ToolbarCommand &command)
     {
      switch(command.type)
        {
         case DTB_CMD_TOOL:
            SelectTool((ENUM_DTB_TOOL)command.param);
            break;
         case DTB_CMD_APPLY_SLOT:
            m_styles.ApplySlot(command.param);
            m_styles.SaveCurrent();
            break;
         case DTB_CMD_SAVE_SLOT:
            m_styles.SaveSlot(command.param);
            break;
         case DTB_CMD_COLOR:
            m_styles.SetColor(m_styles.PaletteColor(command.param));
            m_styles.SaveCurrent();
            break;
         case DTB_CMD_WIDTH:
            m_styles.SetWidth(m_styles.WidthOption(command.param));
            m_styles.SaveCurrent();
            break;
         case DTB_CMD_FILL:
            m_styles.ToggleFill();
            m_styles.SaveCurrent();
            break;
         case DTB_CMD_EXTEND:
            m_styles.ToggleExtend();
            m_styles.SaveCurrent();
            break;
         case DTB_CMD_UNDO:
            Undo();
            break;
         case DTB_CMD_VISIBILITY:
            ToggleVisibility();
            break;
         case DTB_CMD_CLEAR_ALL:
            ClearAll();
            break;
         default:
            break;
        }
      RefreshToolbar();
     }

   void              Release(const int x, const int y, const bool shift)
     {
      const ENUM_DTB_CAPTURE capture = m_capture;
      m_buttonDown = false;
      m_capture = DTB_CAPTURE_NONE;
      m_lastRelease = GetTickCount64();
      if(capture == DTB_CAPTURE_TOOLBAR)
        {
         ToolbarCommand command;
         if(m_toolbar.OnRelease(x, y, shift, command))
            Execute(command);
        }
      else
         if(capture == DTB_CAPTURE_CHART)
            m_tools.OnRelease();
     }

public:
                     CDrawingApp(): m_scrollLock(CHART_MOUSE_SCROLL), m_tradeLevelsLock(CHART_DRAG_TRADE_LEVELS),
                        m_debugLog(false), m_keyPen(-1), m_keyRect(-1), m_keyEraser(-1), m_keyUndo(-1), m_keyHide(-1),
                        m_keyCancel(27), m_buttonDown(false), m_capture(DTB_CAPTURE_NONE), m_lastRelease(0), m_lastBar(0) {}

   bool              Init(const AppConfig &config)
     {
      m_debugLog = config.debugLog;
      m_keyPen = KeyCode(config.keyPen);
      m_keyRect = KeyCode(config.keyRect);
      m_keyEraser = KeyCode(config.keyEraser);
      m_keyUndo = KeyCode(config.keyUndo);
      m_keyHide = KeyCode(config.keyHide);
      m_keyCancel = KeyCode(config.keyCancel);

      // Restos de una vista previa si MT5 se cerró a mitad de un dibujo.
      ObjectsDeleteAll(0, DTB_PREVIEW_PREFIX);
      m_settings.Init();
      m_styles.Init(GetPointer(m_settings));
      m_styles.LoadCurrent();
      m_index.Rebuild();
      m_visibility.Detect(GetPointer(m_index));
      m_history.Seed(GetPointer(m_index));
      m_tools.Init(GetPointer(m_index), GetPointer(m_history), GetPointer(m_styles), GetPointer(m_scrollLock),
                   GetPointer(m_tradeLevelsLock), config.simplifyPx, config.debugLog);

      ToolbarKeys keys;
      keys.pen = KeyLabel(config.keyPen);
      keys.rect = KeyLabel(config.keyRect);
      keys.eraser = KeyLabel(config.keyEraser);
      keys.undo = KeyLabel(config.keyUndo);
      keys.hide = KeyLabel(config.keyHide);
      keys.cancel = KeyLabel(config.keyCancel);
      if(!m_toolbar.Create(GetPointer(m_settings), GetPointer(m_styles), GetPointer(m_scrollLock), keys))
         return false;

      ENUM_DTB_TOOL tool = (ENUM_DTB_TOOL)(int)m_settings.ChartGet("tool", DTB_TOOL_CURSOR);
      if(m_visibility.IsHidden() || tool < DTB_TOOL_CURSOR || tool > DTB_TOOL_ERASER)
         tool = DTB_TOOL_CURSOR;
      m_tools.Select(tool);
      m_lastBar = iTime(_Symbol, _Period, 0);
      RefreshToolbar();
      if(m_debugLog)
         PrintFormat("DTB: %d dibujos (%d objetos) en el índice", m_index.Total(), m_index.CountObjects());
      return true;
     }

   void              Deinit(const int reason)
     {
      m_tools.Shutdown();
      m_toolbar.Destroy();
      m_scrollLock.ReleaseAll();
      m_tradeLevelsLock.ReleaseAll();
      if(reason == REASON_REMOVE || reason == REASON_CHARTCLOSE)
        {
         // Sin el indicador no habría forma de volver a mostrarlos.
         if(m_visibility.IsHidden())
            m_visibility.Show(GetPointer(m_index));
         m_settings.ClearChart();
        }
      ChartRedraw();
     }

   void              OnCalculate()
     {
      const datetime lastBar = iTime(_Symbol, _Period, 0);
      if(lastBar == m_lastBar || lastBar == 0)
         return;
      m_lastBar = lastBar;
      m_tools.OnNewBar();
     }

   void              OnKeyDown(const int key, const int flags)
     {
      if((flags & DTB_KEY_REPEAT_FLAG) != 0)
         return;
      const bool control = TerminalInfoInteger(TERMINAL_KEYSTATE_CONTROL) < 0;
      const bool shift = TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT) < 0;
      const bool alt = (flags & DTB_KEY_ALT_FLAG) != 0;
      if(m_debugLog)
         PrintFormat("DTB tecla: código=%d flags=0x%04X ctrl=%s shift=%s alt=%s", key, flags,
                     control ? "sí" : "no", shift ? "sí" : "no", alt ? "sí" : "no");
      if(control || shift || alt || key < 0)
         return;
      if(key == m_keyCancel)
        {
         m_toolbar.Disarm();
         SelectTool(DTB_TOOL_CURSOR);
        }
      else
         if(key == m_keyPen)
            ToggleTool(DTB_TOOL_PEN);
         else
            if(key == m_keyRect)
               ToggleTool(DTB_TOOL_RECT);
            else
               if(key == m_keyEraser)
                  ToggleTool(DTB_TOOL_ERASER);
               else
                  if(key == m_keyUndo)
                     Undo();
                  else
                     if(key == m_keyHide)
                        ToggleVisibility();
                     else
                        return;
      RefreshToolbar();
     }

   // La pulsación y el soltado se deducen del bit del botón izquierdo en cada CHARTEVENT_MOUSE_MOVE.
   void              OnMouseMove(const int x, const int y, const int flags)
     {
      const bool down = (flags & DTB_MOUSE_LEFT) != 0;
      if(down && !m_buttonDown)
        {
         m_buttonDown = true;
         // Un clic sobre la barra nunca empieza un dibujo.
         if(m_toolbar.Contains(x, y))
           {
            m_capture = DTB_CAPTURE_TOOLBAR;
            m_tools.ClearHover();
            m_toolbar.OnPress(x, y);
           }
         else
           {
            m_capture = DTB_CAPTURE_CHART;
            m_toolbar.Disarm();
            m_tools.OnPress(x, y);
           }
        }
      else
         if(down)
           {
            if(m_capture == DTB_CAPTURE_TOOLBAR)
               m_toolbar.OnDrag(x, y);
            else
               if(m_capture == DTB_CAPTURE_CHART)
                  m_tools.OnDrag(x, y);
           }
         else
            if(m_buttonDown)
               Release(x, y, (flags & DTB_MOUSE_SHIFT) != 0 || TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT) < 0);
            else
              {
               m_toolbar.OnHover(x, y);
               if(m_toolbar.Contains(x, y))
                  m_tools.ClearHover();
               else
                  m_tools.OnHover(x, y);
              }
     }

   // El soltado puede no llegar como MOUSE_MOVE (por ejemplo, fuera de la ventana principal):
   // CHARTEVENT_CLICK lo cierra. Si el clic ya se atendió por MOUSE_MOVE, se ignora el eco.
   void              OnClick(const int x, const int y)
     {
      const bool shift = TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT) < 0;
      if(m_buttonDown)
        {
         Release(x, y, shift);
         return;
        }
      if(GetTickCount64() - m_lastRelease < DTB_CLICK_ECHO_MS)
         return;
      if(m_toolbar.Contains(x, y))
        {
         ToolbarCommand command;
         if(m_toolbar.OnClick(x, y, shift, command))
            Execute(command);
        }
      else
        {
         m_toolbar.Disarm();
         m_tools.OnClick(x, y);
        }
     }

   void              OnChartChange() { m_toolbar.OnChartChange(); }
   void              OnTimer() { m_toolbar.OnTimer(); }
  };

#endif
