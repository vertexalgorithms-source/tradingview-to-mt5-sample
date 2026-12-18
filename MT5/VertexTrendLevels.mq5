//+------------------------------------------------------------------+
//| Vertex Trend Levels: sample MT5 port of a TradingView indicator  |
//| Vertex Algorithms, https://vertexalgorithms.com   MIT licence    |
//| A demonstration, not a trading recommendation.                   |
//+------------------------------------------------------------------+
#property copyright "Vertex Algorithms"
#property link      "https://vertexalgorithms.com"
#property version   "1.00"
#property indicator_chart_window
#property indicator_buffers 18
#property indicator_plots   5
#property indicator_label1  "Fast EMA"
#property indicator_type1   DRAW_LINE
#property indicator_color1  C'0,229,255'
#property indicator_label2  "Slow EMA"
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'167,139,250'
#property indicator_label3  "Stop line"
#property indicator_type3   DRAW_COLOR_LINE
#property indicator_color3  clrLimeGreen,clrTomato
#property indicator_width3  2
#property indicator_label4  "Long signal"
#property indicator_type4   DRAW_ARROW
#property indicator_color4  clrLimeGreen
#property indicator_width4  2
#property indicator_label5  "Short signal"
#property indicator_type5   DRAW_ARROW
#property indicator_color5  clrTomato
#property indicator_width5  2

enum ENUM_DST { DST_NONE=0, DST_US=1, DST_EU=2 };

input int      InpFastLen     = 21;      // Fast EMA
input int      InpSlowLen     = 55;      // Slow EMA
input int      InpAtrLen      = 14;      // ATR length
input double   InpAtrMult     = 3.0;     // ATR multiplier
input int      InpRsiLen      = 14;      // RSI length
input int      InpHtfLen      = 20;      // 4-hour EMA
input double   InpTargetR     = 2.0;     // Target, in multiples of risk
input int      InpStartHour   = 2;       // Signals from this hour, New York time
input int      InpEndHour     = 16;      // Signals until this hour, New York time
input int      InpHtfAnchor   = 17;      // TradingView starts its 4-hour bars at this New York hour
input int      InpServerUtc   = 2;       // Broker server: hours ahead of UTC in winter
input ENUM_DST InpServerDst   = DST_US;  // Broker server: which clock-change rule it follows
input bool     InpAlerts      = false;   // Alert on a new closed-bar signal

// Licence lock for a seller's build: "123456,234567" limits the file to those accounts. "" = open to all.
#define VTX_ACCOUNTS ""
#define VTX_EXPIRES  D'2099.12.31'

double Fast[],Slow[],Stop[],StopClr[],Long[],Short[];           // drawn
double Atr[],Rsi[],Htf[],Dir[],Signal[],Target[];               // readable by an EA
double Lower[],Upper[],Gain[],Loss[],HtfAcc[],HtfCnt[];         // saved state

bool Licensed()
  {
   if(TimeCurrent()>VTX_EXPIRES) return false;
   if(VTX_ACCOUNTS=="") return true;
   return StringFind(","+VTX_ACCOUNTS+",",","+IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN))+",")>=0;
  }

int OnInit()
  {
   if(InpFastLen<1||InpSlowLen<1||InpAtrLen<1||InpRsiLen<1||InpHtfLen<1||InpAtrMult<=0) return INIT_PARAMETERS_INCORRECT;
   if(_Period>PERIOD_H4||PeriodSeconds()>4*3600) { Print("Use a chart of 4 hours or less."); return INIT_FAILED; }
   if(!Licensed()) { Alert("This copy is not licensed for this account."); return INIT_FAILED; }
   SetIndexBuffer(0,Fast,INDICATOR_DATA);   SetIndexBuffer(1,Slow,INDICATOR_DATA);
   SetIndexBuffer(2,Stop,INDICATOR_DATA);   SetIndexBuffer(3,StopClr,INDICATOR_COLOR_INDEX);
   SetIndexBuffer(4,Long,INDICATOR_DATA);   SetIndexBuffer(5,Short,INDICATOR_DATA);
   SetIndexBuffer(6,Atr,INDICATOR_CALCULATIONS);    SetIndexBuffer(7,Rsi,INDICATOR_CALCULATIONS);
   SetIndexBuffer(8,Htf,INDICATOR_CALCULATIONS);    SetIndexBuffer(9,Dir,INDICATOR_CALCULATIONS);
   SetIndexBuffer(10,Signal,INDICATOR_CALCULATIONS);SetIndexBuffer(11,Target,INDICATOR_CALCULATIONS);
   SetIndexBuffer(12,Lower,INDICATOR_CALCULATIONS); SetIndexBuffer(13,Upper,INDICATOR_CALCULATIONS);
   SetIndexBuffer(14,Gain,INDICATOR_CALCULATIONS);  SetIndexBuffer(15,Loss,INDICATOR_CALCULATIONS);
   SetIndexBuffer(16,HtfAcc,INDICATOR_CALCULATIONS);SetIndexBuffer(17,HtfCnt,INDICATOR_CALCULATIONS);
   PlotIndexSetInteger(3,PLOT_ARROW,233); PlotIndexSetInteger(4,PLOT_ARROW,234);
   PlotIndexSetInteger(3,PLOT_ARROW_SHIFT,14); PlotIndexSetInteger(4,PLOT_ARROW_SHIFT,-14);
   for(int p=0;p<5;p++) PlotIndexSetDouble(p,PLOT_EMPTY_VALUE,EMPTY_VALUE);
   IndicatorSetString(INDICATOR_SHORTNAME,"Vertex Trend Levels");
   return INIT_SUCCEEDED;
  }

