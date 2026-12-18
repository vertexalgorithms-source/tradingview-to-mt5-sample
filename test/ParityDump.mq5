// TEST ONLY: loads the bars exported from TradingView into a custom symbol, runs the compiled indicator on them, writes its buffers.
void OnStart()
  {
   string s="VTX"+IntegerToString(GetTickCount()); int f=FileOpen("vtx_bars.csv",FILE_READ|FILE_TXT|FILE_ANSI); if(f<0) { Print("VTX no bars ",GetLastError()); TerminalClose(1); return; }
   MqlRates r[]; int n=0;
   while(!FileIsEnding(f)) { string p[]; if(StringSplit(FileReadString(f),',',p)<5) continue; ArrayResize(r,n+1,6000); ZeroMemory(r[n]);
      r[n].time=(datetime)StringToInteger(p[0]); r[n].open=StringToDouble(p[1]); r[n].high=StringToDouble(p[2]); r[n].low=StringToDouble(p[3]); r[n].close=StringToDouble(p[4]); r[n].tick_volume=1; n++; }
   FileClose(f);
   CustomSymbolCreate(s,"Vertex"); CustomSymbolSetInteger(s,SYMBOL_DIGITS,5); CustomSymbolSetDouble(s,SYMBOL_POINT,0.00001); SymbolSelect(s,true);
   CustomRatesDelete(s,0,D'2030.01.01'); int up=CustomRatesUpdate(s,r); Print("VTX bars ",n," loaded ",up," err ",GetLastError());
   MqlRates h[]; for(int k=0;k<100;k++) { if(CopyRates(s,PERIOD_H1,0,n,h)==n) break; Sleep(50); }
   int ind=iCustom(s,PERIOD_H1,"VertexTrendLevels",21,55,14,3.0,14,20,2.0,2,16,17,0,0,false);
   for(int k=0;k<200 && BarsCalculated(ind)<n;k++) Sleep(100);
   int m=BarsCalculated(ind); if(ArraySize(h)!=n) { int k=0,miss=0; for(int i=0;i<n;i++) { if(k<ArraySize(h) && h[k].time==r[i].time) k++; else if(miss++<12) Print("VTX missing ",r[i].time); } } Print("VTX H1 ",ArraySize(h)," calculated ",m," err ",GetLastError());
   int ids[9]={0,1,6,7,8,2,9,10,11}; static double v[9][10000]; double b[]; 
   for(int j=0;j<9;j++) { if(CopyBuffer(ind,ids[j],0,n,b)!=n) { Print("VTX buffer fail ",j," ",GetLastError()); TerminalClose(2); return; } for(int i=0;i<n;i++) v[j][i]=b[i]; }
   int o=FileOpen("vtx_mt5.csv",FILE_WRITE|FILE_TXT|FILE_ANSI);
   for(int i=0;i<n;i++) { string L=IntegerToString((long)h[i].time)+","+DoubleToString(h[i].open,8)+","+DoubleToString(h[i].high,8)+","+DoubleToString(h[i].low,8)+","+DoubleToString(h[i].close,8);
      for(int j=0;j<9;j++) L+=","+(v[j][i]==EMPTY_VALUE?"NaN":DoubleToString(v[j][i],8)); FileWriteString(o,L+"\n"); }
   FileClose(o); Print("VTX done"); TerminalClose(0);
  }
