//+------------------------------------------------------------------+
//|                                        X_Fractal_Rejection_EA.mq5 |
//|                                  Copyright 2025, Irad Raz        |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2025, Irad Raz"
#property link      "https://www.mql5.com"
#property version   "1.00"
#property description "X-Fractal Rejection Strategy EA - Professional Implementation"

//+------------------------------------------------------------------+
//| Includes and Global Defines                                      |
//+------------------------------------------------------------------+
#include <Trade/Trade.mqh>
#include <Trade/SymbolInfo.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/AccountInfo.mqh>

//+------------------------------------------------------------------+
//| Input Parameters                                                 |
//+------------------------------------------------------------------+
input group "=== Trading Session Settings ==="
input string   InpTradingSession = "08:00-21:00";     // Trading Session (Israel timezone)
input bool     InpUseSession = true;                  // Enable Session Filter

input group "=== Risk Management ==="
input double   InpRiskPercent = 2.0;                  // Risk Percentage per Trade
input double   InpATRMultiplierSL = 1.5;              // ATR Multiplier for Stop Loss
input double   InpTPMultiplier = 2.0;                 // Take Profit Multiplier (SL ratio)
input double   InpATRDistanceThreshold = 2.0;         // Max ATR Distance for Entry

input group "=== Strategy Parameters ==="
input int      InpSearchRejectionPeriod = 5;          // Search Rejection Period (candles)

input group "=== X-Fractal Indicator Settings ==="
input int      InpLeftSide = 9;                       // Left Side Bars
input int      InpLeftSideThreshold = 20;             // Left Side Threshold
input int      InpRightSide = 21;                     // Right Side Bars
input int      InpCountBars = 500;                    // Count Bars (also used as Active Fractal Bars)

input group "=== ATR Settings ==="
input int      InpATRPeriod = 14;                     // ATR Period
input ENUM_TIMEFRAMES InpATRTimeframe = PERIOD_CURRENT; // ATR Timeframe

input group "=== Visualization ==="
input bool     InpShowRejectionZones = true;          // Show Rejection Zones
input bool     InpShowTradeInfo = true;               // Show Trade Information
input color    InpRejectionZoneColor = clrYellow;     // Rejection Zone Color

input group "=== General Settings ==="
input int      InpMagicNumber = 123456;               // Magic Number
input string   InpTradeComment = "XFractal";          // Trade Comment

//+------------------------------------------------------------------+
//| Global Variables                                                 |
//+------------------------------------------------------------------+
CTrade         trade;
CSymbolInfo    symbolInfo;
CPositionInfo  positionInfo;
CAccountInfo   accountInfo;

int            fractalHandle;
int            atrHandle;
double         fractalUpperBuffer[];
double         fractalLowerBuffer[];
double         atrBuffer[];

struct FractalLevel
{
   double   price;
   datetime time;
   bool     isActive;
   bool     isTouched;
   datetime touchTime;
   int      touchBar;
   string   objectName;
   bool     searchPeriodExpired;     // New: Track if search period has expired
   datetime searchExpiryTime;       // New: When search period expires
   bool     tradeExecuted;          // New: Track if a trade was executed from this level
   datetime tradeTime;              // New: When the trade was executed
};

FractalLevel   upperLevels[];
FractalLevel   lowerLevels[];

datetime       sessionStartTime;
datetime       sessionEndTime;
bool           isSessionActive;

string         prefixName = "XFractal_";
int            totalBars;

// Dashboard variables
struct DashboardData
{
   double   nextUpperLevel;
   double   nextLowerLevel;
   double   distanceToUpper;
   double   distanceToLower;
   datetime upperExpiry;
   datetime lowerExpiry;
   bool     searchPeriodActive;
   int      searchCountdown;
   double   entryPrice;
   string   entryDirection;
   string   levelStatus;
   double   currentATR;
   string   sessionStatus;
};