//--- Clock: broker time -> UTC -> New York, including the weeks when clocks disagree
datetime NthSunday(int year,int month,int nth)                  // nth=0: last Sunday of the month
  {
   MqlDateTime d; ZeroMemory(d); d.year=year; d.mon=month; d.day=1;
   if(nth==0) { d.mon=month+1; }
   datetime t=StructToTime(d); TimeToStruct(t,d);
   int toSunday=(7-d.day_of_week)%7;
   return nth==0 ? t+(toSunday-7)*86400 : t+(toSunday+(nth-1)*7)*86400;
  }
bool UsSummer(datetime utc)
  { MqlDateTime d; TimeToStruct(utc,d); return utc>=NthSunday(d.year,3,2)+7*3600 && utc<NthSunday(d.year,11,1)+6*3600; }
bool EuSummer(datetime utc)
  { MqlDateTime d; TimeToStruct(utc,d); return utc>=NthSunday(d.year,3,0)+3600 && utc<NthSunday(d.year,10,0)+3600; }
datetime ToNewYork(datetime server)
  {
   datetime utc=server-InpServerUtc*3600;
   if(InpServerDst==DST_US && UsSummer(utc-3600)) utc-=3600;
   if(InpServerDst==DST_EU && EuSummer(utc-3600)) utc-=3600;
   return utc-(UsSummer(utc)?4:5)*3600;
  }
long HtfBucket(datetime ny) { return ((long)ny-InpHtfAnchor*3600)/14400; }

//--- Pine's ta.rma(): the first value is a simple average, then Wilder smoothing
double Rma(const double prev,const double x,const int len) { return prev+(x-prev)/len; }
double TrueRange(const int i,const double &h[],const double &l[],const double &c[])
  { return i==0 ? h[0]-l[0] : MathMax(h[i]-l[i],MathMax(MathAbs(h[i]-c[i-1]),MathAbs(l[i]-c[i-1]))); }
