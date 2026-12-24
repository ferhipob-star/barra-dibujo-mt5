//+------------------------------------------------------------------+
//| DrawingToolbar: prototipo de dibujo libre (fase 1)               |
//+------------------------------------------------------------------+
#property copyright "ferhipob-star"
#property version   "1.00"
#property description "P: lápiz | Z: deshacer el último trazo (en modo lápiz) | Esc: salir"
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include "Include/Freehand.mqh"

input color           InpColor           = clrDodgerBlue;       // Color del lápiz
input int             InpWidth           = 2;                   // Grosor (1-5)
input double          InpSimplifyPx      = 2.0;                 // Tolerancia de simplificación (px)
input ENUM_DTB_ANCHOR InpAnchorMode      = DTB_ANCHOR_FRACTION; // Anclaje en el tiempo
input bool            InpLockScrollInMode = false;              // Bloquear desplazamiento en todo el modo lápiz
input bool            InpDebugLog        = true;                // Registrar mediciones en la pestaña Expertos

#define KEY_ESCAPE      27
#define KEY_P           80
#define KEY_Z           90
// Bits de sparam en CHARTEVENT_KEYDOWN (los mismos que el lParam de WM_KEYDOWN).
#define KEY_ALT_FLAG    0x2000
#define KEY_REPEAT_FLAG 0x4000

CFreehand g_freehand;

struct KeyModifiers
  {
   bool              control;
   bool              shift;
   bool              alt;
  };

KeyModifiers ReadModifiers(const int flags)
  {
   KeyModifiers modifiers;
   modifiers.control = TerminalInfoInteger(TERMINAL_KEYSTATE_CONTROL) < 0;
   modifiers.shift = TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT) < 0;
   modifiers.alt = (flags & KEY_ALT_FLAG) != 0;
   return modifiers;
  }

bool NoModifiers(const KeyModifiers &modifiers)
  {
   return !modifiers.control && !modifiers.shift && !modifiers.alt;
  }

int OnInit()
  {
   FreehandSettings settings;
   settings.lineColor = InpColor;
   settings.width = (int)MathMax(1, MathMin(5, InpWidth));
   settings.simplifyPx = MathMax(0.0, InpSimplifyPx);
   settings.anchor = InpAnchorMode;
   settings.lockScrollInMode = InpLockScrollInMode;
   settings.debugLog = InpDebugLog;
   g_freehand.Configure(settings);
   // No se desactiva al salir: un EA del mismo gráfico puede necesitarlo.
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
   return INIT_SUCCEEDED;
  }

// Los trazos terminados se conservan siempre; solo se limpia lo temporal.
void OnDeinit(const int reason)
  {
   g_freehand.ExitMode();
  }

int OnCalculate(const int rates_total, const int prev_calculated, const int begin, const double &price[])
  {
   return rates_total;
  }

void OnKeyDown(const int key, const int flags, const int repeatCount)
  {
   const KeyModifiers modifiers = ReadModifiers(flags);
   if(InpDebugLog)
      PrintFormat("DTB tecla: código=%d flags=0x%04X repeticiones=%d ctrl=%s shift=%s alt=%s lápiz=%s",
                  key, flags, repeatCount, modifiers.control ? "sí" : "no", modifiers.shift ? "sí" : "no",
                  modifiers.alt ? "sí" : "no", g_freehand.IsActive() ? "sí" : "no");
   if((flags & KEY_REPEAT_FLAG) != 0)
      return;

   if(key == KEY_P && NoModifiers(modifiers))
      g_freehand.ToggleMode();
   else
      if(key == KEY_ESCAPE)
         g_freehand.ExitMode();
      else
         if(key == KEY_Z && NoModifiers(modifiers) && g_freehand.IsActive())
            g_freehand.Undo();
         else
            // Alternativa por si MT5 deja pasar el Ctrl+Z.
            if(key == KEY_Z && modifiers.control)
               g_freehand.Undo();
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_KEYDOWN)
      OnKeyDown((int)lparam, (int)StringToInteger(sparam), (int)dparam);
   else
      if(id == CHARTEVENT_MOUSE_MOVE)
         g_freehand.OnMouse((int)lparam, (int)dparam, (StringToInteger(sparam) & 1) != 0);
  }
