# X-Fractal Rejection EA - Development Instructions

## Overview
Create a MetaTrader 5 Expert Advisor that implements the "X-Fractal Rejection" trading strategy using the custom X-Fractal-v4 indicator. The EA should detect price rejections from fractal support and resistance levels and execute trades based on these rejections.

## Core Requirements

### 1. Indicator Integration
- **Primary Indicator**: Use ONLY the custom X-Fractal-v4 indicator (located in `Indicators\fractal\` folder)
- **Indicator Parameters**: 
  - Left Side: 9 bars
  - Left Side Threshold: 20 bars
  - Right Side: 21 bars  
  - Count Bars: 500
- **Buffer Usage**:
  - Buffer 0: Up Fractals (resistance levels)
  - Buffer 1: Down Fractals (support levels)
  - Buffer 2: Upper Touch Level (price touch detection)
  - Buffer 3: Lower Touch Level (price touch detection)

### 2. Trading Strategy Logic
- **Long Signals**: Price rejection from fractal support levels (lower fractals)
- **Short Signals**: Price rejection from fractal resistance levels (upper fractals)
- **Rejection Detection**: Use the indicator's built-in touch detection logic
- **Entry Conditions**: 
  - Price must touch a fractal level
  - Price must show rejection (close away from the level)
  - Must be within ATR distance threshold

### 3. Risk Management
- **Position Sizing**: Risk percentage per trade (default 2%)
- **Stop Loss**: ATR-based with multiplier (default 1.5x ATR)
- **Take Profit**: Multiple of stop loss distance (default 2:1 ratio)
- **Maximum Positions**: Limit concurrent positions per direction

### 4. Session Management
- **Trading Session**: Configurable time range (default: 08:00-21:00 Israel time)
- **Session Filter**: Optional session-based trading enablement
- **Timezone Support**: Configurable timezone offset

### 5. Input Parameters Structure

```cpp
// Trading Session Settings
input string   InpTradingSession = "08:00-21:00";     // Trading Session
input bool     InpUseSession = true;                  // Enable Session Filter

// Risk Management
input double   InpRiskPercent = 2.0;                  // Risk Percentage per Trade
input double   InpATRMultiplierSL = 1.5;              // ATR Multiplier for Stop Loss
input double   InpTPMultiplier = 2.0;                 // Take Profit Multiplier
input double   InpATRDistanceThreshold = 2.0;         // Max ATR Distance for Entry

// Strategy Parameters
input int      InpSearchRejectionPeriod = 5;          // Search Rejection Period
input int      InpActiveFractalBars = 100;            // Active Fractal Bars

// X-Fractal Indicator Settings
input int      InpLeftSide = 9;                       // Left Side Bars
input int      InpLeftSideThreshold = 20;             // Left Side Threshold
input int      InpRightSide = 21;                     // Right Side Bars
input int      InpCountBars = 500;                    // Count Bars

// ATR Settings
input int      InpATRPeriod = 14;                     // ATR Period
input ENUM_TIMEFRAMES InpATRTimeframe = PERIOD_CURRENT; // ATR Timeframe

// Visualization
input bool     InpShowRejectionZones = true;          // Show Rejection Zones
input bool     InpShowTradeInfo = true;               // Show Trade Information
input color    InpRejectionZoneColor = clrYellow;     // Rejection Zone Color

// General Settings
input int      InpMagicNumber = 123456;               // Magic Number
input string   InpTradeComment = "XFractal";          // Trade Comment
```

### 6. Core Functions Required

#### OnInit()
- Initialize trading objects (CTrade, CSymbolInfo, CPositionInfo, CAccountInfo)
- Initialize X-Fractal-v4 indicator with proper path handling
- Initialize ATR indicator
- Parse and validate trading session
- Setup arrays for fractal level tracking
- Clear existing chart objects

#### OnTick()
- Check for sufficient historical data
- Update session status
- Update fractal levels from indicator
- Check for rejection signals
- Update visualization

#### UpdateFractalLevels()
- Copy data from X-Fractal-v4 indicator buffers
- Maintain arrays of active fractal levels
- Create visual trend lines for fractal levels
- Clean up old/expired levels

#### CheckRejectionSignals()
- Analyze recent price action around fractal levels
- Detect price rejection patterns
- Validate ATR distance requirements
- Check session and risk constraints

#### Position Management
- Calculate position size based on risk percentage
- Set stop loss based on ATR
- Set take profit based on SL ratio
- Execute trades with proper error handling

### 7. Technical Specifications

#### Required Includes
```cpp
#include <Trade/Trade.mqh>
#include <Trade/SymbolInfo.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/AccountInfo.mqh>
```

#### Data Structures
```cpp
struct FractalLevel
{
   double   price;
   datetime time;
   bool     isActive;
   bool     isTouched;
   datetime touchTime;
   int      touchBar;
   string   objectName;
};
```

#### Global Variables
- Trading objects (CTrade, CSymbolInfo, etc.)
- Indicator handles (fractal, ATR)
- Arrays for fractal levels
- Session management variables
- Visualization settings

### 8. Error Handling Requirements
- Robust indicator initialization with path fallbacks
- Strategy Tester compatibility
- Detailed logging for debugging
- Graceful handling of insufficient data
- Proper cleanup on deinitialization

### 9. Visualization Features
- Draw fractal levels as trend lines
- Color-code touched vs untouched levels
- Display session status
- Show trading information on chart
- Configurable colors and styles

### 10. Performance Considerations
- Efficient array management
- Minimize indicator buffer copies
- Clean up old chart objects
- Optimize for Strategy Tester environment
- Handle high-frequency tick processing

## Key Implementation Notes

1. **Indicator Dependency**: The EA is completely dependent on the X-Fractal-v4 indicator and will not function without it
2. **Path Handling**: Try multiple paths for indicator loading (`fractal\\x-fractal-v4` and `x-fractal-v4`)
3. **Buffer Management**: Use ArraySetAsSeries(true) for proper time series handling
4. **Session Parsing**: Implement robust time parsing for trading sessions
5. **ATR Integration**: Use ATR for dynamic stop loss and distance validation
6. **Memory Management**: Properly clean up arrays and objects to prevent memory leaks

## Testing Requirements
- Test in Strategy Tester with various timeframes
- Validate with different currency pairs
- Test session management across timezones
- Verify position sizing calculations
- Test error handling scenarios

## Expected Behavior
The EA should automatically:
1. Detect fractal levels from the X-Fractal-v4 indicator
2. Monitor for price rejections at these levels
3. Execute trades based on rejection patterns
4. Manage risk according to configured parameters
5. Display visual feedback on the chart
6. Respect trading session constraints
7. Handle errors gracefully and provide detailed logging

This EA represents a professional-grade implementation of the fractal rejection strategy with comprehensive risk management and visualization features.