double Ema(const int i,const int len,const double &c[],const double &buf[])
  {
   if(i<len-1) return EMPTY_VALUE;
   if(i==len-1) { double s=0; for(int k=0;k<len;k++) s+=c[k]; return s/len; }
   return buf[i-1]+(c[i]-buf[i-1])*2.0/(len+1);
  }

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],const double &open[],
                const double &high[],const double &low[],const double &close[],const long &tick_volume[],
                const long &volume[],const int &spread[])
  {
   if(rates_total<InpSlowLen+2) return 0;
   for(int i=(prev_calculated>0?prev_calculated-1:0);i<rates_total && !IsStopped();i++)
     {
      Fast[i]=Ema(i,InpFastLen,close,Fast);
      Slow[i]=Ema(i,InpSlowLen,close,Slow);

      //--- ATR. MT5's built-in iATR() uses a simple average, so it can't be used here.
      if(i<InpAtrLen-1) Atr[i]=EMPTY_VALUE;
      else if(i==InpAtrLen-1) { double s=0; for(int k=0;k<=i;k++) s+=TrueRange(k,high,low,close); Atr[i]=s/InpAtrLen; }
      else Atr[i]=Rma(Atr[i-1],TrueRange(i,high,low,close),InpAtrLen);

      //--- RSI
      if(i<InpRsiLen) { Gain[i]=0; Loss[i]=0; Rsi[i]=EMPTY_VALUE; }
      else
        {
         if(i==InpRsiLen)
           {
            double g=0,s=0;
            for(int k=1;k<=i;k++) { double d=close[k]-close[k-1]; g+=MathMax(d,0); s+=MathMax(-d,0); }
            Gain[i]=g/InpRsiLen; Loss[i]=s/InpRsiLen;
           }
         else { double d=close[i]-close[i-1]; Gain[i]=Rma(Gain[i-1],MathMax(d,0),InpRsiLen); Loss[i]=Rma(Loss[i-1],MathMax(-d,0),InpRsiLen); }
         Rsi[i]=Loss[i]==0?100:Gain[i]==0?0:100-100/(1+Gain[i]/Loss[i]);
        }

      //--- EMA of closed 4-hour bars, built from New York time instead of the broker's own H4 bars
      datetime ny=ToNewYork(time[i]);
      if(i==0) { HtfAcc[i]=0; HtfCnt[i]=0; }
      else
        {
         HtfAcc[i]=HtfAcc[i-1]; HtfCnt[i]=HtfCnt[i-1];
         if(HtfBucket(ny)!=HtfBucket(ToNewYork(time[i-1])))
           {
            double c4=close[i-1];
            HtfCnt[i]+=1;
            if(HtfCnt[i]<InpHtfLen) HtfAcc[i]+=c4;
            else if(HtfCnt[i]==InpHtfLen) HtfAcc[i]=(HtfAcc[i]+c4)/InpHtfLen;
            else HtfAcc[i]+=(c4-HtfAcc[i])*2.0/(InpHtfLen+1);
           }
        }
      Htf[i]=HtfCnt[i]>=InpHtfLen?HtfAcc[i]:EMPTY_VALUE;

      //--- Trailing stop line
      Long[i]=Short[i]=Stop[i]=Target[i]=EMPTY_VALUE; Signal[i]=0; StopClr[i]=0;
      Lower[i]=Upper[i]=EMPTY_VALUE; Dir[i]=i>0?Dir[i-1]:1;
      if(Atr[i]==EMPTY_VALUE) continue;
      double mid=(high[i]+low[i])/2;
      Lower[i]=mid-InpAtrMult*Atr[i]; Upper[i]=mid+InpAtrMult*Atr[i];
      if(i>0 && Lower[i-1]!=EMPTY_VALUE)
        {
         if(close[i-1]>Lower[i-1]) Lower[i]=MathMax(Lower[i],Lower[i-1]);
         if(close[i-1]<Upper[i-1]) Upper[i]=MathMin(Upper[i],Upper[i-1]);
         if(Dir[i-1]<0 && close[i]>Upper[i-1]) Dir[i]=1;
         else if(Dir[i-1]>0 && close[i]<Lower[i-1]) Dir[i]=-1;
        }
      Stop[i]=Dir[i]>0?Lower[i]:Upper[i]; StopClr[i]=Dir[i]>0?0:1;

      //--- Signals
      if(i==0 || Htf[i]==EMPTY_VALUE || Rsi[i]==EMPTY_VALUE) continue;
      MqlDateTime n; TimeToStruct(ny,n);
      if(n.hour<InpStartHour || n.hour>=InpEndHour) continue;
      if(Dir[i]>0 && Dir[i-1]<0 && close[i]>Htf[i] && Rsi[i]>50) { Signal[i]=1;  Long[i]=low[i]; }
      if(Dir[i]<0 && Dir[i-1]>0 && close[i]<Htf[i] && Rsi[i]<50) { Signal[i]=-1; Short[i]=high[i]; }
      if(Signal[i]!=0) Target[i]=close[i]+InpTargetR*(close[i]-Stop[i]);
     }
   //--- Alert once, only when the signal bar has closed
   static datetime last=0;
   int b=rates_total-2;
   if(InpAlerts && prev_calculated>0 && time[b]!=last && Signal[b]!=0)
     {
      last=time[b];
      Alert(StringFormat("%s %s: %s, stop %s, target %s",_Symbol,EnumToString(_Period),Signal[b]>0?"long":"short",
            DoubleToString(Stop[b],_Digits),DoubleToString(Target[b],_Digits)));
     }
   return rates_total;
  }
//+------------------------------------------------------------------+
