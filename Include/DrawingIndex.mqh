#ifndef DTB_DRAWING_INDEX_MQH
#define DTB_DRAWING_INDEX_MQH

#include <Arrays\ArrayObj.mqh>
#include "Defines.mqh"

// Un dibujo de la herramienta: un trazo (varios OBJ_TREND) o un rectángulo.
// Guarda la geometría de sus objetos para el hit-testing sin consultar el gráfico.
class CDrawing : public CObject
  {
public:
   long              id;
   ENUM_DTB_KIND     kind;
   string            names[];
   datetime          time1[];
   datetime          time2[];
   double            price1[];
   double            price2[];
   color             lineColor;
   int               width;
   bool              extend;
   long              mask;
   datetime          minTime;
   datetime          maxTime;
   double            minPrice;
   double            maxPrice;

                     CDrawing(): id(0), kind(DTB_KIND_FREEHAND), lineColor(clrNONE), width(1), extend(false), mask(0),
                        minTime(0), maxTime(0), minPrice(0.0), maxPrice(0.0) {}

   virtual int       Compare(const CObject *node, const int mode = 0) const
     {
      const CDrawing *other = node;
      return id < other.id ? -1 : (id > other.id ? 1 : 0);
     }

   int               Count() const { return ArraySize(names); }

   void              AddName(const string name)
     {
      const int n = ArraySize(names);
      ArrayResize(names, n + 1, 16);
      names[n] = name;
     }

   // Lee del gráfico la geometría y el estilo de todos sus objetos.
   void              Refresh()
     {
      const int n = Count();
      ArrayResize(time1, n);
      ArrayResize(time2, n);
      ArrayResize(price1, n);
      ArrayResize(price2, n);
      for(int i = 0; i < n; i++)
        {
         time1[i] = (datetime)ObjectGetInteger(0, names[i], OBJPROP_TIME, 0);
         time2[i] = (datetime)ObjectGetInteger(0, names[i], OBJPROP_TIME, 1);
         price1[i] = ObjectGetDouble(0, names[i], OBJPROP_PRICE, 0);
         price2[i] = ObjectGetDouble(0, names[i], OBJPROP_PRICE, 1);
         const datetime lowTime = MathMin(time1[i], time2[i]);
         const datetime highTime = MathMax(time1[i], time2[i]);
         const double lowPrice = MathMin(price1[i], price2[i]);
         const double highPrice = MathMax(price1[i], price2[i]);
         minTime = i == 0 ? lowTime : MathMin(minTime, lowTime);
         maxTime = i == 0 ? highTime : MathMax(maxTime, highTime);
         minPrice = i == 0 ? lowPrice : MathMin(minPrice, lowPrice);
         maxPrice = i == 0 ? highPrice : MathMax(maxPrice, highPrice);
        }
      if(n == 0)
         return;
      lineColor = (color)ObjectGetInteger(0, names[0], OBJPROP_COLOR);
      width = (int)ObjectGetInteger(0, names[0], OBJPROP_WIDTH);
      extend = kind == DTB_KIND_RECT && ObjectGetInteger(0, names[0], OBJPROP_ZORDER) == DTB_ZORDER_EXTEND;
      // Máscara con el dibujo a la vista: si está oculto, la original va en OBJPROP_TEXT.
      mask = ObjectGetInteger(0, names[0], OBJPROP_TIMEFRAMES);
      const string text = ObjectGetString(0, names[0], OBJPROP_TEXT);
      if(mask == OBJ_NO_PERIODS && text != "")
         mask = StringToInteger(text);
     }

   bool              Exists() const { return Count() > 0 && ObjectFind(0, names[0]) >= 0; }

   void              DeleteObjects() const
     {
      for(int i = Count() - 1; i >= 0; i--)
         ObjectDelete(0, names[i]);
     }

   void              SetColor(const color value) const
     {
      for(int i = Count() - 1; i >= 0; i--)
         ObjectSetInteger(0, names[i], OBJPROP_COLOR, value);
     }
  };

// Índice en memoria de los dibujos, ordenado por id (orden de creación).
// Se reconstruye en OnInit para no recorrer todos los objetos del gráfico en cada acción.
class CDrawingIndex
  {
private:
   CArrayObj         m_items;
   long              m_nextId;

   static long       IdFromName(const string name, const string prefix)
     {
      if(StringFind(name, prefix) != 0)
         return -1;
      // StringToInteger se detiene en el '_' que separa el número de segmento.
      return StringToInteger(StringSubstr(name, StringLen(prefix)));
     }

   CDrawing         *FindOrCreate(const long id, const ENUM_DTB_KIND kind)
     {
      CDrawing *drawing = Find(id);
      if(drawing != NULL)
         return drawing;
      drawing = new CDrawing;
      drawing.id = id;
      drawing.kind = kind;
      m_items.Add(drawing);
      return drawing;
     }

public:
                     CDrawingIndex(): m_nextId(1) {}

   void              Rebuild()
     {
      m_items.Clear();
      long highest = 0;
      for(int i = ObjectsTotal(0, 0, -1) - 1; i >= 0; i--)
        {
         const string name = ObjectName(0, i, 0, -1);
         ENUM_DTB_KIND kind = DTB_KIND_FREEHAND;
         long id = IdFromName(name, DTB_FREEHAND_PREFIX);
         if(id < 0)
           {
            id = IdFromName(name, DTB_RECT_PREFIX);
            kind = DTB_KIND_RECT;
           }
         if(id <= 0)
            continue;
         FindOrCreate(id, kind).AddName(name);
         // Los trazos de la fase 1 no estaban ocultos en la lista de objetos.
         ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
         highest = MathMax(highest, id);
        }
      m_items.Sort();
      for(int i = m_items.Total() - 1; i >= 0; i--)
         At(i).Refresh();
      m_nextId = highest + 1;
     }

   long              NextId() { return m_nextId++; }
   int               Total() const { return m_items.Total(); }
   CDrawing         *At(const int index) const { return m_items.At(index); }

   CDrawing         *Find(const long id) const
     {
      for(int i = m_items.Total() - 1; i >= 0; i--)
        {
         CDrawing *drawing = m_items.At(i);
         if(drawing.id == id)
            return drawing;
        }
      return NULL;
     }

   // Registra un dibujo recién creado o restaurado, manteniendo el orden por id.
   CDrawing         *Register(const long id, const ENUM_DTB_KIND kind, const string &names[])
     {
      Remove(id);
      CDrawing *drawing = new CDrawing;
      drawing.id = id;
      drawing.kind = kind;
      for(int i = 0; i < ArraySize(names); i++)
         drawing.AddName(names[i]);
      drawing.Refresh();
      int position = m_items.Total();
      while(position > 0 && At(position - 1).id > id)
         position--;
      m_items.Insert(drawing, position);
      return drawing;
     }

   // Solo quita la entrada del índice; los objetos se borran aparte.
   void              Remove(const long id)
     {
      for(int i = m_items.Total() - 1; i >= 0; i--)
         if(At(i).id == id)
           {
            m_items.Delete(i);
            return;
           }
     }

   int               CountObjects() const
     {
      int total = 0;
      for(int i = m_items.Total() - 1; i >= 0; i--)
         total += At(i).Count();
      return total;
     }
  };

#endif
