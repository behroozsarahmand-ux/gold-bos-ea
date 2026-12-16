//+------------------------------------------------------------------+
//|  behrooz_BOS_2USD_SL_6USD_TP_v1.mq5                              |
//|  behrooz - BOS M1 | حد ضرر ثابت ۲ دلار | حد سود ثابت ۶ دلار      |
//+------------------------------------------------------------------+
#property copyright "behrooz - BOS 2$ SL / 6$ TP v1.00"
#property link      ""
#property version   "1.00"
#property description "ربات مستقل BOS روی M1: ورود با تشکیل BOS در جهت روند EMA 11/60، حد ضرر ۲ دلار و حد سود ۶ دلار، حجم ثابت قابل تنظیم"

#include <Trade/Trade.mqh>

CTrade trade;

//===================== ورودی‌ها =====================
input group "=== حجم و حد ضرر و حد سود (دلاری) ==="
input double InpLots            = 0.01;    // حجم ثابت معامله (لات)
input double InpSL_USD          = 2.0;     // ضرر هر معامله با خوردن حد ضرر (دلار)
input double InpTP_USD          = 6.0;     // سود هر معامله با خوردن حد سود (دلار)
input int    InpEntryShiftPts   = 0;       // جابه‌جایی نقطه ورود (پوینت): مثبت = ورود بالاتر از قیمت فعلی، منفی = ورود پایین‌تر، ۰ = ورود مارکت همان لحظه
input int    InpValidBars       = 30;      // اعتبار سفارش معلق بعد از سیگنال (تعداد کندل M1)؛ ۰ = بدون انقضا
input int    InpMaxOpen         = 3;       // حداکثر تعداد معامله باز هم‌زمان
input long   InpMagic          = 20261216; // مجیک نامبر (مثل بقیه استراتژی‌ها باید در EAهای دیگر فرق داشته باشد)
input string InpComment        = "BOS_2_6";// پیشوند کامنت معاملات

input group "=== BOS روی تایم یک دقیقه ==="
input int    InpSwingLen        = 5;       // طول سوینگ زیگزاگ BOS روی M1 (مثل ربات اصلی: ۵)
input int    InpScanBars        = 800;     // تعداد کندل بسته‌شدهٔ M1 برای تشخیص ساختار

input group "=== روند: میانگین‌های ۱۱ و ۶۰ ==="
input ENUM_TIMEFRAMES    InpTrendTF    = PERIOD_M1;   // تایم فریم میانگین‌های جهت روند
input int                InpMAFast     = 11;          // دوره میانگین سریع
input int                InpMASlow     = 60;          // دوره میانگین کند
input ENUM_MA_METHOD     InpMAMethod   = MODE_EMA;    // نوع میانگین (طبق عکس: Exponential)
input ENUM_APPLIED_PRICE InpMAPrice    = PRICE_CLOSE; // قیمت میانگین (طبق عکس: Close)
input bool               InpMASlope    = true;        // شیب هر دو میانگین هم‌جهت باشد
input bool               InpUsePriceMA = true;        // قیمت بستهٔ کندل BOS بالای میانگین ۱۱ (خرید) یا پایین آن (فروش) باشد
input int                InpPriceMAPeriod = 11;       // دوره میانگین شرط قیمت

//===================== متغیرهای سراسری =====================
int      g_hFast   = INVALID_HANDLE;
int      g_hSlow   = INVALID_HANDLE;
int      g_hPrice  = INVALID_HANDLE;
datetime g_lastBar = 0;
datetime g_lastSig = 0;
datetime g_pendExpire = 0;
string   g_pendSym = "";

//===================== توابع کمکی =====================
double NormPrice(const double p)
  {
   const double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   if(ts <= 0.0)
      return(NormalizeDouble(p, _Digits));
   return(NormalizeDouble(MathRound(p / ts) * ts, _Digits));
  }

double NormLots(double lots)
  {
   const double mn = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   const double mx = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   const double st = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(st > 0.0)
      lots = MathRound(lots / st) * st;
   if(lots < mn)
      lots = mn;
   if(mx > 0.0 && lots > mx)
      lots = mx;
   return(lots);
  }

