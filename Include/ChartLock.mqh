#ifndef DTB_CHART_LOCK_MQH
#define DTB_CHART_LOCK_MQH

// Desactiva una propiedad booleana del gráfico mientras algún "titular" la retenga
// (bits DTB_LOCK_*), y devuelve su valor original cuando el último la libera.
class CChartLock
  {
private:
   ENUM_CHART_PROPERTY_INTEGER m_property;
   uint              m_holders;
   long              m_previous;

public:
                     CChartLock(const ENUM_CHART_PROPERTY_INTEGER property):
                        m_property(property), m_holders(0), m_previous(0) {}

   void              Lock(const uint holder)
     {
      if(m_holders == 0)
        {
         m_previous = ChartGetInteger(0, m_property);
         ChartSetInteger(0, m_property, false);
        }
      m_holders |= holder;
     }

   void              Release(const uint holder)
     {
      if((m_holders & holder) == 0)
         return;
      m_holders &= ~holder;
      if(m_holders == 0)
         ChartSetInteger(0, m_property, m_previous);
     }

   void              ReleaseAll()
     {
      if(m_holders == 0)
         return;
      m_holders = 0;
      ChartSetInteger(0, m_property, m_previous);
     }
  };

#endif