DashboardData dashboardData;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("=== X-Fractal Rejection EA Initialization START ===");
   
   // Step 1: Basic checks
   Print("Step 1: Basic initialization");
   Print("Symbol: ", Symbol());
   Print("Period: ", Period());
   Print("Magic Number: ", InpMagicNumber);
   
   // Step 2: Check if we're in Strategy Tester
   bool isTester = MQLInfoInteger(MQL_TESTER);
   Print("Step 2: Environment - ", isTester ? "Strategy Tester" : "Live Trading");
   
   // Step 3: Initialize trading objects (most basic)
   Print("Step 3: Initializing trading objects...");
   trade.SetExpertMagicNumber(InpMagicNumber);
   Print("Step 3.1: Magic number set");
   
   trade.SetDeviationInPoints(10);
   Print("Step 3.2: Deviation set");
   
   // Step 4: Initialize symbol info
   Print("Step 4: Initializing symbol info...");
   if(!symbolInfo.Name(Symbol()))
   {
      Print("ERROR: Step 4 failed - Cannot initialize symbol info");
      return INIT_FAILED;
   }
   Print("Step 4: Symbol info initialized successfully");
   
   // Step 5: Try to initialize the simplified indicator
   Print("Step 5: Attempting to load simplified X-Fractal indicator...");
   Print("Parameters: LeftSide=", InpLeftSide, ", Threshold=", InpLeftSideThreshold, ", RightSide=", InpRightSide, ", CountBars=", InpCountBars);
   
   // Try the new simplified indicator first
   Print("Step 5.1: Trying x-fractal-v4-simplified...");
   fractalHandle = iCustom(Symbol(), PERIOD_CURRENT, "fractal\\x-fractal-v4-simplified", 
                          InpLeftSide, InpLeftSideThreshold, InpRightSide, InpCountBars);
   
   if(fractalHandle == INVALID_HANDLE)
   {
      int error = GetLastError();
      Print("ERROR: Step 5.1 failed - Error: ", error);
      
      // Try direct path
      Print("Step 5.2: Trying direct path to simplified indicator...");
      fractalHandle = iCustom(Symbol(), PERIOD_CURRENT, "x-fractal-v4-simplified", 
                             InpLeftSide, InpLeftSideThreshold, InpRightSide, InpCountBars);
      
      if(fractalHandle == INVALID_HANDLE)
      {
         error = GetLastError();
         Print("ERROR: Step 5.2 failed - Error: ", error);
         
         // Fallback to built-in Fractals indicator
         Print("Step 5.3: Falling back to built-in Fractals indicator...");
         fractalHandle = iFractals(Symbol(), PERIOD_CURRENT);
         
         if(fractalHandle == INVALID_HANDLE)
         {
            error = GetLastError();
            Print("ERROR: Step 5.3 failed - Error: ", error);
            Print("CRITICAL: Cannot initialize any fractal indicator");
            return INIT_FAILED;
         }
         else
         {
            Print("Step 5.3: SUCCESS - Using built-in Fractals indicator");
            Print("NOTE: Using simplified fractal detection without threshold logic");
         }
      }
      else
      {
         Print("Step 5.2: SUCCESS - Simplified indicator loaded from direct path");
      }
   }
   else
   {
      Print("Step 5.1: SUCCESS - Simplified indicator loaded from subfolder");
   }
   
   Print("Step 5: Indicator handle = ", fractalHandle);
   
   // Step 6: Initialize ATR (simple)
   Print("Step 6: Initializing ATR...");
   atrHandle = iATR(Symbol(), PERIOD_CURRENT, 14);
   if(atrHandle == INVALID_HANDLE)
   {
      Print("ERROR: Step 6 failed - Cannot initialize ATR");
      return INIT_FAILED;
   }
   Print("Step 6: ATR initialized successfully, handle = ", atrHandle);
   
   // Step 7: Set up arrays
   Print("Step 7: Setting up arrays...");
   ArraySetAsSeries(fractalUpperBuffer, true);
   ArraySetAsSeries(fractalLowerBuffer, true);
   ArraySetAsSeries(atrBuffer, true);
   Print("Step 7: Arrays configured");
   
   // Step 8: Initialize fractal level arrays
   Print("Step 8: Initializing fractal level arrays...");
   ArrayResize(upperLevels, 50); // Smaller size for testing
   ArrayResize(lowerLevels, 50);
   Print("Step 8: Fractal level arrays initialized");
   
   Print("=== X-Fractal Rejection EA Initialization COMPLETED SUCCESSFULLY ===");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   Print("=== X-Fractal Rejection EA Deinitialization ===");
   
   // Release indicator handles
   if(fractalHandle != INVALID_HANDLE)
      IndicatorRelease(fractalHandle);
   if(atrHandle != INVALID_HANDLE)
      IndicatorRelease(atrHandle);
   
   // Clean up objects
   if(reason == REASON_REMOVE || reason == REASON_CHARTCLOSE)
   {
      ObjectsDeleteAll(0, prefixName);
   }
   
   Print("EA deinitialized. Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // Check if we have enough bars
   if(Bars(Symbol(), PERIOD_CURRENT) < 100)
      return;
   
   // Update session status
   UpdateSessionStatus();
   
   // Update fractal levels
   UpdateFractalLevels();
   
   // Update search period status for all levels
   UpdateSearchPeriodStatus();
   
   // Check for rejection signals
   CheckRejectionSignals();
   
   // Update dashboard data
   UpdateDashboardData();
   
   // Send data to dashboard indicator
   SendDataToDashboard();
   
   // Update visualization (fractal lines only)
   UpdateVisualization();
}

//+------------------------------------------------------------------+
//| Parse trading session string                                     |
//+------------------------------------------------------------------+
bool ParseTradingSession()
{
   if(!InpUseSession)
      return true;
      
   string parts[];
   if(StringSplit(InpTradingSession, '-', parts) != 2)
      return false;
   
   string startParts[], endParts[];
   if(StringSplit(parts[0], ':', startParts) != 2 || 
      StringSplit(parts[1], ':', endParts) != 2)
      return false;
   
   int startHour = (int)StringToInteger(startParts[0]);
   int startMinute = (int)StringToInteger(startParts[1]);
   int endHour = (int)StringToInteger(endParts[0]);
   int endMinute = (int)StringToInteger(endParts[1]);
   
   if(startHour < 0 || startHour > 23 || endHour < 0 || endHour > 23 ||
      startMinute < 0 || startMinute > 59 || endMinute < 0 || endMinute > 59)
      return false;
   
   return true;
}

//+------------------------------------------------------------------+
//| Update session status                                            |
//+------------------------------------------------------------------+
void UpdateSessionStatus()
{
   if(!InpUseSession)
   {
      isSessionActive = true;
      return;
   }
   
   datetime currentTime = TimeCurrent();
   MqlDateTime timeStruct;
   TimeToStruct(currentTime, timeStruct);
   
   string parts[];
   StringSplit(InpTradingSession, '-', parts);
   
   string startParts[], endParts[];
   StringSplit(parts[0], ':', startParts);
   StringSplit(parts[1], ':', endParts);
   
   int startHour = (int)StringToInteger(startParts[0]);
   int startMinute = (int)StringToInteger(startParts[1]);
   int endHour = (int)StringToInteger(endParts[0]);
   int endMinute = (int)StringToInteger(endParts[1]);
   
   int currentMinutes = timeStruct.hour * 60 + timeStruct.min;
   int startMinutes = startHour * 60 + startMinute;
   int endMinutes = endHour * 60 + endMinute;
   
   if(startMinutes <= endMinutes)
   {
      isSessionActive = (currentMinutes >= startMinutes && currentMinutes <= endMinutes);
   }
   else
   {
      isSessionActive = (currentMinutes >= startMinutes || currentMinutes <= endMinutes);
   }
}