//--- تبدیل مبلغ دلاری به فاصلهٔ قیمتی با توجه به حجم و مشخصات نماد
double UsdToDistance(const double usd, const double lots)
  {
   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickVal  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickVal <= 0.0)
      tickVal = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_PROFIT);
   if(tickSize <= 0.0 || tickVal <= 0.0 || lots <= 0.0)
      return(0.0);
   const double perPrice = tickVal / tickSize * lots; // دلار سود به ازای هر ۱ واحد قیمت
   if(perPrice <= 0.0)
      return(0.0);
   double d = usd / perPrice;
   d = MathRound(d / tickSize) * tickSize;
   return(d);
  }

int TrendDir()
  {
   if(g_hFast == INVALID_HANDLE || g_hSlow == INVALID_HANDLE)
      return(0);
   const int n = 1;
   double f[], s[];
   ArraySetAsSeries(f, true);
   ArraySetAsSeries(s, true);
   if(CopyBuffer(g_hFast, 0, 1, n + 1, f) != n + 1 || CopyBuffer(g_hSlow, 0, 1, n + 1, s) != n + 1)
      return(0);
   bool up = (f[0] > s[0]);
   bool dn = (f[0] < s[0]);
   if(InpMASlope)
     {
      up = up && (f[0] > f[n]) && (s[0] > s[n]);
      dn = dn && (f[0] < f[n]) && (s[0] < s[n]);
     }
   return(up ? 1 : (dn ? -1 : 0));
  }

int CountOpen()
  {
   int c = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      const ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic)
         continue;
      c++;
     }
   return(c);
  }

int CountPending()
  {
   int c = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      const ulong tk = OrderGetTicket(i);
      if(tk == 0)
         continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol)
         continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic)
         continue;
      c++;
     }
   return(c);
  }

void CancelPendings()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      const ulong tk = OrderGetTicket(i);
      if(tk == 0)
         continue;
      if(OrderGetString(ORDER_SYMBOL) != _Symbol)
         continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic)
         continue;
      trade.OrderDelete(tk);
     }
   g_pendExpire = 0;
   g_pendSym = "";
  }

