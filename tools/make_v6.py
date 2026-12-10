# -*- coding: utf-8 -*-
src = 'GoldBOS_EA_v5.mq5'
dst = 'GoldBOS_EA_v6.mq5'
s = open(src, encoding='utf-8').read()


def rep(a, b, n=1):
    global s
    c = s.count(a)
    assert c == n, (a[:45], c)
    s = s.replace(a, b)


def add_input_comments():
    global s
    groups = {
        '=== General ===': '=== عمومی ===',
        '=== Trend ===': '=== روند ===',
        '=== BOS ===': '=== شکست ساختار (BOS) ===',
        '=== Regime and targets ===': '=== روند و رنج و اهداف ===',
        '=== Risk ===': '=== مدیریت ریسک ===',
        '=== Market filter ===': '=== فیلتر بازار ===',
        '=== News filter ===': '=== فیلتر خبر ===',
        '=== Learning ===': '=== یادگیری ===',
        '=== Manual ruler ===': '=== خط کش دستی ===',
        '=== Structure drawing ===': '=== رسم ساختار ===',
        '=== Panel ===': '=== پنل ===',
    }
    labels = {
        'InpMagic': 'عدد جادویی (شناسه معاملات ربات)',
        'InpTrendTF': 'تایم فریم روند',
        'InpEntryTF': 'تایم فریم ورود',
        'InpEnableTrading': 'معامله خودکار روشن',
        'InpMaxPositions': 'حداکثر معامله باز',
        'InpSlippagePoints': 'اسلیپیج (پوینت)',
        'InpFastEMA': 'EMA سریع',
        'InpSlowEMA': 'EMA کند',
        'InpSwingBars': 'تعداد کندل سوئینگ',
        'InpLookback': 'تعداد کندل بررسی BOS',
        'InpBufferPoints': 'فاصله استاپ از سوئینگ (پوینت)',
        'InpRRTrend': 'ریسک به ریوارد در روند',
        'InpRRRange': 'ریسک به ریوارد در رنج',
        'InpADXTrendLevel': 'ADX مرز روند',
        'InpRangeBars': 'کندل های تشخیص رنج',
        'InpRangeMarginPts': 'حاشیه رنج (پوینت)',
        'InpCheckObstacle': 'بررسی مانع جلوی مسیر',
        'InpRiskPercent': 'درصد ریسک هر معامله',
        'InpMaxDailyDD': 'حداکثر ضرر روزانه (درصد)',
        'InpMaxTradesDay': 'حداکثر معامله در روز',
        'InpUseADX': 'فیلتر ADX روشن',
        'InpADXPeriod': 'دوره ADX',
        'InpMinADX': 'حداقل ADX',
        'InpATRPeriod': 'دوره ATR',
        'InpATRBasePeriod': 'دوره پایه ATR',
        'InpMinATRPoints': 'حداقل ATR (پوینت)',
        'InpMaxATRPoints': 'حداکثر ATR (پوینت)',
        'InpMaxSpreadPts': 'حداکثر اسپرد (پوینت)',
        'InpSessionStart': 'ساعت شروع معامله',
        'InpSessionEnd': 'ساعت پایان معامله',
        'InpUseNews': 'فیلتر خبر روشن',
        'InpCloseOnNews': 'بستن معاملات قبل از خبر',
        'InpNewsBeforeMin': 'دقیقه قبل از خبر',
        'InpNewsAfterMin': 'دقیقه بعد از خبر',
        'InpNewsCurrencies': 'ارزهای خبری',
        'InpUseCalendar': 'خواندن از تقویم متاتریدر',
        'InpNewsFile': 'فایل خبر (CSV)',
        'InpUseLearning': 'یادگیری از معاملات روشن',
        'InpLearnMinSamples': 'حداقل نمونه برای یادگیری',
        'InpLearnMinWinRate': 'حداقل درصد برد',
        'InpLearnMinScore': 'حداقل امتیاز',
        'InpLearnWindow': 'تعداد معامله آخر برای یادگیری',
        'InpHistFile': 'فایل تاریخچه معاملات',
        'InpManualEnabled': 'ورود دستی روشن',
        'InpManualRR': 'ریسک به ریوارد دستی',
        'InpManualFibo': 'نام ابزار فیبوناچی',
        'InpManualAnchor': 'شماره نقطه فیبو (۱ = شروع)',
        'InpManualUseRules': 'رعایت قواعد ربات در ورود دستی',
        'InpDrawStructure': 'رسم ساختار روی چارت',
        'InpStructSwing': 'حساسیت سوئینگ',
        'InpStructBars': 'کندل های بررسی ساختار',
        'InpDrawOB': 'رسم اوردر بلاک',
        'InpDrawBreaker': 'رسم بریکر بلاک',
        'InpDrawMSS': 'رسم MSS',
        'InpShowPanel': 'نمایش پنل',
        'InpPanelX': 'فاصله افقی پنل',
        'InpPanelY': 'فاصله عمودی پنل',
        'InpPanelW': 'عرض پنل',
        'InpPanelH': 'ارتفاع پنل',
        'InpPanelBG': 'رنگ پس زمینه پنل',
        'InpTextColor': 'رنگ متن',
        'InpGoodColor': 'رنگ وضعیت خوب',
        'InpBadColor': 'رنگ وضعیت بد',
        'InpWarnColor': 'رنگ هشدار',
        'InpFontName': 'نام فونت',
    }
    out = []
    for line in s.split('\n'):
        placed = False
        for k, v in groups.items():
            if line.startswith('input group "' + k + '"'):
                line = line.replace('"' + k + '"', '"' + v + '"')
                placed = True
                break
        if not placed and line.startswith('input ') and '//' not in line:
            toks = line.split()
            if len(toks) > 2:
                name = toks[2].split('=')[0].strip()
                if name in labels:
                    line = line.rstrip() + '   // ' + labels[name]
        out.append(line)
    s = '\n'.join(out)


