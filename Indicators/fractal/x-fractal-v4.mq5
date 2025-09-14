///////////////////\\\\\\\\\\\\\\\\\\
/////////  X-bars_Fractals-v3-fixed  \\\\\\\\\
////////////  Fillellin  \\\\\\\\\\\\
///////////////////\\\\\\\\\\\\\\\\\\

#property     indicator_chart_window
#property     indicator_buffers                                    4
#property     indicator_plots                                      4
#property     description                                         "© X-bars Fractals v3 Fixed - with Threshold + Data Window"
#property     copyright		                                     "Copyright © 2019, Alexander Voronkov / Fillellin"
#property     link				                                    "https://www.mql5.com/ru/users/fillellin"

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
#property     indicator_color3                                    clrRed
//--- plot Lower Touch
#property     indicator_label4                                    "Lower Touch Level"
#property     indicator_type4                                     DRAW_NONE
#property     indicator_color4                                    clrLime

input string sep1 = "========== Fractal Settings ==========";
input         int                 InpLeftSide                   =  9;                  //  Left Side:
input         int                 InpLeftSideThreshold          =  20;                //  Left Side Threshold in bars (must be > Left Side, 0=disabled):
input         int                 InpRightSide                  =  21;                   //  Right Side:

input string sep2 = "========== Count Bars ==========";
input         int                 CountBars                     =  500;                 //  Count Bars:

input string sep3 = "========== Up Fractals ==========";
input         color               UpLinColor                    =  clrDodgerBlue;       //  Up Fractal Line Color:
input         int                 UpLinWidth                    =  2;                   //  Up Fractal Line Width:
input         ENUM_LINE_STYLE     UpLinStyle                    =  STYLE_SOLID;         //  Up Fractal Line Style:

input string sep4 = "========== Down Fractals ==========";
input         color               DnLinColor                    =  clrDodgerBlue;       //  Down Fractal Line Color:
input         int                 DnLinWidth                    =  2;                   //  Down Fractal Line Width:
input         ENUM_LINE_STYLE     DnLinStyle                    =  STYLE_SOLID;         //  Down Fractal Line Style:

input string sep5 = "========== Alerts ==========";
input         bool	             ShowAlert                     =  false;               //  Use signals "Alert" ?
input         bool                SendPush                      =  false;               //  PUSH send messages to your phone ?
input         bool                SendMailInfo                  =  false;               //  Send notifications by e-mail ?
input         bool                ShowSound                     =  false;               //  Use beeps "Sound" ?
input         string              SoundNameBull                 =  "buy.wav";           //  Title signal Buy:
input         string              SoundNameBear                 =  "sell.wav";          //  Title signal Sell:

string        IndID                                             =  "© X-bars_Fractals-v3-fixed";

double        level;
long          times;
int           limit;

double        UpperBuff[];          // Buffer for showing upper touch levels in Data Window
double        LowerBuff[];          // Buffer for showing lower touch levels in Data Window

double        UpFractalsBuffer[];   // Buffer for up fractal arrows
double        DnFractalsBuffer[];   // Buffer for down fractal arrows

int           maxSide;
int           minRequiredBars;
int           leftSide,rightSide;
int           leftSideThreshold;