//--- سیگنال BOS کندل بستهٔ آخر M1 (همان منطق زیگزاگ ربات اصلی؛ فقط رویداد BOS)
bool BosSignal(bool &isBuy, double &sigClose, datetime &sigBar)
  {
   const int left = MathMax(2, InpSwingLen);
   MqlRates rr[];
   ArraySetAsSeries(rr, false);
   const int got = CopyRates(_Symbol, PERIOD_M1, 1, MathMax(300, InpScanBars), rr); // فقط کندل‌های بسته‌شده
   if(got < left + 30)
      return(false);
   int    zd[50];
   double zy[50];
   for(int i = 0; i < 50; i++)
     {
      zd[i] = 0;
      zy[i] = 0.0;
     }
   int  dirM = 0;
   bool hasBosBl = false, hasBosBr = false;
   double lastBosBlY = 0.0, lastBosBrY = 0.0, lastMssBlY = 0.0, lastMssBrY = 0.0;
   bool found = false;
   for(int k = left + 1; k < got; k++)
     {
      const int c = k - 1;
      bool isPh = (rr[c].high > rr[k].high);
      for(int q = 1; q <= left && isPh; q++)
         if(rr[c - q].high > rr[c].high)
            isPh = false;
      if(isPh)
        {
         double y2 = rr[c].high;
         if(zd[0] < 1)
           {
            for(int i = 49; i > 0; i--)
              {
               zd[i] = zd[i - 1];
               zy[i] = zy[i - 1];
              }
            zd[0] = 1;
            zy[0] = y2;
           }
         else
            if(zd[0] == 1 && y2 > zy[0])
               zy[0] = y2;
        }
      bool isPl = (rr[c].low < rr[k].low);
      for(int q = 1; q <= left && isPl; q++)
         if(rr[c - q].low < rr[c].low)
            isPl = false;
      if(isPl)
        {
         double y2 = rr[c].low;
         if(zd[0] > -1)
           {
            for(int i = 49; i > 0; i--)
              {
               zd[i] = zd[i - 1];
               zy[i] = zy[i - 1];
              }
            zd[0] = -1;
            zy[0] = y2;
           }
         else
            if(zd[0] == -1 && y2 < zy[0])
               zy[0] = y2;
        }
      const int    iH = (zd[2] == 1)  ? 2 : 1;
      const int    iL = (zd[2] == -1) ? 2 : 1;
      const double cl = rr[k].close;
      int    ev = 0; // ۱ MSS صعودی | ۲ MSS نزولی | ۳ BOS صعودی | ۴ BOS نزولی
      if(cl > zy[iH] && zd[iH] == 1 && dirM < 1)
        {
         dirM = 1;
         lastMssBlY = zy[iH];
         ev = 1;
        }
      else
         if(cl < zy[iL] && zd[iL] == -1 && dirM > -1)
           {
            dirM = -1;
            lastMssBrY = zy[iL];
            ev = 2;
           }
         else
            if(dirM == 1 && zd[iH] != 0 && cl > zy[iH])
              {
               bool ok = hasBosBl ? (zy[iH] != lastBosBlY && zy[iH] != lastMssBlY) : (zy[iH] != lastMssBlY);
               if(ok)
                 {
                  lastBosBlY = zy[iH];
                  hasBosBl = true;
                  ev = 3;
                 }
              }
            else
               if(dirM == -1 && zd[iL] != 0 && cl < zy[iL])
                 {
                  bool ok = hasBosBr ? (zy[iL] != lastBosBrY && zy[iL] != lastMssBrY) : (zy[iL] != lastMssBrY);
                  if(ok)
                    {
                     lastBosBrY = zy[iL];
                     hasBosBr = true;
                     ev = 4;
                    }
                 }
      if(k == got - 1 && (ev == 3 || ev == 4))
        {
         isBuy  = (ev == 3);
         sigClose = cl;
         sigBar = rr[k].time;
         found = true;
        }
     }
   return(found);
  }

