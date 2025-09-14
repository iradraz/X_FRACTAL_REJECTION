//+------------------------------------------------------------------+
//|                                   X_Fractal_Dashboard_Simple.mq5 |
//|                                  Copyright 2025, Irad Raz        |
//|                                  https://www.mql5.com            |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Irad Raz"
#property link      "https://www.mql5.com"
#property version   "1.00"

#property indicator_separate_window
#property indicator_minimum 0
#property indicator_maximum 100
#property indicator_buffers 1
#property indicator_plots   1

//--- plot Dashboard
#property indicator_label1  "Dashboard"
#property indicator_type1   DRAW_NONE

//+------------------------------------------------------------------+
//| Global Variables                                                 |
//+------------------------------------------------------------------+
double DashboardBuffer[];
const string prefixName = "XFractalDash_";
int windowNumber = -1;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- indicator buffers mapping
   SetIndexBuffer(0, DashboardBuffer, INDICATOR_DATA);
   
   //--- set indicator short name
   IndicatorSetString(INDICATOR_SHORTNAME, "X-Fractal Dashboard");
   
   Print("X-Fractal Dashboard Indicator initialized successfully");
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   //--- Get window number for this indicator
   if(windowNumber < 0)
      windowNumber = ChartWindowFind(0, "X-Fractal Dashboard");
   
   //--- Update dashboard display
   UpdateDashboard();
   
   //--- Fill buffer
   if(rates_total > 0)
      DashboardBuffer[0] = 50;
   
   return(rates_total);
}

//+------------------------------------------------------------------+
//| Update dashboard display                                         |
//+------------------------------------------------------------------+
void UpdateDashboard()
{
   if(windowNumber < 0)
      return;
   
   // Clear old objects
   ObjectsDeleteAll(0, prefixName, windowNumber);
   
   CreateMainPanel();
   CreateLevelsPanel();
   CreateSearchPanel();
   CreateDebugPanel();
   
   ChartRedraw(0);
}

//+------------------------------------------------------------------+
//| Create main information panel                                   |
//+------------------------------------------------------------------+
void CreateMainPanel()
{
   double currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double atr = GlobalVariableGet("XFractal_CurrentATR");
   
   string text = "=== X-FRACTAL REJECTION DASHBOARD ===\n";
   text += "Symbol: " + _Symbol + "\n";
   text += "Price: " + DoubleToString(currentPrice, _Digits) + "\n";
   text += "ATR: " + DoubleToString(atr, _Digits) + "\n";
   text += "Time: " + TimeToString(TimeCurrent(), TIME_SECONDS);
   
   CreateLabel(prefixName + "Main", 10, 10, text, clrWhite, 9);
}

//+------------------------------------------------------------------+
//| Create levels panel                                             |
//+------------------------------------------------------------------+
void CreateLevelsPanel()
{
   double upperLevel = GlobalVariableGet("XFractal_NextUpperLevel");
   double lowerLevel = GlobalVariableGet("XFractal_NextLowerLevel");
   double distanceUpper = GlobalVariableGet("XFractal_DistanceToUpper");
   double distanceLower = GlobalVariableGet("XFractal_DistanceToLower");
   
   string text = "=== FRACTAL LEVELS ===\n\n";
   
   // Upper level
   text += "Upper Level: ";
   if(upperLevel > 0)
   {
      text += DoubleToString(upperLevel, _Digits);
      text += " (+" + DoubleToString(distanceUpper / _Point, 0) + " pips)";
   }
   else
   {
      text += "None";
   }
   
   text += "\n\n";
   
   // Lower level
   text += "Lower Level: ";
   if(lowerLevel > 0)
   {
      text += DoubleToString(lowerLevel, _Digits);
      text += " (-" + DoubleToString(distanceLower / _Point, 0) + " pips)";
   }
   else
   {
      text += "None";
   }
   
   CreateLabel(prefixName + "Levels", 10, 120, text, clrAqua, 9);
}

//+------------------------------------------------------------------+
//| Create search panel                                             |
//+------------------------------------------------------------------+
void CreateSearchPanel()
{
   bool searchActive = (bool)GlobalVariableGet("XFractal_SearchActive");
   int countdown = (int)GlobalVariableGet("XFractal_SearchCountdown");
   double entryPrice = GlobalVariableGet("XFractal_EntryPrice");
   double entryDirection = GlobalVariableGet("XFractal_EntryDirection");
   
   string text = "=== SEARCH PERIOD ===\n";
   text += "Status: " + (searchActive ? "ACTIVE" : "INACTIVE") + "\n";
   
   if(searchActive)
   {
      string direction = "None";
      if(entryDirection == 1.0) direction = "LONG";
      else if(entryDirection == 2.0) direction = "SHORT";
      
      text += "Direction: " + direction + "\n";
      text += "Countdown: " + IntegerToString(countdown) + " bars\n";
      text += "Entry Price: " + DoubleToString(entryPrice, _Digits) + "\n";
   }
   
   color textColor = searchActive ? clrYellow : clrWhite;
   CreateLabel(prefixName + "Search", 10, 220, text, textColor, 9);
}

//+------------------------------------------------------------------+
//| Create debug panel                                              |
//+------------------------------------------------------------------+
void CreateDebugPanel()
{
   int upperCount = (int)GlobalVariableGet("XFractal_ActiveUpperCount");
   int lowerCount = (int)GlobalVariableGet("XFractal_ActiveLowerCount");
   bool sessionActive = (bool)GlobalVariableGet("XFractal_SessionActive");
   
   string text = "=== DEBUG INFO ===\n";
   text += "Session: " + (sessionActive ? "ACTIVE" : "INACTIVE") + "\n";
   text += "Active Levels:\n";
   text += "Upper: " + IntegerToString(upperCount) + "\n";
   text += "Lower: " + IntegerToString(lowerCount) + "\n";
   
   CreateLabel(prefixName + "Debug", 250, 10, text, clrSilver, 8);
}

//+------------------------------------------------------------------+
//| Create text label                                               |
//+------------------------------------------------------------------+
void CreateLabel(string name, int x, int y, string text, color clr, int fontSize)
{
   if(ObjectCreate(0, name, OBJ_LABEL, windowNumber, 0, 0))
   {
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
      ObjectSetString(0, name, OBJPROP_FONT, "Courier New");
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   }
}

//+------------------------------------------------------------------+
//| Deinitialization function                                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, prefixName, windowNumber);
   Print("X-Fractal Dashboard Indicator deinitialized");
}
