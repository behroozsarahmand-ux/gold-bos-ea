//+------------------------------------------------------------------+
//|                                              RiskRulerEA.mq5     |
//|  Manual entry helper: reads a Fibonacci object and places a      |
//|  pending order (entry / stop / target by RR).                    |
//+------------------------------------------------------------------+
#property copyright "Behrooz SRah"
#property version   "1.00"
#property description "Draw Fibonacci from stop to entry, then press PLACE."

#include <Trade\Trade.mqh>

input group "=== Order ==="
input long   InpMagic        = 20251211;
input double InpRR           = 3.0;
input int    InpSlippagePts  = 30;
input int    InpMaxSpreadPts = 60;

input group "=== Size ==="
input bool   InpUseRiskPct   = true;
input double InpRiskPercent  = 0.5;
input double InpFixedLot     = 0.10;

input group "=== Fibonacci ==="
input string InpFiboFilter   = "";
input int    InpEntryAnchor  = 1;
input bool   InpDeleteAfter  = false;

input group "=== Panel ==="
input bool   InpShowPanel    = true;
input int    InpPanelX       = 12;
input int    InpPanelY       = 400;
input int    InpPanelW       = 320;
input int    InpPanelH       = 300;
input color  InpPanelBG      = C'20,24,32';
input color  InpText         = C'230,235,245';
input color  InpGood         = C'70,200,120';
input color  InpBad          = C'235,95,95';
input color  InpWarn         = C'240,190,80';
input string InpFont         = "Arial";

string PREFIX = "RRuler_";

bool   gHas = false;
string gFiboName = "";
double gEntry = 0.0, gStop = 0.0, gTP = 0.0, gLot = 0.0;
int    gSide = 0;
string gTypeText = "-", gErr = "";

void OnInit()
  {
   CreatePanel();
   EventSetTimer(1);
   Refresh();
  }
void OnDeinit(const int reason)
  {
   EventKillTimer();
   DeletePanel();
  }
void OnTimer()
  {
   Refresh();
  }
void OnTick()
  {
   Refresh();
  }
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK)
      return;
   if(sparam == PREFIX + "btn_place")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      PlaceOrder();
      Refresh();
     }
   if(sparam == PREFIX + "btn_cancel")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      CancelAllPendings();
      Refresh();
     }
  }

bool FindFibo()
  {
   string bestName = "";
   datetime bestTime = 0;
   int total = ObjectsTotal(0, 0, -1);
   for(int i = 0; i < total; i++)
     {
      string nm = ObjectName(0, i, 0, -1);
      if(ObjectGetInteger(0, nm, OBJPROP_TYPE) != OBJ_FIBO)
         continue;
      if(InpFiboFilter != "" && StringFind(nm, InpFiboFilter) < 0)
         continue;
      datetime t1 = (datetime)ObjectGetInteger(0, nm, OBJPROP_TIME, 1);
      if(t1 >= bestTime)
        {
         bestTime = t1;
         bestName = nm;
        }
     }
   if(bestName == "")
     {
      gErr = "no Fibonacci on chart";
      return(false);
     }
   double a0 = ObjectGetDouble(0, bestName, OBJPROP_PRICE, 0);
   double a1 = ObjectGetDouble(0, bestName, OBJPROP_PRICE, 1);
   if(a0 <= 0.0 || a1 <= 0.0)
     {
      gErr = "Fibonacci anchors not readable";
      return(false);
     }
   gFiboName = bestName;
   gEntry = (InpEntryAnchor == 0 ? a0 : a1);
   gStop  = (InpEntryAnchor == 0 ? a1 : a0);
   return(true);
  }

