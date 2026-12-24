//+------------------------------------------------------------------+
//| DrawingToolbar: prototipo de dibujo libre (fase 1)               |
//+------------------------------------------------------------------+
#property copyright "ferhipob-star"
#property version   "1.00"
#property description "P: lápiz | Esc: salir | Ctrl+Z: deshacer el último trazo"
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
#define KEY_REPEAT_FLAG 0x4000

CFreehand g_freehand;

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

void OnKeyDown(const int key, const int flags)
  {
   if((flags & KEY_REPEAT_FLAG) != 0)
      return;
   const bool control = TerminalInfoInteger(TERMINAL_KEYSTATE_CONTROL) < 0;
   if(key == KEY_P && !control)
      g_freehand.ToggleMode();
   else
      if(key == KEY_ESCAPE)
         g_freehand.ExitMode();
      else
         if(key == KEY_Z && control)
            g_freehand.Undo();
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_KEYDOWN)
      OnKeyDown((int)lparam, (int)StringToInteger(sparam));
   else
      if(id == CHARTEVENT_MOUSE_MOVE)
         g_freehand.OnMouse((int)lparam, (int)dparam, (StringToInteger(sparam) & 1) != 0);
  }