//===================== ورود =====================
void TryEnter()
  {
   bool isBuy = false;
   double sigClose = 0.0;
   datetime sigBar = 0;
   if(!BosSignal(isBuy, sigClose, sigBar))
      return;
   if(sigBar == g_lastSig)
      return;

   //--- جهت روند از میانگین‌های ۱۱ و ۶۰ (طبق عکس: EMA روی Close)
   const int tr = TrendDir();
   if(isBuy ? (tr <= 0) : (tr >= 0))
     {
      Print("[BOS] سیگنال ", (isBuy ? "خرید" : "فروش"), " به دلیل خلاف جهت بودن میانگین‌های ", IntegerToString(InpMAFast), "/", IntegerToString(InpMASlow), " رد شد");
      return;
     }

   //--- شرط قیمت نسبت به میانگین ۱۱
   if(InpUsePriceMA)
     {
      double m[1];
      if(g_hPrice == INVALID_HANDLE || CopyBuffer(g_hPrice, 0, 1, 1, m) != 1)
        {
         Print("[BOS] میانگین شرط قیمت آماده نیست");
         return;
        }
      if(isBuy ? (sigClose <= m[0]) : (sigClose >= m[0]))
        {
         Print("[BOS] سیگنال ", (isBuy ? "خرید" : "فروش"), " رد شد: قیمت نسبت به میانگین ", IntegerToString(InpPriceMAPeriod), (isBuy ? " بالا نیست" : " پایین نیست"));
         return;
        }
     }

   if(CountOpen() >= MathMax(1, InpMaxOpen))
     {
      Print("[BOS] سیگنال رد شد: به سقف معامله باز (", IntegerToString(InpMaxOpen), ") رسیدیم");
      return;
     }

   const double lots = NormLots(InpLots);
   if(lots <= 0.0)
     {
      Print("[BOS] حجم معتبر نیست");
      return;
     }
   const double slDist = UsdToDistance(InpSL_USD, lots);
   const double tpDist = UsdToDistance(InpTP_USD, lots);
   if(slDist <= 0.0 || tpDist <= 0.0)
     {
      Print("[BOS] خطا در تبدیل دلار به فاصلهٔ قیمتی (مشخصات نماد یا حجم)");
      return;
     }
   const long   lvl = MathMax(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL), SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL));
   const double minDist = lvl * _Point;
   if(slDist < minDist || tpDist < minDist)
     {
      Print("[BOS] خطا: فاصله حد ضرر یا حد سود کمتر از حداقل مجاز بروکر است (", DoubleToString(minDist / _Point, 0), " پوینت)");
      return;
     }

   const double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(ask <= 0.0 || bid <= 0.0)
      return;

   const double shift = InpEntryShiftPts * _Point;
   const double mkt = isBuy ? ask : bid;
   double entry = NormPrice(mkt + shift); // مثبت = قیمت بالاتر، منفی = قیمت پایین‌تر
   if(entry <= 0.0)
      return;

   double sl = isBuy ? (entry - slDist) : (entry + slDist);
   double tp = isBuy ? (entry + tpDist) : (entry - tpDist);
   sl = NormPrice(sl);
   tp = NormPrice(tp);

   //--- بررسی مارجین
   const ENUM_ORDER_TYPE chkType = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   double margin = 0.0;
   if(OrderCalcMargin(chkType, _Symbol, lots, entry, margin) && margin > 0.0)
     {
      const double freeM = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
      if(margin > freeM * 0.95)
        {
         Print("[BOS] سیگنال رد شد: مارجین کافی نیست");
         return;
        }
     }

   //--- سفارش معلق قبلی لغو می‌شود تا سفارش جدید جای آن گذاشته شود
   CancelPendings();

   const string cm = StringSubstr(InpComment, 0, 20) + (isBuy ? "-B" : "-S");
   bool ok = false;
   const bool isMarket = (InpEntryShiftPts == 0 ||
                          (isBuy && MathAbs(entry - ask) < _Point) ||
                          (!isBuy && MathAbs(entry - bid) < _Point));
   if(isMarket)
     {
      entry = NormPrice(mkt);
      sl = NormPrice(isBuy ? (entry - slDist) : (entry + slDist));
      tp = NormPrice(isBuy ? (entry + tpDist) : (entry - tpDist));
      ok = isBuy ? trade.Buy(lots, _Symbol, 0.0, sl, tp, cm)
                 : trade.Sell(lots, _Symbol, 0.0, sl, tp, cm);
      if(ok)
        {
         g_lastSig = sigBar;
         Print("[BOS] ورود مارکت ", (isBuy ? "خرید" : "فروش"), " حجم ", DoubleToString(lots, 2), " قیمت ", DoubleToString(entry, _Digits),
               " حد ضرر ", DoubleToString(sl, _Digits), " (", DoubleToString(InpSL_USD, 2), " دلار) حد سود ", DoubleToString(tp, _Digits), " (", DoubleToString(InpTP_USD, 2), " دلار)");
        }
      else
         Print("[BOS] خطای بروکر در ورود مارکت: ", IntegerToString((int)trade.ResultRetcode()), " | ", trade.ResultRetcodeDescription());
      return;
     }

   //--- ورود با سفارش معلق در نقطهٔ جابه‌جا شده
   bool pendingOK = false;
   string kind = "";
   if(isBuy)
     {
      if(entry > ask)
        {
         ok = trade.BuyStop(lots, entry, _Symbol, sl, tp, ORDER_TIME_GTC, 0, cm);
         kind = "BuyStop (ورود بالاتر)";
        }
      else
        {
         ok = trade.BuyLimit(lots, entry, _Symbol, sl, tp, ORDER_TIME_GTC, 0, cm);
         kind = "BuyLimit (ورود پایین‌تر)";
        }
     }
   else
     {
      if(entry < bid)
        {
         ok = trade.SellStop(lots, entry, _Symbol, sl, tp, ORDER_TIME_GTC, 0, cm);
         kind = "SellStop (ورود پایین‌تر)";
        }
      else
        {
         ok = trade.SellLimit(lots, entry, _Symbol, sl, tp, ORDER_TIME_GTC, 0, cm);
         kind = "SellLimit (ورود بالاتر)";
        }
     }
   pendingOK = ok;
   if(pendingOK)
     {
      g_lastSig = sigBar;
      g_pendExpire = (InpValidBars > 0) ? (TimeCurrent() + (long)InpValidBars * 60) : 0;
      g_pendSym = _Symbol;
      Print("[BOS] سفارش معلق ", kind, " ", (isBuy ? "خرید" : "فروش"), " حجم ", DoubleToString(lots, 2), " نقطه ورود ", DoubleToString(entry, _Digits),
            " حد ضرر ", DoubleToString(sl, _Digits), " (", DoubleToString(InpSL_USD, 2), " دلار) حد سود ", DoubleToString(tp, _Digits), " (", DoubleToString(InpTP_USD, 2), " دلار)");
     }
   else
      Print("[BOS] خطای بروکر در سفارش معلق: ", IntegerToString((int)trade.ResultRetcode()), " | ", trade.ResultRetcodeDescription());
  }