//+------------------------------------------------------------------+
//| Update fractal levels                                            |
//+------------------------------------------------------------------+
void UpdateFractalLevels()
{
   int bars = Bars(Symbol(), PERIOD_CURRENT);
   if(bars == totalBars)
      return;
   
   totalBars = bars;
   
   // Copy fractal data from X-Fractal-v4 indicator
   // Buffer 0: Up Fractals, Buffer 1: Down Fractals
   // Buffer 2: Upper Touch Level, Buffer 3: Lower Touch Level
   if(CopyBuffer(fractalHandle, 0, 0, InpCountBars, fractalUpperBuffer) <= 0 ||
      CopyBuffer(fractalHandle, 1, 0, InpCountBars, fractalLowerBuffer) <= 0)
   {
      Print("ERROR: Failed to copy fractal buffers from X-Fractal-v4 indicator");
      return;
   }
   
   datetime timeArray[];
   if(CopyTime(Symbol(), PERIOD_CURRENT, 0, InpCountBars, timeArray) <= 0)
   {
      Print("ERROR: Failed to copy time array");
      return;
   }
   ArraySetAsSeries(timeArray, true);
   
   // Update upper fractal levels
   for(int i = 0; i < InpCountBars && i < ArraySize(fractalUpperBuffer); i++)
   {
      if(fractalUpperBuffer[i] > 0 && fractalUpperBuffer[i] != EMPTY_VALUE)
      {
         bool found = false;
         for(int j = 0; j < ArraySize(upperLevels); j++)
         {
            if(MathAbs(upperLevels[j].price - fractalUpperBuffer[i]) < Point() * 2 &&
               upperLevels[j].time == timeArray[i])
            {
               found = true;
               break;
            }
         }
         
         if(!found)
         {
            AddFractalLevel(upperLevels, fractalUpperBuffer[i], timeArray[i], true);
         }
      }
   }
   
   // Update lower fractal levels
   for(int i = 0; i < InpCountBars && i < ArraySize(fractalLowerBuffer); i++)
   {
      if(fractalLowerBuffer[i] > 0 && fractalLowerBuffer[i] != EMPTY_VALUE)
      {
         bool found = false;
         for(int j = 0; j < ArraySize(lowerLevels); j++)
         {
            if(MathAbs(lowerLevels[j].price - fractalLowerBuffer[i]) < Point() * 2 &&
               lowerLevels[j].time == timeArray[i])
            {
               found = true;
               break;
            }
         }
         
         if(!found)
         {
            AddFractalLevel(lowerLevels, fractalLowerBuffer[i], timeArray[i], false);
         }
      }
   }
   
   // Check for line touches and update endpoints
   UpdateFractalLinesTouches();
   
   // Clean old levels
   CleanOldFractalLevels();
}

//+------------------------------------------------------------------+
//| Add fractal level                                                |
//+------------------------------------------------------------------+
void AddFractalLevel(FractalLevel &levels[], double price, datetime time, bool isUpper)
{
   // Find empty slot or oldest level
   int index = -1;
   datetime oldestTime = TimeCurrent();
   
   for(int i = 0; i < ArraySize(levels); i++)
   {
      if(!levels[i].isActive)
      {
         index = i;
         break;
      }
      if(levels[i].time < oldestTime)
      {
         oldestTime = levels[i].time;
         index = i;
      }
   }
   
   if(index >= 0)
   {
      // Remove old object if exists
      if(levels[index].objectName != "")
         ObjectDelete(0, levels[index].objectName);
      
      // Add new level
      levels[index].price = price;
      levels[index].time = time;
      levels[index].isActive = true;
      levels[index].isTouched = false;
      levels[index].touchTime = 0;
      levels[index].touchBar = 0;
      levels[index].objectName = prefixName + (isUpper ? "Upper_" : "Lower_") + TimeToString(time, TIME_DATE|TIME_SECONDS);
      levels[index].searchPeriodExpired = false;
      levels[index].searchExpiryTime = 0;
      levels[index].tradeExecuted = false;
      levels[index].tradeTime = 0;
      
      // Create visual line
      CreateFractalLine(levels[index]);
   }
}

//+------------------------------------------------------------------+
//| Create fractal line                                              |
//+------------------------------------------------------------------+
void CreateFractalLine(const FractalLevel &level)
{
   if(ObjectFind(0, level.objectName) >= 0)
      ObjectDelete(0, level.objectName);
   
   datetime endTime;
   bool useRay;
   color lineColor;
   string tooltip;
   
   if(level.isTouched)
   {
      // Line stops at touch point
      endTime = level.touchTime;
      useRay = false;
      lineColor = clrOrange;
      tooltip = "Fractal Level Touched: " + DoubleToString(level.price, Digits());
   }
   else
   {
      // Line extends into future until touched
      endTime = TimeCurrent() + PeriodSeconds() * 50;
      useRay = true;
      lineColor = clrDodgerBlue;
      tooltip = "Active Fractal Level: " + DoubleToString(level.price, Digits());
   }
   
   if(ObjectCreate(0, level.objectName, OBJ_TREND, 0, level.time, level.price, endTime, level.price))
   {
      ObjectSetInteger(0, level.objectName, OBJPROP_COLOR, lineColor);
      ObjectSetInteger(0, level.objectName, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, level.objectName, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, level.objectName, OBJPROP_RAY_RIGHT, useRay);
      ObjectSetInteger(0, level.objectName, OBJPROP_BACK, false);
      ObjectSetInteger(0, level.objectName, OBJPROP_SELECTABLE, false);
      ObjectSetString(0, level.objectName, OBJPROP_TOOLTIP, tooltip);
   }
}

