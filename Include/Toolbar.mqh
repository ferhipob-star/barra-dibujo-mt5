#ifndef DTB_TOOLBAR_MQH
#define DTB_TOOLBAR_MQH

#include <Canvas\Canvas.mqh>
#include "ChartLock.mqh"
#include "Defines.mqh"
#include "Icons.mqh"
#include "Settings.mqh"
#include "Styles.mqh"

#define DTB_CLEAR_CONFIRM_MS  3000
#define DTB_DRAG_THRESHOLD_PX 4

#define DTB_UI_BG          ARGB(242, 27, 29, 35)
#define DTB_UI_BORDER      ARGB(255, 52, 56, 66)
#define DTB_UI_HOVER       ARGB(255, 46, 50, 60)
#define DTB_UI_ACCENT      ARGB(255, 41, 98, 255)
#define DTB_UI_ICON        ARGB(255, 196, 200, 210)
#define DTB_UI_ICON_ACTIVE ARGB(255, 255, 255, 255)
#define DTB_UI_MUTED       ARGB(255, 110, 116, 128)
#define DTB_UI_DANGER      ARGB(255, 220, 60, 60)
#define DTB_UI_TIP_BG      ARGB(245, 16, 18, 22)
#define DTB_UI_TIP_TEXT    ARGB(255, 235, 237, 242)

enum ENUM_DTB_ITEM
  {
   DTB_ITEM_HEADER,
   DTB_ITEM_TOOL,
   DTB_ITEM_SLOT,
   DTB_ITEM_COLOR,
   DTB_ITEM_WIDTH,
   DTB_ITEM_FILL,
   DTB_ITEM_EXTEND,
   DTB_ITEM_UNDO,
   DTB_ITEM_VISIBILITY,
   DTB_ITEM_CLEAR,
   DTB_ITEM_SEPARATOR
  };

enum ENUM_DTB_COMMAND
  {
   DTB_CMD_NONE,
   DTB_CMD_TOOL,
   DTB_CMD_APPLY_SLOT,
   DTB_CMD_SAVE_SLOT,
   DTB_CMD_COLOR,
   DTB_CMD_WIDTH,
   DTB_CMD_FILL,
   DTB_CMD_EXTEND,
   DTB_CMD_UNDO,
   DTB_CMD_VISIBILITY,
   DTB_CMD_CLEAR_ALL
  };

struct ToolbarCommand
  {
   ENUM_DTB_COMMAND  type;
   int               param;
  };

struct ToolbarItem
  {
   ENUM_DTB_ITEM     kind;
   int               param;
   int               x;
   int               y;
   int               w;
   int               h;
  };

struct ToolbarKeys
  {
   string            pen;
   string            rect;
   string            eraser;
   string            undo;
   string            hide;
   string            cancel;
  };