bool          upAlerts=false;
bool          dnAlerts=false;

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
   
   // FIXED: Improved threshold validation - disable if too large relative to left side
   if(InpLeftSideThreshold > 0 && InpLeftSideThreshold <= InpLeftSide)
   {
      Print("Warning: Left Side Threshold (", InpLeftSideThreshold, ") should be larger than Left Side (", InpLeftSide, ") or set to 0 to disable");
      leftSideThreshold = 0; // Disable if incorrectly configured
   }
   else if(InpLeftSideThreshold > 500) // FIXED: If threshold is too large, disable it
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
   
   PlotIndexSetInteger(0, PLOT_LINE_WIDTH, UpLinWidth+1);
   PlotIndexSetInteger(1, PLOT_LINE_WIDTH, DnLinWidth+1);
   
   PlotIndexSetInteger(0, PLOT_LINE_STYLE, UpLinStyle);
   PlotIndexSetInteger(1, PLOT_LINE_STYLE, DnLinStyle);
   
   PlotIndexSetInteger(0, PLOT_DRAW_BEGIN, leftSide);
   PlotIndexSetInteger(1, PLOT_DRAW_BEGIN, leftSide);
   PlotIndexSetInteger(2, PLOT_DRAW_BEGIN, 0);
   PlotIndexSetInteger(3, PLOT_DRAW_BEGIN, 0);
   
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, UpLinColor);
   PlotIndexSetInteger(1, PLOT_LINE_COLOR, DnLinColor);
   
   // Set empty values for the touch point buffers
   PlotIndexSetDouble(2, PLOT_EMPTY_VALUE, 0.0);
   PlotIndexSetDouble(3, PLOT_EMPTY_VALUE, 0.0);

   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);

   return(INIT_SUCCEEDED);
}

//——————————————————————————————————————————————————|

bool isUpFractal(int bar, int max, const double &Highs[], const double &Lows[])
{
   // Check standard fractal condition first
   for(int i = 1; i <= max; i++)
   {
      if(i <= leftSide && Highs[bar] <= Highs[bar-i]) // FIXED: Use <= instead of <
      {
         return(false);
      }
      if(i <= rightSide && Highs[bar] <= Highs[bar+i])
      {
         return(false);
      }
   }
   
   // FIXED: Simplified threshold logic - only apply if reasonable threshold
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
   // Check standard fractal condition first
   for(int i = 1; i <= max; i++)
   {
      if(i <= leftSide && Lows[bar] >= Lows[bar-i]) // FIXED: Use >= instead of >
      {
         return(false);
      }
      if(i <= rightSide && Lows[bar] >= Lows[bar+i])
      {
         return(false);
      }
   }
   
   // FIXED: Simplified threshold logic - only apply if reasonable threshold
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
      ArrayInitialize(UpFractalsBuffer,0.0);
      ArrayInitialize(DnFractalsBuffer,0.0);
      ArrayInitialize(UpperBuff,0.0);
      ArrayInitialize(LowerBuff,0.0);
   }        
   else{startBar = prev_calculated - 1;}

//—————————————————————————————————————————————————————————————|

   lastBar = rates_total - rightSide;
   
   // FIXED: Improved boundary checking
   for(int bar = MathMax(startBar, leftSide); bar < lastBar && !IsStopped(); bar++)
   {
      // Extra safety check to ensure we have enough bars on both sides
      if(bar < leftSide || bar >= rates_total - rightSide) continue;
      
      if(isUpFractal(bar, maxSide, high, low))
      {
         UpFractalsBuffer[bar]= high[bar];
      }
      else{UpFractalsBuffer[bar]= 0.0;}

      if(isDnFractal(bar, maxSide, low, high))
      {
         DnFractalsBuffer[bar]= low[bar];
      }
      else{DnFractalsBuffer[bar]= 0.0;}
   }  

//————————————————————————————————————————————|

                               limit=CountBars;
   if(CountBars > rates_total) limit=rates_total-leftSide; // FIXED: Use leftSide instead of InpLeftSide

//——————————————————————————————————————————————————————————|

   int i = 0, c = 0;
   for(i = rates_total - 1; i >= rates_total - limit && i >= 0; i--)
   {
      if(UpFractalsBuffer[i]> 0)
      {
         level = UpFractalsBuffer[i];

         for(c = i; c < rates_total - 1; c++){if((low[c]< level && high[c]> level)||(close[c-1]< level && high[c]> level)) break;}

         string upper_label = "Upper_" + IntegerToString(i);
         string upper_tooltip = "UPPER LEVEL = " + DoubleToString(level, _Digits);
         
         Trend(upper_label, time[i], level, time[c], level, UpLinStyle, UpLinWidth, UpLinColor, upper_tooltip);

         // Store the touch point in the Data Window buffer when line stops
         if(c < rates_total - 1)
         {
            UpperBuff[c] = level; // Show the exact level where price touched the line
         }

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

         name = ObjectName(0, i);
         string objName = IndID + "_Upper_" + IntegerToString(i);
         
         datetime time2 = 0;
         
         if(StringFind(name, objName) != 0) 
         {
            time2 = (datetime)ObjectGetInteger(0, objName, OBJPROP_TIME, 1);
            if(time2 != time[0])
            {
               ObjectSetInteger(0, objName, OBJPROP_COLOR, ModColor(UpLinColor));
            }
         }
      }
   }

