//
// Candles.mq5 |
// Anatoliy Ivannikov (anatoly-ivannikov@yandex.ru)
//
#define     MName          "Candles"
#define		MMajor		   "1"
#define		MMinor		   "0"
#define		MPatchlevel	   "0"
#define     MCopyright     "Copyright \x00A9 2025, Anatoliy Ivannikov (anatoly-ivannikov@yandex.ru)"
//---------------------------------------------------------------------------------------------------------------------
#property   version        MMajor"."MMinor
#property   description    MName
#property   description    "Extended version of the Candles expert advisor (version "MMajor"."MMinor"."MPatchlevel")"
#property   copyright      MCopyright

#define PREFIX "SB_"   
input  int     Magic = 10012;                //Магический номер для одновременной торговли на разных парах
input double   Lots = 0.1;                   //Фиксированный лот
input bool     MM=false;                     //Включение ММ 
input double   MMRisk = 0.03;                //Риск-фактор, процент депозита при расчёте лота
input bool     UseTime = false;              //Использовать время да/нет
input string   TimeStart = "08:00";          //Время начала торговли
input string   TimeEnd = "15:00";            //Время окончания торговли
input ENUM_TIMEFRAMES Timeframe = PERIOD_H1; //Рабочий период
input int      StopLoss = 40;                //Стоплосс, 0-без стоплосса
input int      TakeProfit = 70;              //Тейкпрофит,0-без тейкпрофита
input bool     Tral = false;                 //Трейлинг-стоп вкл/выкл
input int      TralStartLevel = 30;          //Профит включения трейлинг-стопа 
input int      TralStop = 40;                //Уровень трейлинг-стопа 
input bool     DrawInfo = false;             //Вывод информации-комментариев на график вкл/выкл

input string   C12="----------  Candles -------------";
input bool Hammer = true;                    //Молот
input bool HangingMan = true;                //Повешенный
input bool Engulfing = true;                 //Модель Поглощения 
input bool MorningStar = true;               //Утренняя звезда
input bool EveningStar = true;               //Вечерняя звезда
input bool DarkCloudCover = true;            //Завеса из темных облаков
input bool Piercing = true;                  //Просвет в облаках
input bool ShootingStar = true;              //Падающая Звезда
input bool InvertedHammer = true;            //Перевернутый Молот
input bool Harami = true;                    //Харами
input bool Tweezer = true;                   //Вершины и Основания "Пинцет"
input bool BeltHoldLine = true;              //Захват за пояс 
input bool UpsideGapTwoCrows = true;         //Две взлетевшие вороны 
input bool ThreeCrows = true;                //Три вороны
input bool MatHoldPattern = true;            //Удержание на татами
input bool CounterattackLines = true;        //Контратака
input bool SeparatingLines = true;           //Разделение 
input bool GravestoneDoji = true;            //Доджи-надгробие
input bool LongLeggedDoji = true;            //Длинноногий доджи
input bool Doji = true;                      //Доджи (Харами крест)
input bool TasukiGap = true;                 //Разрыв тасуки
input bool SideBySideWhite = true;           //Смежные белые свечи
input bool ThreeMethods = true;              //Три метода
input bool Gap = true;                       //Окно
input bool ThreeWhiteSoldiers = true;        //Три белых солдата 
input bool AdvanceBlock = true;              //Отбитое наступление 
input bool StalledPattern = true;            //Торможение 
input bool ThreeLineStrike = true;           //Тройной удар
input bool OnNeckLine = true;                //У линии шеи 
input color TextColor = clrSilver;
input color BuyColor = clrDeepSkyBlue;
input color SellColor = clrPink;
        
input bool  UseSound  = true;                // Использовать звуковой сигнал да/нет              

int MaxTries = 5;
int Dec = 1, LastOrderType = 0;
int i, cnt = 0, ticket, mode = 0, digit = 0, total, OrderToday = 0;
double Lotsi = 0, spread;
int LastVol;
string name = "CandleBot";
string SoundSuccess = "alert.wav";           // Звук успеха
string SoundError = "timeout.wav";           // Звук ошибки
double BuyProfit = 0, SellProfit = 0, BuyPrice, SellPrice, BuyStop, SellStop, LastOrderLot, LastOrderBuyPrice, LastOrderSellPrice;
datetime t1, t2;
bool CloseStop = false;   
string TralOn ="Off";
string Text;
int CandleBuy = 0, CBuy = 0;
int CandleSell = 0, CSell = 0;
string font = "Arial";   

string TimeDate;
string TS=TimeStart;
string TE=TimeEnd;
string m_symbol;
datetime m_lastRateTime;
datetime m_candleTime = TimeCurrent();
bool m_newCandle;

 
MqlTick last_tick;
MqlDateTime dt;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit() {

//	checkInputParameters();
				
	m_symbol = Symbol();

	digit  = Digits();
   if (digit == 5 || digit == 3) Dec = 10;
   if (digit == 4 || digit == 2) Dec = 1; 

   Lotsi = Lots;
   if (MM) Lotsi = NormalizeDouble(AccountInfoDouble(ACCOUNT_BALANCE)*MMRisk/100,2);   
   if (Lotsi < SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MIN)) Lotsi = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MIN);  

	if (!EventSetTimer(60)) {
		Print("Ошибка: Не удалось установить таймер.");
		return INIT_FAILED;
	}

	if (UseTime) {TS = TimeStart; TE = TimeEnd;}
		else {TS = "00:00"; TE = "24:00";};


   DrawLogo2();
   return(INIT_SUCCEEDED);
}
//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason) {
	EventKillTimer();
	ObjectsDeleteAll(0, PREFIX);
}

