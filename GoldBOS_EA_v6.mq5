//+------------------------------------------------------------------+
//|                                               GoldBOS_EA_v6.mq5  |
//|  M5 EMA trend + M1 BOS entry. Market regime RR, news filter,     |
//|  adaptive learning, risk and daily guard, chart panel,           |
//|  ICT structure drawing, and manual risk-ruler entry.            |
//+------------------------------------------------------------------+
#property copyright "Behrooz SRah"
#property version   "6.00"
#property description "Gold BOS EA v6: Persian panel and Persian input names."

#include <Trade\Trade.mqh>

input group "=== عمومی ==="
input long             InpMagic          = 20251210;   // عدد جادویی (شناسه معاملات ربات)
input ENUM_TIMEFRAMES  InpTrendTF        = PERIOD_M5;   // تایم فریم روند
input ENUM_TIMEFRAMES  InpEntryTF        = PERIOD_M1;   // تایم فریم ورود
input bool             InpEnableTrading  = true;   // معامله خودکار روشن
input int              InpMaxPositions   = 1;   // حداکثر معامله باز
input int              InpSlippagePoints = 30;   // اسلیپیج (پوینت)

input group "=== روند ==="
input int              InpFastEMA        = 11;   // EMA سریع
input int              InpSlowEMA        = 60;   // EMA کند

input group "=== شکست ساختار (BOS) ==="
input int              InpSwingBars      = 2;   // تعداد کندل سوئینگ
input int              InpLookback       = 80;   // تعداد کندل بررسی BOS
input int              InpBufferPoints   = 300;   // فاصله استاپ از سوئینگ (پوینت)

input group "=== روند و رنج و اهداف ==="
input double           InpRRTrend        = 3.0;   // ریسک به ریوارد در روند
input double           InpRRRange        = 1.5;   // ریسک به ریوارد در رنج
input double           InpADXTrendLevel  = 25.0;   // ADX مرز روند
input int              InpRangeBars      = 120;   // کندل های تشخیص رنج
input int              InpRangeMarginPts = 50;   // حاشیه رنج (پوینت)
input bool             InpCheckObstacle  = true;   // بررسی مانع جلوی مسیر

input group "=== مدیریت ریسک ==="
input double           InpRiskPercent    = 0.5;   // درصد ریسک هر معامله
input double           InpMaxDailyDD     = 2.0;   // حداکثر ضرر روزانه (درصد)
input int              InpMaxTradesDay   = 6;   // حداکثر معامله در روز

input group "=== فیلتر بازار ==="
input bool             InpUseADX         = true;   // فیلتر ADX روشن
input int              InpADXPeriod      = 14;   // دوره ADX
input double           InpMinADX         = 20.0;   // حداقل ADX
input int              InpATRPeriod      = 14;   // دوره ATR
input int              InpATRBasePeriod  = 100;   // دوره پایه ATR
input int              InpMinATRPoints   = 30;   // حداقل ATR (پوینت)
input int              InpMaxATRPoints   = 3000;   // حداکثر ATR (پوینت)
input int              InpMaxSpreadPts   = 60;   // حداکثر اسپرد (پوینت)
input int              InpSessionStart   = 0;   // ساعت شروع معامله
input int              InpSessionEnd     = 24;   // ساعت پایان معامله

input group "=== فیلتر خبر ==="
input bool             InpUseNews        = true;   // فیلتر خبر روشن
input bool             InpCloseOnNews    = true;   // بستن معاملات قبل از خبر
input int              InpNewsBeforeMin  = 15;   // دقیقه قبل از خبر
input int              InpNewsAfterMin   = 15;   // دقیقه بعد از خبر
input string           InpNewsCurrencies = "USD";   // ارزهای خبری
input bool             InpUseCalendar    = true;   // خواندن از تقویم متاتریدر
input string           InpNewsFile       = "GoldBOS_news.csv";   // فایل خبر (CSV)

input group "=== یادگیری ==="
input bool             InpUseLearning    = true;   // یادگیری از معاملات روشن
input int              InpLearnMinSamples= 20;   // حداقل نمونه برای یادگیری
input double           InpLearnMinWinRate= 45.0;   // حداقل درصد برد
input int              InpLearnMinScore  = 5;   // حداقل امتیاز
input int              InpLearnWindow    = 100;   // تعداد معامله آخر برای یادگیری
input string           InpHistFile       = "GoldBOS_history.csv";   // فایل تاریخچه معاملات

input group "=== خط کش دستی ==="
input bool             InpManualEnabled  = true;   // ورود دستی روشن
input double           InpManualRR       = 3.0;   // ریسک به ریوارد دستی
input string           InpManualFibo     = "";   // نام ابزار فیبوناچی
input int              InpManualAnchor   = 1;   // شماره نقطه فیبو (۱ = شروع)
input bool             InpManualUseRules = true;   // رعایت قواعد ربات در ورود دستی

input group "=== رسم ساختار ==="
input bool             InpDrawStructure  = true;   // رسم ساختار روی چارت
input int              InpStructSwing    = 3;   // حساسیت سوئینگ
input int              InpStructBars     = 500;   // کندل های بررسی ساختار
input bool             InpDrawOB         = true;   // رسم اوردر بلاک
input bool             InpDrawBreaker    = true;   // رسم بریکر بلاک
input bool             InpDrawMSS        = true;   // رسم MSS

input group "=== پنل ==="
input bool             InpShowPanel      = true;   // نمایش پنل
input int              InpPanelX         = 12;   // فاصله افقی پنل
input int              InpPanelY         = 24;   // فاصله عمودی پنل
input int              InpPanelW         = 320;   // عرض پنل
input int              InpPanelH         = 620;   // ارتفاع پنل
input color            InpPanelBG        = C'20,24,32';   // رنگ پس زمینه پنل
input color            InpTextColor      = C'230,235,245';   // رنگ متن
input color            InpGoodColor      = C'70,200,120';   // رنگ وضعیت خوب
input color            InpBadColor       = C'235,95,95';   // رنگ وضعیت بد
input color            InpWarnColor      = C'240,190,80';   // رنگ هشدار
input string           InpFontName       = "Tahoma";   // نام فونت

struct SFeatures
  {
   int  hour;
   int  dir;
   int  atrB;
   int  adxB;
   int  spreadB;
   int  distB;
  };

struct SHist
  {
   datetime  time;
   SFeatures f;
   int       win;
   double    r;
  };

struct SOpen
  {
   long      posId;
   SFeatures f;
   double    riskMoney;
  };

struct SNewsItem
  {
   datetime time;
   string   name;
  };

