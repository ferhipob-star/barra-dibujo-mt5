#ifndef DTB_HISTORY_MQH
#define DTB_HISTORY_MQH

#include <Arrays\ArrayObj.mqh>
#include "DrawingIndex.mqh"
#include "Visibility.mqh"

#define DTB_HISTORY_LIMIT 300

// Copia de todas las propiedades que la herramienta usa en un objeto, para restaurarlo tal cual.
class CObjectSnapshot : public CObject
  {
public:
   string            name;
   ENUM_OBJECT       type;
   datetime          time[2];
   double            price[2];
   long              lineColor;
   long              width;
   long              style;
   long              back;
   long              fill;
   long              timeframes;
   long              rayRight;
   long              selectable;
   long              hidden;
   long              zorder;
   bool              hasRay;
   string            text;
   string            tooltip;

   void              Capture(const string objectName)
     {
      name = objectName;
      type = (ENUM_OBJECT)ObjectGetInteger(0, name, OBJPROP_TYPE);
      for(int i = 0; i < 2; i++)
        {
         time[i] = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, i);
         price[i] = ObjectGetDouble(0, name, OBJPROP_PRICE, i);
        }
      lineColor = ObjectGetInteger(0, name, OBJPROP_COLOR);
      width = ObjectGetInteger(0, name, OBJPROP_WIDTH);
      style = ObjectGetInteger(0, name, OBJPROP_STYLE);
      back = ObjectGetInteger(0, name, OBJPROP_BACK);
      fill = ObjectGetInteger(0, name, OBJPROP_FILL);
      timeframes = ObjectGetInteger(0, name, OBJPROP_TIMEFRAMES);
      selectable = ObjectGetInteger(0, name, OBJPROP_SELECTABLE);
      hidden = ObjectGetInteger(0, name, OBJPROP_HIDDEN);
      zorder = ObjectGetInteger(0, name, OBJPROP_ZORDER);
      // En un rectángulo puede no existir; si la lectura falla no se restaura.
      hasRay = ObjectGetInteger(0, name, OBJPROP_RAY_RIGHT, 0, rayRight);
      text = ObjectGetString(0, name, OBJPROP_TEXT);
      tooltip = ObjectGetString(0, name, OBJPROP_TOOLTIP);
     }

   bool              Restore() const
     {
      if(!ObjectCreate(0, name, type, 0, time[0], price[0], time[1], price[1]))
        {
         PrintFormat("DTB: no se pudo restaurar %s (error %d)", name, GetLastError());
         return false;
        }
      ObjectSetInteger(0, name, OBJPROP_COLOR, lineColor);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
      ObjectSetInteger(0, name, OBJPROP_BACK, back);
      ObjectSetInteger(0, name, OBJPROP_FILL, fill);
      ObjectSetInteger(0, name, OBJPROP_TIMEFRAMES, timeframes);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, selectable);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, hidden);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, zorder);
      if(type == OBJ_TREND)
         ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
      if(hasRay)
         ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, rayRight);
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
      return true;
     }
  };

class CSavedDrawing : public CObject
  {
public:
   long              id;
   ENUM_DTB_KIND     kind;
   CArrayObj         objects;

   void              Capture(const CDrawing *drawing)
     {
      id = drawing.id;
      kind = drawing.kind;
      for(int i = 0; i < drawing.Count(); i++)
        {
         CObjectSnapshot *snapshot = new CObjectSnapshot;
         snapshot.Capture(drawing.names[i]);
         objects.Add(snapshot);
        }
     }

   bool              WasVisibleInCurrentPeriod() const
     {
      if(objects.Total() == 0)
         return false;
      const CObjectSnapshot *first = objects.At(0);
      long mask = first.timeframes;
      if(mask == OBJ_NO_PERIODS && first.text != "")
         mask = StringToInteger(first.text);
      return (mask & CurrentPeriodFlag()) != 0;
     }

   // Recrea los objetos, los vuelve a mostrar si se borraron ocultos y los registra en el índice.
   void              Restore(CDrawingIndex *index) const
     {
      string names[];
      for(int i = 0; i < objects.Total(); i++)
        {
         const CObjectSnapshot *snapshot = objects.At(i);
         if(!snapshot.Restore())
            continue;
         CVisibility::ShowObject(snapshot.name);
         const int n = ArraySize(names);
         ArrayResize(names, n + 1, 64);
         names[n] = snapshot.name;
        }
      if(ArraySize(names) > 0)
         index.Register(id, kind, names);
     }
  };

