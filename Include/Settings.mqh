#ifndef DTB_SETTINGS_MQH
#define DTB_SETTINGS_MQH

// Variables globales del terminal: unas por gráfico (DTB_<ChartID>_) y otras comunes (DTB_G_).
class CSettings
  {
private:
   string            m_chartPrefix;

   static double     Read(const string name, const double fallback)
     {
      return GlobalVariableCheck(name) ? GlobalVariableGet(name) : fallback;
     }

public:
   void              Init() { m_chartPrefix = StringFormat("DTB_%I64d_", ChartID()); }

   double            ChartGet(const string key, const double fallback) const { return Read(m_chartPrefix + key, fallback); }
   void              ChartSet(const string key, const double value) const { GlobalVariableSet(m_chartPrefix + key, value); }
   // El '_' final del prefijo evita borrar las de otro gráfico cuyo id empiece igual.
   void              ClearChart() const { GlobalVariablesDeleteAll(m_chartPrefix); }

   double            GlobalGet(const string key, const double fallback) const { return Read("DTB_G_" + key, fallback); }
   void              GlobalSet(const string key, const double value) const { GlobalVariableSet("DTB_G_" + key, value); }
  };

#endif
