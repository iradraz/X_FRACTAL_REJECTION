///////////////////\\\\\\\\\\\\\\\\\\
/////////  X-bars_Fractals-v4-Simplified  \\\\\\\\\
////////////  Simplified Version  \\\\\\\\\\\\
///////////////////\\\\\\\\\\\\\\\\\\

#property     indicator_chart_window
#property     indicator_buffers                                    4
#property     indicator_plots                                      4
#property     description                                         "© X-bars Fractals v4 Simplified - 4 Parameters Only"

// Indicator plot properties
#property     indicator_label1                                    "Up Fractal"
#property     indicator_type1                                     DRAW_ARROW
#property     indicator_color1                                    clrDodgerBlue
#property     indicator_style1                                    STYLE_SOLID
#property     indicator_width1                                    1
#property     indicator_label2                                    "Down Fractal"
#property     indicator_type2                                     DRAW_ARROW
#property     indicator_color2                                    clrDodgerBlue
#property     indicator_style2                                    STYLE_SOLID
#property     indicator_width2                                    1
//--- plot Upper Touch
#property     indicator_label3                                    "Upper Touch Level"
#property     indicator_type3                                     DRAW_NONE
#property     indicator_color3                                    clrDodgerBlue
//--- plot Lower Touch
#property     indicator_label4                                    "Lower Touch Level"
#property     indicator_type4                                     DRAW_NONE
#property     indicator_color4                                    clrDodgerBlue

// Input parameters - only 4 parameters as requested
input         int                 InpLeftSide                   =  9;                  //  Left Side:
input         int                 InpLeftSideThreshold          =  20;                //  Left Side Threshold in bars (must be > Left Side, 0=disabled):
input         int                 InpRightSide                  =  21;                //  Right Side:
input         int                 CountBars                     =  500;               //  Count Bars:

string        IndID                                             =  "© X-bars_Fractals-v4-simplified";

double        level;
int           limit;

double        UpperBuff[];          // Buffer for showing upper touch levels in Data Window
double        LowerBuff[];          // Buffer for showing lower touch levels in Data Window

double        UpFractalsBuffer[];   // Buffer for up fractal arrows
double        DnFractalsBuffer[];   // Buffer for down fractal arrows

int           maxSide;
int           minRequiredBars;
int           leftSide, rightSide;
int           leftSideThreshold;

//————————————————————————————|

void OnDeinit(const int reason)
{
   objDelete(IndID);
}

//——————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

int OnInit()
{
   if(InpLeftSide < 1)
   {
      leftSide = 2;
      Print("The \"Number of bars from the left of fractal\" parameter is specified incorrectly: ", InpLeftSide, ". the: ", leftSide, ". value will be used");
   }
   else{leftSide = InpLeftSide;}

   if(InpRightSide < 1)
   {
      rightSide = 2;
      Print("The \"Number of bars from the right of fractal\" parameter is specified incorrectly: ", InpRightSide, ". the: ", rightSide, ". value will be used");
   }
   else{rightSide = InpRightSide;}
   
   // Threshold validation
   if(InpLeftSideThreshold > 0 && InpLeftSideThreshold <= InpLeftSide)
   {
      Print("Warning: Left Side Threshold (", InpLeftSideThreshold, ") should be larger than Left Side (", InpLeftSide, ") or set to 0 to disable");
      leftSideThreshold = 0; // Disable if incorrectly configured
   }
   else if(InpLeftSideThreshold > 500)
   {
      Print("Warning: Left Side Threshold (", InpLeftSideThreshold, ") is too large, disabling threshold");
      leftSideThreshold = 0; // Disable if too large
   }
   else
   {
      leftSideThreshold = InpLeftSideThreshold;
   }

//—————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

   minRequiredBars = leftSide+rightSide+1;
   maxSide = int(MathMax(leftSide,rightSide));

//———————————————————————————————————————|

   SetIndexBuffer(0, UpFractalsBuffer, INDICATOR_DATA);
   SetIndexBuffer(1, DnFractalsBuffer, INDICATOR_DATA);
   SetIndexBuffer(2, UpperBuff, INDICATOR_DATA);        // Show in Data Window
   SetIndexBuffer(3, LowerBuff, INDICATOR_DATA);        // Show in Data Window
   
   PlotIndexSetInteger(0, PLOT_ARROW, 159);
   PlotIndexSetInteger(1, PLOT_ARROW, 159);
   
   PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, leftSide);
   PlotIndexSetInteger(1, PLOT_DRAW_BEGIN, leftSide);
   PlotIndexSetInteger(2, PLOT_DRAW_BEGIN, 0);
   PlotIndexSetInteger(3, PLOT_DRAW_BEGIN, 0);
   
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, clrDodgerBlue);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, clrDodgerBlue);
   
   // Set empty values correctly for arrow plots
   PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, 0.0);
   PlotIndexSetDouble(1, PLOT_EMPTY_VALUE, 0.0);
   PlotIndexSetDouble(2, PLOT_EMPTY_VALUE, 0.0);
   PlotIndexSetDouble(3, PLOT_EMPTY_VALUE, 0.0);

   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);

   return(INIT_SUCCEEDED);
}