enum ENUM_DTB_ACTION
  {
   DTB_ACTION_CREATE,
   DTB_ACTION_ERASE,
   DTB_ACTION_CLEAR
  };

class CHistoryAction : public CObject
  {
public:
   ENUM_DTB_ACTION   type;
   long              id;
   CArrayObj         drawings;
  };

// Pila de deshacer en memoria. Las creaciones previas se reconstruyen desde el índice al iniciar;
// los borrados solo se pueden deshacer mientras la pila siga viva.
class CHistory
  {
private:
   CArrayObj         m_actions;

   void              Push(CHistoryAction *action)
     {
      m_actions.Add(action);
      if(m_actions.Total() > DTB_HISTORY_LIMIT)
         m_actions.Delete(0);
     }

   static void       Delete(CDrawingIndex *index, CDrawing *drawing)
     {
      const long id = drawing.id;
      drawing.DeleteObjects();
      index.Remove(id);
     }

   // Solo cuenta lo que se ve en la temporalidad actual, para no deshacer algo a ciegas.
   bool              IsUndoable(const CHistoryAction *action, const CDrawingIndex *index) const
     {
      if(action.type == DTB_ACTION_CLEAR)
         return true;
      if(action.type == DTB_ACTION_ERASE)
        {
         const CSavedDrawing *saved = action.drawings.At(0);
         return saved != NULL && saved.WasVisibleInCurrentPeriod();
        }
      const CDrawing *drawing = index.Find(action.id);
      return drawing != NULL && drawing.Exists() && IsVisibleInCurrentPeriod(drawing);
     }

public:
   void              Clear() { m_actions.Clear(); }

   void              Seed(const CDrawingIndex *index)
     {
      m_actions.Clear();
      for(int i = 0; i < index.Total(); i++)
         PushCreate(index.At(i).id);
     }

   void              PushCreate(const long id)
     {
      CHistoryAction *action = new CHistoryAction;
      action.type = DTB_ACTION_CREATE;
      action.id = id;
      Push(action);
     }

   // Guarda las propiedades y borra el dibujo.
   void              Erase(CDrawingIndex *index, CDrawing *drawing)
     {
      CHistoryAction *action = new CHistoryAction;
      action.type = DTB_ACTION_ERASE;
      action.id = drawing.id;
      CSavedDrawing *saved = new CSavedDrawing;
      saved.Capture(drawing);
      action.drawings.Add(saved);
      Push(action);
      Delete(index, drawing);
     }

   // Devuelve cuántos dibujos borró.
   int               ClearAll(CDrawingIndex *index)
     {
      const int total = index.Total();
      if(total == 0)
         return 0;
      CHistoryAction *action = new CHistoryAction;
      action.type = DTB_ACTION_CLEAR;
      action.id = 0;
      // Primero se lee todo y después se borra (ver CVisibility::Apply).
      for(int i = 0; i < total; i++)
        {
         CSavedDrawing *saved = new CSavedDrawing;
         saved.Capture(index.At(i));
         action.drawings.Add(saved);
        }
      Push(action);
      while(index.Total() > 0)
         Delete(index, index.At(index.Total() - 1));
      return total;
     }

   // Deshace la acción más reciente aplicable en esta temporalidad; false si no hay ninguna.
   bool              Undo(CDrawingIndex *index)
     {
      for(int i = m_actions.Total() - 1; i >= 0; i--)
        {
         CHistoryAction *action = m_actions.At(i);
         if(!IsUndoable(action, index))
            continue;
         if(action.type == DTB_ACTION_CREATE)
            Delete(index, index.Find(action.id));
         else
            for(int j = 0; j < action.drawings.Total(); j++)
              {
               const CSavedDrawing *saved = action.drawings.At(j);
               saved.Restore(index);
              }
         m_actions.Delete(i);
         return true;
        }
      return false;
     }
  };

#endif