//+------------------------------------------------------------------+
//| Update fractal line touches                                      |
//+------------------------------------------------------------------+
void UpdateFractalLinesTouches()
{
   // Get current price data for touch detection
   double high[], low[], close[];
   datetime time[];
   int bars = 50; // Check recent bars for touches
   
   if(CopyHigh(Symbol(), PERIOD_CURRENT, 0, bars, high) <= 0 ||
      CopyLow(Symbol(), PERIOD_CURRENT, 0, bars, low) <= 0 ||
      CopyClose(Symbol(), PERIOD_CURRENT, 0, bars, close) <= 0 ||
      CopyTime(Symbol(), PERIOD_CURRENT, 0, bars, time) <= 0)
      return;
   
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   ArraySetAsSeries(time, true);
   
   // Check upper levels for touches
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(!upperLevels[i].isActive || upperLevels[i].isTouched)
         continue;
         
      double levelPrice = upperLevels[i].price;
      
      // Check each bar for touch
      for(int bar = 0; bar < bars; bar++)
      {
         // Skip bars before the fractal formation
         if(time[bar] <= upperLevels[i].time)
            continue;
            
         // Check if price touched the level
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            // Mark as touched and update line endpoint
            upperLevels[i].isTouched = true;
            upperLevels[i].touchTime = time[bar];
            upperLevels[i].touchBar = bar;
            
            // Update the line to stop at touch point
            UpdateLineEndpoint(upperLevels[i], time[bar]);
            break;
         }
      }
   }
   
   // Check lower levels for touches
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(!lowerLevels[i].isActive || lowerLevels[i].isTouched)
         continue;
         
      double levelPrice = lowerLevels[i].price;
      
      // Check each bar for touch
      for(int bar = 0; bar < bars; bar++)
      {
         // Skip bars before the fractal formation
         if(time[bar] <= lowerLevels[i].time)
            continue;
            
         // Check if price touched the level
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            // Mark as touched and update line endpoint
            lowerLevels[i].isTouched = true;
            lowerLevels[i].touchTime = time[bar];
            lowerLevels[i].touchBar = bar;
            
            // Update the line to stop at touch point
            UpdateLineEndpoint(lowerLevels[i], time[bar]);
            break;
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Update line endpoint when touched                                |
//+------------------------------------------------------------------+
void UpdateLineEndpoint(const FractalLevel &level, datetime touchTime)
{
   if(level.objectName == "")
      return;
      
   // Delete the old line with ray
   if(ObjectFind(0, level.objectName) >= 0)
      ObjectDelete(0, level.objectName);
   
   // Create new line that stops at touch point
   if(ObjectCreate(0, level.objectName, OBJ_TREND, 0, level.time, level.price, touchTime, level.price))
   {
      ObjectSetInteger(0, level.objectName, OBJPROP_COLOR, level.isTouched ? clrOrange : clrDodgerBlue);
      ObjectSetInteger(0, level.objectName, OBJPROP_STYLE, STYLE_SOLID);
      ObjectSetInteger(0, level.objectName, OBJPROP_WIDTH, 2);
      ObjectSetInteger(0, level.objectName, OBJPROP_RAY_RIGHT, false); // No ray extension
      ObjectSetInteger(0, level.objectName, OBJPROP_BACK, false);
      ObjectSetInteger(0, level.objectName, OBJPROP_SELECTABLE, false);
      ObjectSetString(0, level.objectName, OBJPROP_TOOLTIP, "Fractal Level Touched: " + DoubleToString(level.price, Digits()));
   }
}

//+------------------------------------------------------------------+
//| Clean old fractal levels                                         |
//+------------------------------------------------------------------+
void CleanOldFractalLevels()
{
   datetime cutoffTime = TimeCurrent() - PeriodSeconds() * InpCountBars;
   
   // Clean upper levels
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(upperLevels[i].isActive && upperLevels[i].time < cutoffTime)
      {
         if(upperLevels[i].objectName != "")
            ObjectDelete(0, upperLevels[i].objectName);
         upperLevels[i].isActive = false;
      }
   }
   
   // Clean lower levels
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(lowerLevels[i].isActive && lowerLevels[i].time < cutoffTime)
      {
         if(lowerLevels[i].objectName != "")
            ObjectDelete(0, lowerLevels[i].objectName);
         lowerLevels[i].isActive = false;
      }
   }
}