CTrade      trade;
int         hFast = INVALID_HANDLE;
int         hSlow = INVALID_HANDLE;
int         hADX  = INVALID_HANDLE;
int         hATR  = INVALID_HANDLE;
int         hATRb = INVALID_HANDLE;

SHist       gHist[];
SOpen       gOpen[];
SNewsItem   gNews[];

datetime    gLastNewsLoad = 0;
int         gLearnBlocked = 0;
int         gNewsBlocked  = 0;
int         gTargetBlocked= 0;
datetime    gLastCloseTry = 0;
string      PREFIX = "GoldBOS4_";
string      STRUCT_PREFIX = "GoldBOS4_S_";
int         gStructBias   = 0;
datetime    gLastStructBar= 0;

bool        gMReady  = false;
string      gMFibo   = "";
string      gMType   = "-";
string      gMErr    = "";
double      gMEntry  = 0.0;
double      gMStop   = 0.0;
double      gMTP     = 0.0;
double      gMLot    = 0.0;
int         gMSide   = 0;

double      gOBHi[];
double      gOBLo[];
datetime    gOBTime[];
int         gOBBull[];
string      gOBName[];
int         gOBDead[];

void RemoveBrokenBreakers(const double closePrice);

int OnInit()
  {
   trade.SetExpertMagicNumber(InpMagic);
   trade.SetDeviationInPoints(InpSlippagePoints);
   trade.SetTypeFillingBySymbol(_Symbol);

   hFast = iMA(_Symbol, InpTrendTF, InpFastEMA, 0, MODE_EMA, PRICE_CLOSE);
   hSlow = iMA(_Symbol, InpTrendTF, InpSlowEMA, 0, MODE_EMA, PRICE_CLOSE);
   hADX  = iADX(_Symbol, InpTrendTF, InpADXPeriod);
   hATR  = iATR(_Symbol, InpTrendTF, InpATRPeriod);
   hATRb = iATR(_Symbol, InpTrendTF, InpATRBasePeriod);

   if(hFast == INVALID_HANDLE || hSlow == INVALID_HANDLE ||
      hADX == INVALID_HANDLE || hATR == INVALID_HANDLE || hATRb == INVALID_HANDLE)
     {
      Print("Cannot create indicator handles");
      return(INIT_FAILED);
     }

   CleanStructureObjects();
   LoadHistory();
   RefreshNews();
   UpdateDay();
   CreatePanel();
   EventSetTimer(1);

   Print("GoldBOS v6 started on ", _Symbol, " | history: ", ArraySize(gHist),
         " | news: ", ArraySize(gNews));
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   DeletePanel();
   if(hFast != INVALID_HANDLE) IndicatorRelease(hFast);
   if(hSlow != INVALID_HANDLE) IndicatorRelease(hSlow);
   if(hADX  != INVALID_HANDLE) IndicatorRelease(hADX);
   if(hATR  != INVALID_HANDLE) IndicatorRelease(hATR);
   if(hATRb != INVALID_HANDLE) IndicatorRelease(hATRb);
  }

void OnTimer()
  {
   UpdateDay();

   if(InpUseNews && (TimeCurrent() - gLastNewsLoad > 3600))
      RefreshNews();

   ManualRefresh();
   UpdatePanel();
  }

void OnTick()
  {
   UpdateDay();

   if(InpDrawStructure)
     {
      DrawStructure();
      RemoveBrokenBreakers(iClose(_Symbol, _Period, 1));
     }

   if(InpUseNews)
     {
      string newsName = "";
      if(NewsBlocked(newsName))
        {
         if(InpCloseOnNews && (TimeCurrent() - gLastCloseTry > 5))
           {
            gLastCloseTry = TimeCurrent();
            if(CloseAllMine())
               Print("Trades closed before news: ", newsName);
           }
         gNewsBlocked++;
         return;
        }
     }

   if(!IsNewBar(InpEntryTF))
      return;

   if(!InpEnableTrading || DayLocked())
      return;

   if(GlobalVariableGet(GV("trades")) >= InpMaxTradesDay)
      return;

   if(CountMyPositions() >= InpMaxPositions)
      return;

   string reason = "";
   if(!MarketOK(reason))
      return;

   int regime = GetRegime();
   if(regime < 0)
      return;

   int trend = GetTrend();
   if(trend == 0)
      return;

   double lowRef = 0.0, highRef = 0.0;
   int bos = GetBOS(lowRef, highRef);
   if(bos == 0 || bos != trend)
      return;

   SFeatures feat = BuildFeatures(bos);

   double wr = 100.0;
   int    samples = 0;
   if(InpUseLearning && LearnBlocks(feat, wr, samples))
     {
      gLearnBlocked++;
      PrintFormat("Blocked by learning: %d trades, win %.1f%%", samples, wr);
      return;
     }

   double point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double buffer = InpBufferPoints * point;
   double rr     = (regime == 1 ? InpRRTrend : InpRRRange);

   if(bos > 0)
     {
      double ask  = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      double sl   = NormalizePrice(lowRef - buffer);
      double dist = ask - sl;
      if(dist <= 0.0) return;

      double tp = NormalizePrice(ask + dist * rr);
      if(!TargetOK(true, ask, tp, regime))
        {
         gTargetBlocked++;
         return;
        }

      double lot = CalcLot(dist);
      if(lot <= 0.0) return;

      if(trade.Buy(lot, _Symbol, ask, sl, tp, "BOS buy"))
        {
         RegisterOpen(feat, CalcRiskMoney(dist, lot));
         IncTrades();
        }
     }
   else
     {
      double bid  = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double sl   = NormalizePrice(highRef + buffer);
      double dist = sl - bid;
      if(dist <= 0.0) return;

      double tp = NormalizePrice(bid - dist * rr);
      if(!TargetOK(false, bid, tp, regime))
        {
         gTargetBlocked++;
         return;
        }

      double lot = CalcLot(dist);
      if(lot <= 0.0) return;

      if(trade.Sell(lot, _Symbol, bid, sl, tp, "BOS sell"))
        {
         RegisterOpen(feat, CalcRiskMoney(dist, lot));
         IncTrades();
        }
     }
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK)
      return;

   if(sparam == PREFIX + "m_place")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ManualPlace();
      ManualRefresh();
      UpdatePanel();
     }
   if(sparam == PREFIX + "m_cancel")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      CancelMyPendings();
      UpdatePanel();
     }
  }