//+------------------------------------------------------------------+
//| Expert Timer function                                            |
//+------------------------------------------------------------------+
void OnTimer() {

	TimeDate = TimeToString(TimeCurrent(), TIME_DATE);
   t1 = StringToTime(TimeDate+" "+TimeStart);
   t2 = StringToTime(TimeDate+" "+TimeEnd);
/*
   SymbolInfoTick(m_symbol, last_tick);
  spread = (int)SymbolInfoInteger(m_symbol, SYMBOL_SPREAD);

   if (DrawInfo && (MQLInfoInteger(MQL_VISUAL_MODE) || MQLInfoInteger(MQL_TESTER))) {
      Comment(" ",   
              "   \n-------------------------------------------------------------------",
              "   \n",TerminalInfoString(TERMINAL_COMPANY), 
              "   \nСчет номер ",IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)), 
              "   \nРабочее время ", TS," - ",TE, 
              "   \nТекущее время сервера " + TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES),
              "   \n-------------------------------------------------------------------",               
              "   \nLot = ", DoubleToString(Lotsi,2), "  MinLot on symbol = ",DoubleToString(SymbolInfoDouble(m_symbol,SYMBOL_VOLUME_MIN), 2),
              "   \nStopLoss = ",DoubleToString(StopLoss * Dec,0), "  / TakeProfit = ",DoubleToString(TakeProfit *Dec,0),
              "   \nCurrent spread = ",spread,"  / Tral - ",TralOn,
              "   \n-------------------------------------------------------------------"); 
   }
*/


	if (UseTime && (TimeCurrent()<t1 || TimeCurrent()>=t2)) return;

   if(ScanTradesOpen(Magic) > 0) return;

	m_newCandle = false;
	getTimeCandle();
	
	if (m_newCandle == true) CandleAnalysis();
	
}
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick() {

   
   SymbolInfoTick(m_symbol, last_tick);

   spread = (int)SymbolInfoInteger(m_symbol, SYMBOL_SPREAD);

   if (DrawInfo && (MQLInfoInteger(MQL_VISUAL_MODE) || !MQLInfoInteger(MQL_TESTER))) {
      Comment(" ",   
              "   \n-------------------------------------------------------------------",
              "   \n",TerminalInfoString(TERMINAL_COMPANY), 
              "   \nСчет номер ",IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)), 
              "   \nРабочее время ", TS," - ",TE, 
              "   \nТекущее время сервера " + TimeToString(TimeCurrent(), TIME_DATE|TIME_MINUTES),
              "   \n-------------------------------------------------------------------",               
              "   \nLot = ", DoubleToString(Lotsi,2), "  MinLot on symbol = ",DoubleToString(SymbolInfoDouble(m_symbol,SYMBOL_VOLUME_MIN), 2),
              "   \nStopLoss = ",DoubleToString(StopLoss * Dec,0), "  / TakeProfit = ",DoubleToString(TakeProfit *Dec,0),
              "   \nCurrent spread = ",spread,"  / Tral - ",TralOn,
              "   \n-------------------------------------------------------------------"); 
   }

   if(ScanTradesOpen(Magic) > 0) {
      if (Tral) {TralOn="On"; TrailStops(Magic);}
   }
} 
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+  

datetime getLastRateTime() {
	datetime buf[1];
	if (CopyTime(m_symbol, Timeframe, 0, 1, buf) == 1) {
		m_lastRateTime = buf[0];
	}
	return m_lastRateTime;
}

datetime getTimeCandle() {
	if (getLastRateTime() > m_candleTime) {
		m_newCandle = true;
		m_candleTime = TimeCurrent();
	}
	return m_candleTime;
}











