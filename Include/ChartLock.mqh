#ifndef DTB_CHART_LOCK_MQH
#define DTB_CHART_LOCK_MQH

// Desactiva una propiedad booleana del gráfico y devuelve su valor original al liberar.
class CChartLock
  {
private:
   ENUM_CHART_PROPERTY_INTEGER m_property;
   bool              m_locked;
   long              m_previous;

public:
                     CChartLock(const ENUM_CHART_PROPERTY_INTEGER property):
                        m_property(property), m_locked(false), m_previous(0) {}

   void              Lock()
     {
      if(m_locked)
         return;
      m_previous = ChartGetInteger(0, m_property);
      ChartSetInteger(0, m_property, false);
      m_locked = true;
     }

   void              Release()
     {
      if(!m_locked)
         return;
      ChartSetInteger(0, m_property, m_previous);
      m_locked = false;
     }
  };

#endif