void ManualRefresh()
  {
   if(!InpManualEnabled)
      return;

   gMReady = false;
   gMErr   = "";
   gMLot   = 0.0;
   gMTP    = 0.0;
   gMSide  = 0;

   string best = "";
   datetime bestTime = 0;
   int total = ObjectsTotal(0, 0, -1);
   for(int i = 0; i < total; i++)
     {
      string nm = ObjectName(0, i, 0, -1);
      if(ObjectGetInteger(0, nm, OBJPROP_TYPE) != OBJ_FIBO)
         continue;
      if(InpManualFibo != "" && StringFind(nm, InpManualFibo) < 0)
         continue;
      datetime t1 = (datetime)ObjectGetInteger(0, nm, OBJPROP_TIME, 1);
      if(t1 >= bestTime)
        {
         bestTime = t1;
         best = nm;
        }
     }

   if(best == "")
     {
      gMErr = "فیبو رسم نشده";
      return;
     }

   double a0 = ObjectGetDouble(0, best, OBJPROP_PRICE, 0);
   double a1 = ObjectGetDouble(0, best, OBJPROP_PRICE, 1);
   if(a0 <= 0.0 || a1 <= 0.0)
     {
      gMErr = "قیمت های فیبو خوانده نشد";
      return;
     }

   gMFibo = best;
   gMEntry = (InpManualAnchor == 0 ? a0 : a1);
   gMStop  = (InpManualAnchor == 0 ? a1 : a0);

   double dist = MathAbs(gMEntry - gMStop);
   if(dist <= 0.0)
     {
      gMErr = "ورود و استاپ یکی است";
      return;
     }

   gMSide = (gMEntry > gMStop ? 1 : -1);
   gMTP   = NormalizePrice(gMSide > 0 ? gMEntry + dist * InpManualRR
                                      : gMEntry - dist * InpManualRR);
   gMLot  = CalcLot(dist);
   if(gMLot <= 0.0)
     {
      gMErr = "حجم صفر است";
      return;
     }

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(gMSide > 0)
      gMType = (gMEntry < ask ? "خرید لیمیت" : "خرید استاپ");
   else
      gMType = (gMEntry > bid ? "فروش لیمیت" : "فروش استاپ");

   gMReady = true;
  }

void ManualPlace()
  {
   if(!InpManualEnabled)
      return;

   if(!gMReady)
     {
      Print("Manual: not ready - ", gMErr);
      return;
     }

   if(InpManualUseRules)
     {
      if(DayLocked())
        {
         Print("Manual blocked: daily drawdown limit");
         return;
        }
      if(GlobalVariableGet(GV("trades")) >= InpMaxTradesDay)
        {
         Print("Manual blocked: daily trade limit");
         return;
        }
      string newsName = "";
      if(InpUseNews && NewsBlocked(newsName))
        {
         Print("Manual blocked: news ", newsName);
         return;
        }
      if((int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD) > InpMaxSpreadPts)
        {
         Print("Manual blocked: spread");
         return;
        }
     }

   double point    = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double minDist  = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * point;
   double ask      = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid      = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double entry    = NormalizePrice(gMEntry);
   double sl       = NormalizePrice(gMStop);

   bool ok = false;
   if(gMSide > 0)
     {
      if(MathAbs(ask - entry) < minDist)
         ok = trade.Buy(gMLot, _Symbol, ask, sl, gMTP, "manual buy");
      else
         ok = trade.OrderOpen(_Symbol, (entry < ask ? ORDER_TYPE_BUY_LIMIT : ORDER_TYPE_BUY_STOP),
                              gMLot, 0.0, entry, sl, gMTP, ORDER_TIME_GTC, 0, "manual buy");
     }
   else
     {
      if(MathAbs(entry - bid) < minDist)
         ok = trade.Sell(gMLot, _Symbol, bid, sl, gMTP, "manual sell");
      else
         ok = trade.OrderOpen(_Symbol, (entry > bid ? ORDER_TYPE_SELL_LIMIT : ORDER_TYPE_SELL_STOP),
                              gMLot, 0.0, entry, sl, gMTP, ORDER_TIME_GTC, 0, "manual sell");
     }

   if(ok)
     {
      IncTrades();
      PrintFormat("Manual %s entry %.5f sl %.5f tp %.5f lot %.2f",
                  gMType, entry, sl, gMTP, gMLot);
     }
   else
      Print("Manual failed ", trade.ResultRetcode(), " ", trade.ResultRetcodeDescription());
  }

void CancelMyPendings()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      ulong tk = OrderGetTicket(i);
      if(tk == 0) continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol) continue;
      if((long)OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      trade.OrderDelete(tk);
     }
  }

int GetRegime()
  {
   double adx = IndVal(hADX);
   if(InpUseADX && adx < InpMinADX)
      return(-1);
   if(adx >= InpADXTrendLevel)
      return(1);
   return(0);
  }

void GetRange(double &hi, double &lo)
  {
   hi = -1.0e100;
   lo =  1.0e100;
   for(int i = 1; i <= InpRangeBars; i++)
     {
      hi = MathMax(hi, iHigh(_Symbol, InpTrendTF, i));
      lo = MathMin(lo, iLow(_Symbol, InpTrendTF, i));
     }
  }

bool TargetOK(const bool isBuy, const double entry, const double tp, const int regime)
  {
   if(tp <= 0.0)
      return(false);

   double point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double margin = InpRangeMarginPts * point;

   if(regime == 0)
     {
      double hi, lo;
      GetRange(hi, lo);
      if(isBuy)
         return(tp <= hi - margin);
      return(tp >= lo + margin);
     }

   if(!InpCheckObstacle)
      return(true);

   int sb = 3;
   for(int i = sb + 1; i <= InpRangeBars; i++)
     {
      if(isBuy)
        {
         double h  = iHigh(_Symbol, InpTrendTF, i);
         bool isSH = true;
         for(int k = 1; k <= sb; k++)
            if(iHigh(_Symbol, InpTrendTF, i - k) >= h ||
               iHigh(_Symbol, InpTrendTF, i + k) >= h)
              { isSH = false; break; }
         if(isSH && h > entry && h < tp)
            return(false);
        }
      else
        {
         double l  = iLow(_Symbol, InpTrendTF, i);
         bool isSL = true;
         for(int k = 1; k <= sb; k++)
            if(iLow(_Symbol, InpTrendTF, i - k) <= l ||
               iLow(_Symbol, InpTrendTF, i + k) <= l)
              { isSL = false; break; }
         if(isSL && l < entry && l > tp)
            return(false);
        }
     }

   return(true);
  }