void CandleAnalysis(){

   MqlRates rates[];
   CopyRates(m_symbol, Timeframe, 0, 6, rates);

      Text=" ";
      CandleBuy=-1; CBuy=-1;
      CandleSell=-1; CSell=-1;
      Condition(rates);
      
      if (HangingMan && Text=="Повешенный") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Hammer && Text=="Молот") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (MorningStar && Text=="Утренняя звезда") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (EveningStar && Text=="Вечерняя звезда") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Engulfing && Text=="Поглощение" && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, rates[4].low, clrYellow, Text); Print (Text);}
      if (Engulfing && Text=="Поглощение" && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, rates[4].high, clrYellow, Text); Print (Text);}
      if (DarkCloudCover && Text=="Завеса из облаков") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Piercing && Text=="Просвет в облаках") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (ShootingStar && Text=="Падающая Звезда") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (InvertedHammer && Text=="Перевёрнутый Молот") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Harami && Text=="Харами" && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Harami && Text=="Харами" && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Tweezer && Text=="Вершина Пинцет") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (Tweezer && Text=="Основание Пинцет") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (BeltHoldLine && Text=="Захват за пояс"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (BeltHoldLine && Text=="Захват за пояс"  && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (UpsideGapTwoCrows && Text=="Две взлетевшие вороны") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (ThreeCrows && Text=="Три вороны") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (MatHoldPattern && Text=="Удержание на татами") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}
      if (CounterattackLines && Text=="Контратака"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (CounterattackLines && Text=="Контратака" && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (SeparatingLines && Text=="Разделение"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}  
      if (SeparatingLines && Text=="Разделение"  && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (GravestoneDoji && Text=="Доджи-надгробие") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}  
      if (LongLeggedDoji && Text=="Длинноногий доджи"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (LongLeggedDoji && Text=="Длинноногий доджи"  && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (Doji && Text=="Доджи поглощения"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (Doji && Text=="Доджи поглощения"  && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (TasukiGap && Text=="Разрыв Тасуки"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (TasukiGap && Text=="Разрыв Тасуки"  && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (SideBySideWhite && Text=="Смежные белые свечи"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (SideBySideWhite && Text=="Смежные белые свечи"  && CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (ThreeMethods && Text=="Три метода"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (ThreeMethods && Text=="Три метода"  &&  CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (Gap && Text=="Окно" &&  CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}  
      if (Gap && Text=="Окно" && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);} 
      if (ThreeWhiteSoldiers && Text=="Три белых солдата") {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}   
      if (AdvanceBlock && Text=="Отбитое наступление") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}  
      if (StalledPattern && Text=="Торможение") {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}   
      if (ThreeLineStrike && Text=="Тройной удар"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}    
      if (ThreeLineStrike && Text=="Тройной удар" &&  CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}  
      if (OnNeckLine && Text=="У линии шеи"  && CandleSell>0) {CSell=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}    
      if (OnNeckLine && Text=="У линии шеи" &&  CandleBuy>0) {CBuy=1; CreateTextObject(rates[4].time, 0, clrYellow, Text);}   

      if(ScanTradesOpen(Magic)==0 && CBuy>0) 
      {
         PlaySound("news.wav");  
         BuyOpen(clrBlue,Magic);
      }

      if(ScanTradesOpen(Magic)==0 && CSell>0)
      {
         PlaySound("news.wav");  
         SellOpen(clrRed,Magic);
      }
   
}
	
void BuyOpen(color ColorOfBuy,int nMagic)
{
Print ("BuyOpen");
   int try, try2;
//   bool result=false;
   double SSL=0, TTP=0;
   MqlTradeRequest request;
   MqlTradeResult result;
   
   if (StopLoss>0) SSL=NormalizeDouble(last_tick.bid,digit)-StopLoss*Dec*_Point;  
   if (TakeProfit>0) TTP=NormalizeDouble(last_tick.ask,digit)+TakeProfit*Dec*_Point;                
   
   for (try=1; try<=MaxTries; try++)
   {
//      while (!IsTradeAllowed()) Sleep(5000);
      
      ZeroMemory(request);
      request.action = TRADE_ACTION_DEAL;
      request.symbol = m_symbol;
      request.volume = Lotsi;
      request.type = ORDER_TYPE_BUY;
      request.price = last_tick.ask;
      request.deviation = 10;
      request.magic = nMagic;
//		request.sl = SSL;
//		request.tp = TTP;       
      request.comment = name+" ("+m_symbol+")";
      
      if(!OrderSend(request, result))
      {
         Print("Error opening BUY order : ",GetLastError()); 
         PlaySound("timeout.wav"); 
         Sleep(5000);
         continue;
      }
      
      if(result.retcode==TRADE_RETCODE_DONE)
      {
         if(TakeProfit==0) break;
         
         for (try2=1;try2<=MaxTries;try2++)
         {		 
//            while (!IsTradeAllowed()) Sleep(2000);
            
            ZeroMemory(request);
            request.action = TRADE_ACTION_SLTP;
            request.symbol = m_symbol;
            request.position = result.order;
            request.sl = SSL;
            request.tp = TTP;
            
            if(OrderSend(request, result))
            {
               break;
            }
            else
            {
               Print("OrderModify Buy failed with error #",GetLastError());                           
               Sleep(5000);
            }
         }
         PlaySound("news.wav");            
         break;   
      }
   }
   return;
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+
void SellOpen(color ColorOfSell,int nMagic)      
{ 
Print ("SellOpen");
   int try, try2;
//   bool result=false;  
   double SSL=0, TTP=0; 
   MqlTradeRequest request;
   MqlTradeResult result;

   if (StopLoss>0) SSL=NormalizeDouble(last_tick.ask,digit)+StopLoss*Dec*_Point;  
   if (TakeProfit>0) TTP=NormalizeDouble(last_tick.bid,digit)-TakeProfit*Dec*_Point;       
   
   for (try=1;try<=MaxTries;try++)
   {
//      while (!IsTradeAllowed()) Sleep(5000);
      
      ZeroMemory(request);
      request.action = TRADE_ACTION_DEAL;
      request.symbol = m_symbol;
      request.volume = Lotsi;
      request.type = ORDER_TYPE_SELL;
      request.price = last_tick.bid;
//      request.price = SymbolInfoDouble(m_symbol,SYMBOL_BID); 
//		Print ("request.price  ", request.price );
      request.deviation = 10;
      request.magic = nMagic;
//		request.sl = SSL;
//		request.tp = TTP; 
      request.comment = name+" ("+m_symbol+")";
      
      if(!OrderSend(request, result))
      {
         Print("Error opening SELL order : ",GetLastError()); 
         PlaySound("timeout.wav"); 
         Sleep(5000);
         continue;
      }
      
      if(result.retcode==TRADE_RETCODE_DONE)
      {
         if(TakeProfit==0) break;
         
         for (try2=1;try2<=MaxTries;try2++)
         {		 
//            while (!IsTradeAllowed()) Sleep(2000);
            
            ZeroMemory(request);
            request.action = TRADE_ACTION_SLTP;
            request.symbol = m_symbol;
            request.position = result.order;
            request.sl = SSL;
            request.tp = TTP;
            
            if(OrderSend(request, result))
            {
               break;
            }
            else
            {
               Print("OrderModify Sell failed with error #",GetLastError());                           
               Sleep(5000);
            }
         } 
         PlaySound("news.wav");          
         break;   
      }
   }
   return;
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+
int ScanTradesOpen(int nMagic)
{   
   total = PositionsTotal();
   int numords = 0;
      
   for(cnt=0; cnt<total; cnt++) {        
      if(PositionGetTicket(cnt) && PositionGetString(POSITION_SYMBOL) == m_symbol && 
        (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY || PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_SELL) && 
        PositionGetInteger(POSITION_MAGIC) == nMagic) {
         LastOrderLot = PositionGetDouble(POSITION_VOLUME);
         if (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) LastOrderType=1;
         if (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_SELL) LastOrderType=2;
         numords++;
      }
   }
   return(numords);
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+
void TrailStops(int nMagic)
{        
    total=PositionsTotal();
    for (cnt=0;cnt<total;cnt++)
    { 
        if (PositionGetTicket(cnt) && PositionGetString(POSITION_SYMBOL)==m_symbol && PositionGetInteger(POSITION_MAGIC)==nMagic) 
        {
//            mode=PositionGetInteger(POSITION_TYPE); 
//            if ( mode==POSITION_TYPE_BUY )
				if (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY)
            {
                if(NormalizeDouble(last_tick.ask-PositionGetDouble(POSITION_PRICE_OPEN),Digits())>_Point*TralStartLevel*Dec && 
                   NormalizeDouble(last_tick.ask-PositionGetDouble(POSITION_SL),Digits())>_Point*TralStop*Dec)
                {
                    MqlTradeRequest request={};
                    MqlTradeResult result={};
                    request.action = TRADE_ACTION_SLTP;
                    request.symbol = m_symbol;
                    request.position = PositionGetInteger(POSITION_TICKET);
                    request.sl = NormalizeDouble(last_tick.ask-TralStop*Dec*_Point,Digits());
                    request.tp = PositionGetDouble(POSITION_TP);
                    
                    if(!OrderSend(request, result)) continue;
                    return;
                }        
            }
             
            if (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_SELL)
            {
                if(NormalizeDouble(PositionGetDouble(POSITION_PRICE_OPEN)-last_tick.bid,Digits())>_Point*TralStartLevel*Dec && 
                   (NormalizeDouble(PositionGetDouble(POSITION_SL)-last_tick.bid,Digits())>_Point*TralStop*Dec || PositionGetDouble(POSITION_SL)==0))
                {
                    MqlTradeRequest request={};
                    MqlTradeResult result={};
                    request.action = TRADE_ACTION_SLTP;
                    request.symbol = m_symbol;
                    request.position = PositionGetInteger(POSITION_TICKET);
                    request.sl = NormalizeDouble(last_tick.bid+TralStop*Dec*_Point,Digits());
                    request.tp = PositionGetDouble(POSITION_TP);
                    
                    if(!OrderSend(request, result)) continue;
                    return;
                }
            }    
        }
    }   
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+

double GetUpperShadowHeight(const MqlRates &rate) {
   return (MathAbs(rate.high - MathMax(rate.close, rate.open)));
}

double GetLowerShadowHeight(const MqlRates &rate) {
   return (MathAbs(MathMin(rate.close, rate.open) - rate.low));
}

double GetBodyHeight(const MqlRates &rate) {
   return (MathAbs(rate.close - rate.open));
}

double GetAllHeight(const MqlRates &rate) {
   return (MathAbs(rate.high - rate.low));
}

bool IsHigher(const MqlRates &rates[], int index) {
   if (rates[index].high >= rates[index-1].high + 2.0 * _Point && 
       rates[index].high >= rates[index-2].high + 2.0 * _Point && 
       rates[index].high >= rates[index-3].high + 2.0 * _Point) 
       return (true);
   return (false);
}

bool IsLower(const MqlRates &rates[], int index) {
   if (rates[index].low + 2.0 * _Point*Dec < rates[index-1].low && 
       rates[index].low + 2.0 * _Point*Dec < rates[index-2].low && 
       rates[index].low + 2.0 * _Point*Dec < rates[index-3].low) 
       return (true);
   return (false);
}

bool IsBear(const MqlRates &rate) {
   if (rate.close < rate.open) return (true);
   return (false);
}

bool IsBull(const MqlRates &rate) {
   if (rate.close > rate.open) return (true);
   return (false);
}

double GetLowCloseOpen(const MqlRates &rate) {
   return (MathMin(rate.close, rate.open));
}

double GetHighCloseOpen(const MqlRates &rate) {
   return (MathMax(rate.close, rate.open));
}

int AlmostSameBodyHeight(const MqlRates &rate4, const MqlRates &rate3) {
   if (MathAbs(GetBodyHeight(rate4) - GetBodyHeight(rate3)) < 5.0 * _Point*Dec) return (1);
   return (0);
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+

bool IsHammer(const MqlRates &rate, const MqlRates &rates[], int index) {
   if (GetAllHeight(rate) >= 10.0 * _Point*Dec && 
       GetUpperShadowHeight(rate) < GetAllHeight(rate) / 5.0 && 
       GetLowerShadowHeight(rate) > 2.0 * GetBodyHeight(rate) && 
       GetUpperShadowHeight(rate) > 0.0 * _Point*Dec)
      if (IsLower(rates, index)) return (true);
   return (false);
}

bool IsHangMan(const MqlRates &rate, const MqlRates &rates[], int index) {
   if (GetAllHeight(rate) >= 10.0 * _Point*Dec && 
       GetUpperShadowHeight(rate) < GetAllHeight(rate) / 5.0 && 
       GetLowerShadowHeight(rate) > 1.0 * GetBodyHeight(rate))
      if (IsHigher(rates, index)) return (true);
   return (false);
}

bool IsDoji(const MqlRates &rate) {
   if (MathAbs(rate.open - rate.close) < 3.0 * _Point) return (true);
   return (false);
}

bool IsInvertHammer(const MqlRates &rate, const MqlRates &rates[], int index) {
   if (GetLowerShadowHeight(rate) < GetAllHeight(rate) / 5.0) {
      if (GetUpperShadowHeight(rate) > 2.0 * GetBodyHeight(rate))
         if (IsLower(rates, index)) return (true);
   }
   return (false);
}

bool IsInvertHammerCFM(const MqlRates &rate) {
   return (false);
}

bool IsThree_Crows(const MqlRates &rates[], int index) {
   if (rates[index+1].high > rates[index+2].high && 
       IsBear(rates[index+2]) && 
       IsBear(rates[index+1]) && 
       IsBear(rates[index]) && 
       rates[index+1].open < rates[index+2].open && 
       rates[index+1].close < rates[index+2].close && 
       rates[index].open < rates[index+1].open && 
       rates[index].close < rates[index+1].close) 
       return (true);
   return (false);
}

bool IsThree_White_Soldiers(const MqlRates &rates[], int index) {
   if (IsBull(rates[index+3]) && 
       IsBull(rates[index+2]) && 
       IsBull(rates[index+1]) && 
       rates[index+2].open > rates[index+3].open + GetBodyHeight(rates[index+3]) / 2.0 && 
       rates[index+1].open > rates[index+2].open + GetBodyHeight(rates[index+2]) / 2.0 && 
       rates[index+2].close > rates[index+3].close && 
       rates[index+1].close > rates[index+2].close && 
       rates[index+2].high > rates[index+3].high && 
       rates[index+1].high > rates[index+2].high && 
       GetUpperShadowHeight(rates[index+1]) < 10.0*Dec*_Point && 
       GetUpperShadowHeight(rates[index+2]) < 10.0*Dec*_Point && 
       GetUpperShadowHeight(rates[index+3]) < 10.0*Dec*_Point && 
       AlmostSameBodyHeight(rates[index+3], rates[index+2]) && 
       AlmostSameBodyHeight(rates[index+2], rates[index+1])) 
       return (true);
   return (false);
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+
int Condition(const MqlRates& rates[]) {

   if (!IsDoji(rates[3])) {
      if (IsBull(rates[3]) != IsBull(rates[4])) {
         if (MathMax(rates[4].close, rates[4].open) > MathMax(rates[3].close, rates[3].open) && 
             MathMin(rates[4].close, rates[4].open) < MathMin(rates[3].close, rates[3].open)) {
            
            if (IsLower(rates, 3) || (IsLower(rates, 4) && IsBull(rates[4]))) {Text="Поглощение"; CandleBuy=1;return(0);}
				if (IsHigher(rates, 3) || (IsHigher(rates, 4) && IsBear(rates[4]))) {Text="Поглощение"; CandleSell=1;return(0);}
            if (GetBodyHeight(rates[3]) >= 15.0 * _Point*Dec || (IsLower(rates, 4) && IsBull(rates[4]))) {Text="Поглощение"; CandleBuy=1;return(0);}
	         if (GetBodyHeight(rates[3]) >= 15.0 * _Point*Dec || (IsHigher(rates, 4) && IsBear(rates[4]))) {Text="Поглощение"; CandleSell=1;return(0);}
         }
      }
   }
   if (IsDoji(rates[3])) {
   	Print("IsDoji(rates[3]) ", IsDoji(rates[3]));
      if (MathMax(rates[4].close, rates[4].open) > MathMax(rates[3].close, rates[3].open) && 
          MathMin(rates[4].close, rates[4].open) < MathMin(rates[3].close, rates[3].open)) {
         if (IsLower(rates, 3) || (IsLower(rates, 4) && IsBull(rates[4]))) Text="Доджи поглощение бай";
         if (IsHigher(rates, 3) || (IsHigher(rates, 4) && IsBear(rates[4]))) Text="Доджи поглощение селл";
      Print("Доджи поглощения");
      }
   }
/*   if (IsBull(rates[2]) && IsBear(rates[1]) && IsHigher(rates, 2) && 
       GetBodyHeight(rates[2]) >= 10.0 * _Point*Dec && 
       rates[1].open > rates[2].high && 
       rates[1].close < rates[2].open + (rates[2].close - rates[2].open) / 2.0 && 
       GetLowCloseOpen(rates[1]) > GetLowCloseOpen(rates[2])) 
       {Text="Завеса из облаков"; CandleSell=1; return(0);}
       
   if (MathAbs(rates[2].close - rates[2].open) > 15.0 * _Point*Dec) {
      if (MathMax(rates[1].close, rates[1].open) < MathMax(rates[2].close, rates[2].open) && 
          MathMin(rates[1].close, rates[1].open) > MathMin(rates[2].close, rates[2].open)) {
         if ((IsBull(rates[2]) && IsHigher(rates, 2)) || (IsBull(rates[2]))) {Text="Харами"; CandleSell=1; return(0);}
         if ((IsBear(rates[2]) && IsLower(rates, 2)) || (IsBear(rates[2]))) {Text="Харами"; CandleBuy=1; return(0);}
      }
   }
   
   if (IsHammer(rates[1], rates, 1)) {Text="Молот"; CandleBuy=1;return(0);}
   if (IsHangMan(rates[1], rates, 1)) {Text="Повешенный"; CandleSell=1; return(0);}
   if (IsInvertHammer(rates[1], rates, 1)) {Text="Перевёрнутый Молот"; CandleBuy=1; return(0);}
   if (IsInvertHammerCFM(rates[1])) {Text="Перевёрнутый Молот"; CandleBuy=1; return(0);}
   
   if (IsBull(rates[1]) && IsBear(rates[2]) && 
       GetBodyHeight(rates[2]) >= 10.0 * _Point*Dec && 
       rates[1].open < rates[2].low && 
       rates[1].close > rates[2].close + (rates[2].open - rates[2].close) / 2.0 && 
       GetHighCloseOpen(rates[1]) < GetHighCloseOpen(rates[2])) 
       {Text="Просвет в облаках"; CandleBuy=1; return(0);}
       
   if (IsBear(rates[3]) && IsBull(rates[1]) && IsLower(rates, 3)) {
      if ((GetLowCloseOpen(rates[3]) > GetHighCloseOpen(rates[2])) || 
          ((GetLowCloseOpen(rates[1]) > GetHighCloseOpen(rates[2])) && 
          (GetHighCloseOpen(rates[1]) > GetLowCloseOpen(rates[3])) && 
          (GetBodyHeight(rates[2]) <= 10.0 * _Point*Dec) && 
          (GetBodyHeight(rates[3]) >= 8.0 * _Point*Dec) && 
          (GetBodyHeight(rates[1]) >= 8.0 * _Point*Dec)))
          {Text="Утренняя звезда"; CandleBuy=1;return(0);}
   }
   
   if (IsBull(rates[3]) && IsBear(rates[1]) && IsHigher(rates, 3)) {
      if ((GetHighCloseOpen(rates[3]) < GetLowCloseOpen(rates[2])) || 
          (GetHighCloseOpen(rates[1]) < GetLowCloseOpen(rates[2]) && 
          GetLowCloseOpen(rates[1]) < GetHighCloseOpen(rates[3]) && 
          GetBodyHeight(rates[2]) <= 10.0 * _Point*Dec && 
          GetBodyHeight(rates[3]) > 8.0 * _Point*Dec && 
          GetBodyHeight(rates[1]) > 8.0 * _Point*Dec)) 
          {Text="Вечерняя звезда";  CandleSell=1;return(0);}
   }
   
   if (GetLowerShadowHeight(rates[1]) < GetAllHeight(rates[1]) / 5.0) {
      if (GetUpperShadowHeight(rates[1]) > 2.0 * GetBodyHeight(rates[1]))
         if (IsHigher(rates, 1)) {Text="Падающая Звезда";  CandleSell=1; return(0);}
   }
   
   if ((IsHigher(rates, 2) && (rates[2].high == rates[1].high)) || (rates[3].high == rates[1].high) ||( rates[4].high == rates[1].high)) 
       {Text="Вершина Пинцет"; CandleSell=1; return(0);}
       
   if ((IsLower(rates, 2) && rates[2].low == rates[1].low) || rates[3].low == rates[1].low || rates[4].low == rates[1].low) 
       {Text="Основание Пинцет"; CandleBuy=1; return(0);}
 
   if (GetBodyHeight(rates[1]) >= 10.0 * _Point*Dec && IsBull(rates[1]) && GetLowerShadowHeight(rates[1]) == 0.0 && 
       GetBodyHeight(rates[1]) > GetAllHeight(rates[1]) / 2.0) 
       {Text="Захват за пояс";  CandleBuy=1; return(0);}
       
   if (GetBodyHeight(rates[1]) >= 10.0 * _Point*Dec && IsBear(rates[1]) && GetUpperShadowHeight(rates[1]) == 0.0 && 
       GetBodyHeight(rates[1]) > GetAllHeight(rates[1]) / 2.0) 
       {Text="Захват за пояс";  CandleSell=1; return(0);}

   if (IsHigher(rates, 3) && IsBull(rates[3]) && IsBear(rates[2]) && IsBear(rates[1]) && 
       rates[2].open > rates[3].open && rates[1].open > rates[2].open && rates[1].close < rates[2].close && 
       GetLowCloseOpen(rates[1]) > GetHighCloseOpen(rates[3]) && GetLowCloseOpen(rates[2]) > GetHighCloseOpen(rates[3])) 
       {Text="Две взлетевшие вороны";  CandleSell=1;return(0);}
       
   if (IsBull(rates[5]) && IsBear(rates[4]) && IsBear(rates[3]) && IsBear(rates[2]) && IsBull(rates[1]) && 
       rates[4].open < rates[1].close && GetBodyHeight(rates[5]) >= 5.0 * _Point && GetBodyHeight(rates[1]) >= 5.0 * _Point*Dec) 
       {Text="Удержание на татами";  CandleBuy=1; return(0);}
       
   if (IsThree_Crows(rates, 1)) {Text="Три вороны"; CandleSell=1; return(0);}
   
   if (GetBodyHeight(rates[1]) > 5.0 * _Point && GetBodyHeight(rates[2]) > 5.0 * _Point) {
      if (IsHigher(rates, 1) && IsBull(rates[2]) && IsBear(rates[1]) && 
          GetHighCloseOpen(rates[1]) - GetHighCloseOpen(rates[2]) >= 2.0 * _Point*Dec && 
          rates[2].close > rates[1].close && GetBodyHeight(rates[2]) >= 10.0 * _Point*Dec) 
          {Text="Контратака";  CandleSell=1; return(0);}
          
      if (IsLower(rates, 1) && IsBear(rates[2]) && IsBull(rates[1]) && 
          GetLowCloseOpen(rates[2]) - GetLowCloseOpen(rates[1]) >= 2.0 * _Point*Dec && 
          rates[2].close < rates[1].close && GetBodyHeight(rates[2]) >= 10.0 * _Point*Dec) 
          {Text="Контратака";  CandleBuy=1; return(0);}
   }
   
   if (GetBodyHeight(rates[1]) > 5.0 * _Point && GetBodyHeight(rates[2]) > 5.0 * _Point) {
      if (IsBull(rates[2]) && IsBear(rates[1]) && rates[2].open - rates[1].open >= -2.0 * _Point*Dec && GetBodyHeight(rates[2]) >= 2.0 * _Point*Dec) 
          {Text="Разделение"; CandleSell=1; return(0);}
          
      if (IsBear(rates[2]) && IsBull(rates[1]) && rates[1].open - rates[2].open >= -2.0 * _Point*Dec && GetBodyHeight(rates[2]) >= 2.0 * _Point*Dec) 
          {Text="Разделение";  CandleBuy=1; return(0);}
   }
   
   if (rates[1].close == rates[1].open && GetLowerShadowHeight(rates[1]) == 0.0) {Text="Доджи-надгробие"; CandleSell=1; return(0);}
   
   if (IsHigher(rates, 1) && MathAbs(rates[1].close - rates[1].open) < 2.0 * _Point*Dec && GetAllHeight(rates[1]) > 10.0 * _Point*Dec && rates[1].high > rates[2].high) 
       {Text="Длинноногий доджи"; CandleSell=1; return(0);}
       
   if (IsLower(rates, 1) && MathAbs(rates[1].close - rates[1].open) < 2.0 * _Point*Dec && GetAllHeight(rates[1]) > 10.0 * _Point*Dec && rates[1].low < rates[2].low) 
       {Text="Длинноногий доджи"; CandleBuy=1; return(0);}
  
   if ((GetBodyHeight(rates[2]) > 10.0 * _Point*Dec && IsHigher(rates, 2)) || (IsHigher(rates, 1) && IsBull(rates[2]) && MathAbs(rates[1].close - rates[1].open) < 1.0 * _Point*Dec)) 
       {Text="Доджи поглощения"; CandleSell=1; return(0);}
       
   if ((GetBodyHeight(rates[2]) > 10.0 * _Point*Dec && IsLower(rates, 2)) || (IsLower(rates, 1) && IsBear(rates[2]) && MathAbs(rates[1].close - rates[1].open) < 1.0 * _Point*Dec)) 
       {Text="Доджи поглощения"; CandleBuy=1; return(0);}
      
   if (IsHigher(rates, 3) || (IsHigher(rates, 2) && (IsBull(rates[3]) && IsBull(rates[2]) && IsBear(rates[1])) && (rates[1].low - rates[3].low >= 2.0 * _Point) && 
       (rates[2].open - rates[3].close > 0.1 * _Point*Dec) && (rates[1].close < rates[2].open) && (MathAbs(GetBodyHeight(rates[1]) - GetBodyHeight(rates[2])) < 5.0 * _Point*Dec))) 
       {Text="Разрыв Тасуки";   CandleBuy=1; return(0);}
       
   if (IsLower(rates, 3) || (IsLower(rates, 2) && (IsBear(rates[3]) && IsBear(rates[2]) && IsBull(rates[1])) && (rates[3].high - rates[1].high >= 2.0 * _Point) && 
       (rates[3].close - rates[2].open > 0.1 * _Point*Dec) && (rates[1].close > rates[2].open) && (MathAbs(GetBodyHeight(rates[1]) - GetBodyHeight(rates[2])) < 5.0 * _Point*Dec)))
       {Text="Разрыв Тасуки"; CandleSell=1; return(0);}

   if (IsHigher(rates, 3) && (IsBull(rates[3]) && IsBull(rates[2]) && IsBull(rates[1]))  && MathAbs(rates[1].open - rates[2].open) < 3.0 * _Point*Dec && 
       MathAbs(GetBodyHeight(rates[1]) - GetBodyHeight(rates[2])) < 10.0 * _Point*Dec) 
       {Text="Смежные белые свечи"; CandleBuy=1; return(0);}
       
   if (IsLower(rates, 3) && (IsBear(rates[3]) && IsBull(rates[2]) && IsBull(rates[1]))  && MathAbs(rates[1].open - rates[2].open) < 3.0 * _Point*Dec && 
       MathAbs(GetBodyHeight(rates[1]) - GetBodyHeight(rates[2])) < 10.0 * _Point*Dec) 
       {Text="Смежные белые свечи"; CandleSell=1; return(0);}
      
   if (IsHigher(rates, 5) && IsBull(rates[5]) && IsBull(rates[1]) && IsBear(rates[2]) && IsBear(rates[3]) && IsBear(rates[4]) && GetBodyHeight(rates[5]) > 5.0 * _Point &&
      GetBodyHeight(rates[1]) > 5.0 * _Point*Dec && rates[5].open < rates[1].close) {Text="Три метода"; CandleBuy=1; return(0);}
      
   if (IsLower(rates, 5) && IsBear(rates[5]) && IsBear(rates[1]) && IsBull(rates[2]) && IsBull(rates[3]) && IsBull(rates[4]) && GetBodyHeight(rates[5]) > 5.0 * _Point &&
      GetBodyHeight(rates[1]) > 5.0 * _Point*Dec && rates[5].open > rates[1].close) {Text="Три метода";  CandleSell=1; return(0);}
          
   if (IsHigher(rates, 1) && IsBull(rates[1]) && IsBull(rates[2]) && rates[1].open - rates[2].close >= 1 * _Point*Dec) {Text="Окно"; CandleBuy=1; return(0);}
   if (IsLower(rates, 1) && IsBear(rates[1]) && IsBear(rates[2]) && rates[2].close - rates[1].open >= 1 * _Point*Dec) {Text="Окно"; CandleSell=1; return(0);}

   if (IsThree_White_Soldiers(rates, 0)) {Text="Три белых солдата"; CandleBuy=1; return(0);}
   
   if (IsBull(rates[3]) && IsBull(rates[2]) && IsBull(rates[1]) && rates[2].open > rates[3].open + GetBodyHeight(rates[3]) / 2.0 && rates[1].open > rates[2].open +
      GetBodyHeight(rates[2]) / 2.0 && rates[2].close > rates[3].close && rates[1].close > rates[2].close && rates[2].high > rates[3].high && rates[1].high > rates[2].high  && 
      GetBodyHeight(rates[3]) > GetBodyHeight(rates[2]) && GetBodyHeight(rates[2]) > GetBodyHeight(rates[1])) 
      {Text="Отбитое наступление"; CandleSell=1; return(0);}

   if (IsBull(rates[3]) && IsBull(rates[2]) && IsBull(rates[1]) && rates[2].open > rates[3].open + GetBodyHeight(rates[3]) / 2.0 && rates[1].open > rates[2].open +
      GetBodyHeight(rates[2]) / 2.0 && rates[2].close > rates[3].close && rates[1].close > rates[2].close && rates[2].high > rates[3].high && rates[1].high > rates[2].high && 
      GetBodyHeight(rates[3]) < GetBodyHeight(rates[2])/2 && GetBodyHeight(rates[1]) < GetBodyHeight(rates[2])/2) 
      {Text="Торможение";  CandleSell=1; return(0);}
      
   if (IsBull(rates[1]) && IsThree_Crows(rates, 2) && rates[1].close > rates[2].open) {Text="Тройной удар"; CandleSell=1; return(0);}
   if (IsBear(rates[1]) && IsThree_White_Soldiers(rates, 1) && rates[1].close < rates[2].open) {Text="Тройной удар"; CandleBuy=1; return(0);}
   
   if (IsBear(rates[2]) && IsBull(rates[1])  && rates[1].close < rates[2].open - (rates[2].open - rates[2].close) / 2.0 && rates[1].open < GetLowCloseOpen(rates[2])) 
       {Text="У линии шеи";  CandleSell=1; return(0);}
       
   if (IsBull(rates[2]) && IsBear(rates[1])  && rates[1].close > rates[2].open + (rates[2].close - rates[2].open) / 2.0 && rates[1].open > GetHighCloseOpen(rates[2])) 
       {Text="У линии шеи";  CandleBuy=1; return(0);}      
*/
   return (0);
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+  
void CreateTextObject(datetime a_datetime_0, double a_price_4, color a_color_12, string a_text_16) {
   string l_name_24;
   l_name_24=PREFIX+TimeToString(TimeCurrent());

   if (CandleSell>0) {
      ObjectCreate(0,l_name_24,OBJ_ARROW,0,a_datetime_0,a_price_4); 
      ObjectSetInteger(0,l_name_24,OBJPROP_ARROWCODE,226); 
      ObjectSetInteger(0,l_name_24,OBJPROP_ANCHOR,ANCHOR_BOTTOM); 
      ObjectSetInteger(0,l_name_24,OBJPROP_COLOR,SellColor);  
      
      ObjectCreate(0,l_name_24+"T",OBJ_TEXT,0,a_datetime_0,a_price_4); 
      ObjectSetString(0,l_name_24+"T",OBJPROP_TEXT,"       "+a_text_16);
      ObjectSetInteger(0,l_name_24+"T",OBJPROP_FONTSIZE,7);
      ObjectSetString(0,l_name_24+"T",OBJPROP_FONT,font); 
      ObjectSetInteger(0,l_name_24+"T",OBJPROP_ANCHOR,ANCHOR_BOTTOM); 
      ObjectSetDouble(0,l_name_24+"T",OBJPROP_ANGLE,90); 
      ObjectSetInteger(0,l_name_24+"T",OBJPROP_COLOR,TextColor);     
   }
   if (CandleBuy>0) {
      ObjectCreate(0,l_name_24,OBJ_ARROW,0,a_datetime_0,a_price_4); 
      ObjectSetInteger(0,l_name_24,OBJPROP_ARROWCODE,225); 
      ObjectSetInteger(0,l_name_24,OBJPROP_ANCHOR,ANCHOR_TOP); 
      ObjectSetInteger(0,l_name_24,OBJPROP_COLOR,BuyColor);  
      
      ObjectCreate(0,l_name_24+"T",OBJ_TEXT,0,a_datetime_0,a_price_4); 
      ObjectSetString(0,l_name_24+"T",OBJPROP_TEXT,"       "+a_text_16);
      ObjectSetInteger(0,l_name_24+"T",OBJPROP_FONTSIZE,7);
      ObjectSetString(0,l_name_24+"T",OBJPROP_FONT,font); 
      ObjectSetInteger(0,l_name_24+"T",OBJPROP_ANCHOR,ANCHOR_BOTTOM);    
      ObjectSetDouble(0,l_name_24+"T",OBJPROP_ANGLE,-90);  
      ObjectSetInteger(0,l_name_24+"T",OBJPROP_COLOR,TextColor);      
   }      
}
//+------------------------------------------------------------------+
//|                                                                  |
//+------------------------------------------------------------------+  
void DrawLogo2() {

   string l_name_8;
   l_name_8 = PREFIX+"Logo" + "11";

   if (ObjectFind(0, l_name_8) == -1) {
      ObjectCreate(0, l_name_8, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, l_name_8, OBJPROP_CORNER, CORNER_RIGHT_LOWER);
      ObjectSetInteger(0, l_name_8, OBJPROP_XDISTANCE, 130);
      ObjectSetInteger(0, l_name_8, OBJPROP_YDISTANCE, 15);
   }
   ObjectSetString(0, l_name_8, OBJPROP_TEXT, "http://wellforex.ru");
   ObjectSetInteger(0, l_name_8, OBJPROP_FONTSIZE, 8);
   ObjectSetString(0, l_name_8, OBJPROP_FONT, "Verdana");
   ObjectSetInteger(0, l_name_8, OBJPROP_COLOR, clrSilver);

   l_name_8 = PREFIX+"Logo" + "12";
   if (ObjectFind(0, l_name_8) == -1) {
      ObjectCreate(0, l_name_8, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, l_name_8, OBJPROP_CORNER, CORNER_RIGHT_LOWER);
      ObjectSetInteger(0, l_name_8, OBJPROP_XDISTANCE, 110);
      ObjectSetInteger(0, l_name_8, OBJPROP_YDISTANCE, 30);
   }
   ObjectSetString(0, l_name_8, OBJPROP_TEXT, "WELLFOREX");
   ObjectSetInteger(0, l_name_8, OBJPROP_FONTSIZE, 10);
   ObjectSetString(0, l_name_8, OBJPROP_FONT, "Verdana");
   ObjectSetInteger(0, l_name_8, OBJPROP_COLOR, clrRed);
}