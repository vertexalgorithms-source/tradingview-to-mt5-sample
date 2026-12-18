// TEST ONLY: (1) bars in broker server time arrive one by one, half-formed first, as on a live chart; (2) licence lock variants.
int Calc(int h,int want) { for(int k=0;k<100;k++) { int b=BarsCalculated(h); if(b>=want) return b; Sleep(50); } return BarsCalculated(h); }
void OnStart()
  {
   string s="VTXL"+IntegerToString(GetTickCount()); int f=FileOpen("vtx_bars.csv",FILE_READ|FILE_TXT|FILE_ANSI); MqlRates r[]; int n=0;
   while(!FileIsEnding(f)) { string p[]; if(StringSplit(FileReadString(f),',',p)<5) continue; ArrayResize(r,n+1,7000); ZeroMemory(r[n]);
      r[n].time=(datetime)StringToInteger(p[0]); r[n].open=StringToDouble(p[1]); r[n].high=StringToDouble(p[2]); r[n].low=StringToDouble(p[3]); r[n].close=StringToDouble(p[4]); r[n].tick_volume=1; n++; }
   FileClose(f); int live=150, start=n-live;
   CustomSymbolCreate(s,"Vertex"); CustomSymbolSetInteger(s,SYMBOL_DIGITS,5); SymbolSelect(s,true);
   MqlRates a[]; ArrayCopy(a,r,0,0,start); CustomRatesUpdate(s,a); MqlRates h[]; for(int k=0;k<100 && CopyRates(s,PERIOD_H1,0,start,h)!=start;k++) Sleep(50);
   int ind=iCustom(s,PERIOD_H1,"VertexTrendLevels",21,55,14,3.0,14,20,2.0,2,16,17,2,1,false); Print("VTX history ",ArraySize(h)," calculated ",Calc(ind,start));
   for(int i=start;i<n;i++)
     {
      MqlRates one[1]; one[0]=r[i]; one[0].high=r[i].open; one[0].low=r[i].open; one[0].close=r[i].open; CustomRatesUpdate(s,one); Calc(ind,i+1);      // bar opens
      one[0]=r[i]; one[0].close=r[i].high; CustomRatesUpdate(s,one); Sleep(30);                                                                       // price runs to the high
      one[0]=r[i]; CustomRatesUpdate(s,one); Sleep(30);                                                                                                // bar closes
     }
   Sleep(1500); double b[]; int ids[9]={0,1,6,7,8,2,9,10,11}; static double v[9][10000]; int got=CopyRates(s,PERIOD_H1,0,n,h); Print("VTX live bars ",got," calculated ",BarsCalculated(ind));
   for(int j=0;j<9;j++) { int c=CopyBuffer(ind,ids[j],0,n,b); for(int i=0;i<c;i++) v[j][i]=b[i]; }
   int o=FileOpen("vtx_mt5.csv",FILE_WRITE|FILE_TXT|FILE_ANSI);
   for(int i=0;i<got;i++) { string L=IntegerToString((long)h[i].time)+","+DoubleToString(h[i].open,8)+","+DoubleToString(h[i].high,8)+","+DoubleToString(h[i].low,8)+","+DoubleToString(h[i].close,8);
      for(int j=0;j<9;j++) L+=","+(v[j][i]==EMPTY_VALUE?"NaN":DoubleToString(v[j][i],8)); FileWriteString(o,L+"\n"); }
   FileClose(o);
   Print("VTX account ",AccountInfoInteger(ACCOUNT_LOGIN)," clock ",TimeCurrent());
   string t[3]={"VtxLockOther","VtxLockSame","VtxExpired"};
   for(int j=0;j<3;j++) { ResetLastError(); int q=iCustom(s,PERIOD_H1,t[j],21,55,14,3.0,14,20,2.0,2,16,17,2,1,false); Sleep(1500); Print("VTX ",t[j]," handle ",q," calculated ",BarsCalculated(q)," err ",GetLastError()); }
   TerminalClose(0);
  }