void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
  {
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD)
      return;

   ulong deal = trans.deal;
   if(!HistoryDealSelect(deal))
      return;
   if((long)HistoryDealGetInteger(deal, DEAL_MAGIC) != InpMagic)
      return;
   if(HistoryDealGetString(deal, DEAL_SYMBOL) != _Symbol)
      return;

   long entry = (long)HistoryDealGetInteger(deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
      return;

   long posId = (long)HistoryDealGetInteger(deal, DEAL_POSITION_ID);

   int idx = -1;
   for(int i = 0; i < ArraySize(gOpen); i++)
      if(gOpen[i].posId == posId) { idx = i; break; }
   if(idx < 0)
      return;

   double profit = HistoryDealGetDouble(deal, DEAL_PROFIT)
                 + HistoryDealGetDouble(deal, DEAL_SWAP)
                 + HistoryDealGetDouble(deal, DEAL_COMMISSION);

   SHist rec;
   rec.time = TimeCurrent();
   rec.f    = gOpen[idx].f;
   rec.win  = (profit > 0.0 ? 1 : 0);
   rec.r    = (gOpen[idx].riskMoney > 0.0 ? profit / gOpen[idx].riskMoney : 0.0);

   int n = ArraySize(gHist);
   ArrayResize(gHist, n + 1);
   gHist[n] = rec;
   AppendHistory(rec);

   for(int i = idx; i < ArraySize(gOpen) - 1; i++)
      gOpen[i] = gOpen[i + 1];
   ArrayResize(gOpen, ArraySize(gOpen) - 1);
  }

