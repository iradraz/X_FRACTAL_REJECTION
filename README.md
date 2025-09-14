# X-Fractal Rejection Expert Advisor Documentation

## Overview

The X-Fractal Rejection EA is a sophisticated MetaTrader 5 Expert Advisor that implements a fractal-based rejection strategy. It identifies key support and resistance levels from fractal points and enters trades when price shows rejection patterns from these levels within specified trading sessions.

## Strategy Logic

### Core Concept
The EA tracks horizontal lines generated from fractal points and looks for specific price rejection patterns:

- **Long Trades**: When price touches a lower support line and then rejects (closes above) within the search period
- **Short Trades**: When price touches an upper resistance line and then rejects (closes below) within the search period

### Key Features

1. **Session-Based Trading**: Only trades within user-defined trading sessions (Israel timezone)
2. **ATR-Based Risk Management**: Uses Average True Range for stop loss and filtering
3. **Rejection Pattern Detection**: Sophisticated logic to identify true rejection patterns
4. **Dynamic Fractal Management**: Automatically manages active fractal levels
5. **Visual Feedback**: Comprehensive chart visualization of levels and signals

## Input Parameters

### Trading Session Settings
- **InpTradingSession**: Trading session time range (format: "HH:MM-HH:MM")
- **InpUseSession**: Enable/disable session filtering

### Risk Management
- **InpRiskPercent**: Risk percentage per trade (default: 2.0%)
- **InpATRMultiplierSL**: ATR multiplier for stop loss calculation (default: 1.5)
- **InpTPMultiplier**: Take profit multiplier relative to stop loss (default: 2.0)
- **InpATRDistanceThreshold**: Maximum ATR distance for entry validation (default: 2.0)

### Strategy Parameters
- **InpSearchRejectionPeriod**: Number of candles to search for rejection (default: 5)
- **InpActiveFractalBars**: Number of bars to keep fractal levels active (default: 100)

### X-Fractal Indicator Settings
- **InpLeftSide**: Left side bars for fractal detection (default: 9)
- **InpLeftSideThreshold**: Left side threshold for fractal validation (default: 20)
- **InpRightSide**: Right side bars for fractal detection (default: 21)

### ATR Settings
- **InpATRPeriod**: ATR calculation period (default: 14)
- **InpATRTimeframe**: Timeframe for ATR calculation

### Visualization
- **InpShowRejectionZones**: Display rejection zones on chart
- **InpShowTradeInfo**: Show trading information panel
- **InpRejectionZoneColor**: Color for rejection zone highlights

## Trading Rules

### Long Entry Conditions
1. Price must touch a lower fractal support level
2. Within the search rejection period, price must reject and close above the level
3. Trade must occur during active trading session
4. Distance from entry to lowest point must not exceed ATR threshold
5. No existing long position with the same magic number

### Short Entry Conditions
1. Price must touch an upper fractal resistance level
2. Within the search rejection period, price must reject and close below the level
3. Trade must occur during active trading session
4. Distance from entry to highest point must not exceed ATR threshold
5. No existing short position with the same magic number

### Risk Management Rules
1. **Stop Loss**: Placed beyond the lowest/highest point in rejection period + ATR buffer
2. **Take Profit**: Calculated as stop loss distance × TP multiplier
3. **Position Sizing**: Based on account risk percentage and stop loss distance
4. **No Hedging**: Existing positions are not closed when opposite signals appear

## Technical Implementation

### Core Components

#### 1. Fractal Level Management
```cpp
struct FractalLevel
{
   double   price;          // Fractal price level
   datetime time;           // Time of fractal formation
   bool     isActive;       // Whether level is active for trading
   bool     isTouched;      // Whether level has been touched
   datetime touchTime;      // Time of first touch
   int      touchBar;       // Bar index of touch
   string   objectName;     // Chart object name for visualization
};
```

#### 2. Session Management
- Parses trading session string format (HH:MM-HH:MM)
- Handles overnight sessions (e.g., 22:00-06:00)
- Based on Israel timezone calculations
- Real-time session status updates

#### 3. Rejection Detection Algorithm
- Monitors price interaction with fractal levels
- Tracks touch events within specified bar range
- Validates rejection patterns (close above/below level)
- Calculates extreme points for stop loss placement

#### 4. Position Sizing Algorithm
- Risk-based position sizing using account percentage
- ATR-adjusted calculations for different market volatility
- Automatic lot size normalization to broker requirements
- Maximum position size limits

### Performance Optimizations

1. **Efficient Buffer Management**: Uses array-as-series for faster data access
2. **Smart Object Management**: Automatic cleanup of old chart objects
3. **Conditional Processing**: Only processes signals during active sessions
4. **Memory Management**: Dynamic array resizing and cleanup

## Usage Instructions

### Installation
1. Copy the EA file to `MQL5/Experts/X_FRACTAL_REJECTION/` directory
2. Ensure the X-Fractal indicator is available in `MQL5/Indicators/fractal/`
3. Compile the EA in MetaEditor
4. Attach to desired chart with appropriate parameters

### Recommended Settings

#### For Major Forex Pairs (EUR/USD, GBP/USD, etc.)
- Risk Percentage: 1-2%
- ATR Multiplier SL: 1.5-2.0
- TP Multiplier: 2.0-3.0
- Search Rejection Period: 3-5 candles

#### For Volatile Pairs (GBP/JPY, etc.)
- Risk Percentage: 1-1.5%
- ATR Multiplier SL: 2.0-2.5
- ATR Distance Threshold: 2.5-3.0

#### For Indices and Commodities
- Adjust ATR settings based on instrument characteristics
- Consider wider rejection periods for slower-moving markets

### Backtesting Recommendations

1. **Minimum Data**: 6 months of quality tick data
2. **Spread Settings**: Use realistic spread values
3. **Slippage**: Account for 1-2 point slippage
4. **Commission**: Include broker commission in calculations

## Troubleshooting

### Common Issues

1. **No Trades Executed**
   - Check trading session settings
   - Verify fractal indicator is working
   - Ensure sufficient account balance for position sizing

2. **Excessive Trades**
   - Increase ATR distance threshold
   - Adjust rejection period length
   - Review fractal parameters

3. **Poor Performance**
   - Optimize parameters for specific instrument
   - Check spread and commission impact
   - Verify time zone settings

### Debugging Features

- Comprehensive logging of all trade decisions
- Visual feedback through chart objects
- Real-time session status display
- ATR and risk calculations in comments

## Advanced Configuration

### Custom Fractal Settings
The EA can work with different fractal configurations by adjusting:
- Left/Right side parameters for different market speeds
- Threshold settings for fractal quality filtering
- Active bars count for level management

### Multi-Timeframe Implementation
While designed for single timeframe, the EA can be enhanced for:
- Higher timeframe fractal confirmation
- Lower timeframe entry refinement
- Cross-timeframe risk management

## Risk Warnings

1. **Market Risk**: All trading involves risk of capital loss
2. **Slippage**: Market conditions may cause execution differences
3. **News Events**: High-impact news can invalidate technical patterns
4. **Broker Differences**: Spread and execution quality vary between brokers

## Version History

### Version 1.00
- Initial release with complete fractal rejection strategy
- Full session management and risk controls
- Comprehensive visualization and logging
- ATR-based adaptive position sizing

## Support and Updates

For support, bug reports, or feature requests, please refer to the MetaTrader 5 community forums or contact the developer through the provided channels.

## License

This Expert Advisor is provided under standard MetaTrader 5 licensing terms. Redistribution and modification are subject to platform terms of service.
