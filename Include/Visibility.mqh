#ifndef DTB_VISIBILITY_MQH
#define DTB_VISIBILITY_MQH

#include "DrawingIndex.mqh"

// Máscara de OBJPROP_TIMEFRAMES con todos los periodos de duración <= el actual.
long VisibilityUpToCurrentPeriod()
  {
   const ENUM_TIMEFRAMES periods[] =
     {
      PERIOD_M1, PERIOD_M2, PERIOD_M3, PERIOD_M4, PERIOD_M5, PERIOD_M6, PERIOD_M10,
      PERIOD_M12, PERIOD_M15, PERIOD_M20, PERIOD_M30, PERIOD_H1, PERIOD_H2, PERIOD_H3,
      PERIOD_H4, PERIOD_H6, PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1, PERIOD_MN1
     };
   const long flags[] =
     {
      OBJ_PERIOD_M1, OBJ_PERIOD_M2, OBJ_PERIOD_M3, OBJ_PERIOD_M4, OBJ_PERIOD_M5, OBJ_PERIOD_M6,
      OBJ_PERIOD_M10, OBJ_PERIOD_M12, OBJ_PERIOD_M15, OBJ_PERIOD_M20, OBJ_PERIOD_M30,
      OBJ_PERIOD_H1, OBJ_PERIOD_H2, OBJ_PERIOD_H3, OBJ_PERIOD_H4, OBJ_PERIOD_H6,
      OBJ_PERIOD_H8, OBJ_PERIOD_H12, OBJ_PERIOD_D1, OBJ_PERIOD_W1, OBJ_PERIOD_MN1
     };
   long mask = 0;
   for(int i = 0; i < ArraySize(periods); i++)
      if(PeriodSeconds(periods[i]) <= PeriodSeconds())
         mask |= flags[i];
   return mask;
  }

long CurrentPeriodFlag()
  {
   const long upToCurrent = VisibilityUpToCurrentPeriod();
   // Los periodos están ordenados por bit, así que el actual es el bit más alto.
   long flag = 1;
   while((flag << 1) <= upToCurrent)
      flag <<= 1;
   return flag;
  }

// Un objeto oculto guarda su máscara original en OBJPROP_TEXT.
bool IsHiddenObject(const string name)
  {
   return ObjectGetInteger(0, name, OBJPROP_TIMEFRAMES) == OBJ_NO_PERIODS &&
          ObjectGetString(0, name, OBJPROP_TEXT) != "";
  }

bool IsVisibleInCurrentPeriod(const CDrawing *drawing)
  {
   return drawing.Count() > 0 && (drawing.mask & CurrentPeriodFlag()) != 0;
  }

// Ocultar/mostrar todos los dibujos. El estado se deduce de los propios objetos,
// así que sobrevive a cambios de temporalidad y recompilaciones.
class CVisibility
  {
private:
   bool              m_hidden;

   // ObjectGet* es síncrono y espera a que se apliquen los ObjectSet* pendientes:
   // primero se lee todo y después se escribe, para no esperar en cada objeto.
   static void       Apply(const CDrawingIndex *index, const bool hide)
     {
      string names[];
      string values[];
      const int total = index.CountObjects();
      ArrayResize(names, total);
      ArrayResize(values, total);
      int n = 0;
      for(int i = index.Total() - 1; i >= 0; i--)
        {
         const CDrawing *drawing = index.At(i);
         for(int j = drawing.Count() - 1; j >= 0; j--)
           {
            const string name = drawing.names[j];
            if(IsHiddenObject(name) == hide)
               continue;
            names[n] = name;
            values[n++] = hide ? IntegerToString(ObjectGetInteger(0, name, OBJPROP_TIMEFRAMES))
                               : ObjectGetString(0, name, OBJPROP_TEXT);
           }
        }
      for(int i = 0; i < n; i++)
        {
         ObjectSetInteger(0, names[i], OBJPROP_TIMEFRAMES, hide ? OBJ_NO_PERIODS : StringToInteger(values[i]));
         ObjectSetString(0, names[i], OBJPROP_TEXT, hide ? values[i] : "");
        }
     }

public:
                     CVisibility(): m_hidden(false) {}

   bool              IsHidden() const { return m_hidden; }

   void              Detect(const CDrawingIndex *index)
     {
      m_hidden = false;
      for(int i = index.Total() - 1; i >= 0 && !m_hidden; i--)
        {
         const CDrawing *drawing = index.At(i);
         m_hidden = drawing.Count() > 0 && IsHiddenObject(drawing.names[0]);
        }
     }

   // Para objetos restaurados por deshacer que se borraron estando ocultos.
   static void       ShowObject(const string name)
     {
      if(!IsHiddenObject(name))
         return;
      ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, StringToInteger(ObjectGetString(0, name, OBJPROP_TEXT)));
      ObjectSetString(0, name, OBJPROP_TEXT, "");
     }

   void              Hide(const CDrawingIndex *index) { Apply(index, true); m_hidden = true; }
   void              Show(const CDrawingIndex *index) { Apply(index, false); m_hidden = false; }
  };

#endif
