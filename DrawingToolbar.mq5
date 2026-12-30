//+------------------------------------------------------------------+
//| DrawingToolbar: barra de dibujo flotante para MT5                |
//+------------------------------------------------------------------+
#property copyright "ferhipob-star"
#property version   "1.10"
#property description "Barra de dibujo: lápiz (P), rectángulo (B), borrador (E), deshacer (Z), ocultar (H), cursor (Esc)."
#property description "Es un indicador: convive con un EA en el mismo gráfico."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include "Include/App.mqh"

input group "Dibujo"
input double InpSimplifyPx = 2.0;   // Tolerancia de simplificación del lápiz (px)
input group "Teclas (una letra o cifra; Esc para escape)"
input string InpKeyPen     = "P";   // Lápiz
input string InpKeyRect    = "B";   // Rectángulo
input string InpKeyEraser  = "E";   // Borrador
input string InpKeyUndo    = "Z";   // Deshacer
input string InpKeyHide    = "H";   // Ocultar/mostrar
input string InpKeyCancel  = "Esc"; // Salir al cursor
input group "Diagnóstico"
input bool   InpDebugLog   = false; // Registrar mediciones en la pestaña Expertos

#define DTB_TIMER_MS 250

CDrawingApp g_app;

int OnInit()
  {
   AppConfig config;
   config.simplifyPx = MathMax(0.0, InpSimplifyPx);
   config.debugLog = InpDebugLog;
   config.keyPen = InpKeyPen;
   config.keyRect = InpKeyRect;
   config.keyEraser = InpKeyEraser;
   config.keyUndo = InpKeyUndo;
   config.keyHide = InpKeyHide;
   config.keyCancel = InpKeyCancel;
   // No se desactiva al salir: un EA del mismo gráfico puede necesitarlo.
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
   if(!g_app.Init(config))
      return INIT_FAILED;
   EventSetMillisecondTimer(DTB_TIMER_MS);
   return INIT_SUCCEEDED;
  }

// Los dibujos se conservan siempre; solo se limpia lo temporal.
void OnDeinit(const int reason)
  {
   EventKillTimer();
   g_app.Deinit(reason);
  }

int OnCalculate(const int rates_total, const int prev_calculated, const int begin, const double &price[])
  {
   g_app.OnCalculate();
   return rates_total;
  }

void OnTimer()
  {
   g_app.OnTimer();
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   switch(id)
     {
      case CHARTEVENT_MOUSE_MOVE:
         g_app.OnMouseMove((int)lparam, (int)dparam, (int)StringToInteger(sparam));
         break;
      case CHARTEVENT_CLICK:
         g_app.OnClick((int)lparam, (int)dparam);
         break;
      case CHARTEVENT_KEYDOWN:
         g_app.OnKeyDown((int)lparam, (int)StringToInteger(sparam));
         break;
      case CHARTEVENT_CHART_CHANGE:
         g_app.OnChartChange();
         break;
     }
  }