//+------------------------------------------------------------------+
//| Update search period status for all levels                      |
//+------------------------------------------------------------------+
void UpdateSearchPeriodStatus()
{
   // Get current time data for bars
   datetime timeArray[];
   int bars = InpSearchRejectionPeriod + 50;
   if(CopyTime(Symbol(), PERIOD_CURRENT, 0, bars, timeArray) <= 0)
      return;
   ArraySetAsSeries(timeArray, true);
   
   // Get price data for touch detection
   double high[], low[];
   if(CopyHigh(Symbol(), PERIOD_CURRENT, 0, bars, high) <= 0 ||
      CopyLow(Symbol(), PERIOD_CURRENT, 0, bars, low) <= 0)
      return;
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   
   // Check upper levels
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(!upperLevels[i].isActive || upperLevels[i].searchPeriodExpired)
         continue;
         
      double levelPrice = upperLevels[i].price;
      
      // Find the most recent touch
      bool touchFound = false;
      int touchBar = -1;
      
      for(int bar = 1; bar < bars; bar++)
      {
         // Skip bars before the fractal formation
         if(timeArray[bar] <= upperLevels[i].time)
            break;
            
         // Check if price touched the level
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            touchFound = true;
            touchBar = bar;
            break; // Get the most recent touch
         }
      }
      
      if(touchFound)
      {
         // Check if search period has expired
         int barsPassedSinceTouch = touchBar;
         if(barsPassedSinceTouch > InpSearchRejectionPeriod)
         {
            // Search period has expired
            upperLevels[i].searchPeriodExpired = true;
            upperLevels[i].searchExpiryTime = timeArray[touchBar - InpSearchRejectionPeriod];
            
            // Update line color to indicate expired
            if(upperLevels[i].objectName != "")
            {
               ObjectSetInteger(0, upperLevels[i].objectName, OBJPROP_COLOR, clrGray);
               ObjectSetString(0, upperLevels[i].objectName, OBJPROP_TOOLTIP, 
                              "Expired Fractal Level: " + DoubleToString(levelPrice, Digits()));
            }
         }
      }
   }
   
   // Check lower levels
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(!lowerLevels[i].isActive || lowerLevels[i].searchPeriodExpired)
         continue;
         
      double levelPrice = lowerLevels[i].price;
      
      // Find the most recent touch
      bool touchFound = false;
      int touchBar = -1;
      
      for(int bar = 1; bar < bars; bar++)
      {
         // Skip bars before the fractal formation
         if(timeArray[bar] <= lowerLevels[i].time)
            break;
            
         // Check if price touched the level
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            touchFound = true;
            touchBar = bar;
            break; // Get the most recent touch
         }
      }
      
      if(touchFound)
      {
         // Check if search period has expired
         int barsPassedSinceTouch = touchBar;
         if(barsPassedSinceTouch > InpSearchRejectionPeriod)
         {
            // Search period has expired
            lowerLevels[i].searchPeriodExpired = true;
            lowerLevels[i].searchExpiryTime = timeArray[touchBar - InpSearchRejectionPeriod];
            
            // Update line color to indicate expired
            if(lowerLevels[i].objectName != "")
            {
               ObjectSetInteger(0, lowerLevels[i].objectName, OBJPROP_COLOR, clrGray);
               ObjectSetString(0, lowerLevels[i].objectName, OBJPROP_TOOLTIP, 
                              "Expired Fractal Level: " + DoubleToString(levelPrice, Digits()));
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Check for rejection signals                                      |
//+------------------------------------------------------------------+
void CheckRejectionSignals()
{
   if(!isSessionActive)
      return;
   
   // Get current price data
   double open[], high[], low[], close[];
   if(CopyOpen(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, open) <= 0 ||
      CopyHigh(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, high) <= 0 ||
      CopyLow(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, low) <= 0 ||
      CopyClose(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, close) <= 0)
      return;
   
   ArraySetAsSeries(open, true);
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   
   // Get ATR value
   if(CopyBuffer(atrHandle, 0, 0, 1, atrBuffer) <= 0)
      return;
   
   double atrValue = atrBuffer[0];
   
   // Check for long signals (rejection from lower levels)
   CheckLongSignals(open, high, low, close, atrValue);
   
   // Check for short signals (rejection from upper levels)
   CheckShortSignals(open, high, low, close, atrValue);
}

//+------------------------------------------------------------------+
//| Check long signals                                               |
//+------------------------------------------------------------------+
void CheckLongSignals(const double &open[], const double &high[], const double &low[], const double &close[], double atrValue)
{
   // Check if we already have a long position
   if(HasPosition(POSITION_TYPE_BUY))
      return;
   
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(!lowerLevels[i].isActive || lowerLevels[i].searchPeriodExpired || lowerLevels[i].tradeExecuted)
         continue;
      
      double levelPrice = lowerLevels[i].price;
      bool touchFound = false;
      int touchBar = -1;
      
      // Check for touch in recent bars
      for(int bar = 1; bar <= InpSearchRejectionPeriod; bar++)
      {
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            touchFound = true;
            touchBar = bar;
            break;
         }
      }
      
      if(!touchFound)
         continue;
      
      // Check for rejection (close above level) within InpSearchRejectionPeriod periods after touch
      bool rejectionFound = false;
      double lowestPoint = levelPrice;
      
      // Only check bars from touch up to InpSearchRejectionPeriod periods after touch
      int maxRejectionBar = MathMax(1, touchBar - InpSearchRejectionPeriod);
      
      for(int bar = touchBar; bar >= maxRejectionBar; bar--)
      {
         lowestPoint = MathMin(lowestPoint, low[bar]);
         
         if(close[bar] > levelPrice)
         {
            rejectionFound = true;
            break;
         }
      }
      
      if(!rejectionFound)
         continue;
      
      // Check ATR distance threshold
      double distanceFromLevel = close[0] - lowestPoint;
      if(distanceFromLevel > atrValue * InpATRDistanceThreshold)
         continue;
      
      // Calculate stop loss and take profit
      double stopLoss = lowestPoint - (atrValue * InpATRMultiplierSL);
      double slDistance = close[0] - stopLoss;
      double takeProfit = close[0] + (slDistance * InpTPMultiplier);
      
      // Validate levels
      if(!ValidateTradeLevels(true, close[0], stopLoss, takeProfit))
         continue;
      
      // Calculate position size
      double lotSize = CalculatePositionSize(slDistance);
      if(lotSize <= 0)
         continue;
      
      // Execute long trade
      ExecuteTrade(ORDER_TYPE_BUY, lotSize, stopLoss, takeProfit, 
                  "Long rejection from level " + DoubleToString(levelPrice, Digits()));
      
      // Mark level as used for trading
      lowerLevels[i].tradeExecuted = true;
      lowerLevels[i].tradeTime = TimeCurrent();
      lowerLevels[i].isTouched = true;
      lowerLevels[i].touchTime = TimeCurrent();
      
      break; // Only one trade per tick
   }
}

//+------------------------------------------------------------------+
//| Check short signals                                              |
//+------------------------------------------------------------------+
void CheckShortSignals(const double &open[], const double &high[], const double &low[], const double &close[], double atrValue)
{
   // Check if we already have a short position
   if(HasPosition(POSITION_TYPE_SELL))
      return;
   
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(!upperLevels[i].isActive || upperLevels[i].searchPeriodExpired || upperLevels[i].tradeExecuted)
         continue;
      
      double levelPrice = upperLevels[i].price;
      bool touchFound = false;
      int touchBar = -1;
      
      // Check for touch in recent bars
      for(int bar = 1; bar <= InpSearchRejectionPeriod; bar++)
      {
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            touchFound = true;
            touchBar = bar;
            break;
         }
      }
      
      if(!touchFound)
         continue;
      
      // Check for rejection (close below level) within InpSearchRejectionPeriod periods after touch
      bool rejectionFound = false;
      double highestPoint = levelPrice;
      
      // Only check bars from touch up to InpSearchRejectionPeriod periods after touch
      int maxRejectionBar = MathMax(1, touchBar - InpSearchRejectionPeriod);
      
      for(int bar = touchBar; bar >= maxRejectionBar; bar--)
      {
         highestPoint = MathMax(highestPoint, high[bar]);
         
         if(close[bar] < levelPrice)
         {
            rejectionFound = true;
            break;
         }
      }
      
      if(!rejectionFound)
         continue;
      
      // Check ATR distance threshold
      double distanceFromLevel = highestPoint - close[0];
      if(distanceFromLevel > atrValue * InpATRDistanceThreshold)
         continue;
      
      // Calculate stop loss and take profit
      double stopLoss = highestPoint + (atrValue * InpATRMultiplierSL);
      double slDistance = stopLoss - close[0];
      double takeProfit = close[0] - (slDistance * InpTPMultiplier);
      
      // Validate levels
      if(!ValidateTradeLevels(false, close[0], stopLoss, takeProfit))
         continue;
      
      // Calculate position size
      double lotSize = CalculatePositionSize(slDistance);
      if(lotSize <= 0)
         continue;
      
      // Execute short trade
      ExecuteTrade(ORDER_TYPE_SELL, lotSize, stopLoss, takeProfit, 
                  "Short rejection from level " + DoubleToString(levelPrice, Digits()));
      
      // Mark level as used for trading
      upperLevels[i].tradeExecuted = true;
      upperLevels[i].tradeTime = TimeCurrent();
      upperLevels[i].isTouched = true;
      upperLevels[i].touchTime = TimeCurrent();
      
      break; // Only one trade per tick
   }
}