SFeatures BuildFeatures(const int dir)
  {
   SFeatures f;
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   f.hour = dt.hour;
   f.dir  = (dir > 0 ? 1 : -1);

   double atr     = IndVal(hATR);
   double atrBase = IndVal(hATRb);
   double ratio   = (atrBase > 0.0 ? atr / atrBase : 1.0);
   f.atrB = (ratio < 0.85 ? 0 : (ratio < 1.15 ? 1 : 2));

   double adx = IndVal(hADX);
   f.adxB = (adx < 20.0 ? 0 : (adx < 30.0 ? 1 : 2));

   int spread = (int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   f.spreadB = (spread < 20 ? 0 : (spread < 40 ? 1 : 2));

   double ema  = IndVal(hSlow);
   double cl   = iClose(_Symbol, InpEntryTF, 1);
   double dist = (atr > 0.0 ? MathAbs(cl - ema) / atr : 0.0);
   f.distB = (dist < 0.5 ? 0 : (dist < 1.5 ? 1 : 2));

   return(f);
  }

int Similarity(const SFeatures &a, const SFeatures &b)
  {
   int score = 0;
   if(a.hour == b.hour)          score += 2;
   if(a.dir  == b.dir)           score += 1;
   if(a.atrB == b.atrB)          score += 1;
   if(a.adxB == b.adxB)          score += 1;
   if(a.spreadB == b.spreadB)    score += 1;
   if(a.distB == b.distB)        score += 1;
   return(score);
  }

bool LearnBlocks(const SFeatures &cur, double &winRate, int &samples)
  {
   int total = 0, wins = 0;
   int count = ArraySize(gHist);
   int from  = (count > InpLearnWindow ? count - InpLearnWindow : 0);

   for(int i = from; i < count; i++)
     {
      if(Similarity(cur, gHist[i].f) >= InpLearnMinScore)
        {
         total++;
         wins += gHist[i].win;
        }
     }

   samples = total;
   winRate = (total > 0 ? 100.0 * wins / total : 100.0);

   if(total >= InpLearnMinSamples && winRate < InpLearnMinWinRate)
      return(true);
   return(false);
  }

void LoadHistory()
  {
   ArrayResize(gHist, 0);
   int h = FileOpen(InpHistFile, FILE_READ | FILE_TXT | FILE_ANSI | FILE_SHARE_READ);
   if(h == INVALID_HANDLE)
      return;

   while(!FileIsEnding(h))
     {
      string line = FileReadString(h);
      StringTrimLeft(line);
      StringTrimRight(line);
      if(StringLen(line) < 5)
         continue;

      string p[];
      int k = StringSplit(line, ';', p);
      if(k < 9)
         continue;

      SHist rec;
      rec.time      = (datetime)StringToInteger(p[0]);
      rec.f.dir     = (int)StringToInteger(p[1]);
      rec.f.hour    = (int)StringToInteger(p[2]);
      rec.f.atrB    = (int)StringToInteger(p[3]);
      rec.f.adxB    = (int)StringToInteger(p[4]);
      rec.f.spreadB = (int)StringToInteger(p[5]);
      rec.f.distB   = (int)StringToInteger(p[6]);
      rec.win       = (int)StringToInteger(p[7]);
      rec.r         = StringToDouble(p[8]);

      int n = ArraySize(gHist);
      ArrayResize(gHist, n + 1);
      gHist[n] = rec;
     }
   FileClose(h);
  }

void AppendHistory(const SHist &rec)
  {
   int h = FileOpen(InpHistFile, FILE_READ | FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(h == INVALID_HANDLE)
      return;
   FileSeek(h, 0, SEEK_END);

   string line = IntegerToString((long)rec.time) + ";" +
                 IntegerToString(rec.f.dir) + ";" +
                 IntegerToString(rec.f.hour) + ";" +
                 IntegerToString(rec.f.atrB) + ";" +
                 IntegerToString(rec.f.adxB) + ";" +
                 IntegerToString(rec.f.spreadB) + ";" +
                 IntegerToString(rec.f.distB) + ";" +
                 IntegerToString(rec.win) + ";" +
                 DoubleToString(rec.r, 2) + "\r\n";
   FileWriteString(h, line);
   FileClose(h);
  }

void RefreshNews()
  {
   ArrayResize(gNews, 0);

   if(InpUseCalendar)
     {
      MqlCalendarValue values[];
      datetime from = TimeCurrent() - 3600 * 6;
      datetime to   = TimeCurrent() + 3600 * 48;
      int n = CalendarValueHistory(values, from, to, NULL, NULL);
      for(int i = 0; i < n; i++)
        {
         MqlCalendarEvent ev;
         if(!CalendarEventById(values[i].event_id, ev))
            continue;
         if((int)ev.importance < (int)CALENDAR_IMPORTANCE_HIGH)
            continue;

         MqlCalendarCountry c;
         if(!CalendarCountryById(ev.country_id, c))
            continue;
         if(StringFind(InpNewsCurrencies, c.currency) < 0)
            continue;

         AddNews(values[i].time, ev.name);
        }
     }

   LoadManualNews();
   SortNews();
   gLastNewsLoad = TimeCurrent();
  }

void LoadManualNews()
  {
   int h = FileOpen(InpNewsFile, FILE_READ | FILE_TXT | FILE_ANSI | FILE_SHARE_READ);
   if(h == INVALID_HANDLE)
      return;

   while(!FileIsEnding(h))
     {
      string line = FileReadString(h);
      StringTrimLeft(line);
      StringTrimRight(line);
      if(StringLen(line) < 10)
         continue;

      string p[];
      int k = StringSplit(line, ';', p);
      if(k < 1)
         continue;

      datetime t = StringToTime(p[0]);
      if(t <= 0)
         continue;

      AddNews(t, (k > 1 ? p[1] : "manual"));
     }
   FileClose(h);
  }

void AddNews(const datetime t, const string name)
  {
   if(t <= 0)
      return;
   for(int i = 0; i < ArraySize(gNews); i++)
      if(gNews[i].time == t && gNews[i].name == name)
         return;

   int n = ArraySize(gNews);
   ArrayResize(gNews, n + 1);
   gNews[n].time = t;
   gNews[n].name = name;
  }

void SortNews()
  {
   int n = ArraySize(gNews);
   for(int i = 0; i < n - 1; i++)
      for(int j = 0; j < n - 1 - i; j++)
         if(gNews[j].time > gNews[j + 1].time)
           {
            SNewsItem tmp = gNews[j];
            gNews[j] = gNews[j + 1];
            gNews[j + 1] = tmp;
           }
  }

bool NewsBlocked(string &name)
  {
   datetime now = TimeCurrent();
   for(int i = 0; i < ArraySize(gNews); i++)
     {
      datetime t = gNews[i].time;
      if(now >= (t - InpNewsBeforeMin * 60) && now <= (t + InpNewsAfterMin * 60))
        {
         name = gNews[i].name;
         return(true);
        }
     }
   return(false);
  }

string NextNewsText()
  {
   datetime now = TimeCurrent();
   for(int i = 0; i < ArraySize(gNews); i++)
      if(gNews[i].time >= now)
         return(TimeToString(gNews[i].time, TIME_MINUTES) + " " + gNews[i].name);
   return("ندارد");
  }

bool MarketOK(string &reason)
  {
   int spread = (int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   if(spread > InpMaxSpreadPts)
     {
      reason = "spread";
      return(false);
     }

   double point  = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   double atrPts = (point > 0.0 ? IndVal(hATR) / point : 0.0);
   if(atrPts < InpMinATRPoints)
     {
      reason = "low volatility";
      return(false);
     }
   if(atrPts > InpMaxATRPoints)
     {
      reason = "high volatility";
      return(false);
     }

   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(!InSession(dt.hour))
     {
      reason = "session";
      return(false);
     }
   return(true);
  }

bool InSession(const int hour)
  {
   int s = InpSessionStart;
   int e = InpSessionEnd;
   if(s == e) return(true);
   if(s < e)  return(hour >= s && hour < e);
   return(hour >= s || hour < e);
  }

double IndVal(const int handle, const int shift = 1)
  {
   double buf[];
   ArraySetAsSeries(buf, true);
   if(handle == INVALID_HANDLE)
      return(0.0);
   if(CopyBuffer(handle, 0, shift, 1, buf) <= 0)
      return(0.0);
   return(buf[0]);
  }

bool IsNewBar(ENUM_TIMEFRAMES tf)
  {
   static datetime last = 0;
   datetime t = iTime(_Symbol, tf, 0);
   if(t == last)
      return(false);
   last = t;
   return(true);
  }

int GetTrend()
  {
   double fast = IndVal(hFast);
   double slow = IndVal(hSlow);
   if(fast <= 0.0 || slow <= 0.0)
      return(0);
   if(fast > slow) return(1);
   if(fast < slow) return(-1);
   return(0);
  }

bool IsSwingHigh(const int i)
  {
   double h = iHigh(_Symbol, InpEntryTF, i);
   for(int k = 1; k <= InpSwingBars; k++)
     {
      if(iHigh(_Symbol, InpEntryTF, i - k) >= h) return(false);
      if(iHigh(_Symbol, InpEntryTF, i + k) >= h) return(false);
     }
   return(true);
  }

bool IsSwingLow(const int i)
  {
   double l = iLow(_Symbol, InpEntryTF, i);
   for(int k = 1; k <= InpSwingBars; k++)
     {
      if(iLow(_Symbol, InpEntryTF, i - k) <= l) return(false);
      if(iLow(_Symbol, InpEntryTF, i + k) <= l) return(false);
     }
   return(true);
  }

int LastSwingHighIndex()
  {
   int start = InpSwingBars + 2;
   int end   = start + InpLookback;
   for(int i = start; i <= end; i++)
      if(IsSwingHigh(i))
         return(i);
   return(-1);
  }

int LastSwingLowIndex()
  {
   int start = InpSwingBars + 2;
   int end   = start + InpLookback;
   for(int i = start; i <= end; i++)
      if(IsSwingLow(i))
         return(i);
   return(-1);
  }

int GetBOS(double &refLow, double &refHigh)
  {
   double c1 = iClose(_Symbol, InpEntryTF, 1);
   double c2 = iClose(_Symbol, InpEntryTF, 2);

   int sh = LastSwingHighIndex();
   if(sh > 0)
     {
      double level = iHigh(_Symbol, InpEntryTF, sh);
      if(c2 <= level && c1 > level)
        {
         double low = iLow(_Symbol, InpEntryTF, 1);
         for(int i = 2; i <= sh; i++)
            low = MathMin(low, iLow(_Symbol, InpEntryTF, i));
         refLow = low;
         return(1);
        }
     }

   int sl = LastSwingLowIndex();
   if(sl > 0)
     {
      double level = iLow(_Symbol, InpEntryTF, sl);
      if(c2 >= level && c1 < level)
        {
         double high = iHigh(_Symbol, InpEntryTF, 1);
         for(int i = 2; i <= sl; i++)
            high = MathMax(high, iHigh(_Symbol, InpEntryTF, i));
         refHigh = high;
         return(-1);
        }
     }
   return(0);
  }

double CalcLot(const double slDistance)
  {
   if(slDistance <= 0.0)
      return(0.0);
   double balance   = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskMoney = balance * InpRiskPercent / 100.0;
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(tickValue <= 0.0) tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0.0 || tickValue <= 0.0)
      return(0.0);

   double lot = riskMoney / ((slDistance / tickSize) * tickValue);
   return(NormalizeVolume(lot));
  }

double CalcRiskMoney(const double slDistance, const double lot)
  {
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(tickValue <= 0.0) tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0.0 || tickValue <= 0.0)
      return(0.0);
   return((slDistance / tickSize) * tickValue * lot);
  }

double NormalizeVolume(double lot)
  {
   double minLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double stepLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(stepLot <= 0.0) stepLot = 0.01;

   lot = MathFloor(lot / stepLot) * stepLot;
   lot = MathMax(lot, minLot);
   lot = MathMin(lot, maxLot);
   return(NormalizeDouble(lot, (stepLot < 0.01 ? 3 : 2)));
  }

double NormalizePrice(const double price)
  {
   return(NormalizeDouble(price, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS)));
  }