//——————————————————————————————————————————————————|

bool isUpFractal(int bar, int max, const double &Highs[], const double &Lows[])
{
   // Check standard fractal condition first - using standard indexing
   for(int i = 1; i <= max; i++)
   {
      if(i <= leftSide && bar - i >= 0 && Highs[bar] <= Highs[bar-i])  // left side (past) = lower indices
      {
         return(false);
      }
      if(i <= rightSide && Highs[bar] <= Highs[bar+i])  // right side (future) = higher indices
      {
         return(false);
      }
   }
   
   // Apply threshold logic if enabled
   if(leftSideThreshold > 0 && leftSideThreshold < 200)
   {
      double fractalLevel = Highs[bar];
      bool priceVisited = false;
      
      // Check from leftSide+1 to leftSideThreshold bars back
      for(int i = leftSide + 1; i <= leftSideThreshold && (bar - i) >= 0; i++)
      {
         // If any high has crossed above fractal level, mark as visited
         if(Highs[bar - i] > fractalLevel)
         {
            priceVisited = true;
            break;
         }
      }
      
      // Only draw fractal if price HAS been visited within threshold range
      if(!priceVisited)
      {
         return(false);
      }
   }
   
   return(true);  
}

//—————————————————————————————————————————————————————|

bool isDnFractal(int bar, int max, const double &Lows[], const double &Highs[])
{
   // Check standard fractal condition first - using standard indexing  
   for(int i = 1; i <= max; i++)
   {
      if(i <= leftSide && Lows[bar] >= Lows[bar-i])  // left side (past) = lower indices
      {
         return(false);
      }
      if(i <= rightSide && Lows[bar] >= Lows[bar+i])  // right side (future) = higher indices
      {
         return(false);
      }
   }
   
   // Apply threshold logic if enabled
   if(leftSideThreshold > 0 && leftSideThreshold < 200)
   {
      double fractalLevel = Lows[bar];
      bool priceVisited = false;
      
      // Check from leftSide+1 to leftSideThreshold bars back
      for(int i = leftSide + 1; i <= leftSideThreshold && (bar - i) >= 0; i++)
      {
         // If any low has crossed below fractal level, mark as visited
         if(Lows[bar - i] < fractalLevel)
         {
            priceVisited = true;
            break;
         }
      }
      
      // Only draw fractal if price HAS been visited within threshold range
      if(!priceVisited)
      {
         return(false);
      }
   }
   
   return(true);  
}

//—————————————————————————————————————————————|