//————————————————————————————————————————————————————————————————————————————————————————————|

   for(i = rates_total - 1; i >= rates_total - limit && i >= 0; i--)
   {
      if(DnFractalsBuffer[i]> 0)
      {
         level = DnFractalsBuffer[i];

         for(c = i; c < rates_total - 1; c++){if((low[c]< level && high[c]> level)||(close[c-1]> level && low[c]< level)) break;}

         string lower_label = "Lower_" + IntegerToString(i);
         string lower_tooltip = "LOWER LEVEL = " + DoubleToString(level, _Digits);
         
         Trend(lower_label, time[i], level, time[c], level, DnLinStyle, DnLinWidth, DnLinColor, lower_tooltip);

         // Store the touch point in the Data Window buffer when line stops
         if(c < rates_total - 1)
         {
            LowerBuff[c] = level; // Show the exact level where price touched the line
         }

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

         name = ObjectName(0, i);
         string objName = IndID + "_Lower_" + IntegerToString(i);
         
         datetime time2 = 0;
         
         if(StringFind(name, objName) != 0) 
         {
            time2 = (datetime)ObjectGetInteger(0, objName, OBJPROP_TIME, 1);
            if(time2 != time[0])
            {
               ObjectSetInteger(0, objName, OBJPROP_COLOR, ModColor(DnLinColor));
            }
         }
      }
   }

//————————————————————————————————————————————————————————————————————————————————————————————|

   int currentBar = rates_total - 1;
   
   for(int n = ObjectsTotal(0, 0, -1)-1; n >= 0; n--)
   {
      name = ObjectName(0, n);
      
      datetime time1 = 0, time2 = 0;
      double price1 = 0, price2 = 0;
      
      if(StringFind(name, IndID) == 0) 
      {
         time1 = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 0);
         time2 = (datetime)ObjectGetInteger(0, name, OBJPROP_TIME, 1);
         
         if(time1 != time[0] && time2 == time[0]) 
         {
            price1 = ObjectGetDouble(0, name, OBJPROP_PRICE, 0);
            price2 = ObjectGetDouble(0, name, OBJPROP_PRICE, 1);
            value = price2; // Get the price value for the object at time2
         }
      }
//—————————————————————————————————————————————————————————————————————————————————————————————————————————————————————|
      
      // Enhanced Data Window display for touch levels
      if(StringFind(name, IndID) == 0 && value > 0) 
      {
         // Check if current bar touches an upper fractal level
         if((open[currentBar] < value && high[currentBar] >= value) || 
            (close[currentBar-1] < value && high[currentBar] >= value))
         {
            UpperBuff[currentBar] = value; // Store upper touch level for Data Window
            // Also mark previous bars if they touched this level
            int startJ = (currentBar-5 > 0) ? currentBar-5 : 0;
            for(int j = startJ; j < currentBar; j++)
            {
               if((open[j] < value && high[j] >= value) || 
                  (j > 0 && close[j-1] < value && high[j] >= value))
               {
                  if(UpperBuff[j] == 0) UpperBuff[j] = value;
               }
            }
         }
         
         // Check if current bar touches a lower fractal level  
         if((open[currentBar] > value && low[currentBar] <= value) || 
            (close[currentBar-1] > value && low[currentBar] <= value))
         {
            LowerBuff[currentBar] = value; // Store lower touch level for Data Window
            // Also mark previous bars if they touched this level
            int startJ = (currentBar-5 > 0) ? currentBar-5 : 0;
            for(int j = startJ; j < currentBar; j++)
            {
               if((open[j] > value && low[j] <= value) || 
                  (j > 0 && close[j-1] > value && low[j] <= value))
               {
                  if(LowerBuff[j] == 0) LowerBuff[j] = value;
               }
            }
         }
      }