void Refresh()
  {
   gHas = false; gErr = ""; gLot = 0.0; gSide = 0; gTP = 0.0;
   if(FindFibo())
     {
      if(MathAbs(gEntry - gStop) < SymbolInfoDouble(_Symbol, SYMBOL_POINT))
         gErr = "entry and stop are the same";
      else
        {
         double dist = MathAbs(gEntry - gStop);
         gSide = (gEntry > gStop ? 1 : -1);
         gTP = NormalizePrice(gSide > 0 ? gEntry + dist * InpRR : gEntry - dist * InpRR);
         gLot = CalcLot(dist);
         if(gLot <= 0.0)
            gErr = "lot is zero, check risk";
         else
            gHas = true;
         gTypeText = OrderTypeText();
        }
     }
   UpdatePanel();
  }

string OrderTypeText()
  {
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(gSide > 0)
      return(gEntry < ask ? "BUY LIMIT" : "BUY STOP");
   return(gEntry > bid ? "SELL LIMIT" : "SELL STOP");
  }

double NormalizePrice(const double p)
  {
   return(NormalizeDouble(p, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS)));
  }

double NormalizeVolume(double lot)
  {
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step <= 0.0) step = 0.01;
   lot = MathFloor(lot / step) * step;
   lot = MathMax(lot, minLot);
   lot = MathMin(lot, maxLot);
   return(NormalizeDouble(lot, (step < 0.01 ? 3 : 2)));
  }

double CalcLot(const double slDistance)
  {
   if(slDistance <= 0.0) return(0.0);
   if(!InpUseRiskPct) return(NormalizeVolume(InpFixedLot));
   double riskMoney = AccountInfoDouble(ACCOUNT_BALANCE) * InpRiskPercent / 100.0;
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(tickValue <= 0.0) tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0.0 || tickValue <= 0.0) return(0.0);
   return(NormalizeVolume(riskMoney / ((slDistance / tickSize) * tickValue)));
  }

void PlaceOrder()
  {
   if(!gHas)
     {
      Print("RiskRuler: not ready - ", gErr);
      return;
     }
   if((int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) > InpMaxSpreadPts)
     {
      Print("RiskRuler: spread too high");
      return;
     }
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double minDist = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * point;
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double entry = NormalizePrice(gEntry);
   double sl = NormalizePrice(gStop);

   CTrade t;
   t.SetExpertMagicNumber(InpMagic);
   t.SetDeviationInPoints(InpSlippagePts);
   t.SetTypeFillingBySymbol(_Symbol);

   bool ok = false;
   if(gSide > 0)
     {
      if(MathAbs(ask - entry) < minDist)
         ok = t.Buy(gLot, _Symbol, ask, sl, gTP, "ruler buy");
      else
         ok = t.OrderOpen(_Symbol, (entry < ask ? ORDER_TYPE_BUY_LIMIT : ORDER_TYPE_BUY_STOP),
                          gLot, 0.0, entry, sl, gTP, ORDER_TIME_GTC, 0, "ruler buy");
     }
   else
     {
      if(MathAbs(entry - bid) < minDist)
         ok = t.Sell(gLot, _Symbol, bid, sl, gTP, "ruler sell");
      else
         ok = t.OrderOpen(_Symbol, (entry > bid ? ORDER_TYPE_SELL_LIMIT : ORDER_TYPE_SELL_STOP),
                          gLot, 0.0, entry, sl, gTP, ORDER_TIME_GTC, 0, "ruler sell");
     }
   if(ok)
     {
      PrintFormat("RiskRuler: %s entry %.5f sl %.5f tp %.5f lot %.2f", gTypeText, entry, sl, gTP, gLot);
      if(InpDeleteAfter && gFiboName != "")
         ObjectDelete(0, gFiboName);
     }
   else
      Print("RiskRuler: failed ", t.ResultRetcode(), " ", t.ResultRetcodeDescription());
  }

void CancelAllPendings()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong tk = OrderGetTicket(i);
      if(tk == 0) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      if((long)OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      CTrade t;
      t.SetExpertMagicNumber(InpMagic);
      t.OrderDelete(tk);
     }
  }