int CountMyPositions()
  {
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if((long)PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      count++;
     }
   return(count);
  }

bool CloseAllMine()
  {
   bool closed = false;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if((long)PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      if(trade.PositionClose(ticket, InpSlippagePoints))
         closed = true;
     }
   return(closed);
  }

void RegisterOpen(const SFeatures &f, const double riskMoney)
  {
   for(int i = 0; i < PositionsTotal(); i++)
     {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0) continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol) continue;
      if((long)PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;

      long pid = (long)PositionGetInteger(POSITION_IDENTIFIER);
      bool exists = false;
      for(int j = 0; j < ArraySize(gOpen); j++)
         if(gOpen[j].posId == pid) { exists = true; break; }

      if(!exists)
        {
         int n = ArraySize(gOpen);
         ArrayResize(gOpen, n + 1);
         gOpen[n].posId     = pid;
         gOpen[n].f         = f;
         gOpen[n].riskMoney = riskMoney;
        }
     }
  }

string GV(const string name)
  {
   return(PREFIX + _Symbol + "_" + IntegerToString(InpMagic) + "_" + name);
  }

void UpdateDay()
  {
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   int today = dt.year * 1000 + dt.day_of_year;

   if((int)GlobalVariableGet(GV("day")) != today)
     {
      GlobalVariableSet(GV("day"), (double)today);
      GlobalVariableSet(GV("start"), AccountInfoDouble(ACCOUNT_BALANCE));
      GlobalVariableSet(GV("trades"), 0);
     }
  }

void IncTrades()
  {
   GlobalVariableSet(GV("trades"), GlobalVariableGet(GV("trades")) + 1.0);
  }

double DayDD()
  {
   double start = GlobalVariableGet(GV("start"));
   if(start <= 0.0)
      return(0.0);
   return((start - AccountInfoDouble(ACCOUNT_EQUITY)) / start * 100.0);
  }

bool DayLocked()
  {
   return(DayDD() >= InpMaxDailyDD);
  }

void CreatePanel()
  {
   if(!InpShowPanel)
      return;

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

   if(InpManualEnabled)
     {
      PanelButton("m_place", "ثبت", InpPanelX + 14, InpPanelY + InpPanelH - 40, 130, 28, InpGoodColor);
      PanelButton("m_cancel", "لغو همه", InpPanelX + 158, InpPanelY + InpPanelH - 40, 148, 28, InpWarnColor);
     }
  }

void PanelButton(const string key, const string text, const int x, const int y,
                 const int w, const int h, const color clr)
  {
   string obj = PREFIX + key;
   if(ObjectFind(0, obj) < 0)
      ObjectCreate(0, obj, OBJ_BUTTON, 0, 0, 0);

   ObjectSetInteger(0, obj, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, obj, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, obj, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, obj, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, obj, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, obj, OBJPROP_BGCOLOR, clr);
   ObjectSetInteger(0, obj, OBJPROP_COLOR, C'15,20,28');
   ObjectSetInteger(0, obj, OBJPROP_BORDER_COLOR, clr);
   ObjectSetInteger(0, obj, OBJPROP_FONTSIZE, 9);
   ObjectSetString(0, obj, OBJPROP_FONT, InpFontName);
   ObjectSetInteger(0, obj, OBJPROP_STATE, false);
   ObjectSetInteger(0, obj, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, obj, OBJPROP_HIDDEN, true);
   ObjectSetString(0, obj, OBJPROP_TEXT, text);
  }

void PanelLine(const string name, const string text, const int x, const int y,
               const color clr, const int size)
  {
   string obj = PREFIX + "p_" + name;
   if(ObjectFind(0, obj) < 0)
      ObjectCreate(0, obj, OBJ_LABEL, 0, 0, 0);

   ObjectSetInteger(0, obj, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, obj, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, obj, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, obj, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, obj, OBJPROP_FONTSIZE, size);
   ObjectSetInteger(0, obj, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, obj, OBJPROP_HIDDEN, true);
   ObjectSetString(0, obj, OBJPROP_FONT, InpFontName);
   ObjectSetString(0, obj, OBJPROP_TEXT, text);
  }