//———————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

      if(times != time[currentBar]&&(SendMailInfo||ShowAlert||ShowSound||SendPush))
      {
         if(open[currentBar]< close[currentBar]&&((open[currentBar]< value && high[currentBar]>= value)||(close[currentBar-1]< value && high[currentBar]>= value))&& upAlerts)
         {
            upAlerts=false;
            
            string timeframe = StringSubstr(EnumToString((ENUM_TIMEFRAMES)_Period), 7);
            string alert_message = IndID + "  /  " + Symbol() + " « " + timeframe + " » ( Breaking UP = " + DoubleToString(value, _Digits) + " )";
            string mail_message = " « " + timeframe + " » ( Breaking UP = " + DoubleToString(value, _Digits) + " ) " + TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES);
            string mail_subject = IndID + "  /  " + AccountInfoString(ACCOUNT_COMPANY) + " " + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)) + " " + Symbol();

            if(SendPush)     SendNotification(alert_message);
            if(SendMailInfo) SendMail(mail_subject, mail_message);
            if(ShowAlert)    Alert(alert_message);
            if(ShowSound)    PlaySound(SoundNameBull);
		                     times = time[currentBar];
         }
         if(!upAlerts && high[currentBar]< value) upAlerts=true;

//—————————————————————————————————————————————————————————————————————————————————————————————————————————————————|

         if(open[currentBar]> close[currentBar]&&((open[currentBar]> value && low[currentBar]<= value)||(close[currentBar-1]> value && low[currentBar]<= value))&& dnAlerts)
         {
            dnAlerts=false;
            
            string timeframe = StringSubstr(EnumToString((ENUM_TIMEFRAMES)_Period), 7);
            string alert_message = IndID + "  /  " + Symbol() + " « " + timeframe + " » ( Breaking DOWN = " + DoubleToString(value, _Digits) + " )";
            string mail_message = " « " + timeframe + " » ( Breaking DOWN = " + DoubleToString(value, _Digits) + " ) " + TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES);
            string mail_subject = IndID + "  /  " + AccountInfoString(ACCOUNT_COMPANY) + " " + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)) + " " + Symbol();

            if(SendPush)     SendNotification(alert_message);
            if(SendMailInfo) SendMail(mail_subject, mail_message);
            if(ShowAlert)    Alert(alert_message);
            if(ShowSound)    PlaySound(SoundNameBear);
		                     times = time[currentBar];
         }
         if(!dnAlerts && low[currentBar]> value) dnAlerts=true;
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
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, false);  // Make lines visible
      ObjectSetString(0, name, OBJPROP_TOOLTIP, text);
      ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      
      // Ensure the chart redraws
      ChartRedraw(0);
   }
   else
   {
      Print("Failed to create trend line: ", name, " Error: ", GetLastError());
   }
}

//—————————————————————————————————————————————————|

color ModColor(double clr, int i=0)
{
   string strClr = ColorToString((color)clr);
   string strRed, strGreen, strBlue;
   int    cRed, cGreen, cBlue;
   int    pos;
          pos       = StringFind(strClr, ",", 0);
          strRed    = StringSubstr(strClr, 0, pos);
          strClr    = StringSubstr(strClr, pos+1);
          pos       = StringFind(strClr, ",", 0);
          strGreen  = StringSubstr(strClr, 0, pos);
          strClr    = StringSubstr(strClr, pos+1);
          strBlue   = strClr;
          cRed      = (int)StringToInteger(strRed);
          cGreen    = (int)StringToInteger(strGreen);
          cBlue     = (int)StringToInteger(strBlue);
          
   string resultColor = IntegerToString((int)((cRed < i ? 0 : cRed-i)/2)) + "," +
                       IntegerToString((int)((cGreen < i ? 0 : cGreen-i)/2)) + "," +
                       IntegerToString((int)((cBlue < i ? 0 : cBlue-i)/2));
                       
   return StringToColor(resultColor);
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