//+------------------------------------------------------------------+
//| Update dashboard data                                            |
//+------------------------------------------------------------------+
void UpdateDashboardData()
{
   double currentPrice = SymbolInfoDouble(Symbol(), SYMBOL_BID);
   
   // Initialize dashboard data with default values
   dashboardData.nextUpperLevel = 0;
   dashboardData.nextLowerLevel = 0;
   dashboardData.distanceToUpper = 0;
   dashboardData.distanceToLower = 0;
   dashboardData.upperExpiry = 0;
   dashboardData.lowerExpiry = 0;
   dashboardData.searchPeriodActive = false;
   dashboardData.searchCountdown = 0;
   dashboardData.entryPrice = 0;
   dashboardData.entryDirection = "None";
   dashboardData.levelStatus = "Waiting for signals";
   dashboardData.currentATR = 0;
   dashboardData.sessionStatus = isSessionActive ? "ACTIVE" : "INACTIVE";
   
   // Get ATR value
   if(CopyBuffer(atrHandle, 0, 0, 1, atrBuffer) > 0)
      dashboardData.currentATR = atrBuffer[0];
   
   // Count active levels for debugging
   int activeUpperCount = 0;
   int activeLowerCount = 0;
   
   // Find nearest active levels
   double nearestUpper = 999999;
   double nearestLower = 0;
   datetime nearestUpperExpiry = 0;
   datetime nearestLowerExpiry = 0;
   
   // Check upper levels
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(upperLevels[i].isActive && !upperLevels[i].searchPeriodExpired && !upperLevels[i].tradeExecuted)
      {
         activeUpperCount++;
         if(upperLevels[i].price > currentPrice && upperLevels[i].price < nearestUpper)
         {
            nearestUpper = upperLevels[i].price;
            nearestUpperExpiry = upperLevels[i].time + PeriodSeconds() * InpCountBars;
         }
      }
   }
   
   // Check lower levels
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(lowerLevels[i].isActive && !lowerLevels[i].searchPeriodExpired && !lowerLevels[i].tradeExecuted)
      {
         activeLowerCount++;
         if(lowerLevels[i].price < currentPrice && lowerLevels[i].price > nearestLower)
         {
            nearestLower = lowerLevels[i].price;
            nearestLowerExpiry = lowerLevels[i].time + PeriodSeconds() * InpCountBars;
         }
      }
   }
   
   // Update dashboard values
   if(nearestUpper < 999999)
   {
      dashboardData.nextUpperLevel = nearestUpper;
      dashboardData.distanceToUpper = nearestUpper - currentPrice;
      dashboardData.upperExpiry = nearestUpperExpiry;
   }
   
   if(nearestLower > 0)
   {
      dashboardData.nextLowerLevel = nearestLower;
      dashboardData.distanceToLower = currentPrice - nearestLower;
      dashboardData.lowerExpiry = nearestLowerExpiry;
   }
   
   // Add debug info to level status
   dashboardData.levelStatus = "Upper Levels: " + IntegerToString(activeUpperCount) + 
                              " | Lower Levels: " + IntegerToString(activeLowerCount);
   
   // Check for active search periods and potential entries
   CheckSearchPeriodStatus();
}