void UpdatePanel()
  {
   if(!InpShowPanel)
      return;

   int x  = InpPanelX + 12;
   int y  = InpPanelY + 10;
   int dy = 22;
   int fs = 9;

   PanelLine("title", "GoldBOS EA نسخه ۶", x, y, InpTextColor, 11);
   y += dy;

   PanelLine("symbol", "نماد: " + _Symbol, x, y, InpTextColor, fs);
   y += dy;

   int trend = GetTrend();
   string tTxt = "بدون روند";
   color  tClr = InpTextColor;
   if(trend > 0) { tTxt = "صعودی";   tClr = InpGoodColor; }
   if(trend < 0) { tTxt = "نزولی"; tClr = InpBadColor;  }
   PanelLine("trend", "روند M5: " + tTxt, x, y, tClr, fs);
   y += dy;

   int regime = GetRegime();
   string rTxt = "رنج (RR " + DoubleToString(InpRRRange, 2) + ")";
   color  rClr = InpWarnColor;
   if(regime == 1) { rTxt = "روند (RR " + DoubleToString(InpRRTrend, 2) + ")"; rClr = InpGoodColor; }
   if(regime < 0)  { rTxt = "ضعیف - معامله نکن"; rClr = InpBadColor; }
   PanelLine("regime", "بازار: " + rTxt, x, y, rClr, fs);
   y += dy;

   double adx = IndVal(hADX);
   double atr = IndVal(hATR);
   double atrPts = atr / SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   PanelLine("adx", "ADX: " + DoubleToString(adx, 1) + "  ATR: " +
             DoubleToString(atrPts, 0) + " پوینت", x, y, InpTextColor, fs);
   y += dy;

   int spread = (int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   color sClr = (spread > InpMaxSpreadPts ? InpBadColor : InpTextColor);
   PanelLine("spread", "اسپرد: " + IntegerToString(spread) + " پوینت", x, y, sClr, fs);
   y += dy;

   string newsName = "";
   bool   nBlocked = (InpUseNews && NewsBlocked(newsName));
   color  nClr = (nBlocked ? InpBadColor : InpTextColor);
   PanelLine("news", "خبر: " + (nBlocked ? ("بسته - " + newsName) : "آزاد"),
             x, y, nClr, fs);
   y += dy;

   PanelLine("nextnews", "خبر بعدی: " + NextNewsText(), x, y, InpTextColor, fs);
   y += dy;

   PanelLine("risk", "ریسک " + DoubleToString(InpRiskPercent, 2) + "%", x, y, InpTextColor, fs);
   y += dy;

   PanelLine("pos", "باز: " + IntegerToString(CountMyPositions()) + "/" +
             IntegerToString(InpMaxPositions) + "  امروز: " +
             IntegerToString((int)GlobalVariableGet(GV("trades"))) + "/" +
             IntegerToString(InpMaxTradesDay), x, y, InpTextColor, fs);
   y += dy;

   double dd = DayDD();
   color ddClr = (dd >= InpMaxDailyDD ? InpBadColor : InpGoodColor);
   PanelLine("dd", "ضرر روزانه: " + DoubleToString(dd, 2) + "% / " +
             DoubleToString(InpMaxDailyDD, 2) + "%", x, y, ddClr, fs);
   y += dy;

   int learned = ArraySize(gHist);
   int wins = 0;
   for(int i = 0; i < learned; i++) wins += gHist[i].win;
   double wr = (learned > 0 ? 100.0 * wins / learned : 0.0);
   PanelLine("learn", "یادگیری: " + IntegerToString(learned) + "  برد " +
             DoubleToString(wr, 1) + "%", x, y, InpTextColor, fs);
   y += dy;

   PanelLine("blocked", "بلاک: یادگیری " + IntegerToString(gLearnBlocked) +
             "  خبر " + IntegerToString(gNewsBlocked) +
             "  هدف " + IntegerToString(gTargetBlocked), x, y, InpWarnColor, fs);
   y += dy;

   string state = "فعال";
   color  stClr = InpGoodColor;
   if(!InpEnableTrading)       { state = "توقف (تنظیمات)"; stClr = InpTextColor; }
   else if(DayLocked())        { state = "قفل: ضرر روزانه"; stClr = InpBadColor; }
   else if(nBlocked)           { state = "قفل: خبر";     stClr = InpBadColor; }
   else if(regime < 0)         { state = "صبر: بازار ضعیف"; stClr = InpWarnColor; }
   PanelLine("state", "وضعیت: " + state, x, y, stClr, fs);
   y += dy;

   PanelLine("equity", "اکوییتی: " + DoubleToString(AccountInfoDouble(ACCOUNT_EQUITY), 2),
             x, y, InpTextColor, fs);
   y += dy;

   if(!InpManualEnabled)
     {
      ChartRedraw(0);
      return;
     }

   y += 6;
   PanelLine("m_title", "خط کش دستی (فیبو بعد ثبت)", x, y, InpWarnColor, 10);
   y += dy;

   if(!gMReady)
     {
      PanelLine("m_state", "فیبو را رسم کن، بعد ثبت را بزن", x, y, InpWarnColor, 8);
      y += dy;
      PanelLine("m_err", "پیام: " + gMErr, x, y, InpBadColor, 8);
      ChartRedraw(0);
      return;
     }

   PanelLine("m_entry", "ورود: " + DoubleToString(gMEntry, _Digits), x, y, InpTextColor, fs);
   y += dy;
   PanelLine("m_stop", "استاپ: " + DoubleToString(gMStop, _Digits), x, y, InpTextColor, fs);
   y += dy;
   PanelLine("m_tp", "هدف RR " + DoubleToString(InpManualRR, 2) + ": " +
             DoubleToString(gMTP, _Digits), x, y, InpGoodColor, fs);
   y += dy;
   PanelLine("m_order", gMType + "  حجم " + DoubleToString(gMLot, 2), x, y, InpGoodColor, fs);

   ChartRedraw(0);
  }

void DeletePanel()
  {
   int total = ObjectsTotal(0, 0, -1);
   for(int i = total - 1; i >= 0; i--)
     {
      string name = ObjectName(0, i, 0, -1);
      if(StringFind(name, PREFIX) == 0)
         ObjectDelete(0, name);
     }
   ChartRedraw(0);
  }

int PeriodMask(const ENUM_TIMEFRAMES tf)
  {
   switch(tf)
     {
      case PERIOD_M1:  return(OBJ_PERIOD_M1);
      case PERIOD_M5:  return(OBJ_PERIOD_M5);
      case PERIOD_M15: return(OBJ_PERIOD_M15);
      case PERIOD_M30: return(OBJ_PERIOD_M30);
      case PERIOD_H1:  return(OBJ_PERIOD_H1);
      case PERIOD_H4:  return(OBJ_PERIOD_H4);
      case PERIOD_D1:  return(OBJ_PERIOD_D1);
      case PERIOD_W1:  return(OBJ_PERIOD_W1);
      case PERIOD_MN1: return(OBJ_PERIOD_MN1);
     }
   return(OBJ_ALL_PERIODS);
  }

void CleanStructureObjects()
  {
   int total = ObjectsTotal(0, 0, -1);
   for(int i = total - 1; i >= 0; i--)
     {
      string nm = ObjectName(0, i, 0, -1);
      if(StringFind(nm, STRUCT_PREFIX) == 0)
         ObjectDelete(0, nm);
     }
   ArrayResize(gOBHi, 0);
   ArrayResize(gOBLo, 0);
   ArrayResize(gOBTime, 0);
   ArrayResize(gOBBull, 0);
   ArrayResize(gOBName, 0);
   ArrayResize(gOBDead, 0);
   ChartRedraw(0);
  }

bool StructSwingHigh(const int i)
  {
   double h = iHigh(_Symbol, _Period, i);
   if(h <= 0.0) return(false);
   for(int k = 1; k <= InpStructSwing; k++)
     {
      if(iHigh(_Symbol, _Period, i - k) >= h) return(false);
      if(iHigh(_Symbol, _Period, i + k) >= h) return(false);
     }
   return(true);
  }

bool StructSwingLow(const int i)
  {
   double l = iLow(_Symbol, _Period, i);
   if(l <= 0.0) return(false);
   for(int k = 1; k <= InpStructSwing; k++)
     {
      if(iLow(_Symbol, _Period, i - k) <= l) return(false);
      if(iLow(_Symbol, _Period, i + k) <= l) return(false);
     }
   return(true);
  }

void DrawStructLabel(const string key, const datetime t, const double price,
                     const string text, const color clr)
  {
   string nm = STRUCT_PREFIX + "L_" + key;
   if(ObjectFind(0, nm) < 0 && !ObjectCreate(0, nm, OBJ_TEXT, 0, t, price))
      return;

   ObjectSetString(0, nm, OBJPROP_TEXT, text);
   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, 8);
   ObjectSetString(0, nm, OBJPROP_FONT, InpFontName);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR, ANCHOR_LEFT_LOWER);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, nm, OBJPROP_TIMEFRAMES, PeriodMask(_Period));
  }