//===================== OnInit / OnDeinit / OnTick =====================
int OnInit()
  {
   if(InpLots <= 0.0 || InpSL_USD <= 0.0 || InpTP_USD <= 0.0 || InpMAFast < 1 || InpMASlow <= InpMAFast || InpSwingLen < 2)
     {
      Print("[BOS] خطا: ورودی‌های حجم، دلار حد ضرر/سود یا میانگین‌ها معتبر نیستند");
      return(INIT_PARAMETERS_INCORRECT);
     }
   g_hFast = iMA(_Symbol, InpTrendTF, InpMAFast, 0, InpMAMethod, InpMAPrice);
   g_hSlow = iMA(_Symbol, InpTrendTF, InpMASlow, 0, InpMAMethod, InpMAPrice);
   g_hPrice = iMA(_Symbol, PERIOD_M1, MathMax(1, InpPriceMAPeriod), 0, InpMAMethod, InpMAPrice);
   if(g_hFast == INVALID_HANDLE || g_hSlow == INVALID_HANDLE || g_hPrice == INVALID_HANDLE)
     {
      Print("[BOS] خطا در ساخت اندیکاتورهای میانگین");
      return(INIT_FAILED);
     }
   trade.SetExpertMagicNumber((ulong)InpMagic);
   trade.SetDeviationInPoints(50);
   trade.SetTypeFillingBySymbol(_Symbol);
   g_lastBar = 0;
   g_lastSig = 0;
   g_pendExpire = 0;
   g_pendSym = "";
   Print("[BOS] ربات مستقل BOS آماده است | حجم ", DoubleToString(NormLots(InpLots), 2), " | حد ضرر ", DoubleToString(InpSL_USD, 2), " دلار | حد سود ", DoubleToString(InpTP_USD, 2), " دلار | جابه‌جایی ورود ", IntegerToString(InpEntryShiftPts), " پوینت | میانگین ", IntegerToString(InpMAFast), "/", IntegerToString(InpMASlow));
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   if(g_hFast != INVALID_HANDLE)
      IndicatorRelease(g_hFast);
   if(g_hSlow != INVALID_HANDLE)
      IndicatorRelease(g_hSlow);
   if(g_hPrice != INVALID_HANDLE)
      IndicatorRelease(g_hPrice);
  }

void OnTick()
  {
   //--- انقضای سفارش معلق
   if(g_pendExpire > 0 && TimeCurrent() > g_pendExpire)
     {
      CancelPendings();
     }

   //--- فقط یک بار با شروع هر کندل M1، کندل بسته‌شده پردازش می‌شود
   const datetime bt = iTime(_Symbol, PERIOD_M1, 0);
   if(bt <= 0 || bt == g_lastBar)
      return;
   g_lastBar = bt;
   TryEnter();
  }
//+------------------------------------------------------------------+