//+------------------------------------------------------------------+
//| Send data to dashboard indicator via global variables           |
//+------------------------------------------------------------------+
void SendDataToDashboard()
{
   // Send numeric data
   GlobalVariableSet("XFractal_NextUpperLevel", dashboardData.nextUpperLevel);
   GlobalVariableSet("XFractal_NextLowerLevel", dashboardData.nextLowerLevel);
   GlobalVariableSet("XFractal_DistanceToUpper", dashboardData.distanceToUpper);
   GlobalVariableSet("XFractal_DistanceToLower", dashboardData.distanceToLower);
   GlobalVariableSet("XFractal_UpperExpiry", (double)dashboardData.upperExpiry);
   GlobalVariableSet("XFractal_LowerExpiry", (double)dashboardData.lowerExpiry);
   GlobalVariableSet("XFractal_SearchActive", dashboardData.searchPeriodActive ? 1.0 : 0.0);
   GlobalVariableSet("XFractal_SearchCountdown", (double)dashboardData.searchCountdown);
   GlobalVariableSet("XFractal_EntryPrice", dashboardData.entryPrice);
   GlobalVariableSet("XFractal_CurrentATR", dashboardData.currentATR);
   GlobalVariableSet("XFractal_ActiveUpperCount", (double)GetActiveUpperCount());
   GlobalVariableSet("XFractal_ActiveLowerCount", (double)GetActiveLowerCount());
   
   // Send string data as numeric codes
   if(dashboardData.entryDirection == "LONG")
      GlobalVariableSet("XFractal_EntryDirection", 1.0);
   else if(dashboardData.entryDirection == "SHORT")
      GlobalVariableSet("XFractal_EntryDirection", 2.0);
   else
      GlobalVariableSet("XFractal_EntryDirection", 0.0);
   
   GlobalVariableSet("XFractal_SessionActive", isSessionActive ? 1.0 : 0.0);
   
   // Send level status as numeric code
   if(StringFind(dashboardData.levelStatus, "Searching") >= 0)
      GlobalVariableSet("XFractal_LevelStatus", 1.0);
   else if(StringFind(dashboardData.levelStatus, "Ready") >= 0)
      GlobalVariableSet("XFractal_LevelStatus", 2.0);
   else if(StringFind(dashboardData.levelStatus, "Levels") >= 0)
      GlobalVariableSet("XFractal_LevelStatus", 3.0);
   else
      GlobalVariableSet("XFractal_LevelStatus", 0.0);
}

//+------------------------------------------------------------------+
//| Get count of active upper levels                                |
//+------------------------------------------------------------------+
int GetActiveUpperCount()
{
   int count = 0;
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(upperLevels[i].isActive && !upperLevels[i].searchPeriodExpired && !upperLevels[i].tradeExecuted)
         count++;
   }
   return count;
}

//+------------------------------------------------------------------+
//| Get count of active lower levels                                |
//+------------------------------------------------------------------+
int GetActiveLowerCount()
{
   int count = 0;
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(lowerLevels[i].isActive && !lowerLevels[i].searchPeriodExpired && !lowerLevels[i].tradeExecuted)
         count++;
   }
   return count;
}

//+------------------------------------------------------------------+
//| Check search period status                                       |
//+------------------------------------------------------------------+
void CheckSearchPeriodStatus()
{
   if(!isSessionActive)
      return;
   
   // Get current price data
   double open[], high[], low[], close[];
   if(CopyOpen(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, open) <= 0 ||
      CopyHigh(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, high) <= 0 ||
      CopyLow(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, low) <= 0 ||
      CopyClose(Symbol(), PERIOD_CURRENT, 0, InpSearchRejectionPeriod + 10, close) <= 0)
      return;
   
   ArraySetAsSeries(open, true);
   ArraySetAsSeries(high, true);
   ArraySetAsSeries(low, true);
   ArraySetAsSeries(close, true);
   
   // Check lower levels for active search periods
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(!lowerLevels[i].isActive || lowerLevels[i].searchPeriodExpired || lowerLevels[i].tradeExecuted || HasPosition(POSITION_TYPE_BUY))
         continue;
      
      double levelPrice = lowerLevels[i].price;
      bool touchFound = false;
      int touchBar = -1;
      
      // Check for touch in recent bars
      for(int bar = 1; bar <= InpSearchRejectionPeriod; bar++)
      {
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            touchFound = true;
            touchBar = bar;
            break;
         }
      }
      
      if(touchFound)
      {
         dashboardData.searchPeriodActive = true;
         dashboardData.searchCountdown = InpSearchRejectionPeriod - touchBar + 1;
         dashboardData.levelStatus = "Touch Found - Searching Rejection";
         dashboardData.entryDirection = "LONG";
         
         // Calculate potential entry price
         double lowestPoint = levelPrice;
         for(int bar = touchBar; bar >= 1; bar--)
         {
            lowestPoint = MathMin(lowestPoint, low[bar]);
         }
         
         dashboardData.entryPrice = close[0]; // Current price would be entry
         
         // Check if rejection already found
         bool rejectionFound = false;
         int maxRejectionBar = MathMax(1, touchBar - InpSearchRejectionPeriod);
         
         for(int bar = touchBar; bar >= maxRejectionBar; bar--)
         {
            if(close[bar] > levelPrice)
            {
               rejectionFound = true;
               dashboardData.levelStatus = "Rejection Found - Ready to Trade";
               break;
            }
         }
         
         return; // Found active search period
      }
   }
   
   // Check upper levels for active search periods
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(!upperLevels[i].isActive || upperLevels[i].searchPeriodExpired || upperLevels[i].tradeExecuted || HasPosition(POSITION_TYPE_SELL))
         continue;
      
      double levelPrice = upperLevels[i].price;
      bool touchFound = false;
      int touchBar = -1;
      
      // Check for touch in recent bars
      for(int bar = 1; bar <= InpSearchRejectionPeriod; bar++)
      {
         if(low[bar] <= levelPrice && high[bar] >= levelPrice)
         {
            touchFound = true;
            touchBar = bar;
            break;
         }
      }
      
      if(touchFound)
      {
         dashboardData.searchPeriodActive = true;
         dashboardData.searchCountdown = InpSearchRejectionPeriod - touchBar + 1;
         dashboardData.levelStatus = "Touch Found - Searching Rejection";
         dashboardData.entryDirection = "SHORT";
         
         // Calculate potential entry price
         double highestPoint = levelPrice;
         for(int bar = touchBar; bar >= 1; bar--)
         {
            highestPoint = MathMax(highestPoint, high[bar]);
         }
         
         dashboardData.entryPrice = close[0]; // Current price would be entry
         
         // Check if rejection already found
         bool rejectionFound = false;
         int maxRejectionBar = MathMax(1, touchBar - InpSearchRejectionPeriod);
         
         for(int bar = touchBar; bar >= maxRejectionBar; bar--)
         {
            if(close[bar] < levelPrice)
            {
               rejectionFound = true;
               dashboardData.levelStatus = "Rejection Found - Ready to Trade";
               break;
            }
         }
         
         return; // Found active search period
      }
   }
}