void DrawStructLine(const string key, const datetime t1, const double p,
                    const datetime t2, const color clr, const ENUM_LINE_STYLE style)
  {
   string nm = STRUCT_PREFIX + "T_" + key;
   if(ObjectFind(0, nm) < 0 && !ObjectCreate(0, nm, OBJ_TREND, 0, t1, p, t2, p))
      return;

   ObjectSetInteger(0, nm, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, nm, OBJPROP_STYLE, style);
   ObjectSetInteger(0, nm, OBJPROP_WIDTH, 1);
   ObjectSetInteger(0, nm, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, nm, OBJPROP_TIMEFRAMES, PeriodMask(_Period));
  }

void DrawOBRect(const int idx, const bool bullish)
  {
   datetime t1 = iTime(_Symbol, _Period, idx);
   datetime t2 = iTime(_Symbol, _Period, 0) + PeriodSeconds(_Period) * 10;
   double hi = iHigh(_Symbol, _Period, idx);
   double lo = iLow(_Symbol, _Period, idx);
   string nm = STRUCT_PREFIX + (bullish ? "OBu_" : "OBd_") + IntegerToString((long)t1);

   for(int i = 0; i < ArraySize(gOBName); i++)
      if(gOBName[i] == nm)
         return;

   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_RECTANGLE, 0, t1, hi, t2, lo))
         return;
      ObjectSetInteger(0, nm, OBJPROP_COLOR, (bullish ? C'70,140,235' : C'235,120,70'));
      ObjectSetInteger(0, nm, OBJPROP_FILL, true);
      ObjectSetInteger(0, nm, OBJPROP_BACK, true);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, nm, OBJPROP_TIMEFRAMES, PeriodMask(_Period));
     }

   int n = ArraySize(gOBName);
   ArrayResize(gOBHi, n + 1);
   ArrayResize(gOBLo, n + 1);
   ArrayResize(gOBTime, n + 1);
   ArrayResize(gOBBull, n + 1);
   ArrayResize(gOBName, n + 1);
   ArrayResize(gOBDead, n + 1);

   gOBHi[n]   = hi;
   gOBLo[n]   = lo;
   gOBTime[n] = t1;
   gOBBull[n] = (bullish ? 1 : 0);
   gOBName[n] = nm;
   gOBDead[n] = 0;
  }

void CheckBreakers(const double closePrice, const int dir)
  {
   if(!InpDrawBreaker)
      return;

   for(int i = 0; i < ArraySize(gOBName); i++)
     {
      if(gOBDead[i] != 0)
         continue;

      bool violated = false;
      if(dir > 0 && gOBBull[i] == 0 && closePrice > gOBHi[i])
         violated = true;
      if(dir < 0 && gOBBull[i] == 1 && closePrice < gOBLo[i])
         violated = true;

      if(!violated)
         continue;

      gOBDead[i] = 1;
      ObjectSetInteger(0, gOBName[i], OBJPROP_COLOR, C'150,150,150');
      ObjectSetInteger(0, gOBName[i], OBJPROP_FILL, false);
      DrawStructLabel("BRK" + IntegerToString(i), gOBTime[i], gOBHi[i],
                       "Breaker", C'150,150,150');
     }
  }

//+------------------------------------------------------------------+
//| A breaker block is deleted as soon as a closed candle goes        |
//| through it the other way. Only closed candles are used.           |
//+------------------------------------------------------------------+
void RemoveBrokenBreakers(const double closePrice)
  {
   if(!InpDrawBreaker || closePrice <= 0.0)
      return;

   bool changed = false;
   for(int i = 0; i < ArraySize(gOBName); i++)
     {
      if(gOBDead[i] != 1)
         continue;

      bool broken = false;
      if(gOBBull[i] == 0 && closePrice < gOBLo[i])
         broken = true;
      if(gOBBull[i] == 1 && closePrice > gOBHi[i])
         broken = true;

      if(!broken)
         continue;

      gOBDead[i] = 2;
      ObjectDelete(0, gOBName[i]);
      ObjectDelete(0, STRUCT_PREFIX + "L_BRK" + IntegerToString(i));
      changed = true;
     }

   if(changed)
      ChartRedraw(0);
  }

void DrawStructure()
  {
   if(!InpDrawStructure)
      return;

   datetime curBar = iTime(_Symbol, _Period, 0);
   if(curBar == 0 || curBar == gLastStructBar)
      return;
   gLastStructBar = curBar;

   int sb      = InpStructSwing;
   int maxBars = InpStructBars;

   double   lastHigh = 0.0, lastLow = 0.0;
   datetime lastHighTime = 0, lastLowTime = 0;
   int      bias = 0;

   for(int i = maxBars; i >= sb + 1; i--)
     {
      datetime bt = iTime(_Symbol, _Period, i);
      double   c  = iClose(_Symbol, _Period, i);
      if(bt <= 0 || c <= 0.0)
         continue;

      if(StructSwingHigh(i))
        {
         lastHigh     = iHigh(_Symbol, _Period, i);
         lastHighTime = bt;
        }
      if(StructSwingLow(i))
        {
         lastLow     = iLow(_Symbol, _Period, i);
         lastLowTime = bt;
        }

      if(lastHigh > 0.0 && c > lastHigh)
        {
         string tag = (bias == -1 && InpDrawMSS ? "MSS" : "BOS");
         color  clr = (bias == -1 ? C'240,190,80' : C'70,140,235');

         DrawStructLine("BU_" + IntegerToString((long)bt), lastHighTime, lastHigh, bt, clr, STYLE_DOT);
         DrawStructLabel("BU_" + IntegerToString((long)bt), bt, lastHigh, tag, clr);
         CheckBreakers(c, 1);

         if(InpDrawOB)
            for(int j = i + 1; j <= i + 15 && j < maxBars; j++)
               if(iClose(_Symbol, _Period, j) < iOpen(_Symbol, _Period, j))
                 {
                  DrawOBRect(j, true);
                  break;
                 }

         bias = 1;
         lastHigh = 0.0;
        }

      if(lastLow > 0.0 && c < lastLow)
        {
         string tag = (bias == 1 && InpDrawMSS ? "MSS" : "BOS");
         color  clr = (bias == 1 ? C'240,190,80' : C'235,95,95');

         DrawStructLine("BD_" + IntegerToString((long)bt), lastLowTime, lastLow, bt, clr, STYLE_DOT);
         DrawStructLabel("BD_" + IntegerToString((long)bt), bt, lastLow, tag, clr);
         CheckBreakers(c, -1);

         if(InpDrawOB)
            for(int j = i + 1; j <= i + 15 && j < maxBars; j++)
               if(iClose(_Symbol, _Period, j) > iOpen(_Symbol, _Period, j))
                 {
                  DrawOBRect(j, false);
                  break;
                 }

         bias = -1;
         lastLow = 0.0;
        }
     }

   ChartRedraw(0);
  }
//+------------------------------------------------------------------+