void CreatePanel()
  {
   if(!InpShowPanel) return;
   string bg = PREFIX + "bg";
   ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, bg, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, bg, OBJPROP_XDISTANCE, InpPanelX);
   ObjectSetInteger(0, bg, OBJPROP_YDISTANCE, InpPanelY);
   ObjectSetInteger(0, bg, OBJPROP_XSIZE, InpPanelW);
   ObjectSetInteger(0, bg, OBJPROP_YSIZE, InpPanelH);
   ObjectSetInteger(0, bg, OBJPROP_BGCOLOR, InpPanelBG);
   ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, bg, OBJPROP_COLOR, C'60,70,90');
   ObjectSetInteger(0, bg, OBJPROP_BACK, false);
   ObjectSetInteger(0, bg, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, bg, OBJPROP_HIDDEN, true);
   Button("btn_place", "PLACE", InpPanelX + 14, InpPanelY + InpPanelH - 78, 130, 28, InpGood);
   Button("btn_cancel", "CANCEL ALL", InpPanelX + 160, InpPanelY + InpPanelH - 78, 140, 28, InpWarn);
   Label("hint", "Draw Fibonacci: stop -> entry, then PLACE",
         InpPanelX + 14, InpPanelY + InpPanelH - 108, InpText, 8);
  }

void Button(const string key, const string text, const int x, const int y,
            const int w, const int h, const color clr)
  {
   string nm = PREFIX + key;
   if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_BUTTON, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, nm, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, nm, OBJPROP_BGCOLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, C'15,20,28');
   ObjectSetInteger(0, nm, OBJPROP_BORDER_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, 9);
   ObjectSetString(0, nm, OBJPROP_FONT, InpFont);
   ObjectSetInteger(0, nm, OBJPROP_STATE, false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetString(0, nm, OBJPROP_TEXT, text);
  }

void Label(const string key, const string text, const int x, const int y,
           const color clr, const int size)
  {
   string nm = PREFIX + "p_" + key;
   if(ObjectFind(0, nm) < 0) ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, nm, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, size);
   ObjectSetString(0, nm, OBJPROP_FONT, InpFont);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetString(0, nm, OBJPROP_TEXT, text);
  }

void UpdatePanel()
  {
   if(!InpShowPanel) return;
   int x = InpPanelX + 14, y = InpPanelY + 10, dy = 20;
   Label("title", "RISK RULER", x, y, InpWarn, 11); y += dy + 2;
   Label("fibo", "Fibo: " + (gFiboName == "" ? "-" : gFiboName), x, y, InpText, 8); y += dy;
   Label("entry", "Entry: " + (gEntry > 0.0 ? DoubleToString(gEntry, _Digits) : "-"), x, y, InpText, 9); y += dy;
   Label("stop", "Stop: " + (gStop > 0.0 ? DoubleToString(gStop, _Digits) : "-"), x, y, InpText, 9); y += dy;
   Label("tp", "Target RR " + DoubleToString(InpRR, 2) + ": " +
         (gTP > 0.0 ? DoubleToString(gTP, _Digits) : "-"), x, y, InpText, 9); y += dy;
   Label("type", "Order: " + (gHas ? gTypeText : "-"), x, y, (gHas ? InpGood : InpBad), 9); y += dy;
   Label("lot", "Lot: " + (gLot > 0.0 ? DoubleToString(gLot, 2) : "-"), x, y, InpText, 9); y += dy;
   Label("risk", (InpUseRiskPct ? "Risk: " + DoubleToString(InpRiskPercent, 2) + "%"
                                : "Fixed lot: " + DoubleToString(InpFixedLot, 2)), x, y, InpText, 8); y += dy;
   Label("state", (gHas ? "Ready" : ("Wait: " + gErr)), x, y, (gHas ? InpGood : InpWarn), 8);
   ChartRedraw(0);
  }

void DeletePanel()
  {
   int total = ObjectsTotal(0, 0, -1);
   for(int i = total - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i, 0, -1);
      if(StringFind(nm, PREFIX) == 0) ObjectDelete(0, nm);
     }
   ChartRedraw(0);
  }
//+------------------------------------------------------------------+