//+------------------------------------------------------------------+
//| Check if position exists                                         |
//+------------------------------------------------------------------+
bool HasPosition(ENUM_POSITION_TYPE posType)
{
   for(int i = 0; i < PositionsTotal(); i++)
   {
      if(positionInfo.SelectByIndex(i))
      {
         if(positionInfo.Symbol() == Symbol() && 
            positionInfo.Magic() == InpMagicNumber &&
            positionInfo.PositionType() == posType)
            return true;
      }
   }
   return false;
}

//+------------------------------------------------------------------+
//| Calculate position size based on risk                           |
//+------------------------------------------------------------------+
double CalculatePositionSize(double slDistance)
{
   if(slDistance <= 0)
      return 0;
   
   double accountBalance = accountInfo.Balance();
   double riskAmount = accountBalance * InpRiskPercent / 100.0;
   
   double tickValue = symbolInfo.TickValue();
   double tickSize = symbolInfo.TickSize();
   
   double riskPerTick = slDistance / tickSize * tickValue;
   if(riskPerTick <= 0)
      return 0;
   
   double lotSize = riskAmount / riskPerTick;
   
   // Normalize lot size
   double minLot = symbolInfo.LotsMin();
   double maxLot = symbolInfo.LotsMax();
   double lotStep = symbolInfo.LotsStep();
   
   lotSize = MathFloor(lotSize / lotStep) * lotStep;
   lotSize = MathMax(lotSize, minLot);
   lotSize = MathMin(lotSize, maxLot);
   
   return lotSize;
}

//+------------------------------------------------------------------+
//| Validate trade levels                                            |
//+------------------------------------------------------------------+
bool ValidateTradeLevels(bool isLong, double entry, double sl, double tp)
{
   double minStopLevel = symbolInfo.StopsLevel() * symbolInfo.Point();
   
   if(isLong)
   {
      if(entry - sl < minStopLevel || tp - entry < minStopLevel)
         return false;
   }
   else
   {
      if(sl - entry < minStopLevel || entry - tp < minStopLevel)
         return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Execute trade                                                    |
//+------------------------------------------------------------------+
void ExecuteTrade(ENUM_ORDER_TYPE orderType, double lotSize, double sl, double tp, string comment)
{
   string fullComment = InpTradeComment + " - " + comment;
   
   bool result = false;
   if(orderType == ORDER_TYPE_BUY)
   {
      result = trade.Buy(lotSize, Symbol(), 0, sl, tp, fullComment);
   }
   else if(orderType == ORDER_TYPE_SELL)
   {
      result = trade.Sell(lotSize, Symbol(), 0, sl, tp, fullComment);
   }
   
   if(result)
   {
      Print("Trade executed successfully: ", EnumToString(orderType), 
            " Volume: ", DoubleToString(lotSize, 2),
            " SL: ", DoubleToString(sl, Digits()),
            " TP: ", DoubleToString(tp, Digits()));
   }
   else
   {
      Print("Trade execution failed: ", trade.ResultRetcode(), " - ", trade.ResultRetcodeDescription());
   }
}

//+------------------------------------------------------------------+
//| Update visualization                                             |
//+------------------------------------------------------------------+
void UpdateVisualization()
{
   // Update fractal lines colors based on touch status
   for(int i = 0; i < ArraySize(upperLevels); i++)
   {
      if(upperLevels[i].isActive && upperLevels[i].objectName != "")
      {
         color lineColor;
         if(upperLevels[i].tradeExecuted)
            lineColor = clrBlue;              // Blue for levels used in trading
         else if(upperLevels[i].searchPeriodExpired)
            lineColor = clrGray;              // Gray for expired levels
         else if(upperLevels[i].isTouched)
            lineColor = clrOrange;            // Orange for touched levels
         else
            lineColor = clrRed;               // Red for active upper levels
         ObjectSetInteger(0, upperLevels[i].objectName, OBJPROP_COLOR, lineColor);
      }
   }
   
   for(int i = 0; i < ArraySize(lowerLevels); i++)
   {
      if(lowerLevels[i].isActive && lowerLevels[i].objectName != "")
      {
         color lineColor;
         if(lowerLevels[i].tradeExecuted)
            lineColor = clrBlue;              // Blue for levels used in trading
         else if(lowerLevels[i].searchPeriodExpired)
            lineColor = clrGray;              // Gray for expired levels
         else if(lowerLevels[i].isTouched)
            lineColor = clrOrange;            // Orange for touched levels
         else
            lineColor = clrLime;              // Lime for active lower levels
         ObjectSetInteger(0, lowerLevels[i].objectName, OBJPROP_COLOR, lineColor);
      }
   }
}

//+------------------------------------------------------------------+
//| Chart event handler                                              |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_CHART_CHANGE)
   {
      UpdateVisualization();
   }
}

//+------------------------------------------------------------------+
//| Trade event handler                                              |
//+------------------------------------------------------------------+
void OnTrade()
{
   // Log trade events
   Print("Trade event occurred at ", TimeToString(TimeCurrent(), TIME_SECONDS));
}

//+------------------------------------------------------------------+
//| Timer event handler                                              |
//+------------------------------------------------------------------+
void OnTimer()
{
   // Clean up old objects periodically
   static datetime lastCleanup = 0;
   if(TimeCurrent() - lastCleanup > 3600) // Every hour
   {
      CleanOldFractalLevels();
      lastCleanup = TimeCurrent();
   }
}