int OnCalculate(const int       rates_total,
                const int       prev_calculated,
                const datetime &time[],
                const double   &open[],
                const double   &high[],
                const double   &low[],
                const double   &close[],
                const long     &tick_volume[],
                const long     &volume[],
                const int      &spread[])
{
//———————————————————————————————————————————|

   // Use standard indexing for all arrays to avoid confusion
   // Don't set arrays as series - use standard indexing throughout

   string name;
   double value=0;
   int startBar,lastBar;

   if(rates_total < minRequiredBars)
   {
      Print("Not enough data to calculate - need at least ", minRequiredBars, " bars, have ", rates_total);
      return(0);
   }

//—————————————————————————————————————————|

   if(prev_calculated < minRequiredBars)
   {
      startBar = leftSide;
      ArrayInitialize(UpFractalsBuffer, 0.0);
      ArrayInitialize(DnFractalsBuffer, 0.0);
      ArrayInitialize(UpperBuff,0.0);
      ArrayInitialize(LowerBuff,0.0);
   }        
   else
   {
      // In Strategy Tester, recalculate more bars to ensure proper fractal detection
      int recalcBars = rightSide + 1;
      if(prev_calculated > recalcBars)
         startBar = prev_calculated - recalcBars;
      else
         startBar = leftSide;
   }

//—————————————————————————————————————————————————————————————|

   lastBar = rates_total - rightSide;
   
   // Calculate fractals - use startBar for proper incremental calculation
   int maxBar = (startBar > leftSide) ? startBar : leftSide;
   for(int bar = maxBar; bar <= rates_total - rightSide - 1; bar++)
   {
      // Initialize buffers first
      UpFractalsBuffer[bar] = 0.0;
      DnFractalsBuffer[bar] = 0.0;
      
      // Check array bounds before calling fractal functions
      if(bar >= leftSide && bar <= rates_total - rightSide - 1)
      {
         if(isUpFractal(bar, maxSide, high, low))
         {
            UpFractalsBuffer[bar] = high[bar];
         }

         if(isDnFractal(bar, maxSide, low, high))
         {
            DnFractalsBuffer[bar] = low[bar];
         }
      }
   }  

//————————————————————————————————————————————|

   limit = CountBars;
   if(CountBars > rates_total) limit = rates_total - leftSide;

//——————————————————————————————————————————————————————————|

   // Draw horizontal lines for up fractals
   int i = 0, c = 0;
   for(i = rates_total - 1; i >= rates_total - limit && i >= 0; i--)
   {
      if(UpFractalsBuffer[i] > 0)
      {
         level = UpFractalsBuffer[i];

         for(c = i; c < rates_total - 1; c++)
         {
            if((low[c] < level && high[c] > level) || (close[c-1] < level && high[c] > level)) 
               break;
         }

         string upper_label = "Upper_" + IntegerToString(i);
         string upper_tooltip = "UPPER LEVEL = " + DoubleToString(level, _Digits);
         
         Trend(upper_label, time[i], level, time[c], level, 0, 2, clrDodgerBlue, upper_tooltip); // C'3,157,196' color

         // Store the touch point in the Data Window buffer when line stops
         if(c < rates_total - 1)
         {
            UpperBuff[c] = level;
         }
      }
   }

//————————————————————————————————————————————————————————————————————————————————————————————|

   // Draw horizontal lines for down fractals
   for(i = rates_total - 1; i >= rates_total - limit && i >= 0; i--)
   {
      if(DnFractalsBuffer[i] > 0)
      {
         level = DnFractalsBuffer[i];

         for(c = i; c < rates_total - 1; c++)
         {
            if((low[c] < level && high[c] > level) || (close[c-1] > level && low[c] < level)) 
               break;
         }

         string lower_label = "Lower_" + IntegerToString(i);
         string lower_tooltip = "LOWER LEVEL = " + DoubleToString(level, _Digits);
         
         Trend(lower_label, time[i], level, time[c], level, 0, 2, clrDodgerBlue, lower_tooltip);
         // Store the touch point in the Data Window buffer when line stops
         if(c < rates_total - 1)
         {
            LowerBuff[c] = level;
         }
      }
   }

   return(rates_total);
}

//——————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

void Trend(string main, datetime time, double price, datetime tami, double prace, int style, int wldth, color colir, string text)
{
   string name = IndID + "_" + main;
   if(ObjectFind(0, name) != -1) ObjectDelete(0, name);
   
   if(ObjectCreate(0, name, OBJ_TREND, 0, time, price, tami, prace))
   {
      ObjectSetInteger(0, name, OBJPROP_RAY, false);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_STYLE, style);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, wldth > 0 ? wldth : 1);
      ObjectSetInteger(0, name, OBJPROP_COLOR, colir);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, false);
      ObjectSetString(0, name, OBJPROP_TOOLTIP, text);
      ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      
      ChartRedraw(0);
   }
   else
   {
      Print("Failed to create trend line: ", name, " Error: ", GetLastError());
   }
}

//——————————————————————————————————————————————————————————————————————————————————————————————————————————————|

void objDelete(string prefix)
{
   int objTotals = ObjectsTotal(0, 0, -1);
   string name;
   for(int i = objTotals - 1; i >= 0; i--)
   {
      name = ObjectName(0, i);
      if(StringFind(name, prefix) == 0) ObjectDelete(0, name);
   }
}

//————————————————| end of the algorithm |————————————————|
