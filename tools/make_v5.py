import io

src = 'GoldBOS_EA_v4.mq5'
dst = 'GoldBOS_EA_v5.mq5'
s = open(src, encoding='utf-8').read()

def rep(a, b):
    global s
    assert s.count(a) == 1, (a[:40], s.count(a))
    s = s.replace(a, b)

rep('//|                                               GoldBOS_EA_v4.mq5  |',
    '//|                                               GoldBOS_EA_v5.mq5  |')
rep('#property version   "4.00"\n#property description "Gold BOS EA v4: all risk managed by the EA plus manual fibo ruler."',
    '#property version   "5.00"\n#property description "Gold BOS EA v5: v4 plus breakers removed when price closes through them."')
rep('Print("GoldBOS v4 started on "', 'Print("GoldBOS v5 started on "')
rep('PanelLine("title", "GOLD BOS EA v4"', 'PanelLine("title", "GOLD BOS EA v5"')
rep('int         gOBDead[];',
    'int         gOBDead[];\n\nvoid RemoveBrokenBreakers(const double closePrice);')
rep('''   for(int i = 0; i < ArraySize(gOBName); i++)
     {
      if(gOBDead[i] == 1)
         continue;''',
'''   for(int i = 0; i < ArraySize(gOBName); i++)
     {
      if(gOBDead[i] != 0)
         continue;''')

old_tail = '''      DrawStructLabel("BRK" + IntegerToString(i), gOBTime[i], gOBHi[i],
                       "Breaker", C'150,150,150');
     }
  }
'''
new_tail = old_tail + '''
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
'''
rep(old_tail, new_tail)

rep('''   if(InpDrawStructure)
      DrawStructure();''',
'''   if(InpDrawStructure)
     {
      DrawStructure();
      RemoveBrokenBreakers(iClose(_Symbol, _Period, 1));
     }''')

open(dst, 'w', encoding='utf-8').write(s)
print('built', dst)
