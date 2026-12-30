#ifndef DTB_STYLES_MQH
#define DTB_STYLES_MQH

#include "Defines.mqh"
#include "Settings.mqh"

#define DTB_STYLE_SLOTS   3
#define DTB_PALETTE_SIZE  6
#define DTB_WIDTH_OPTIONS 3

// Estilo activo (compartido por el lápiz y el rectángulo) y las 3 ranuras predefinidas.
class CStyles
  {
private:
   CSettings        *m_settings;
   DrawStyle         m_slots[DTB_STYLE_SLOTS];
   DrawStyle         m_current;
   color             m_palette[DTB_PALETTE_SIZE];
   int               m_widths[DTB_WIDTH_OPTIONS];

   static DrawStyle  MakeStyle(const color lineColor, const int width, const bool fill, const bool extend)
     {
      DrawStyle style;
      style.lineColor = lineColor;
      style.width = width;
      style.fill = fill;
      style.extend = extend;
      return style;
     }

   static string     SlotKey(const int slot, const string field) { return StringFormat("S%d_%s", slot, field); }

   void              LoadSlot(const int slot)
     {
      m_slots[slot].lineColor = (color)(long)m_settings.GlobalGet(SlotKey(slot, "color"), (double)m_slots[slot].lineColor);
      m_slots[slot].width = ClampWidth((int)m_settings.GlobalGet(SlotKey(slot, "width"), m_slots[slot].width));
      m_slots[slot].fill = m_settings.GlobalGet(SlotKey(slot, "fill"), m_slots[slot].fill) != 0.0;
      m_slots[slot].extend = m_settings.GlobalGet(SlotKey(slot, "extend"), m_slots[slot].extend) != 0.0;
     }

public:
                     CStyles(): m_settings(NULL) {}

   static int        ClampWidth(const int width) { return (int)MathMax(1, MathMin(5, width)); }

   void              Init(CSettings *settings)
     {
      m_settings = settings;
      m_slots[0] = MakeStyle(clrDodgerBlue, 2, false, false);
      m_slots[1] = MakeStyle(C'0,170,110', 2, true, false);
      m_slots[2] = MakeStyle(C'220,60,60', 2, true, false);
      m_palette[0] = clrDodgerBlue;
      m_palette[1] = C'0,170,110';
      m_palette[2] = C'220,60,60';
      m_palette[3] = C'240,190,40';
      m_palette[4] = C'160,100,230';
      m_palette[5] = C'140,140,140';
      m_widths[0] = 1;
      m_widths[1] = 2;
      m_widths[2] = 4;
      for(int i = 0; i < DTB_STYLE_SLOTS; i++)
         LoadSlot(i);
      m_current = m_slots[0];
     }

   DrawStyle         Current() const { return m_current; }
   DrawStyle         Slot(const int slot) const { return m_slots[slot]; }
   color             PaletteColor(const int index) const { return m_palette[index]; }
   int               WidthOption(const int index) const { return m_widths[index]; }

   void              SetColor(const color lineColor) { m_current.lineColor = lineColor; }
   void              SetWidth(const int width) { m_current.width = ClampWidth(width); }
   void              ToggleFill() { m_current.fill = !m_current.fill; }
   void              ToggleExtend() { m_current.extend = !m_current.extend; }
   void              ApplySlot(const int slot) { m_current = m_slots[slot]; }

   bool              SlotMatches(const int slot) const
     {
      return m_slots[slot].lineColor == m_current.lineColor && m_slots[slot].width == m_current.width &&
             m_slots[slot].fill == m_current.fill && m_slots[slot].extend == m_current.extend;
     }

   void              SaveSlot(const int slot)
     {
      m_slots[slot] = m_current;
      m_settings.GlobalSet(SlotKey(slot, "color"), (double)m_current.lineColor);
      m_settings.GlobalSet(SlotKey(slot, "width"), m_current.width);
      m_settings.GlobalSet(SlotKey(slot, "fill"), m_current.fill);
      m_settings.GlobalSet(SlotKey(slot, "extend"), m_current.extend);
     }

   // El estilo activo se guarda por gráfico.
   void              SaveCurrent() const
     {
      m_settings.ChartSet("color", (double)m_current.lineColor);
      m_settings.ChartSet("width", m_current.width);
      m_settings.ChartSet("fill", m_current.fill);
      m_settings.ChartSet("extend", m_current.extend);
     }

   void              LoadCurrent()
     {
      m_current.lineColor = (color)(long)m_settings.ChartGet("color", (double)m_current.lineColor);
      m_current.width = ClampWidth((int)m_settings.ChartGet("width", m_current.width));
      m_current.fill = m_settings.ChartGet("fill", m_current.fill) != 0.0;
      m_current.extend = m_settings.ChartGet("extend", m_current.extend) != 0.0;
     }
  };

#endif