// Barra flotante: una sola OBJ_BITMAP_LABEL dibujada con CCanvas, con hit-testing propio.
// Las coordenadas de los elementos son locales a la esquina superior izquierda de la barra.
class CToolbar
  {
private:
   CCanvas           m_canvas;
   CIcons            m_icons;
   CSettings        *m_settings;
   CStyles          *m_styles;
   CChartLock       *m_scrollLock;
   ToolbarKeys       m_keys;
   ToolbarItem       m_items[];
   double            m_scale;
   bool              m_created;
   int               m_x;
   int               m_y;
   int               m_barW;
   int               m_barH;
   bool              m_collapsed;
   ENUM_DTB_TOOL     m_tool;
   bool              m_hidden;
   int               m_hover;
   int               m_pressed;
   bool              m_pressActive;
   bool              m_dragging;
   int               m_pressX;
   int               m_pressY;
   int               m_originX;
   int               m_originY;
   bool              m_clearArmed;
   ulong             m_clearArmedAt;

   int               S(const double value) const { return (int)MathRound(value * m_scale); }
   int               Height() const { return m_collapsed ? m_barW : m_barH; }

   void              AddItem(const ENUM_DTB_ITEM kind, const int param, const int x, const int y, const int w, const int h)
     {
      const int n = ArraySize(m_items);
      ArrayResize(m_items, n + 1, 32);
      m_items[n].kind = kind;
      m_items[n].param = param;
      m_items[n].x = x;
      m_items[n].y = y;
      m_items[n].w = w;
      m_items[n].h = h;
     }

   void              Layout()
     {
      ArrayResize(m_items, 0);
      m_barW = S(36);
      const int pad = S(4);
      const int inner = m_barW - 2 * pad;
      const int half = inner / 2;
      const int button = S(28);
      const int gap = S(2);
      // El encabezado debe ser el elemento 0: es el asa de arrastre y el icono contraído.
      AddItem(DTB_ITEM_HEADER, 0, 0, 0, m_barW, S(16));
      int y = S(16);
      for(int tool = DTB_TOOL_CURSOR; tool <= DTB_TOOL_ERASER; tool++, y += button + gap)
         AddItem(DTB_ITEM_TOOL, tool, pad, y, inner, button);
      AddItem(DTB_ITEM_SEPARATOR, 0, pad, y, inner, S(8));
      y += S(8);
      for(int slot = 0; slot < DTB_STYLE_SLOTS; slot++, y += S(24))
         AddItem(DTB_ITEM_SLOT, slot, pad, y, inner, S(24));
      y += S(4);
      for(int i = 0; i < DTB_PALETTE_SIZE; i++)
         AddItem(DTB_ITEM_COLOR, i, pad + (i % 2) * half, y + (i / 2) * S(16), half, S(16));
      y += (DTB_PALETTE_SIZE / 2) * S(16) + S(4);
      for(int i = 0; i < DTB_WIDTH_OPTIONS; i++, y += S(16))
         AddItem(DTB_ITEM_WIDTH, i, pad, y, inner, S(16));
      y += gap;
      AddItem(DTB_ITEM_FILL, 0, pad, y, half, S(22));
      AddItem(DTB_ITEM_EXTEND, 0, pad + half, y, half, S(22));
      y += S(22);
      AddItem(DTB_ITEM_SEPARATOR, 0, pad, y, inner, S(8));
      y += S(8);
      AddItem(DTB_ITEM_UNDO, 0, pad, y, inner, button);
      y += button + gap;
      AddItem(DTB_ITEM_VISIBILITY, 0, pad, y, inner, button);
      y += button + gap;
      AddItem(DTB_ITEM_CLEAR, 0, pad, y, inner, button);
      y += button + S(4);
      m_barH = y;
     }

   void              ClampPosition()
     {
      const int chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
      const int chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
      m_x = (int)MathMax(0, MathMin(m_x, chartW - m_barW));
      m_y = (int)MathMax(0, MathMin(m_y, chartH - Height()));
     }

   void              SaveState() const
     {
      m_settings.ChartSet("x", m_x);
      m_settings.ChartSet("y", m_y);
      m_settings.ChartSet("collapsed", m_collapsed);
     }

   static string     ColorName(const int index)
     {
      const string names[] = {"Azul", "Verde", "Rojo", "Amarillo", "Morado", "Gris"};
      return names[index];
     }

   string            Tooltip(const int index) const
     {
      if(m_collapsed)
         return "Barra de dibujo · clic: expandir · arrastrar: mover";
      const ToolbarItem item = m_items[index];
      switch(item.kind)
        {
         case DTB_ITEM_HEADER:
            return "Arrastrar: mover · clic: contraer";
         case DTB_ITEM_TOOL:
            if(item.param == DTB_TOOL_PEN)
               return "Lápiz (" + m_keys.pen + ")";
            if(item.param == DTB_TOOL_RECT)
               return "Rectángulo (" + m_keys.rect + ")";
            if(item.param == DTB_TOOL_ERASER)
               return "Borrador (" + m_keys.eraser + ")";
            return "Cursor (" + m_keys.cancel + ")";
         case DTB_ITEM_SLOT:
           {
            const DrawStyle style = m_styles.Slot(item.param);
            string extra = style.fill ? ", relleno" : "";
            if(style.extend)
               extra += ", extendido";
            return StringFormat("Estilo %d (%d px%s) · Shift+clic: guardar", item.param + 1, style.width, extra);
           }
         case DTB_ITEM_COLOR:
            return "Color: " + ColorName(item.param);
         case DTB_ITEM_WIDTH:
            return StringFormat("Grosor %d px", m_styles.WidthOption(item.param));
         case DTB_ITEM_FILL:
            return "Rellenar rectángulo";
         case DTB_ITEM_EXTEND:
            return "Extender rectángulo a la derecha";
         case DTB_ITEM_UNDO:
            return "Deshacer (" + m_keys.undo + ")";
         case DTB_ITEM_VISIBILITY:
            return (m_hidden ? "Mostrar dibujos (" : "Ocultar dibujos (") + m_keys.hide + ")";
         case DTB_ITEM_CLEAR:
            return m_clearArmed ? "Clic otra vez para borrar todo" : "Borrar todo";
         default:
            return "";
        }
     }

   void              DrawButton(const int x1, const int y1, const int x2, const int y2, const uint clr)
     {
      FillRoundRect(m_canvas, x1, y1, x2, y2, S(6), clr);
     }

   void              DrawToolIcon(const int tool, const uint clr)
     {
      if(tool == DTB_TOOL_PEN)
         m_icons.Pencil(clr);
      else
         if(tool == DTB_TOOL_RECT)
            m_icons.Rectangle(clr);
         else
            if(tool == DTB_TOOL_ERASER)
               m_icons.Eraser(clr);
            else
               m_icons.Cursor(clr);
     }

   void              DrawSlot(const int index, const int cx, const int cy)
     {
      const DrawStyle style = m_styles.Slot(index);
      const int x1 = cx - S(10), x2 = cx + S(10), y1 = cy - S(7), y2 = cy + S(7);
      if(m_styles.SlotMatches(index))
        {
         FillRoundRect(m_canvas, x1 - S(3), y1 - S(3), x2 + S(3), y2 + S(3), S(6), DTB_UI_ICON_ACTIVE);
         FillRoundRect(m_canvas, x1 - S(1.5), y1 - S(1.5), x2 + S(1.5), y2 + S(1.5), S(5), DTB_UI_BG);
        }
      const uint clr = ColorToARGB(style.lineColor);
      FillRoundRect(m_canvas, x1, y1, x2, y2, S(3), clr);
      if(!style.fill)
        {
         const int border = (int)MathMax(1, MathMin(S(style.width), S(4)));
         FillRoundRect(m_canvas, x1 + border, y1 + border, x2 - border, y2 - border, S(2), DTB_UI_BG);
        }
     }

   void              DrawItem(const int index, const int left)
     {
      const ToolbarItem item = m_items[index];
      const int x1 = left + item.x, y1 = item.y;
      const int x2 = x1 + item.w - 1, y2 = y1 + item.h - 1;
      const int cx = (x1 + x2) / 2, cy = (y1 + y2) / 2;
      const bool hovered = index == m_hover && !m_dragging;
      const DrawStyle current = m_styles.Current();
      switch(item.kind)
        {
         case DTB_ITEM_HEADER:
            if(hovered)
               FillRoundRect(m_canvas, x1 + S(3), y1 + S(2), x2 - S(3), y2, S(4), DTB_UI_HOVER);
            m_icons.Begin(GetPointer(m_canvas), cx, cy + S(1), S(14));
            m_icons.Grip(DTB_UI_MUTED);
            break;
         case DTB_ITEM_SEPARATOR:
            m_canvas.LineHorizontal(x1 + S(3), x2 - S(3), cy, DTB_UI_BORDER);
            break;
         case DTB_ITEM_TOOL:
           {
            const bool active = m_tool == item.param;
            if(active || hovered)
               DrawButton(x1, y1, x2, y2, active ? DTB_UI_ACCENT : DTB_UI_HOVER);
            m_icons.Begin(GetPointer(m_canvas), cx, cy, S(18));
            DrawToolIcon(item.param, active ? DTB_UI_ICON_ACTIVE : DTB_UI_ICON);
            break;
           }
         case DTB_ITEM_SLOT:
            if(hovered)
               DrawButton(x1, y1, x2, y2, DTB_UI_HOVER);
            DrawSlot(item.param, cx, cy);
            break;
         case DTB_ITEM_COLOR:
           {
            const int r = S(5);
            if(current.lineColor == m_styles.PaletteColor(item.param))
              {
               m_canvas.FillCircle(cx, cy, r + S(2.5), DTB_UI_ICON_ACTIVE);
               m_canvas.FillCircle(cx, cy, r + S(1.2), DTB_UI_BG);
              }
            else
               if(hovered)
                  m_canvas.FillCircle(cx, cy, r + S(2.5), DTB_UI_HOVER);
            const uint clr = ColorToARGB(m_styles.PaletteColor(item.param));
            m_canvas.FillCircle(cx, cy, r, clr);
            m_canvas.CircleWu(cx, cy, r, clr);
            break;
           }
         case DTB_ITEM_WIDTH:
           {
            const bool active = current.width == m_styles.WidthOption(item.param);
            if(active || hovered)
               DrawButton(x1, y1 + S(1), x2, y2 - S(1), active ? DTB_UI_ACCENT : DTB_UI_HOVER);
            const int thickness = (int)MathMax(1, S(m_styles.WidthOption(item.param)));
            const int top = cy - thickness / 2;
            m_canvas.FillRectangle(x1 + S(6), top, x2 - S(6), top + thickness - 1,
                                   active ? DTB_UI_ICON_ACTIVE : DTB_UI_ICON);
            break;
           }
         case DTB_ITEM_FILL:
         case DTB_ITEM_EXTEND:
           {
            const bool active = item.kind == DTB_ITEM_FILL ? current.fill : current.extend;
            if(active || hovered)
               DrawButton(x1 + S(1), y1, x2 - S(1), y2, active ? DTB_UI_ACCENT : DTB_UI_HOVER);
            m_icons.Begin(GetPointer(m_canvas), cx, cy, S(12));
            const uint clr = active ? DTB_UI_ICON_ACTIVE : DTB_UI_ICON;
            if(item.kind == DTB_ITEM_FILL)
               m_icons.Fill(clr);
            else
               m_icons.Extend(clr);
            break;
           }
         case DTB_ITEM_UNDO:
            if(hovered)
               DrawButton(x1, y1, x2, y2, DTB_UI_HOVER);
            m_icons.Begin(GetPointer(m_canvas), cx, cy, S(18));
            m_icons.Undo(DTB_UI_ICON);
            break;
         case DTB_ITEM_VISIBILITY:
            if(m_hidden || hovered)
               DrawButton(x1, y1, x2, y2, m_hidden ? DTB_UI_ACCENT : DTB_UI_HOVER);
            m_icons.Begin(GetPointer(m_canvas), cx, cy, S(18));
            m_icons.Eye(!m_hidden, m_hidden ? DTB_UI_ICON_ACTIVE : DTB_UI_ICON);
            break;
         case DTB_ITEM_CLEAR:
            if(m_clearArmed || hovered)
               DrawButton(x1, y1, x2, y2, m_clearArmed ? DTB_UI_DANGER : DTB_UI_HOVER);
            m_icons.Begin(GetPointer(m_canvas), cx, cy, S(18));
            m_icons.Trash(m_clearArmed ? DTB_UI_ICON_ACTIVE : DTB_UI_ICON);
            break;
        }
     }

   void              DrawBar(const int left)
     {
      const int height = Height();
      FillRoundRect(m_canvas, left, 0, left + m_barW - 1, height - 1, S(9), DTB_UI_BORDER);
      FillRoundRect(m_canvas, left + 1, 1, left + m_barW - 2, height - 2, S(8), DTB_UI_BG);
      if(m_collapsed)
        {
         if(m_hover == 0 && !m_dragging)
            DrawButton(left + S(4), S(4), left + m_barW - S(5), height - S(5), DTB_UI_HOVER);
         m_icons.Begin(GetPointer(m_canvas), left + m_barW / 2, height / 2, S(18));
         // Contraída muestra la herramienta activa (el lápiz si no hay ninguna).
         DrawToolIcon(m_tool == DTB_TOOL_CURSOR ? DTB_TOOL_PEN : m_tool,
                      m_tool == DTB_TOOL_CURSOR ? DTB_UI_ICON : DTB_UI_ACCENT);
         return;
        }
      for(int i = 0; i < ArraySize(m_items); i++)
         DrawItem(i, left);
     }

   void              Activate(const int index, const bool shift, ToolbarCommand &command)
     {
      command.type = DTB_CMD_NONE;
      command.param = m_items[index].param;
      const ENUM_DTB_ITEM kind = m_collapsed ? DTB_ITEM_HEADER : m_items[index].kind;
      if(kind != DTB_ITEM_CLEAR)
         m_clearArmed = false;
      switch(kind)
        {
         case DTB_ITEM_HEADER:
            m_collapsed = !m_collapsed;
            ClampPosition();
            SaveState();
            break;
         case DTB_ITEM_TOOL:
            command.type = DTB_CMD_TOOL;
            break;
         case DTB_ITEM_SLOT:
            command.type = shift ? DTB_CMD_SAVE_SLOT : DTB_CMD_APPLY_SLOT;
            break;
         case DTB_ITEM_COLOR:
            command.type = DTB_CMD_COLOR;
            break;
         case DTB_ITEM_WIDTH:
            command.type = DTB_CMD_WIDTH;
            break;
         case DTB_ITEM_FILL:
            command.type = DTB_CMD_FILL;
            break;
         case DTB_ITEM_EXTEND:
            command.type = DTB_CMD_EXTEND;
            break;
         case DTB_ITEM_UNDO:
            command.type = DTB_CMD_UNDO;
            break;
         case DTB_ITEM_VISIBILITY:
            command.type = DTB_CMD_VISIBILITY;
            break;
         case DTB_ITEM_CLEAR:
            // Primer clic: se arma (rojo) durante DTB_CLEAR_CONFIRM_MS. Segundo clic: borra.
            if(m_clearArmed && GetTickCount64() - m_clearArmedAt <= DTB_CLEAR_CONFIRM_MS)
              {
               m_clearArmed = false;
               command.type = DTB_CMD_CLEAR_ALL;
              }
            else
              {
               m_clearArmed = true;
               m_clearArmedAt = GetTickCount64();
              }
            break;
         default:
            break;
        }
     }

public:
                     CToolbar(): m_settings(NULL), m_styles(NULL), m_scrollLock(NULL), m_scale(1.0), m_created(false),
                        m_x(0), m_y(0), m_barW(0), m_barH(0), m_collapsed(false), m_tool(DTB_TOOL_CURSOR),
                        m_hidden(false), m_hover(-1), m_pressed(-1), m_pressActive(false), m_dragging(false),
                        m_pressX(0), m_pressY(0), m_originX(0), m_originY(0), m_clearArmed(false), m_clearArmedAt(0) {}

   bool              Create(CSettings *settings, CStyles *styles, CChartLock *scrollLock, const ToolbarKeys &keys)
     {
      m_settings = settings;
      m_styles = styles;
      m_scrollLock = scrollLock;
      m_keys = keys;
      m_scale = MathMax(1.0, TerminalInfoInteger(TERMINAL_SCREEN_DPI) / 96.0);
      Layout();
      // Por defecto, en el borde izquierdo y por debajo del panel de un clic si está visible.
      const int defaultY = ChartGetInteger(0, CHART_SHOW_ONE_CLICK) ? S(96) : S(28);
      m_x = (int)m_settings.ChartGet("x", S(6));
      m_y = (int)m_settings.ChartGet("y", defaultY);
      m_collapsed = m_settings.ChartGet("collapsed", 0) != 0.0;
      ObjectDelete(0, DTB_TOOLBAR_NAME);
      if(!m_canvas.CreateBitmapLabel(0, 0, DTB_TOOLBAR_NAME, m_x, m_y, m_barW, m_barH, COLOR_FORMAT_ARGB_NORMALIZE))
        {
         PrintFormat("DTB: no se pudo crear la barra (error %d)", GetLastError());
         return false;
        }
      ObjectSetInteger(0, DTB_TOOLBAR_NAME, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, DTB_TOOLBAR_NAME, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, DTB_TOOLBAR_NAME, OBJPROP_BACK, false);
      ObjectSetInteger(0, DTB_TOOLBAR_NAME, OBJPROP_ZORDER, 100);
      ObjectSetString(0, DTB_TOOLBAR_NAME, OBJPROP_TOOLTIP, "\n");
      // En décimas de punto: el sistema lo escala con el DPI.
      m_canvas.FontSet("Segoe UI", -90);
      m_created = true;
      ClampPosition();
      Render();
      return true;
     }

   void              Destroy()
     {
      if(m_scrollLock != NULL)
         m_scrollLock.Release(DTB_LOCK_TOOLBAR);
      if(!m_created)
         return;
      m_canvas.Destroy();
      m_created = false;
     }

   void              SetState(const ENUM_DTB_TOOL tool, const bool hidden)
     {
      m_tool = tool;
      m_hidden = hidden;
     }

   void              Render()
     {
      if(!m_created)
         return;
      const int height = Height();
      const bool showTip = m_hover >= 0 && !m_pressActive;
      const string tip = showTip ? Tooltip(m_hover) : "";
      int tipW = 0, tipH = 0, gap = 0, tipY = 0;
      bool tipOnLeft = false;
      if(tip != "")
        {
         int textW, textH;
         m_canvas.TextSize(tip, textW, textH);
         tipW = textW + 2 * S(8);
         tipH = textH + 2 * S(5);
         gap = S(6);
         tipOnLeft = m_x + m_barW + gap + tipW > (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
         const int anchorY = m_collapsed ? height / 2 : m_items[m_hover].y + m_items[m_hover].h / 2;
         tipY = (int)MathMax(0, anchorY - tipH / 2);
        }
      const int left = tipOnLeft ? gap + tipW : 0;
      const int canvasW = m_barW + gap + tipW;
      const int canvasH = (int)MathMax(height, tipY + tipH);
      if(canvasW != m_canvas.Width() || canvasH != m_canvas.Height())
         m_canvas.Resize(canvasW, canvasH);
      ObjectSetInteger(0, DTB_TOOLBAR_NAME, OBJPROP_XDISTANCE, m_x - left);
      ObjectSetInteger(0, DTB_TOOLBAR_NAME, OBJPROP_YDISTANCE, m_y);
      m_canvas.Erase(0);
      DrawBar(left);
      if(tip != "")
        {
         const int tipX = tipOnLeft ? 0 : m_barW + gap;
         FillRoundRect(m_canvas, tipX, tipY, tipX + tipW - 1, tipY + tipH - 1, S(5), DTB_UI_TIP_BG);
         m_canvas.TextOut(tipX + S(8), tipY + S(5), tip, DTB_UI_TIP_TEXT, TA_LEFT | TA_TOP);
        }
      m_canvas.Update(true);
     }

   bool              Contains(const int x, const int y) const
     {
      return m_created && x >= m_x && x < m_x + m_barW && y >= m_y && y < m_y + Height();
     }

   // Índice del elemento bajo el punto, o -1. Contraída, toda la barra es el elemento 0.
   int               ItemAt(const int x, const int y) const
     {
      if(!Contains(x, y))
         return -1;
      if(m_collapsed)
         return 0;
      const int lx = x - m_x, ly = y - m_y;
      for(int i = 0; i < ArraySize(m_items); i++)
        {
         if(m_items[i].kind == DTB_ITEM_SEPARATOR)
            continue;
         if(lx >= m_items[i].x && lx < m_items[i].x + m_items[i].w && ly >= m_items[i].y && ly < m_items[i].y + m_items[i].h)
            return i;
        }
      return -1;
     }

   void              OnHover(const int x, const int y)
     {
      // Sobre la barra se bloquea el desplazamiento: si no, arrastrar la barra movería el gráfico.
      if(Contains(x, y))
         m_scrollLock.Lock(DTB_LOCK_TOOLBAR);
      else
         if(!m_pressActive)
            m_scrollLock.Release(DTB_LOCK_TOOLBAR);
      const int hover = ItemAt(x, y);
      if(hover == m_hover)
         return;
      m_hover = hover;
      Render();
     }

   void              OnPress(const int x, const int y)
     {
      m_scrollLock.Lock(DTB_LOCK_TOOLBAR);
      m_pressActive = true;
      m_pressed = ItemAt(x, y);
      m_dragging = false;
      m_pressX = x;
      m_pressY = y;
      m_originX = m_x;
      m_originY = m_y;
      Render();
     }

   // Solo el encabezado (o la barra contraída) arrastra.
   void              OnDrag(const int x, const int y)
     {
      if(!m_pressActive || m_pressed != 0)
         return;
      if(!m_dragging && MathAbs(x - m_pressX) + MathAbs(y - m_pressY) < DTB_DRAG_THRESHOLD_PX)
         return;
      m_dragging = true;
      m_x = m_originX + x - m_pressX;
      m_y = m_originY + y - m_pressY;
      ClampPosition();
      Render();
     }

   // true si el gesto termina en un comando para la aplicación.
   bool              OnRelease(const int x, const int y, const bool shift, ToolbarCommand &command)
     {
      command.type = DTB_CMD_NONE;
      command.param = 0;
      if(!m_pressActive)
         return false;
      m_pressActive = false;
      const int pressed = m_pressed;
      m_pressed = -1;
      if(m_dragging)
        {
         m_dragging = false;
         SaveState();
        }
      else
         if(pressed >= 0 && ItemAt(x, y) == pressed)
            Activate(pressed, shift, command);
      if(!Contains(x, y))
         m_scrollLock.Release(DTB_LOCK_TOOLBAR);
      m_hover = ItemAt(x, y);
      Render();
      return command.type != DTB_CMD_NONE;
     }

   // Clic que llegó solo como CHARTEVENT_CLICK, sin pulsación previa en CHARTEVENT_MOUSE_MOVE.
   bool              OnClick(const int x, const int y, const bool shift, ToolbarCommand &command)
     {
      command.type = DTB_CMD_NONE;
      command.param = 0;
      const int index = ItemAt(x, y);
      if(index < 0)
         return false;
      Activate(index, shift, command);
      Render();
      return command.type != DTB_CMD_NONE;
     }

   void              OnTimer()
     {
      if(m_clearArmed && GetTickCount64() - m_clearArmedAt > DTB_CLEAR_CONFIRM_MS)
        {
         m_clearArmed = false;
         Render();
        }
     }

   void              OnChartChange()
     {
      ClampPosition();
      Render();
     }

   bool              IsPressed() const { return m_pressActive; }

   void              Disarm()
     {
      if(!m_clearArmed)
         return;
      m_clearArmed = false;
      Render();
     }
  };

#endif