rep('input string           InpFontName       = "Arial";',
    'input string           InpFontName       = "Tahoma";')

add_input_comments()

rep('GoldBOS_EA_v5.mq5  |', 'GoldBOS_EA_v6.mq5  |')
rep('#property version   "5.00"', '#property version   "6.00"')
rep('#property description "Gold BOS EA v5: v4 plus breakers removed when price closes through them."',
    '#property description "Gold BOS EA v6: Persian panel and Persian input names."')
rep('Print("GoldBOS v5 started on "', 'Print("GoldBOS v6 started on "')
rep('"GOLD BOS EA v5"', '"GoldBOS EA نسخه ۶"')
rep('"Symbol: " + _Symbol', '"نماد: " + _Symbol')
rep('string tTxt = "FLAT";', 'string tTxt = "بدون روند";')
rep('tTxt = "UP";', 'tTxt = "صعودی";')
rep('tTxt = "DOWN";', 'tTxt = "نزولی";')
rep('"M5 trend: " + tTxt', '"روند M5: " + tTxt')
rep('"RANGE (RR "', '"رنج (RR "')
rep('"TREND (RR "', '"روند (RR "')
rep('"WEAK - no trade"', '"ضعیف - معامله نکن"')
rep('"Regime: " + rTxt', '"بازار: " + rTxt')
rep('" pts"', '" پوینت"', 2)
rep('"Spread: "', '"اسپرد: "')
rep('"News: " + (nBlocked ? ("BLOCKED - " + newsName) : "clear")',
    '"خبر: " + (nBlocked ? ("بسته - " + newsName) : "آزاد")')
rep('"Next: " + NextNewsText()', '"خبر بعدی: " + NextNewsText()')
rep('return("none");', 'return("ندارد");')
rep('"Risk " + DoubleToString(InpRiskPercent, 2)', '"ریسک " + DoubleToString(InpRiskPercent, 2)')
rep('"Open: " +', '"باز: " +')
rep('"  Today: " +', '"  امروز: " +')
rep('"Daily DD: " +', '"ضرر روزانه: " +')
rep('"Learned: " +', '"یادگیری: " +')
rep('"  Win " +', '"  برد " +')
rep('"Blocked: learn " +', '"بلاک: یادگیری " +')
rep('"  news " +', '"  خبر " +')
rep('"  target " +', '"  هدف " +')
rep('string state = "ACTIVE";', 'string state = "فعال";')
rep('state = "PAUSED (input)";', 'state = "توقف (تنظیمات)";')
rep('state = "LOCKED: daily DD";', 'state = "قفل: ضرر روزانه";')
rep('state = "LOCKED: news";', 'state = "قفل: خبر";')
rep('state = "WAIT: market weak";', 'state = "صبر: بازار ضعیف";')
rep('"Status: " + state', '"وضعیت: " + state')
rep('"Equity: " +', '"اکوییتی: " +')
rep('"MANUAL RULER (Fibo -> PLACE)"', '"خط کش دستی (فیبو بعد ثبت)"')
rep('"Draw Fibonacci, then PLACE"', '"فیبو را رسم کن، بعد ثبت را بزن"')
rep('"Info: " + gMErr', '"پیام: " + gMErr')
rep('"Entry: " + DoubleToString(gMEntry', '"ورود: " + DoubleToString(gMEntry')
rep('"Stop: " + DoubleToString(gMStop', '"استاپ: " + DoubleToString(gMStop')
rep('"Target RR " +', '"هدف RR " +')
rep('"  lot " +', '"  حجم " +')
rep('PanelButton("m_place", "PLACE"', 'PanelButton("m_place", "ثبت"')
rep('PanelButton("m_cancel", "CANCEL ALL"', 'PanelButton("m_cancel", "لغو همه"')
rep('gMErr = "no fibo drawn";', 'gMErr = "فیبو رسم نشده";')
rep('gMErr = "fibo prices not readable";', 'gMErr = "قیمت های فیبو خوانده نشد";')
rep('gMErr = "entry equals stop";', 'gMErr = "ورود و استاپ یکی است";')
rep('gMErr = "lot is zero";', 'gMErr = "حجم صفر است";')
rep('"BUY LIMIT"', '"خرید لیمیت"')
rep('"BUY STOP"', '"خرید استاپ"')
rep('"SELL LIMIT"', '"فروش لیمیت"')
rep('"SELL STOP"', '"فروش استاپ"')

open(dst, 'w', encoding='utf-8').write(s)
print('built', dst, len(s))
