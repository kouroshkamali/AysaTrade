//+------------------------------------------------------------------+
//|                                                   AysaTrade.mq5  |
//|  Aysa Trade (آیسا ترید)  -  https://aysatrade.ir                  |
//|  Graphical trade panel: risk calc, lines, partial close,         |
//|  7 trailing types, breakeven, OCO, virtual orders, time manager, |
//|  prop-firm guard                                                 |
//+------------------------------------------------------------------+
//|  Copyright (C) 2026 Kourosh Kamali - https://aysatrade.ir        |
//|  Free software: GNU General Public License v3.0 (see LICENSE).   |
//|  Official source: https://github.com/kouroshkamali/AysaTrade     |
//+------------------------------------------------------------------+
#property copyright "Aysa Trade"
#property link      "https://aysatrade.ir"
#property version   "2.67"
#property description "Aysa Trade (آیسا ترید) - professional trade management panel for MetaTrader 5\nابزار حرفه‌ای مدیریت معاملات در متاتریدر ۵\nhttps://aysatrade.ir   info@aysatrade.ir"
#include <Trade\Trade.mqh>
#include <Canvas\Canvas.mqh>
#include <Generic\HashMap.mqh>
#define TA_NAME "Aysa Trade"
#define TA_SITE "aysatrade.ir"
#define TA_MAIL "info@aysatrade.ir"
#define TA_VER "v2.6.7"
#define TA_CMT "Aysa Trade " TA_VER     // default order comment (fits the 31-character broker limit)

enum ENUM_TA_LANG   { LANG_EN=0, LANG_FA=1 };
enum ENUM_TA_THEME  { TH_DARK=0, TH_LIGHT=1, TH_COLOR=2, TH_CUSTOM=3 };
enum ENUM_RISK_MODE { RM_CURRENCY=0, RM_BALANCE=1, RM_EQUITY=2, RM_FREEMARGIN=3, RM_CUSTOM=4, RM_AB_DAY=5, RM_AB_WEEK=6, RM_AB_MONTH=7 };
enum ENUM_TRAIL_TYPE{ TR_PIPS=0, TR_FRACTAL=1, TR_MA=2, TR_SAR=3, TR_ATR=4, TR_PARTIAL=5, TR_HILO=6 };

input group "=== General ==="
input ulong          InpMagic      = 20261005;   // Magic number
input ENUM_TA_LANG   InpLang       = LANG_FA;    // Help language / زبان توضیحات (tooltips, help texts, messages)
input bool           InpDiag       = false;      // Diagnostics log (mouse / clicks) / ثبت عیب‌یابی ماوس و کلیک
input int            InpUiPct      = 0;          // Panel size % (0 = auto from screen DPI) / اندازه پنل ٪ (۰ = خودکار)
input int            InpFontPct    = 0;          // Font size % (0 = 100) / اندازه فونت ٪ (۰ = ۱۰۰)
input ENUM_TA_THEME  InpTheme      = TH_LIGHT;   // Theme (Dark / Light / Color / Custom)
input int            InpPanelX     = 20;         // Panel X
input int            InpPanelY     = 30;         // Panel Y
input int            InpSlippage   = 30;         // Slippage (points)
input bool           InpAllMagics  = true;       // Manage positions of any magic
input group "=== Defaults (used only until you change them on the panel) ==="
input ENUM_RISK_MODE InpRiskMode   = RM_BALANCE; // Risk calculation method
input double         InpRisk       = 1.0;        // Risk value (% or currency)
input double         InpCustomBase = 10000.0;    // Base for "% Custom"
input double         InpLot        = 0.10;       // Default lot
input double         InpRR         = 2.0;        // Default R/TP
input double         InpRSL        = 1.0;        // Default R/SL
input int            InpDefSL      = 200;        // Default SL (points)
input int            InpDefEntry   = 100;        // Default pending distance (points)
input int            InpMagnet     = 10;         // Entry magnet to market price (pixels)
input group "=== Behaviour ==="
input bool           InpConfirm    = false;      // Confirm new orders
input bool           InpSound      = false;      // Sound alerts
input bool           InpAutoShot   = false;      // Auto screenshot on trade
input bool           InpHotkeys    = false;      // Enable hotkeys (Ctrl+Shift + key)
input group "=== Hotkeys: Ctrl+Shift + letter (empty = off). MT5 itself uses Ctrl + A B C D E F G H I K L M N O P R S T W Y Z ==="
input string         InpHkBuy      = "U";        // Buy
input string         InpHkSell     = "J";        // Sell
input string         InpHkClose    = "X";        // Close all positions
input string         InpHkLines    = "V";        // Lines on / off
input string         InpHkDraw     = "Q";        // Draw trade on / off
input string         InpHkMin      = "";         // Minimize panel
input string         InpHkTheme    = "";         // Next theme
input string         InpHkShot     = "";         // Screenshot
input string         InpHkAlert    = "";         // S/R line alert on / off
input string         InpHkCompact  = "";         // Compact dashboard on / off
input group "=== Telegram (switch: Setup > Guard). Add https://api.telegram.org to Tools > Options > Expert Advisors > Allow WebRequest ==="
input string         InpTgToken    = "";         // Telegram bot token (from @BotFather)
input string         InpTgChat     = "";         // Telegram chat id

//---------------------------------------------------------------- palettes (index 3 = Custom, edited on the Colors page)
struct Pal { color bg,head,tab,tabAct,btn,btnTxt,edit,editTxt,txt,accent,accTxt,buy,sell,border,good,bad,muted,vBuy,vSell,zTP,zSL,apOff,apOn,trLine,beLine,news,rBtn,lockOn,lockOff,dots,guide,warn,prTP,prSL,ageNew,ageOld; };
Pal g_pal[4];
int g_th=0;
#define NPC 36
string g_pcN[NPC]={"Panel","Header","Tab","Tab active","Button","Button text","Input","Input text","Text","Toggle on","Toggle text",
                   "Buy button","Sell button","Border","Profit","Loss","Muted","Chart buy","Chart sell","TP zone","SL zone",
                   "Pilot off","Pilot on","Trail line","BE line","News bar","R button","Lock on","Lock off","Menu ...","Guide line","Warning","Part TP","Part SL","Age new","Age old"};

color PalGet(const Pal &p,int i)
  {
   switch(i)
     {
      case 0: return p.bg;     case 1: return p.head;   case 2: return p.tab;    case 3: return p.tabAct;
      case 4: return p.btn;    case 5: return p.btnTxt; case 6: return p.edit;   case 7: return p.editTxt;
      case 8: return p.txt;    case 9: return p.accent; case 10: return p.accTxt; case 11: return p.buy;
      case 12: return p.sell;  case 13: return p.border; case 14: return p.good; case 15: return p.bad;
      case 16: return p.muted; case 17: return p.vBuy; case 18: return p.vSell;  case 19: return p.zTP;
      case 20: return p.zSL;   case 21: return p.apOff; case 22: return p.apOn;   case 23: return p.trLine;
      case 24: return p.beLine; case 25: return p.news; case 26: return p.rBtn;   case 27: return p.lockOn;
      case 28: return p.lockOff; case 29: return p.dots; case 30: return p.guide; case 31: return p.warn;
      case 32: return p.prTP; case 33: return p.prSL; case 34: return p.ageNew; case 35: return p.ageOld;
     }
   return clrGray;
  }

void PalSet(Pal &p,int i,color c)
  {
   switch(i)
     {
      case 0: p.bg=c; break;     case 1: p.head=c; break;   case 2: p.tab=c; break;    case 3: p.tabAct=c; break;
      case 4: p.btn=c; break;    case 5: p.btnTxt=c; break; case 6: p.edit=c; break;   case 7: p.editTxt=c; break;
      case 8: p.txt=c; break;    case 9: p.accent=c; break; case 10: p.accTxt=c; break; case 11: p.buy=c; break;
      case 12: p.sell=c; break;  case 13: p.border=c; break; case 14: p.good=c; break; case 15: p.bad=c; break;
      case 16: p.muted=c; break; case 17: p.vBuy=c; break;  case 18: p.vSell=c; break; case 19: p.zTP=c; break;
      case 20: p.zSL=c; break;   case 21: p.apOff=c; break; case 22: p.apOn=c; break;   case 23: p.trLine=c; break;
      case 24: p.beLine=c; break; case 25: p.news=c; break; case 26: p.rBtn=c; break;   case 27: p.lockOn=c; break;
      case 28: p.lockOff=c; break; case 29: p.dots=c; break; case 30: p.guide=c; break; case 31: p.warn=c; break;
      case 32: p.prTP=c; break; case 33: p.prSL=c; break; case 34: p.ageNew=c; break; case 35: p.ageOld=c; break;
     }
  }

void InitPal()
  {
   g_pal[0].bg=C'24,27,33';     g_pal[0].head=C'34,38,46';   g_pal[0].tab=C'44,49,60';   g_pal[0].tabAct=C'0,122,204';
   g_pal[0].btn=C'48,54,66';    g_pal[0].btnTxt=C'230,232,236'; g_pal[0].edit=C'16,18,23'; g_pal[0].editTxt=clrWhite;
   g_pal[0].txt=C'205,210,220'; g_pal[0].accent=C'0,150,136'; g_pal[0].accTxt=clrWhite;
   g_pal[0].buy=C'38,166,91';   g_pal[0].sell=C'214,69,65';  g_pal[0].border=C'62,68,82';
   g_pal[0].good=C'80,200,120'; g_pal[0].bad=C'255,95,90';   g_pal[0].muted=C'140,146,160';

   g_pal[1].bg=C'246,247,249';  g_pal[1].head=C'226,230,237'; g_pal[1].tab=C'218,223,232'; g_pal[1].tabAct=C'0,120,212';
   g_pal[1].btn=C'255,255,255'; g_pal[1].btnTxt=C'30,30,30'; g_pal[1].edit=clrWhite;      g_pal[1].editTxt=clrBlack;
   g_pal[1].txt=C'40,44,52';    g_pal[1].accent=C'0,150,136'; g_pal[1].accTxt=clrWhite;
   g_pal[1].buy=C'30,150,80';   g_pal[1].sell=C'205,60,60';  g_pal[1].border=C'188,194,206';
   g_pal[1].good=C'0,140,60';   g_pal[1].bad=C'200,30,30';   g_pal[1].muted=C'110,116,128';

   g_pal[2].bg=C'0,150,170';    g_pal[2].head=C'0,118,138';  g_pal[2].tab=C'30,170,230';  g_pal[2].tabAct=C'70,90,210';
   g_pal[2].btn=C'30,160,225';  g_pal[2].btnTxt=clrWhite;    g_pal[2].edit=clrWhite;      g_pal[2].editTxt=clrBlack;
   g_pal[2].txt=clrWhite;       g_pal[2].accent=C'255,196,0'; g_pal[2].accTxt=clrBlack;
   g_pal[2].buy=C'0,160,0';     g_pal[2].sell=C'225,60,60';  g_pal[2].border=C'0,100,120';
   g_pal[2].good=C'170,255,170'; g_pal[2].bad=C'255,170,160'; g_pal[2].muted=C'200,235,240';
   for(int t=0;t<3;t++)
     {
      g_pal[t].vBuy=C'0,140,60'; g_pal[t].vSell=C'200,55,55'; g_pal[t].zTP=C'205,235,205'; g_pal[t].zSL=C'255,205,205';
      g_pal[t].apOff=C'150,90,15'; g_pal[t].apOn=C'200,40,40'; g_pal[t].trLine=C'0,110,190'; g_pal[t].beLine=C'200,130,0';
      g_pal[t].news=C'190,30,30'; g_pal[t].rBtn=C'0,110,190'; g_pal[t].lockOn=C'255,200,0'; g_pal[t].lockOff=C'90,90,90';
      g_pal[t].dots=C'60,60,70'; g_pal[t].guide=C'120,126,138'; g_pal[t].warn=C'230,150,0';
      g_pal[t].prTP=C'0,110,190'; g_pal[t].prSL=C'200,130,0';
      g_pal[t].ageNew=C'215,35,35'; g_pal[t].ageOld=C'85,92,104';      // v2.6.3 trade age timer
     }

   g_pal[3]=g_pal[0];
   for(int i=0;i<NPC;i++)
      if(HasG("cp"+IntegerToString(i))) PalSet(g_pal[3],i,(color)(int)GetG("cp"+IntegerToString(i),0));
  }

void SaveCustomPal() { for(int i=0;i<NPC;i++) PutG("cp"+IntegerToString(i),(double)(int)PalGet(g_pal[3],i)); }

string Hex(color c) { int v=(int)c; return StringFormat("#%02X%02X%02X",v&0xFF,(v>>8)&0xFF,(v>>16)&0xFF); }

// "#RRGGBB" or "R,G,B"
bool ParseColor(string s,color &c)
  {
   StringTrimLeft(s); StringTrimRight(s); StringToUpper(s);
   if(StringLen(s)==7 && StringGetCharacter(s,0)=='#')
     {
      int v[3];
      for(int k=0;k<3;k++)
        {
         int r=0;
         for(int j=0;j<2;j++)
           {
            ushort ch=StringGetCharacter(s,1+k*2+j); int d;
            if(ch>='0' && ch<='9') d=ch-'0'; else if(ch>='A' && ch<='F') d=ch-'A'+10; else return false;
            r=r*16+d;
           }
         v[k]=r;
        }
      c=(color)(v[0]|(v[1]<<8)|(v[2]<<16)); return true;
     }
   string p[]; if(StringSplit(s,',',p)!=3) return false;
   int r=(int)StringToInteger(p[0]), g=(int)StringToInteger(p[1]), b=(int)StringToInteger(p[2]);
   if(r<0||r>255||g<0||g>255||b<0||b>255) return false;
   c=(color)(r|(g<<8)|(b<<16)); return true;
  }

//---------------------------------------------------------------- structs
struct VStop    { ulong ticket; double sl; double tp; };
struct VPend    { int id; int type; double price; double lot; double sl; double tp; uchar sym[16]; uchar cmt[24]; datetime exp; };   // exp = expiry, server time (0 = none)
struct VPendV1  { int id; int type; double price; double lot; double sl; double tp; uchar sym[16]; uchar cmt[24]; };                 // file layout before v2.6.7
struct PartPlan { ulong ticket; double initVol; double tpPrice[5]; double tpPct[5]; double slPrice[5]; double slPct[5]; int tpMask; int slMask; int beAfter; };
struct TimeTask { datetime t; int act; double lot; double sl; double tp; int rep; uchar sym[16]; };
struct TimeTaskV1 { datetime t; int act; double lot; double sl; double tp; int rep; };     // file layout before v2.4.5

VStop    g_vs[];
VPend    g_vp[];
PartPlan g_pl[];
TimeTask g_tt[];
bool g_master=false, g_symMaster=false; int g_nInst=1, g_nSym=1; long g_mainId=0; string g_mainSym=""; datetime g_t0=0;   // see InstScan()

//---------------------------------------------------------------- panel registry
// layout grid: panel 296 px wide, 8 px margins, inner width 280
//   2 columns: width 138   3 columns: width 90   4 columns: width 67   5 columns (tabs): width 52
#define PW   296
#define HDR  28
#define MAXO 900
#define W2   138
#define W3   90
#define W4   67
#define W5   52
#define W6   43
#define RX   288          // right edge of the content area
int X2(int c) { return 8+c*142; }
int X3(int c) { return 8+c*95;  }
int X4(int c) { return 8+c*71;  }
int X5(int c) { return 8+c*57;  }
int X6(int c) { return 8+c*47;  }

#define R_BG   0
#define R_LBL  2
#define R_BTN  3
#define R_TAB  4
#define R_TOG  5
#define R_BUY  6
#define R_SELL 7
#define R_EDIT 8
#define R_CMB  9
#define R_SW   10
#define R_MUT  11
#define R_AP   12

#define NPAGES 15
#define PG_PROP 6
#define PG_SET  7
#define PG_INFO 8
#define PG_COL  9
#define PG_AP  10
#define PG_TMR 11
#define PG_PICK 12      // color picker (opened from a color swatch or the chart menu)
#define PG_GRD  13      // v2.6.0: trade guards, ATR SL, Smart SL, basket BE line, Telegram, presets
#define PG_STAT 14      // v2.6.0: trade statistics
#define PGDY   -24        // page content sits one row higher (only one row of tabs)
bool g_noBuy=false, g_noSell=false, g_hasTr=false;
int  g_trU=0, g_beU=0, g_ptU=0;       // units: 0 points, 1 R (multiples of the trade's initial SL distance)
// trailing parameters that are distances (can be given in R)
bool g_trP[7][4]={{true,true,true,false},{true,true,false,false},{true,false,false,true},{true,false,false,true},{true,false,false,false},{true,true,false,false},{true,false,true,false}};
bool   g_dw=false;                    // draw-to-trade: mouse is drawing
datetime g_dwT0=0; double g_dwP0=0; int g_dwY0=0;

// page codes: -2 header (always), -1 all pages, 0..9 pages, 100 Fn block, -3 trade footer, -4 message footer
// MT5 object/chart reads (ObjectGet*, ObjectFind, ChartGet*) are synchronous: each one waits until the chart
// has executed every queued command. On macOS/Wine (DPI 192) that wait is long, so the panel keeps its own copy
// of every state and text it set and reads that instead of the chart.
bool g_cs[MAXO]; string g_ct[MAXO]; bool g_cl[MAXO];   // cached OBJPROP_STATE, OBJPROP_TEXT, is-label
int  g_vz[MAXO];                                       // cached visibility sent by ShowPage (-1 = not sent yet)
int  g_cw=0, g_ch=0;                                   // cached chart size in pixels (ChartSize())
string g_on[MAXO]; int g_ox[MAXO]; int g_oy[MAXO]; int g_ow[MAXO]; int g_oh[MAXO]; int g_pg[MAXO]; int g_rl[MAXO]; bool g_ac[MAXO]; bool g_hid[MAXO];
int  g_n=0;
int  g_px=20, g_py=30, g_panelH=400;
int  g_page=0;
bool g_min=false;
// v2.6.1 compact dashboard: one bar (CW x CH layout px) with an idle row and a trade row (see BuildCompact)
#define CW   470
#define CH   52
#define CHB  32          // top band of the bar
bool g_cmp=false;        // compact mode (per chart, key "cmp")
bool g_cTrade=false;     // the bar shows its trade row (open position of this symbol)
int  PWc()  { return g_cmp?CW:PW; }
int  HDRc() { return g_cmp?CHB:HDR; }
bool g_drag=false; int g_dx=0, g_dy=0;

string g_rmN[8]={"$ Currency","% Balance","% Equity","% Free Margin","% Custom","% AB prev Day","% AB prev Week","% AB prev Month"};
string g_trN[7]={"Pips","Fractals","Moving Average","Parabolic SAR","ATR","Partial close","High-Low bars"};
// "" = parameter not used by this trailing type (row is hidden)
string g_trL[7][4]={
 {"Start (pts)","Distance (pts)","Step (pts)",""},
 {"Start (pts)","Offset (pts)","",""},
 {"Start (pts)","MA period","MA method","Offset (pts)"},
 {"Start (pts)","SAR step","SAR max","Offset (pts)"},
 {"Start (pts)","ATR period","ATR multiplier",""},
 {"Start (pts)","Every N pts","Close % each",""},
 {"Start (pts)","Bars count","Offset (pts)",""}};
double g_trD[7][4]={{0,100,10,0},{0,10,0,0},{0,20,1,10},{0,0.02,0.2,10},{0,14,2,0},{100,100,20,0},{0,5,10,0}};
ENUM_TIMEFRAMES g_tfs[8]={PERIOD_CURRENT,PERIOD_M1,PERIOD_M5,PERIOD_M15,PERIOD_M30,PERIOD_H1,PERIOD_H4,PERIOD_D1};
string g_tfN[8]={"Chart TF","M1","M5","M15","M30","H1","H4","D1"};
string g_actN[7]={"Buy","Sell","Close Buy","Close Sell","Close All","Delete Pending","MetaTrader Exit"};
string g_maN[4]={"SMA","EMA","SMMA","LWMA"};
string g_dayN[7]={"Mo","Tu","We","Th","Fr","Sa","Su"};
string g_thN[4]={"Dark","Light","Color","Custom"};
string g_prAN[2]={"Close all + block","Alert only"};
string g_pctN[2]={"%","Money"};
string g_prDDN[2]={"Static","Trailing"};
string g_prDBN[2]={"Balance","Max(Bal, Eq)"};
string g_apTAN[2]={"Close all","BE / close"};
string g_nwIN[3]={"High","Medium+","All"};
string g_nwCN[2]={"Symbol only","All"};
string g_langN[2]={"English","فارسی"};
// candle timer: timer 1 = chart timeframe, timer 2 = chosen timeframe; position 0 = right of the candle, 1-4 = corners
ENUM_TIMEFRAMES g_ctTFs[9]={PERIOD_M1,PERIOD_M5,PERIOD_M15,PERIOD_M30,PERIOD_H1,PERIOD_H4,PERIOD_D1,PERIOD_W1,PERIOD_MN1};
string g_ctTFN[9]={"M1","M5","M15","M30","H1","H4","D1","W1","MN1"};
int    g_ctTF=4, g_ctPos=0;
color  g_ctC1=C'158,158,158', g_ctC2=C'230,162,60';
string g_ctKey1="", g_ctKey2="", g_ctTx1="", g_ctTx2="";   // last values sent to the chart (nothing is sent when unchanged)
// commission per lot (round turn) learned from the account history of this symbol; -1 = no history
double   g_cmPerLot=-1; string g_cmSym=""; datetime g_cmT=0;
// color picker: kind 0 = Colors page entry g_pkIdx, 1/2 = candle timer 1/2, 3 = tool color of trade/order g_pkTk
#define PK_X 10
#define PK_Y 136
#define PK_W 276
#define PK_H 140
#define PK_BOX 248       // hue x lightness box; a gray strip fills the rest (after a 4 px gap)
long g_pkCx=0, g_pkCy=0;  // chart pixels of the last object click
int g_pkKind=-1, g_pkIdx=0, g_pkBack=0; ulong g_pkTk=0; color g_pkOld=clrBlack, g_pkNew=clrBlack;
bool g_info3=false;      // third footer line (commission / prop) is shown
int g_nwI=0, g_nwC=0;

int g_rm=1;          // risk method
int g_ot=0;          // order type 0 market 1 stop 2 limit
int g_trT=0;         // trailing type
int g_trTFi=0;       // trailing timeframe index
int g_tact=0;        // time-manager action
int g_ldir=1;        // lines direction (+1 buy / -1 sell)
bool g_nwShow=false; datetime g_nwChk=0, g_nwTime=0; string g_nwName="";
int g_apTA=0;          // auto pilot time action: 0 close all, 1 breakeven (or close when BE is not possible)
int g_prA=0, g_prDT=0, g_prMT=0, g_prDD=0, g_prDB=0;   // prop rules: action, daily type, max type, DD mode, daily base
double g_sl=200, g_tp=400, g_ent=100;   // SL / TP / pending distance in points (source of truth)
bool   g_relang=false;                    // rebuild the panel in the new help language on the next timer tick
bool   g_pm=false;                        // price mode: fields show prices instead of points
string g_msg="";
datetime g_msgT=0;

//---------------------------------------------------------------- language (0 = English, 1 = Persian) - Setup › Language
int g_lang=1;
string L(string en,string fa) { return (g_lang==1)?fa:en; }
// font multiplier: g_uk*96/DPI (1.0 when the panel follows the DPI) times the Font size % input
double g_fsK=1.0;
// The whole layout is in "layout pixels" (96 DPI). On a high-DPI screen (macOS/Wine Retina: 192) a chart pixel is
// half as big, so positions and sizes are multiplied by g_uk when written to the chart (SC) and mouse / chart
// coordinates are divided by it when read (UN). Font sizes are in points, which MT5 already scales by the DPI.
double g_uk=1.0;
int SC(int v) { return (int)MathRound(v*g_uk); }   // layout -> chart pixels
int UN(int v) { return (int)MathRound(v/g_uk); }   // chart pixels -> layout
void InitFS()
  {
   int dpi=(int)TerminalInfoInteger(TERMINAL_SCREEN_DPI); if(dpi<=0) dpi=96;
   g_uk=(InpUiPct>0)?InpUiPct/100.0:MathMax(1.0,dpi/96.0);
   g_uk=MathMax(0.5,MathMin(4.0,g_uk));
   g_fsK=g_uk*96.0/dpi*((InpFontPct>0)?InpFontPct/100.0:1.0);
   PrintFormat("AysaTrade: screen DPI %d, panel scale %.2f, font scale %.2f",dpi,g_uk,g_fsK);
  }
int FS(int pt) { return MathMax(5,(int)MathRound(pt*g_fsK)); }

string g_tipsEn[]={

 "cmp|Compact dashboard: one small bar with only what you need (□ on the bar = back to the full dashboard)",
 "c_full|Back to the full dashboard","c_min|Minimize / restore the bar",
 "cr|Risk of a new order (the Trade page value; percent or money by the Risk method)","cs|Stop loss of a new order in points",
 "cl|Lot of the next order (from the risk when Lot calc is on)","c_lines|Position tool on the chart (Lines)","c_draw|Draw a trade: drag on the chart from the entry to the SL","c_draw2|Draw a trade: drag on the chart from the entry to the SL",
 "c_sell|Sell (the Trade page settings)","c_buy|Buy (the Trade page settings)","c_sell2|Sell: add a trade","c_buy2|Buy: add a trade",
 "cpl|Floating profit / loss of the open trades of this symbol","c_ca|Close all positions (filters of the Close page)",
 "c_cp|Close this percent of every position (the Close % value of the Trade page)","c_be|Move the SL of all positions to breakeven","c_ap|Emergency Auto Pilot on / off",
 "go13|Guard: max spread / lot / trades per day, pending expiry, SL from ATR, Smart SL, basket breakeven line, Telegram, presets",
 "go14|Statistics of the closed trades of this account",
 "e_gSpr|Maximum spread in points for a new MARKET order of the panel. Wider spread = the order is not sent (0 = off)",
 "e_gLot|Maximum volume of one new order of the panel. A bigger lot is not sent (0 = off)",
 "e_gTrd|Maximum number of new trades per server day (all symbols; trades opened outside the panel and waiting pending orders count too). When reached, the panel sends no new order (0 = off)",
 "e_gExp|Life of a new pending order in minutes; the broker deletes it after that (0 = no expiration). A virtual pending order is deleted by the EA, also while it is being retried",
 "b_gAtr|Set the SL box to ATR x multiplier (last closed candle of this chart's timeframe)","e_gAtrM|ATR multiplier","e_gAtrP|ATR period",
 "t_ssl|Smart SL: a HIDDEN (virtual) SL closes the trade only when a candle CLOSES beyond it (timeframe of the chart on which you turn this on), so a wick does not stop you out. WARNING: until the candle closes the loss can grow far past the SL",
 "t_avg|Line at the breakeven price of all positions of this symbol together (2 or more; swap and commission not included)",
 "t_tgm|Send important events to Telegram: order opened, SL / TP hit, prop, auto pilot and line alerts. Needs the bot token and chat id in the EA inputs. If Telegram cannot be reached, the EA waits before it tries again",
 "b_tgT|Send a test message to Telegram",
 "b_gsR|Read the account history again", "shot|Save a screenshot of the chart (MQL5/Files folder)",
 "min|Minimize / restore the panel",
 "clk|Broker server time","clk2|Local time of your computer",
 "e_sym|Current symbol. Type another symbol name and press Enter",
 "sp|Previous symbol in Market Watch","sn|Next symbol in Market Watch",
 "t_allch|When ON, a new symbol (typed, or with < >) is set on EVERY open chart of the terminal, each keeping its timeframe. WARNING: charts running another EA switch too, and that EA then trades the new symbol. Keep it OFF if other EAs run in this terminal",
 "go11|Candle timer: time left until the candle closes",
 "t_ct1|Timer 1: time left until the current candle of this chart closes",
 "t_ct2|Timer 2: time left on a second timeframe (chosen below), shown next to timer 1",
 "c_ctTF|Timeframe of timer 2","c_ctPos|Where the timers are drawn: right of the current candle or one of the four chart corners",
 "e_ctf1|Font size of timer 1","e_ctf2|Font size of timer 2",
 "e_ctc1|Color of timer 1 (#RRGGBB or R,G,B); the same in every theme","e_ctc2|Color of timer 2 (#RRGGBB or R,G,B); the same in every theme",
 "e_cta2|Angle of timer 2 in degrees (0 = horizontal, 90 = vertical)",
 "cs|Click = color picker","ctw1|Click = color picker","ctw2|Click = color picker",
 "PK|Click a color; the gray strip on the right goes from white to black","pkO|Color before the change","pkN|Picked color","e_pkh|Picked color as #RRGGBB or R,G,B (Enter = preview)",
 "b_pkok|Use the picked color","b_pkdef|Back to the default color (Colors page: the Dark theme's color; chart tool: automatic)","b_pkno|Close without changes",
 "lb_info3|Comm = commission of a new trade with this lot, estimated from the last closed trade of this symbol in the account history (? = no history yet)",
 "tab0|Trade: order entry and risk calculation","tab1|Close positions and delete pending orders","tab2|Partial close at TP and SL levels",
 "tab3|Trailing stop (7 types)","tab4|Breakeven, limit-order trailing, virtual SL/TP","tab5|Scheduled trading actions",
 "tab7|Settings, theme and the Parts / Time / Prop / Pilot / Info / Timer / Colors pages",
 "go2|Partial close at TP and SL levels","go5|Scheduled trading actions","go6|Prop-firm rules: daily and maximum loss","go8|Account and symbol information","go9|Colors of the Custom theme",
 "t_lines|Show the position tool on the chart: entry at the current price, SL from the SL box, TP from RR. Drag with the mouse (up/down = price, left/right = box position)",
 "e_risk|Risk amount: percent or money, depending on the selected method","b_rm|Risk calculation method (click = open the list)",
 "t_lot|Calculate the lot size from the risk and the SL distance",
 "t_rr|Link TP to SL with the R/TP : R/SL ratio","e_rtp|Reward factor (TP relative to SL)","e_rsl|Risk factor (SL)",
 "e_lot|Order volume. Calculated automatically when Lot calc is on",
 "e_entry|Distance of a pending order from the market (points). In Price mode: the entry price",
 "e_tp|Take profit (points or price)","e_sl|Stop loss (points or price)",
 "t_price|Switch the Entry, SL and TP boxes between points and prices",
 "e_cmt|Order comment. Default: EA name and version (Aysa Trade v...). Empty = default",
 "ot0|Market order (immediate)","ot1|Stop order: entry in the direction of the move","ot2|Limit order: entry on a pullback",
 "t_virt|Virtual pending order: the Stop/Limit is not sent to the broker but kept inside the EA. When the price is reached a market order is opened. The EA must keep running",
 "b_sell|Sell","b_buy|Buy","t_fn|Quick functions (close, delete, breakeven)",
 "b_oco|Two Stop orders (buy and sell) at once. When one is filled the other is cancelled",
 "t_alert|Line-break alert: watches horizontal and trend lines you drew on the chart; sound and message when a candle closes above / below a line",
 "f_cs|Close all sells","f_ca|Close all positions","f_cb|Close all buys","f_do|Delete all pending orders",
 "f_cp|Close a percentage of every position","e_fcp|Percent of the volume to close","f_be|Move the SL of all positions to breakeven",
 "t_becost|True breakeven: the SL is placed slightly past the entry so that commission (both ways) and negative swap are covered too. Applies to every breakeven function",
 "cbuy|Close buys","csell|Close sells","cprof|Close profitable positions","closs|Close losing positions","call|Close all",
 "dbs|Delete Buy Stop orders","dbl|Delete Buy Limit orders","dss|Delete Sell Stop orders","dsl|Delete Sell Limit orders","dst|Delete all Stop orders","dlm|Delete all Limit orders","dall|Delete all pending orders",
 "t_symall|Apply to all symbols (not only the chart symbol)","t_idall|Apply to positions of every magic number (manual trades included)",
 "e_cpv|Close all when the total profit exceeds this amount (money)","e_cpp|Close all when the total profit exceeds this percent of the balance","t_cpon|On / off (one-shot)",
 "e_clv|Close all when the total loss exceeds this amount (money)","e_clp|Close all when the total loss exceeds this percent of the balance","t_clon|On / off (one-shot)",
 "t_tpp|Partial close at TP levels for new positions","t_slp|Partial close at SL levels for new positions",
 "t_be1|After TP1 is hit, move the stop to breakeven","b_apply|Apply the plan to the open positions",
 "t_trail|Trailing stop on / off","tr_name|Trailing type (click = open the list)","b_trtf|Timeframe of the trailing indicator (click = list)",
 "c_p3|Moving-average method (click = list)",
 "t_be|Breakeven: move the SL to the entry after the given profit","e_betrig|Profit needed to activate","e_belock|Profit locked in",
 "t_ltr|Limit orders follow the market: when the price moves away, the order follows at its distance (Buy Limit only up, Sell Limit only down); when the price comes back the order stays and can be filled","e_lstep|Minimum price move (points) before an order is moved",
 "t_vsl|SL/TP of new orders are not sent to the broker but kept inside the EA","b_hide|Hide the SL/TP of open positions","b_unhide|Send the hidden SL/TP back to the broker",
 "e_ttime|Execution time (broker server time): yyyy.mm.dd hh:mi","b_tnow|Five minutes from now","b_tord|Action type (click = open the list)","b_tadd|Add to the list",
 "c_theme|Panel theme. Custom = your own colors (Colors page)","e_cust|Base amount for the % Custom method","e_slip|Maximum allowed slippage (points)",
 "t_conf|Ask before sending an order: press the same button again within 8 seconds to send it (Draw trade never asks)","t_snd|Sound alerts (trade opened / closed, SL, warnings). A test sound plays when switched on",
 "t_ashot|Automatic screenshot on trades",
 "t_hk|Hotkeys Ctrl+Shift+letter. The default letters (U buy, J sell, X close all, V lines, Q draw) do not clash with MetaTrader's own shortcuts and can be changed in the EA inputs",
 "t_posvis|Show the tools of open positions and pending orders on the chart",
 "t_age|Show next to each open trade how long ago it was opened. The box is red at first and fades to the normal color (some brokers and prop firms do not allow closing a trade too early)",
 "e_ageF|Seconds the trade age box needs to fade from red to the normal color (0 = no red). With Prop rules on and a Min hold, the Min hold is used",
 "b_prU|Open the block again (press twice). It stays blocked while a loss limit is still used up","t_prop|Prop-firm guard on / off","c_prA|Action at the limit: close everything and block trading until the next day, or only alert",
 "e_prDL|Daily loss limit","c_prDT|Unit of the daily limit: percent of the day base, or money",
 "e_prML|Maximum loss (max drawdown)","c_prMT|Unit of the maximum loss: percent of the initial balance, or money",
 "c_prDD|Static: fixed floor from the initial balance. Trailing: the floor rises with the highest equity (up to the initial balance)",
 "c_prDB|Base of the daily limit: balance at the start of the day, or the higher of balance / equity at the start of the day",
 "e_prIB|Initial balance of the prop account (0 = record the current balance)","e_prPT|Profit target (percent of the initial balance)",
 "e_prW|Warn when this percent of the loss limit is used","e_prX|Act (close or final alert) when this percent of the loss limit is used",
 "e_prH|Start hour of the trading day (broker server time)",
 "e_prMH|Minimum holding time of a profitable trade (seconds). Until then the EA does not close the profitable trade and shows a timer on its box (0 = off)",
 "e_prOR|Maximum simultaneous open risk (percent of balance): total loss of all positions and pending orders if every SL is hit. A new order that exceeds it is blocked (0 = off)",
 "t_dentry|Draw a trade: drag on the chart from the entry to the SL and release. Lot from the risk, TP from RR. Near the current price = Market, farther = Stop/Limit",
 "t_ap|Emergency Auto Pilot: for when you cannot watch the trade. Turns on breakeven, trailing, profit lock ... for all positions of this symbol; with several panels, for the symbol of every panel (settings: Setup › Pilot)",
 "u_tr0|Parameter unit: points","u_tr1|Parameter unit: R = the initial SL distance of each trade. Example: Start 1.5 = when the profit reaches 1.5 x the risk",
 "u_be0|Unit: points","u_be1|Unit: R = the initial SL distance of each trade",
 "u_pt0|Unit of the level distances: points","u_pt1|Unit of the level distances: R = the initial SL distance of each trade",
 "e_apBE|After this profit (in R) the stop moves to breakeven","e_apTS|Trailing starts at this profit (R)",
 "e_apTD|Trailing distance from the price (R)","e_apPC|At 1R profit this percent of the volume is closed (0 = off)",
 "go10|Emergency Auto Pilot settings",
 "e_apLA|Profit lock: when the profit reaches this (R) ...","e_apLT|... the stop goes to at least this profit (R)",
 "e_apML|If the total floating loss of this symbol exceeds this amount, everything is closed (0 = off)",
 "e_apTM|Server time for the time action, e.g. 22:30 (empty = off). For example before news or the weekend",
 "t_news|Red warning bar with a countdown at the bottom of the dashboard before economic news of the MetaTrader calendar",
 "c_nwI|News importance: High only, Medium and High, or all","e_nwM|How many minutes before the news the warning appears",
 "c_nwC|News of the chart symbol's currencies (e.g. EUR and USD for EURUSD) or of all currencies",
 "c_apTA|Time action: close everything, or breakeven (and close trades that cannot be moved to breakeven)",
 "t_apFR|Time action on Fridays only (before the weekend)",
 "t_apPN|Send Auto Pilot events to your phone (needs the MetaQuotes ID in the MetaTrader settings)",
 "t_apDP|Delete the pending orders of this symbol when Auto Pilot starts","t_apSL|For a trade without SL, set a stop at the panel's SL distance",
 "b_cdark|Copy the Dark theme into the Custom colors","b_clight|Copy the Light theme into the Custom colors",
 "c_lang|Language of the help texts, tooltips and messages (panel buttons stay in English); applied at once"
};

// English -> Persian phrases for messages and notes (longest first)
string g_trEN[]={
 "Prop open-risk rule: an SL is required","PROP: a trade without SL - open risk is unlimited!","Prop limit reached: trading is blocked",
 "Draw trade: drag on the chart from entry to SL","Draw trade: line too short - cancelled","Draw trade: SL is on the wrong side of the price",
 "Draw trade ON: drag entry -> SL","Draw trade OFF","Draw trade OFF: not used for 60 s","OCO: no free pending order in the opposite direction","OCO: partner filled - order #",
 "SL is above the entry: only Sell is possible","SL is below the entry: only Buy is possible",
 "is on the wrong side of the price - not changed","on the wrong side of the price - not changed",
 "Profit target reached - positions closed","Loss limit reached - positions closed","reached the limit - all positions closed",
 "- all trades closed, trading blocked","- all positions closed","Set Entry distance for the OCO pair","Pending price equals market price",
 "Percent must be between 0 and 100","Bad time format. Use yyyy.mm.dd hh:mi","Time format: hh:mm","Lot calc needs an SL",
 "Entry too close to the price (min","Not enough free margin (","SL/TP too close. Min distance:","No SL/TP to hide","SL/TP hidden (virtual)",
 "Virtual pending triggered:","Virtual pending added @","Virtual pending deleted","Virtual pending failed:","Virtual level moved",
 "Prop open-risk limit:","Prop min hold:","can be closed in","Parts plan applied to","position(s)",
 "Price broke ABOVE line","Price broke BELOW line","Screenshot saved:","Screenshot failed","Symbol not found:",
 "Stop loss hit:","Take profit hit:","Trailing start","Breakeven trigger","stop moved to breakeven","trailing started","profit locked",
 "closed at 1R","floating loss","AUTO PILOT ON","AUTO PILOT:","Auto Pilot OFF","PROP warning:","PROP:","Daily loss limit","Max loss limit",
 "Daily loss warning","Max loss warning","If all SLs hit, the limit is broken","of the limit used","of the limit","open risk","is above the",
 "Order failed:","Modify failed:","Close failed #","Delete failed","Restore failed","Hide failed:","Expiration failed:","OCO linked with #",
 "reached","deleted","blocked","spread",
 "Start = profit needed before trailing begins.","Uses symbol / magic filters of the Close tab.","R = the trade's own initial SL distance.",
 "Limit orders follow the price, never away from it.","Virtual levels work only while the EA runs.","0 = auto (evenly spaced in TP/SL).",
 "Toggle ON = plan for every new position.","Close all if total P/L reaches","#RRGGBB or R,G,B. Editing selects Custom.",
 "R = initial SL distance of each trade. 0 = off.","Push needs MetaQuotes ID in Tools > Options.","Hotkeys = Ctrl+Shift + key (change in EA inputs):",
 "Prop rules OFF","LIMIT HIT - trading blocked","LIMIT REACHED","WARNING:","OK - within limits","Day base","Daily floor","Today P/L","Left",
 "Max-loss floor","Limit used","Equity if all SL hit","(trade without SL)","Target","Progress","Open risk","- trade without SL!","limit",
 "Today closed P/L:","Margin level:","Leverage","Account:","Balance:","Equity:","Margin:","Free:","Symbol:","Spread:","Point:","Digits:",
 "Tick value:","size:","Lot min/step/max:","Stops level:","Freeze:","Open positions:","Pending:","Virtual SL/TP:","Virtual pending:",
 "Managed plans (parts):","Time tasks:","NEWS","NOW","Action","Repeat","pts"
};
string g_trFA[]={
 "قانون ریسک باز پراپ: SL لازم است","پراپ: معامله بدون SL - ریسک باز نامحدود است!","حد پراپ رسیده: معامله قفل است",
 "رسم معامله: روی نمودار از ورود تا SL بکشید","رسم معامله: خط خیلی کوتاه است - لغو شد","رسم معامله: SL سمت اشتباه قیمت است",
 "رسم معامله روشن: از ورود تا SL بکشید","رسم معامله خاموش","رسم معامله خاموش شد: ۶۰ ثانیه استفاده نشد","OCO: سفارش معلق آزاد در جهت مخالف نیست","OCO: سفارش مقابل فعال شد - سفارش #",
 "SL بالای ورود است: فقط Sell ممکن است","SL پایین ورود است: فقط Buy ممکن است",
 "سمت اشتباه قیمت است - تغییر نکرد","سمت اشتباه قیمت - تغییر نکرد",
 "هدف سود رسید - معاملات بسته شد","حد ضرر رسید - معاملات بسته شد","به حد رسید - همه معاملات بسته شد",
 "- همه معاملات بسته و معامله قفل شد","- همه معاملات بسته شد","فاصله Entry را برای جفت OCO وارد کنید","قیمت سفارش معلق برابر قیمت بازار است",
 "درصد باید بین ۰ و ۱۰۰ باشد","قالب زمان اشتباه است: yyyy.mm.dd hh:mi","قالب زمان: hh:mm","محاسبه لات به SL نیاز دارد",
 "ورود خیلی نزدیک قیمت است (حداقل","مارجین آزاد کافی نیست (","SL/TP خیلی نزدیک است. حداقل فاصله:","SL/TP برای مخفی کردن نیست","SL/TP مخفی شد (مجازی)",
 "سفارش مجازی فعال شد:","سفارش مجازی ثبت شد @","سفارش مجازی حذف شد","سفارش مجازی ناموفق:","سطح مجازی جابه‌جا شد",
 "حد ریسک باز پراپ:","حداقل زمان نگهداری پراپ:","قابل بستن در","برنامه Parts اعمال شد روی","معامله",
 "قیمت بالای خط شکست","قیمت پایین خط شکست","اسکرین‌شات ذخیره شد:","اسکرین‌شات ناموفق","نماد پیدا نشد:",
 "حد ضرر خورد:","حد سود خورد:","شروع تریلینگ","فعال‌شدن بریک‌ایون","استاپ به سربه‌سر رفت","تریلینگ شروع شد","سود قفل شد",
 "در 1R بسته شد","ضرر شناور","اتوپایلت روشن","اتوپایلت:","اتوپایلت خاموش","هشدار پراپ:","پراپ:","حد ضرر روزانه","حد ضرر کلی",
 "هشدار ضرر روزانه","هشدار ضرر کلی","اگر همه SLها بخورند، حد شکسته می‌شود","از حد مصرف شده","از حد","ریسک باز","بیشتر از",
 "سفارش ناموفق:","تغییر ناموفق:","بستن ناموفق #","حذف ناموفق","بازگردانی ناموفق","مخفی کردن ناموفق:","انقضا ناموفق:","OCO وصل شد به #",
 "رسید","حذف شد","قفل شد","اسپرد",
 "Start = سود لازم پیش از شروع تریلینگ.","فیلتر نماد / مجیک صفحه Close اعمال می‌شود.","R = فاصله SL اولیه همان معامله.",
 "سفارش‌های Limit فقط به سمت قیمت جابه‌جا می‌شوند.","سطوح مجازی فقط وقتی اکسپرت روشن است کار می‌کنند.","مقدار ۰ = خودکار (تقسیم مساوی در TP/SL).",
 "روشن = برنامه برای هر معامله جدید.","بستن همه وقتی سود/زیان کل برسد به","#RRGGBB یا R,G,B. ویرایش = تم Custom.",
 "R = فاصله SL اولیه هر معامله. ۰ = خاموش.","Push به MetaQuotes ID در Tools > Options نیاز دارد.","میانبرها = Ctrl+Shift + کلید (در تنظیمات اکسپرت):",
 "قوانین پراپ خاموش","حد شکسته شد - معامله قفل است","به حد رسید","هشدار:","OK - در محدوده مجاز","مبنای روز","کف روزانه","سود/زیان امروز","مانده",
 "کف حد کلی","مصرف حد","اکوییتی با خوردن همه SLها","(معامله بدون SL)","هدف","پیشرفت","ریسک باز","- معامله بدون SL!","حد",
 "سود/زیان بسته‌شده امروز:","سطح مارجین:","اهرم","حساب:","بالانس:","اکوییتی:","مارجین:","آزاد:","نماد:","اسپرد:","پوینت:","ارقام:",
 "ارزش تیک:","اندازه:","لات حداقل/گام/حداکثر:","Stops level:","Freeze:","معاملات باز:","معلق:","SL/TP مجازی:","معلق مجازی:",
 "برنامه‌های Parts:","کارهای زمان‌بندی:","خبر","اکنون","عملیات","تکرار","پوینت"
};

// translate a message / note to the selected language
string Tx(string m)
  {
   if(g_lang!=1) return m;
   int n=MathMin(ArraySize(g_trEN),ArraySize(g_trFA));
   for(int i=0;i<n;i++) StringReplace(m,g_trEN[i],g_trFA[i]);
   return m;
  }

//---------------------------------------------------------------- right-to-left display of Persian text
// MT5 lays out every label / button line left-to-right: Persian words keep their letters in order,
// but a line that mixes Persian with Latin words, numbers or a final "." shows its pieces in the wrong order.
// Bd() reorders the line once so the left-to-right layout looks like a right-to-left line:
// direction runs are reversed, neutral runs between two directions are reversed and their brackets mirrored.
// Only display text goes through Bd(); the cache g_ct keeps the original text.
int BdCls(ushort c)          // 2 = Persian/Arabic letter, 1 = Latin letter, 3 = digit, 0 = neutral
  {
   if((c>='0' && c<='9') || (c>=0x0660 && c<=0x0669) || (c>=0x06F0 && c<=0x06F9)) return 3;
   if((c>=0x0590 && c<=0x08FF) || (c>=0xFB1D && c<=0xFDFF) || (c>=0xFE70 && c<=0xFEFF)) return 2;
   if((c>='A' && c<='Z') || (c>='a' && c<='z') || (c>=0x00C0 && c<=0x024F)) return 1;
   return 0;
  }

ushort BdMir(ushort c)
  {
   if(c=='(') return ')'; if(c==')') return '(';
   if(c=='[') return ']'; if(c==']') return '[';
   if(c=='{') return '}'; if(c=='}') return '{';
   if(c=='<') return '>'; if(c=='>') return '<';
   return c;
  }

string Bd(string s)
  {
   int n=StringLen(s); if(n==0) return s;
   int cl[]; ArrayResize(cl,n); bool rtl=false;
   for(int i=0;i<n;i++) { cl[i]=BdCls(StringGetCharacter(s,i)); if(cl[i]==2) rtl=true; }
   if(!rtl) return s;                                  // no Persian: unchanged
   for(int i=0;i<n;i++)                                // a number belongs to the word before it (MT5 does the same)
     {
      if(cl[i]!=3) continue;
      int d=0; for(int k=i-1;k>=0 && d==0;k--) if(cl[k]==1 || cl[k]==2) d=cl[k];
      if(d==0) for(int k=i+1;k<n && d==0;k++) if(cl[k]==1 || cl[k]==2) d=cl[k];
      cl[i]=(d==0)?1:d;
     }
   for(int i=0;i<n;)                                   // neutrals between two equal directions join them
     {
      if(cl[i]!=0) { i++; continue; }
      int j=i; while(j<n && cl[j]==0) j++;
      int a=(i>0)?cl[i-1]:0, b=(j<n)?cl[j]:0;
      if(a!=0 && a==b) for(int k=i;k<j;k++) cl[k]=a;
      i=j;
     }
   string out="";
   for(int e=n;e>0;)                                   // walk the runs from the last one to the first
     {
      int b=e-1; while(b>0 && cl[b-1]==cl[e-1]) b--;
      if(cl[e-1]==0) { for(int k=e-1;k>=b;k--) out+=ShortToString(BdMir(StringGetCharacter(s,k))); }
      else out+=StringSubstr(s,b,e-b);
      e=b;
     }
   return out;
  }
string BdObj(int role,string t) { return (role==R_EDIT || role==R_CMB)?t:Bd(t); }

double P(int i) { return g_trD[g_trT][i]; }   // current trailing parameter

//---------------------------------------------------------------- object helpers
// v2.5.0: name -> index through a hash map (was a linear search over ~600 names, called thousands of times a second)
CHashMap<string,int> g_fm;
int Find(string full)
  {
   int i=-1;
   return g_fm.TryGetValue(full,i)?i:-1;
  }

int Reg(string id,int page,int x,int y,int w,int h,int role)
  {
   if(g_n>=MAXO) { Print("AysaTrade: too many panel objects (MAXO)"); return MAXO-1; }
   if(page>=0) y+=PGDY;
   g_on[g_n]="TA_"+id; g_fm.Add(g_on[g_n],g_n); g_ox[g_n]=x; g_oy[g_n]=y; g_ow[g_n]=w; g_oh[g_n]=h; g_pg[g_n]=page; g_rl[g_n]=role; g_ac[g_n]=false; g_hid[g_n]=false;
   g_cs[g_n]=false; g_ct[g_n]=""; g_cl[g_n]=false; g_vz[g_n]=-1;
   return g_n++;
  }

void BaseProps(string nm,int x,int y,int w,int h,int z)
  {
   ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,SC(g_px+x));
   ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,SC(g_py+y));
   if(w>0){ ObjectSetInteger(0,nm,OBJPROP_XSIZE,SC(w)); ObjectSetInteger(0,nm,OBJPROP_YSIZE,SC(h)); }
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,nm,OBJPROP_SELECTED,false);
   ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,nm,OBJPROP_ZORDER,z);
  }

string g_tips[]={

 "cmp|داشبورد فشرده: یک نوار کوچک فقط با موارد لازم (دکمه □ روی نوار = برگشت به داشبورد کامل)",
 "c_full|برگشت به داشبورد کامل","c_min|کوچک / بزرگ کردن نوار",
 "cr|ریسک سفارش جدید (همان مقدار صفحه Trade؛ درصد یا مبلغ بسته به روش ریسک)","cs|حد ضرر سفارش جدید به پوینت",
 "cl|لات سفارش بعدی (با روشن بودن Lot calc از روی ریسک)","c_lines|ابزار پوزیشن روی نمودار (Lines)","c_draw|رسم معامله: روی نمودار از ورود تا SL بکشید","c_draw2|رسم معامله: روی نمودار از ورود تا SL بکشید",
 "c_sell|فروش (با تنظیمات صفحه Trade)","c_buy|خرید (با تنظیمات صفحه Trade)","c_sell2|فروش: افزودن معامله","c_buy2|خرید: افزودن معامله",
 "cpl|سود / زیان شناور معاملات باز این نماد","c_ca|بستن همه معاملات (با فیلترهای صفحه Close)",
 "c_cp|بستن این درصد از هر معامله (مقدار Close % صفحه Trade)","c_be|انتقال SL همه معاملات به نقطه سربه‌سر","c_ap|روشن / خاموش کردن اتوپایلت اضطراری",
 "go13|Guard: سقف اسپرد / لات / تعداد معامله در روز، انقضای سفارش معلق، SL از ATR، Smart SL، خط سربه‌سر مشترک، تلگرام و پریست‌ها",
 "go14|آمار معاملات بسته‌شده این حساب",
 "e_gSpr|حداکثر اسپرد (پوینت) برای سفارش Market جدید از پنل. اگر اسپرد بیشتر باشد سفارش فرستاده نمی‌شود (۰ = خاموش)",
 "e_gLot|حداکثر حجم یک سفارش جدید از پنل. لات بزرگ‌تر فرستاده نمی‌شود (۰ = خاموش)",
 "e_gTrd|حداکثر تعداد معامله جدید در هر روز سرور (همه نمادها؛ معاملات بیرون از پنل و سفارش‌های معلق منتظر هم شمرده می‌شوند). بعد از آن پنل سفارش جدید نمی‌فرستد (۰ = خاموش)",
 "e_gExp|عمر سفارش معلق جدید به دقیقه؛ بعد از آن بروکر سفارش را حذف می‌کند (۰ = بدون انقضا). سفارش معلق مجازی را خود اکسپرت حذف می‌کند، حتی وسط تلاش دوباره",
 "b_gAtr|کادر SL را برابر ATR ضرب در ضریب می‌گذارد (آخرین کندل بسته‌شده تایم‌فریم همین نمودار)","e_gAtrM|ضریب ATR","e_gAtrP|دوره ATR",
 "t_ssl|Smart SL: حد ضرر مخفی (مجازی) فقط وقتی معامله را می‌بندد که یک کندل آن‌طرف SL بسته شود (تایم‌فریم نموداری که این دکمه را رویش روشن می‌کنید)، تا شدو کندل معامله را نبندد. هشدار: تا بسته شدن کندل، ضرر می‌تواند خیلی بیشتر از SL شود",
 "t_avg|خط قیمت سربه‌سر همه معاملات این نماد با هم (۲ معامله یا بیشتر؛ بدون سوآپ و کمیسیون)",
 "t_tgm|ارسال رویدادهای مهم به تلگرام: باز شدن سفارش، خوردن SL / TP، پراپ، اتوپایلت و هشدار خط. توکن ربات و Chat ID باید در ورودی‌های اکسپرت وارد شود. اگر تلگرام در دسترس نباشد، اکسپرت مدتی صبر می‌کند و دوباره می‌فرستد",
 "b_tgT|ارسال پیام آزمایشی به تلگرام",
 "b_gsR|خواندن دوباره تاریخچه حساب", "shot|ثبت اسکرین‌شات از نمودار (ذخیره در پوشه MQL5/Files)",
 "min|کوچک / بزرگ کردن پنل",
 "clk|ساعت سرور بروکر","clk2|ساعت محلی کامپیوتر شما",
 "e_sym|نماد فعلی. نام نماد دیگر را تایپ و Enter بزنید",
 "sp|نماد قبلی در Market Watch","sn|نماد بعدی در Market Watch",
 "t_allch|وقتی روشن است، نماد جدید (تایپ‌شده یا با < >) روی همه نمودارهای باز ترمینال گذاشته می‌شود و هر نمودار تایم‌فریم خودش را نگه می‌دارد. هشدار: نمودارهایی که اکسپرت دیگری دارند هم عوض می‌شوند و آن اکسپرت روی نماد جدید معامله می‌کند. اگر اکسپرت دیگری در این ترمینال کار می‌کند، خاموش نگهش دارید",
 "go11|تایمر کندل: زمان باقی‌مانده تا بسته شدن کندل",
 "t_ct1|تایمر ۱: زمان باقی‌مانده تا بسته شدن کندل جاری همین نمودار",
 "t_ct2|تایمر ۲: زمان باقی‌مانده در یک تایم‌فریم دیگر (انتخاب در پایین)، کنار تایمر ۱",
 "c_ctTF|تایم‌فریم تایمر ۲","c_ctPos|محل نمایش تایمرها: سمت راست کندل جاری یا یکی از چهار گوشه نمودار",
 "e_ctf1|اندازه فونت تایمر ۱","e_ctf2|اندازه فونت تایمر ۲",
 "e_ctc1|رنگ تایمر ۱ (#RRGGBB یا R,G,B)؛ در همه تم‌ها یکسان","e_ctc2|رنگ تایمر ۲ (#RRGGBB یا R,G,B)؛ در همه تم‌ها یکسان",
 "e_cta2|زاویه تایمر ۲ به درجه (۰ = افقی، ۹۰ = عمودی)",
 "cs|کلیک = انتخابگر رنگ","ctw1|کلیک = انتخابگر رنگ","ctw2|کلیک = انتخابگر رنگ",
 "PK|روی یک رنگ کلیک کنید؛ نوار خاکستری سمت راست از سفید تا سیاه است","pkO|رنگ قبل از تغییر","pkN|رنگ انتخاب‌شده","e_pkh|رنگ انتخاب‌شده به‌صورت #RRGGBB یا R,G,B (Enter = پیش‌نمایش)",
 "b_pkok|استفاده از رنگ انتخاب‌شده","b_pkdef|بازگشت به رنگ پیش‌فرض (صفحه Colors: رنگ تم Dark؛ ابزار روی نمودار: خودکار)","b_pkno|بستن بدون تغییر",
 "lb_info3|Comm = کمیسیون معامله جدید با همین لات، برآورد از آخرین معامله بسته‌شده همین نماد در تاریخچه حساب (? = هنوز تاریخچه‌ای نیست)",
 "tab0|معامله: ثبت سفارش و محاسبه ریسک","tab1|بستن معاملات و حذف سفارش‌های معلق","tab2|بستن جزئی در سطوح TP و SL",
 "tab3|تریلینگ استاپ (۷ نوع)","tab4|بریک‌ایون، تریلینگ لیمیت، SL/TP مجازی","tab5|زمان‌بندی معاملات",
 "tab7|تنظیمات، تم و صفحات Parts / Time / Prop / Pilot / Info / Timer / Colors",
 "go2|بستن جزئی در سطوح TP و SL","go5|زمان‌بندی معاملات","go6|قوانین پراپ فرم: حد ضرر روزانه و کلی","go8|اطلاعات حساب و نماد","go9|رنگ‌های تم Custom",
 "t_lines|نمایش ابزار پوزیشن روی نمودار: ورود روی قیمت فعلی، SL از کادر SL، TP از RR. با ماوس بکشید (بالا/پایین = قیمت، چپ/راست = جای کادر)",
 "e_risk|مقدار ریسک. درصد یا ارز، بسته به روش انتخابی","b_rm|روش محاسبه ریسک (کلیک = باز شدن لیست)",
 "t_lot|محاسبه خودکار حجم از روی ریسک و فاصله SL",
 "t_rr|وصل کردن TP به SL با نسبت R/TP به R/SL","e_rtp|ضریب سود (TP نسبت به SL)","e_rsl|ضریب ضرر (SL)",
 "e_lot|حجم معامله. با Lot calc روشن به‌صورت خودکار محاسبه می‌شود",
 "e_entry|فاصله سفارش معلق تا قیمت بازار (پوینت). در حالت Price همان قیمت ورود",
 "e_tp|حد سود (پوینت یا قیمت)","e_sl|حد ضرر (پوینت یا قیمت)",
 "t_price|تبدیل کادرهای ورود، SL و TP از پوینت به قیمت و برعکس",
 "e_cmt|کامنت سفارش. پیش‌فرض: نام و نسخه اکسپرت (Aysa Trade v...). اگر خالی باشد همان پیش‌فرض استفاده می‌شود",
 "ot0|سفارش بازار (فوری)","ot1|سفارش Stop: ورود در جهت حرکت قیمت","ot2|سفارش Limit: ورود در برگشت قیمت",
 "t_virt|سفارش معلق مجازی: Stop/Limit به بروکر ارسال نمی‌شود و داخل اکسپرت می‌ماند. با رسیدن قیمت، معامله بازار باز می‌شود. اکسپرت باید روشن بماند",
 "b_sell|فروش","b_buy|خرید","t_fn|منوی توابع سریع (بستن، حذف، بریک‌ایون)",
 "b_oco|دو سفارش Stop (خرید و فروش) همزمان. با فعال شدن یکی، دیگری لغو می‌شود",
 "t_alert|هشدار شکست خط: خط افقی یا خط روندی که خودتان روی نمودار کشیده‌اید را زیر نظر می‌گیرد؛ وقتی کندلی بالای/پایین آن بسته شود، صدا و پیام می‌دهد",
 "f_cs|بستن همه فروش‌ها","f_ca|بستن همه معاملات","f_cb|بستن همه خریدها","f_do|حذف همه سفارش‌های معلق",
 "f_cp|بستن درصدی از حجم هر معامله","e_fcp|درصد حجم برای بستن","f_be|انتقال SL همه معاملات به نقطه سربه‌سر",
 "t_becost|سربه‌سر واقعی: SL کمی جلوتر از قیمت ورود قرار می‌گیرد تا کمیسیون (رفت و برگشت) و سوآپ منفی هم پوشش داده شود. روی همه بریک‌ایون‌ها اثر دارد",
 "cbuy|بستن خریدها","csell|بستن فروش‌ها","cprof|بستن معاملات سودده","closs|بستن معاملات زیان‌ده","call|بستن همه",
 "dbs|حذف Buy Stop","dbl|حذف Buy Limit","dss|حذف Sell Stop","dsl|حذف Sell Limit","dst|حذف همه Stop","dlm|حذف همه Limit","dall|حذف همه سفارش‌های معلق",
 "t_symall|اعمال روی همه نمادها (نه فقط نماد نمودار)","t_idall|اعمال روی معاملات همه مجیک‌نامبرها (شامل دستی)",
 "e_cpv|بستن همه وقتی سود کل از این مقدار (ارز) بگذرد","e_cpp|بستن همه وقتی سود کل از این درصد موجودی بگذرد","t_cpon|فعال/غیرفعال (یک‌بار مصرف)",
 "e_clv|بستن همه وقتی زیان کل از این مقدار (ارز) بگذرد","e_clp|بستن همه وقتی زیان کل از این درصد موجودی بگذرد","t_clon|فعال/غیرفعال (یک‌بار مصرف)",
 "t_tpp|بستن جزئی در سطوح TP برای معاملات جدید","t_slp|بستن جزئی در سطوح SL برای معاملات جدید",
 "t_be1|بعد از رسیدن به TP1، استاپ به نقطه سربه‌سر برود","b_apply|اعمال تنظیمات روی معاملات باز",
 "t_trail|روشن/خاموش تریلینگ استاپ","tr_name|نوع تریلینگ (کلیک = باز شدن لیست)","b_trtf|تایم‌فریم اندیکاتور تریلینگ (کلیک = لیست)",
 "c_p3|روش محاسبه میانگین متحرک (کلیک = لیست)",
 "t_be|بریک‌ایون: انتقال SL به قیمت ورود بعد از رسیدن سود به حد مشخص","e_betrig|سود لازم (پوینت) برای فعال شدن","e_belock|مقدار سود قفل‌شده (پوینت)",
 "t_ltr|وقتی قیمت از سفارش Limit دور می‌شود، سفارش با همان فاصله دنبالش می‌رود (Buy Limit فقط بالا، Sell Limit فقط پایین)؛ وقتی قیمت برمی‌گردد سفارش سر جایش می‌ماند تا پر شود","e_lstep|حداقل حرکت قیمت (پوینت) برای جابه‌جایی",
 "t_vsl|SL/TP معاملات جدید به بروکر فرستاده نشود و داخل اکسپرت بماند","b_hide|مخفی کردن SL/TP معاملات باز","b_unhide|برگرداندن SL/TP مخفی‌شده به بروکر",
 "e_ttime|زمان اجرا (ساعت سرور بروکر): yyyy.mm.dd hh:mi","b_tnow|پنج دقیقه بعد از حالا","b_tord|نوع عملیات (کلیک = باز شدن لیست)","b_tadd|افزودن به لیست",
 "c_theme|تم پنل. Custom = رنگ‌های دلخواه شما (صفحه Colors)","e_cust|مبنای روش % Custom","e_slip|حداکثر لغزش مجاز (پوینت)",
 "t_conf|تأیید قبل از ثبت سفارش: برای ارسال، همان دکمه را تا ۸ ثانیه دوباره بزنید (مداد هیچ‌وقت نمی‌پرسد)","t_snd|هشدار صوتی (باز/بسته شدن معامله، SL، هشدارها). با روشن کردن یک صدای آزمایشی پخش می‌شود",
 "t_ashot|اسکرین‌شات خودکار هنگام معامله",
 "t_hk|کلیدهای میانبر Ctrl+Shift+حرف. حروف پیش‌فرض (U خرید، J فروش، X بستن همه، V خطوط، Q رسم) با میانبرهای خود متاتریدر تداخل ندارند و در تنظیمات اکسپرت قابل تغییرند","t_posvis|نمایش ابزار معاملات باز و سفارش‌های معلق روی نمودار",
 "t_age|کنار هر معامله باز نشان می‌دهد چقدر از باز شدن آن گذشته است. کادر اول قرمز است و کم‌کم به رنگ عادی می‌رسد (بعضی بروکرها و پراپ فرم‌ها بستن خیلی زودِ معامله را نمی‌پذیرند)",
 "e_ageF|مدت (ثانیه) تا کادر عمر معامله از قرمز به رنگ عادی برسد (۰ = بدون قرمز). اگر قوانین پراپ روشن و Min hold تعیین شده باشد، همان Min hold به کار می‌رود",
 "b_prU|باز کردن قفل معامله (دو بار بزنید). تا وقتی حد ضرر پر باشد دوباره قفل می‌شود","t_prop|روشن/خاموش محافظ پراپ فرم","c_prA|عمل هنگام رسیدن به حد: بستن همه و قفل معامله تا روز بعد، یا فقط هشدار",
 "e_prDL|حد ضرر روزانه","c_prDT|واحد حد ضرر روزانه: درصد از مبنای روز یا مبلغ",
 "e_prML|حد ضرر کلی (Max drawdown)","c_prMT|واحد حد ضرر کلی: درصد از بالانس اولیه یا مبلغ",
 "c_prDD|Static: کف ثابت از بالانس اولیه. Trailing: کف همراه بیشترین اکوییتی بالا می‌رود (تا بالانس اولیه)",
 "c_prDB|مبنای حد روزانه: بالانس شروع روز، یا بیشترین بالانس/اکوییتی در شروع روز",
 "e_prIB|بالانس اولیه حساب پراپ (۰ = بالانس فعلی ثبت شود)","e_prPT|هدف سود (درصد از بالانس اولیه)",
 "e_prW|هشدار وقتی این درصد از حد ضرر مصرف شد","e_prX|اقدام (بستن یا هشدار نهایی) وقتی این درصد از حد ضرر مصرف شد",
 "e_prH|ساعت شروع روز معاملاتی (به وقت سرور بروکر)",
 "e_prMH|حداقل زمان نگهداری معامله سودده (ثانیه). تا این زمان نگذرد، اکسپرت معامله سودده را نمی‌بندد و روی کادر معامله تایمر نمایش داده می‌شود (۰ = خاموش)",
 "e_prOR|حداکثر ریسک باز همزمان (درصد بالانس): جمع ضرر همه معاملات و سفارش‌های Pending در صورت خوردن SL. سفارش جدیدی که از این حد عبور کند ثبت نمی‌شود (۰ = خاموش)",
 "t_dentry|ورود با کشیدن ماوس: روی نمودار از نقطه ورود تا SL بکشید و رها کنید. حجم از ریسک و TP از RR محاسبه می‌شود. نزدیک قیمت فعلی = Market، دورتر = Stop/Limit",
 "t_ap|اتوپایلت اضطراری: برای وقتی که نمی‌توانید مراقب معامله باشید. بریک‌ایون، تریلینگ، قفل سود و ... را برای همه معاملات این نماد فعال می‌کند؛ با چند پنل، برای نماد هر پنل (تنظیمات: Setup › Pilot)",
 "u_tr0|واحد پارامترها: پوینت","u_tr1|واحد پارامترها: R = فاصله SL اولیه هر معامله. مثال: Start 1.5 یعنی وقتی سود به ۱.۵ برابر ریسک رسید",
 "u_be0|واحد: پوینت","u_be1|واحد: R = فاصله SL اولیه هر معامله",
 "u_pt0|واحد فاصله سطوح: پوینت","u_pt1|واحد فاصله سطوح: R = فاصله SL اولیه هر معامله",
 "e_apBE|بعد از این مقدار سود (برحسب R) استاپ به سربه‌سر می‌رود","e_apTS|از این مقدار سود (R) تریلینگ شروع می‌شود",
 "e_apTD|فاصله تریلینگ از قیمت (R)","e_apPC|در سود 1R این درصد از حجم بسته می‌شود (۰ = خاموش)",
 "go10|تنظیمات اتوپایلت اضطراری (Emergency Auto Pilot)",
 "e_apLA|قفل سود: وقتی سود به این مقدار (R) رسید ...","e_apLT|... استاپ حداقل به این مقدار سود (R) برود",
 "e_apML|اگر جمع ضرر شناور معاملات این نماد از این مبلغ بیشتر شد، همه بسته شوند (۰ = خاموش)",
 "e_apTM|ساعت سرور برای اقدام زمانی، مثل 22:30 (خالی = خاموش). مثلاً قبل از خبر یا پایان هفته",
 "t_news|هشدار قرمز پایین داشبورد با شمارش معکوس، قبل از اخبار اقتصادی تقویم متاتریدر",
 "c_nwI|اهمیت خبر: فقط High، Medium و High، یا همه","e_nwM|چند دقیقه قبل از خبر هشدار نمایش داده شود",
 "c_nwC|خبرهای ارزهای نماد فعلی (مثلاً EUR و USD برای EURUSD) یا همه ارزها",
 "c_apTA|اقدام زمانی: بستن همه، یا سربه‌سر کردن (و بستن معاملاتی که امکان سربه‌سر ندارند)",
 "t_apFR|اقدام زمانی فقط روزهای جمعه (قبل از تعطیلی آخر هفته)",
 "t_apPN|ارسال رویدادهای اتوپایلت به موبایل (نیاز به MetaQuotes ID در تنظیمات متاتریدر)",
 "t_apDP|با روشن شدن اتوپایلت، سفارش‌های Pending این نماد حذف شوند","t_apSL|برای معامله بدون SL، استاپ با فاصله SL پنل گذاشته شود",
 "b_cdark|رنگ‌های Custom را از تم Dark کپی کن","b_clight|رنگ‌های Custom را از تم Light کپی کن",
 "c_lang|زبان توضیحات، راهنماها و پیام‌ها (دکمه‌های پنل انگلیسی می‌مانند)؛ بلافاصله اعمال می‌شود"
};

string TipFor(string id)
  {
   if(g_lang==0)
      for(int i=0;i<ArraySize(g_tipsEn);i++)
        {
         int p=StringFind(g_tipsEn[i],"|");
         if(p>0 && StringSubstr(g_tipsEn[i],0,p)==id) return StringSubstr(g_tipsEn[i],p+1);
        }
   for(int i=0;i<ArraySize(g_tips);i++)
     {
      int p=StringFind(g_tips[i],"|");
      if(p>0 && StringSubstr(g_tips[i],0,p)==id) return StringSubstr(g_tips[i],p+1);
     }
   if(StringFind(id,"cs")==0 && StringLen(id)<=4) return L("Click = color picker","کلیک = انتخابگر رنگ");
   if(StringFind(id,"b_ps")==0) return L("Save all current settings of this panel in this preset (file in MQL5/Files)","ذخیره همه تنظیمات فعلی این پنل در این پریست (فایل در MQL5/Files)");
   if(StringFind(id,"b_pl")==0) return L("Load this preset: the settings of the panel are replaced by the saved ones","بارگذاری این پریست: تنظیمات پنل با مقدارهای ذخیره‌شده جایگزین می‌شود");
   if(StringFind(id,"e_tpp")==0) return L("Percent of the volume to close at this TP level","درصد حجم برای بستن در این سطح TP");
   if(StringFind(id,"e_tpd")==0) return L("Distance of this TP level. 0 = automatic","فاصله سطح TP. ۰ = خودکار");
   if(StringFind(id,"e_slp")==0) return L("Percent of the volume to close at this SL level","درصد حجم برای بستن در این سطح SL");
   if(StringFind(id,"e_sld")==0) return L("Distance of this SL level. 0 = automatic","فاصله سطح SL. ۰ = خودکار");
   if(StringFind(id,"e_p")==0)   return L("Trailing parameter (see the label on the left)","پارامتر تریلینگ (عنوان سمت چپ)");
   if(StringFind(id,"e_cl")==0)  return L("Color as #RRGGBB or R,G,B. Editing a color switches the theme to Custom","رنگ به‌صورت #RRGGBB یا R,G,B. تغییر رنگ، تم را روی Custom می‌برد");
   if(StringFind(id,"rp")==0)    return L("Repeat weekly on this day","تکرار هفتگی در این روز");
   if(StringFind(id,"tx")==0)    return L("Remove from the list","حذف از لیست");
   return "\n";
  }

void AddLbl(string id,int pg,int x,int y,string txt,int fs=9,ENUM_ANCHOR_POINT anc=ANCHOR_LEFT_UPPER,bool bold=false,int role=R_LBL)
  {
   if(txt=="") txt=" ";
   int i=Reg(id,pg,x,y,0,16,role); string nm=g_on[i];
   ObjectCreate(0,nm,OBJ_LABEL,0,0,0);
   BaseProps(nm,x,y,0,0,5);
   g_ct[i]=txt; g_cl[i]=true;
   ObjectSetString(0,nm,OBJPROP_FONT,bold?"Segoe UI Semibold":"Segoe UI");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(fs));
   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,anc);
   ObjectSetString(0,nm,OBJPROP_TEXT,Bd(txt));
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,TipFor(id));
   Col(i);
  }

void AddNote(string id,int pg,int x,int y,string txt) { AddLbl(id,pg,x,y,Tx(txt),8,ANCHOR_LEFT_UPPER,false,R_MUT); }

void AddBtn(string id,int pg,int x,int y,int w,int h,string txt,int role=R_BTN)
  {
   int i=Reg(id,pg,x,y,w,h,role); string nm=g_on[i];
   ObjectCreate(0,nm,OBJ_BUTTON,0,0,0);
   BaseProps(nm,x,y,w,h,10);
   bool big=(role==R_BUY || role==R_SELL);
   ObjectSetString(0,nm,OBJPROP_FONT,big?"Segoe UI Semibold":"Segoe UI");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(9));
   ObjectSetString(0,nm,OBJPROP_TEXT,BdObj(role,txt));
   ObjectSetInteger(0,nm,OBJPROP_STATE,false);
   g_ct[i]=txt; g_cs[i]=false;
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,TipFor(id));
   Col(i);
  }

void AddCmb(string id,int pg,int x,int y,int w,int h) { AddBtn(id,pg,x,y,w,h,"-",R_CMB); }

void AddEdt(string id,int pg,int x,int y,int w,int h,string txt)
  {
   int i=Reg(id,pg,x,y,w,h,R_EDIT); string nm=g_on[i];
   ObjectCreate(0,nm,OBJ_EDIT,0,0,0);
   BaseProps(nm,x,y,w,h,10);
   ObjectSetString(0,nm,OBJPROP_FONT,"Segoe UI");
   ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(9));
   ObjectSetInteger(0,nm,OBJPROP_ALIGN,ALIGN_CENTER);
   ObjectSetString(0,nm,OBJPROP_TEXT,txt);
   g_ct[i]=txt;
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,TipFor(id));
   Col(i);
  }

void AddSw(string id,int pg,int x,int y,int w,int h)
  {
   int i=Reg(id,pg,x,y,w,h,R_SW); string nm=g_on[i];
   ObjectCreate(0,nm,OBJ_RECTANGLE_LABEL,0,0,0);
   BaseProps(nm,x,y,w,h,8);
   ObjectSetInteger(0,nm,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   string tp=TipFor(id); ObjectSetString(0,nm,OBJPROP_TOOLTIP,tp==""?"\n":tp);
  }

// label + edit inside one half column
void LF(string lid,string eid,int pg,int c,int y,string lt,string val)
  {
   AddLbl(lid,pg,X2(c)+2,y+4,lt);
   AddEdt(eid,pg,X2(c)+40,y,W2-40,22,val);
  }

void Col(int i)
  {
   string n=g_on[i]; Pal p=g_pal[g_th]; int r=g_rl[i];
   if(r==R_BG || r==R_SW) return;
   else if(r==R_LBL)  { ObjectSetInteger(0,n,OBJPROP_COLOR,p.txt); }
   else if(r==R_MUT)  { ObjectSetInteger(0,n,OBJPROP_COLOR,p.muted); }
   else if(r==R_AP)   { bool s=g_cs[i]; color b=s?p.apOn:p.apOff;
                        ObjectSetInteger(0,n,OBJPROP_BGCOLOR,b); ObjectSetInteger(0,n,OBJPROP_COLOR,clrWhite); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,b);
                        g_ct[i]=(n=="TA_c_ap")?(s?"Pilot ON":"Pilot"):(s?"AUTO PILOT:  ON":"EMERGENCY AUTO PILOT"); ObjectSetString(0,n,OBJPROP_TEXT,g_ct[i]); }
   else if(r==R_BTN)  { ObjectSetInteger(0,n,OBJPROP_BGCOLOR,p.btn); ObjectSetInteger(0,n,OBJPROP_COLOR,p.btnTxt); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,p.border); }
   else if(r==R_CMB)  { ObjectSetInteger(0,n,OBJPROP_BGCOLOR,p.edit); ObjectSetInteger(0,n,OBJPROP_COLOR,p.editTxt); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,p.border); }
   else if(r==R_TAB)  { bool a=g_ac[i]; ObjectSetInteger(0,n,OBJPROP_BGCOLOR,a?p.tabAct:p.tab); ObjectSetInteger(0,n,OBJPROP_COLOR,a?clrWhite:p.btnTxt); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,a?p.tabAct:p.border); }
   else if(r==R_TOG)  { bool s=g_cs[i]; ObjectSetInteger(0,n,OBJPROP_BGCOLOR,s?p.accent:p.btn); ObjectSetInteger(0,n,OBJPROP_COLOR,s?p.accTxt:p.btnTxt); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,s?p.accent:p.border); }
   else if(r==R_BUY)  { color b=g_noBuy?p.tab:p.buy;   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,b); ObjectSetInteger(0,n,OBJPROP_COLOR,g_noBuy?p.muted:clrWhite);  ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,b); }
   else if(r==R_SELL) { color b=g_noSell?p.tab:p.sell; ObjectSetInteger(0,n,OBJPROP_BGCOLOR,b); ObjectSetInteger(0,n,OBJPROP_COLOR,g_noSell?p.muted:clrWhite); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,b); }
   else if(r==R_EDIT) { ObjectSetInteger(0,n,OBJPROP_BGCOLOR,p.edit); ObjectSetInteger(0,n,OBJPROP_COLOR,p.editTxt); ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,p.border); }
  }

void SetAct(string id,bool a) { int i=Find("TA_"+id); if(i<0) return; g_ac[i]=a; Col(i); }
void SetT(string id,string t)
  {
   int i=Find("TA_"+id);
   if(i<0)
     {
      if(t=="" && ObjectGetInteger(0,"TA_"+id,OBJPROP_TYPE)==OBJ_LABEL) t=" ";
      ObjectSetString(0,"TA_"+id,OBJPROP_TEXT,t); return;
     }
   if(t=="" && g_cl[i]) t=" ";                    // an empty label would show the word "Label"
   if(t==g_ct[i] && g_rl[i]!=R_EDIT) return;      // unchanged: send nothing to the chart
   g_ct[i]=t; ObjectSetString(0,g_on[i],OBJPROP_TEXT,BdObj(g_rl[i],t));
  }
string GetT(string id)        { int i=Find("TA_"+id); return i>=0?g_ct[i]:ObjectGetString(0,"TA_"+id,OBJPROP_TEXT); }
void SetC(string id,color c)  { ObjectSetInteger(0,"TA_"+id,OBJPROP_COLOR,c); }
double Ed(string id)
  {
   string s=GetT(id); StringReplace(s,",","."); StringTrimLeft(s); StringTrimRight(s);
   return StringToDouble(s);
  }
void SetEd(string id,double v,int dg=2) { SetT(id,DoubleToString(v,dg)); }
bool Tg(string id) { int i=Find("TA_"+id); return i>=0?g_cs[i]:(bool)ObjectGetInteger(0,"TA_"+id,OBJPROP_STATE); }
void SetTg(string id,bool s)
  {
   ObjectSetInteger(0,"TA_"+id,OBJPROP_STATE,s);
   int i=Find("TA_"+id); if(i>=0) { g_cs[i]=s; Col(i); }
  }
// cached chart size; refreshed at start, on chart change and once a second
void ChartSize()
  {
   g_cw=UN((int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS));
   g_ch=UN((int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS));
  }
void SetRO(string id,bool ro) { ObjectSetInteger(0,"TA_"+id,OBJPROP_READONLY,ro); }
void SetHid(string id,bool h) { int i=Find("TA_"+id); if(i>=0) g_hid[i]=h; }
void SetYi(int i,int y)       { if(i<0) return; g_oy[i]=y; ObjectSetInteger(0,g_on[i],OBJPROP_YDISTANCE,SC(g_py+y)); }
void SetY(string id,int y)    { SetYi(Find("TA_"+id),y); }

//---------------------------------------------------------------- messages and sounds
void Snd(string f) { if(Tg("t_snd")) PlaySound(f); }

void ShowMsg(string m,bool alert=false)
  {
   g_msg=m; g_msgT=TimeCurrent();
   Print("AysaTrade: ",m);
   m=Tx(m);
   // v2.6.3: two lines (was one, cut at 46 characters); the full text stays in the tooltip and in the Experts log
   string l1=m, l2="";
   if(StringLen(m)>46)
     {
      int cut=46; for(int k=46;k>=24;k--) if(StringGetCharacter(m,k)==' ') { cut=k; break; }
      l1=StringSubstr(m,0,cut); l2=StringSubstr(m,cut); StringTrimLeft(l2);
      if(StringLen(l2)>46) l2=StringSubstr(l2,0,45)+"..";
     }
   SetT("lb_msg",l1); SetT("lb_msg2",l2);
   ObjectSetString(0,"TA_lb_msg",OBJPROP_TOOLTIP,m); ObjectSetString(0,"TA_lb_msg2",OBJPROP_TOOLTIP,m);
   if(g_cmp) UpdateCompact();                           // v2.6.1: the bar shows the message at once
   if(alert) Snd("alert.wav");
  }

// v2.6.0 Telegram (Setup > Guard > Telegram; bot token and chat id in the EA inputs)
string UrlEnc(string t)
  {
   uchar b[]; int n=StringToCharArray(t,b,0,WHOLE_ARRAY,CP_UTF8)-1; string o="";
   for(int i=0;i<n;i++)
     {
      uchar c=b[i];
      if((c>='0' && c<='9') || (c>='A' && c<='Z') || (c>='a' && c<='z') || c=='-' || c=='_' || c=='.') o+=CharToString(c);
      else o+=StringFormat("%%%02X",(int)c);
     }
   return o;
  }

bool g_tgWarn=false;
// v2.6.5: messages wait in a queue and are sent from the timer, one per second. WebRequest stops the EA up to 3 s: before, each
// event did that in the middle of the trade management. After a failure the queue rests 1 minute, then 5 minutes.
string g_tgQ[]; ulong g_tgQT[]; ulong g_tgWait=0; int g_tgBad=0;
bool TgSend(string m,bool test=false)
  {
   if(test) return TgPost(m,true);
   if(Find("TA_t_tgm")<0 || !Tg("t_tgm") || MQLInfoInteger(MQL_TESTER)) return false;
   int n=ArraySize(g_tgQ); if(n>=30) { ArrayRemove(g_tgQ,0,1); ArrayRemove(g_tgQT,0,1); n--; }
   ArrayResize(g_tgQ,n+1); ArrayResize(g_tgQT,n+1); g_tgQ[n]=m; g_tgQT[n]=GetTickCount64();
   return true;
  }
void TgFlush()                                            // from OnTimer
  {
   ulong now=GetTickCount64();
   while(ArraySize(g_tgQ)>0 && now-g_tgQT[0]>900000) { ArrayRemove(g_tgQ,0,1); ArrayRemove(g_tgQT,0,1); }     // older than 15 minutes: no news any more
   if(ArraySize(g_tgQ)==0 || now<g_tgWait) return;
   if(TgPost(g_tgQ[0],false)) { g_tgBad=0; ArrayRemove(g_tgQ,0,1); ArrayRemove(g_tgQT,0,1); }
   else { g_tgBad++; g_tgWait=GetTickCount64()+(g_tgBad==1?60000:300000); }
  }
bool TgPost(string m,bool test)
  {
   if(InpTgToken=="" || InpTgChat=="")
     {
      if(test || !g_tgWarn) { g_tgWarn=true; ShowMsg(L("Telegram: enter the bot token and chat id in the EA inputs","تلگرام: توکن ربات و Chat ID را در ورودی‌های اکسپرت وارد کنید"),true); }
      return false;
     }
   string body="chat_id="+UrlEnc(InpTgChat)+"&text="+UrlEnc(TA_NAME+" | "+_Symbol+"\n"+m);
   char data[], res[]; string rh="";
   int len=StringToCharArray(body,data,0,WHOLE_ARRAY,CP_UTF8)-1; if(len<0) len=0;
   ArrayResize(data,len);
   ResetLastError();
   int code=WebRequest("POST","https://api.telegram.org/bot"+InpTgToken+"/sendMessage","Content-Type: application/x-www-form-urlencoded\r\n",3000,data,res,rh);
   if(code==200) return true;
   if(test || !g_tgWarn)
     {
      g_tgWarn=true;
      if(code==-1) ShowMsg(L("Telegram: add https://api.telegram.org in Tools > Options > Expert Advisors (error ","تلگرام: آدرس https://api.telegram.org را در Tools > Options > Expert Advisors اضافه کنید (خطای ")+IntegerToString(GetLastError())+")",true);
      else ShowMsg(L("Telegram: the server answered ","تلگرام: پاسخ سرور ")+IntegerToString(code)+L(" - check the token and chat id"," - توکن و Chat ID را بررسی کنید"),true);
     }
   return false;
  }

// important event: panel message + sound (popup / push removed)
void Notify(string m) { ShowMsg(m); Snd("alert.wav"); TgSend(Tx(m)); }

//---------------------------------------------------------------- rounded background (canvas)
CCanvas g_cv;
bool g_cvOk=false;
int  g_bgH=-1, g_bgTh=-1, g_bgW=-1;

void BgBlend(int x,int y,uint s,double a)
  {
   if(a>=0.999) { g_cv.PixelSet(x,y,s); return; }
   uint d=g_cv.PixelGet(x,y);
   double da=((d>>24)&0xFF)/255.0, oa=a+da*(1.0-a);
   if(oa<=0) return;
   double r=(((s>>16)&0xFF)*a+((d>>16)&0xFF)*da*(1.0-a))/oa;
   double g=(((s>>8)&0xFF)*a+((d>>8)&0xFF)*da*(1.0-a))/oa;
   double b=((s&0xFF)*a+(d&0xFF)*da*(1.0-a))/oa;
   uint o=(((uint)MathRound(oa*255.0))<<24)|(((uint)MathRound(r))<<16)|(((uint)MathRound(g))<<8)|((uint)MathRound(b));
   g_cv.PixelSet(x,y,o);
  }

// anti-aliased rounded rectangle; sqBottom = square bottom corners
void BgRound(int x0,int y0,int w,int h,int r,color c,bool sqBottom)
  {
   uint cv=ColorToARGB(c,255);
   for(int y=y0;y<y0+h;y++)
      for(int x=x0;x<x0+w;x++)
        {
         double cx=x+0.5, cy=y+0.5, dx=0, dy=0;
         if(cx<x0+r) dx=x0+r-cx; else if(cx>x0+w-r) dx=cx-(x0+w-r);
         if(cy<y0+r) dy=y0+r-cy; else if(!sqBottom && cy>y0+h-r) dy=cy-(y0+h-r);
         double a=1.0;
         if(dx>0 && dy>0)
           {
            a=r+0.5-MathSqrt(dx*dx+dy*dy);
            if(a<=0) continue;
            if(a>1) a=1;
           }
         BgBlend(x,y,cv,a);
        }
  }

// Aysa Trade logo, 22 x 22 ARGB (generated from assets/aysa_logo.png)
#define LOGO_N 22
const uint g_logo[484]={
0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,0x0100FFFF,0x0355FFFF,0x0100FFFF,0x00000000,0x00000000,0x5263D0E3,
0x3A69CEE4,0x00000000,0x00000000,0x0355AAFF,0x043FBFBF,0x0100FFFF,0x2A67D4E0,0x6763E3F2,0xAD5BE1FA,0xB43FAED7,0x027FFFFF,
0x00000000,0x00000000,0x02007F7F,0x0355FFFF,0x02007FFF,0x00000000,0x00000000,0x00010000,0x415ACCE3,0x8D4DCCE7,0x7552CFEB,
0x7C4ECFEA,0x814DCBE7,0x2E5EC7DD,0x00000000,0x00000000,0x010000FF,0x3266CCDB,0xFD4FE0FB,0xFF35B7F6,0x9E1E7ABC,0x00000000,
0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,0x1F62C5DE,0x5B51CCEB,0x8845CEEE,0x804DC9E9,0x4C96B5C5,0x3AFF8888,
0x3BFF8E8E,0x5A79B8CE,0x8843CAEC,0x8545C9E7,0x4D4CC0DA,0x00000000,0x825ADDF3,0xF939ABDB,0xF31975C0,0x6E2786C5,0x00000000,
0x01000000,0x00000000,0x2A42B6DA,0x6241C3E7,0x7E38C6EC,0x813BC9EF,0x6A5DC2DF,0x4FB4A1AE,0x4BFF8484,0x3DFF8E8E,0x16C59696,
0x1FDE949C,0x4AFF8682,0x51FB8484,0x528FABBD,0x4E44B7D7,0x8B5DDCF3,0xFF3DB7EE,0x901E76B8,0x4F3A97C8,0x2C2E8BBF,0x010000FF,
0x00000000,0x1D46A7CA,0xB03EB2DD,0x5C55B4D8,0x56AB9AAB,0x50F27F7F,0x4DFF7777,0x3AF68883,0x18BF949F,0x00000000,0x00000000,
0x00000000,0x00000000,0x23C49199,0x1DFF694F,0x7259DBF6,0xFF3EB7F0,0x86266EB2,0x2261ACC3,0x9A39AADC,0x00000000,0x0100FFFF,
0x00000000,0x28399FCC,0x762BAADE,0x53FF6E62,0x49EA7A7D,0x1DDB838C,0x0100FFFF,0x00000000,0x00000000,0x01FFFFFF,0x010000FF,
0x027F7F7F,0x0566CCCC,0x00000000,0x7C45D7F8,0xFF45BCF7,0x7F0C68B4,0x1DFF9569,0x5BDA8689,0x8229AAE1,0x05999999,0x00000000,
0x00000000,0x22349DD2,0x7F2CA4D8,0x5CF97F7C,0x00000001,0x00000000,0x0355AAFF,0x00000000,0x2A4EB6D4,0x0355AA55,0x0100FFFF,
0x043FBFFF,0x00000000,0x8B4EC9EA,0xFF3FB5F1,0x8E1E6DB1,0x00000000,0x24E97F7F,0x67D2858D,0x8127ABE3,0x03FFAA55,0x00000000,
0x00000000,0x233399CC,0x7F30A0D6,0x58F67371,0x0DC4899C,0x043FBFFF,0x00000000,0x4443B7D9,0xFC41C2EF,0x9841BAE7,0x00000000,
0x00000000,0x8841BFE8,0xFF3BB2EF,0x891B6AB4,0x00000000,0x01000000,0x27DE7C82,0x62D07F87,0x8125A8DF,0x03FF5555,0x00000000,
0x00000000,0x233391C4,0x802F99D1,0x55F0726C,0x108F8FAF,0x00000000,0x453EB1DA,0xFE36ACE1,0xED247CBC,0xFF32A6E5,0x873AB3E4,
0x7E40B6E6,0xFF39B1F1,0x861861A7,0x2287F7C3,0x7361CEC3,0x0D27D7D7,0x17FF4D58,0x64C97F84,0x8123A0DB,0x03FF5555,0x00000000,
0x00000000,0x232B8ABD,0x7D2892CC,0x5FE1706E,0x00050000,0x4033A7D7,0xFF35A9E4,0xD42178BA,0x15001885,0x871C6BAF,0xFF2DA0E6,
0xFF2C9CE0,0x8C1D69B0,0x00000000,0x4B5BC5BB,0x3C61BFB6,0x5052CFBF,0x3DAB928E,0x5CCA747C,0x822199D7,0x03FF5555,0x00000000,
0x00000000,0x20277FBF,0x8F2789C5,0x33FF5541,0x4B479CC8,0xFC2B98D8,0xD11E72B5,0x150C3C91,0x1472E5CC,0x089FFFDF,0x9A1F69AF,
0x961B64AB,0x2471D4B1,0x535CC1B8,0x3F59BAB2,0x3A60BDAF,0xC951C5B6,0x5399938D,0x5AC06879,0x851C93D2,0x01FF0000,0x00000000,
0x00000000,0x142672B2,0x752B7EBD,0x38288DC8,0xFE2991D5,0xD61E72B7,0x140C2666,0x1178E1B4,0x7956B5AC,0x5056B5AC,0x00010100,
0x00000000,0x5250B4AB,0x5E51B0A8,0x415ABCB0,0x6858BAAE,0x0E36C8B6,0x2AEC6767,0x5D96788E,0x801B8BCD,0x00000000,0x02007FFF,
0x02007FFF,0x00000000,0x472B81BA,0xFC2486CF,0xD01868AE,0x14193F7F,0x00000000,0x1F52ACA4,0x3A4FA79E,0x205FAFA7,0x3D53ABA3,
0x624EABA3,0x474BA8A1,0x2348A099,0x5E51B0A8,0x62418989,0x2117A2A2,0x2AFF6D55,0x645E7FA5,0x6E1E84C5,0x00000000,0x043F7FBF,
0x010000FF,0x3E297BB9,0xF71E77C1,0xD21968B1,0x1E6E4C6E,0x1737A690,0x823E9391,0x484AA29B,0x2950A7A1,0x7A4BA7A0,0x474BA59E,
0x2747A39C,0x3C4CA59D,0x554EABA2,0x39438F8A,0x95337C80,0x30459F9F,0x45FB584D,0x7F2E80BC,0x42267FBD,0x00000000,0x030055AA,
0x072491DA,0xF31964AD,0xDC1960A9,0x2B175E94,0x40E75B57,0x4D638184,0x952A777B,0x3D42928E,0x3E4A9C9C,0x39439C98,0x40479F97,
0x4D429191,0x4E418F93,0x453B8888,0x51429090,0x7C207179,0x5288797C,0x41BC666D,0x901C7ABB,0x095571AA,0x0100FFFF,0x00000000,
0x18155FAA,0xC3175A9F,0x191E518E,0x771E6DAF,0x4F4A6DA4,0x4A7F6E67,0x4E206575,0x3E458B8F,0x4C357C82,0x42367B83,0x45377D85,
0x4D3B848B,0x3A306D76,0x722C6F76,0x5337878A,0x7C295E73,0x4CCC5A4D,0x702D78B6,0x5B2472B0,0x00000000,0x030055AA,0x00000000,
0x0B175CA2,0x0F2266AA,0x00000000,0x202767A7,0x9D226BAD,0x1D348383,0x4C3C7F89,0x263C8C93,0x6E275F6F,0x5132747D,0x6D2C6677,
0x56296776,0x4E316F7C,0x74276072,0x46247B8E,0x5F86585B,0x3C666690,0x982172B3,0x043F3F7F,0x02007FFF,0x00000000,0x00000000,
0x00000000,0x00000000,0x04003F7F,0x00000000,0x3B225F9F,0xC0266BA2,0x32387A7F,0x3836717A,0x81255A6E,0x472E6876,0x5F285B6E,
0x68295F70,0x4F236477,0x751E556C,0x3EB05A52,0x32846B7F,0xA11E6EAF,0x1E2A66A1,0x00000000,0x0100FFFF,0x00000000,0x00000000,
0x00000000,0x010000FF,0x00000000,0x030055AA,0x00000000,0x581F5F9F,0x991F65A0,0x27276275,0x6A214F62,0x5527637B,0x5817546E,
0x5F15556E,0x50425C72,0x508F494C,0x3569607D,0xA11C68AB,0x332864A5,0x00000000,0x02007F7F,0x00000000,0x00000000,0x00000000,
0x00000000,0x00000000,0x00000000,0x00000000,0x030055AA,0x00000000,0x47205D9A,0xA42063A0,0x401B5F93,0x257C524B,0x6F574E60,
0x69594D5E,0x2AF24E3C,0x583468A2,0x9E1D65A7,0x25295997,0x00000000,0x030055AA,0x00000000,0x00000000,0x00000000,0x00000000,
0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,0x030055AA,0x00000000,0x221E5296,0x93205F9D,0x7624619F,0x41855669,
0x41715A7D,0x861E64A9,0x7F1E62A4,0x0B2E458B,0x00000000,0x030055AA,0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,
0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,0x030055AA,0x00000000,0x00000000,0x591C589D,0x991960A8,
0x921B5EA4,0x40235B9B,0x00000000,0x00000000,0x02007F7F,0x00000000,0x00000000,0x00000000,0x00000000,0x00000000,0x00000000};

// x0,y0 and the logo size in chart pixels (the 22 px logo is enlarged by g_uk)
void DrawLogo(int x0,int y0)
  {
   int n=SC(LOGO_N);
   for(int y=0;y<n;y++)
      for(int x=0;x<n;x++)
        {
         int lx=MathMin(LOGO_N-1,(int)(x/g_uk)), ly=MathMin(LOGO_N-1,(int)(y/g_uk));
         uint c=g_logo[ly*LOGO_N+lx]; double a=((c>>24)&0xFF)/255.0;
         if(a>0.02) BgBlend(x0+x,y0+y,c|0xFF000000,a);
        }
  }

void DrawBg(int H,bool force=false)
  {
   if(H<HDR) H=HDR;
   if(!g_cvOk)
     {
      if(!g_cv.CreateBitmapLabel(0,0,"TA_bg",SC(g_px),SC(g_py),SC(PWc()),SC(H),COLOR_FORMAT_ARGB_NORMALIZE)) return;
      g_cvOk=true; force=true;
      ObjectSetInteger(0,"TA_bg",OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,"TA_bg",OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,"TA_bg",OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,"TA_bg",OBJPROP_ZORDER,0);
      ObjectSetString(0,"TA_bg",OBJPROP_TOOLTIP,"\n");
     }
   else if(H!=g_bgH || PWc()!=g_bgW) { g_cv.Resize(SC(PWc()),SC(H)); force=true; }
   if(!force && g_bgTh==g_th) return;
   g_bgH=H; g_bgW=PWc(); g_bgTh=g_th;
   Pal p=g_pal[g_th]; bool onlyHead=(H<=HDRc()+1);
   // drawn in chart pixels: W, Hd, Hh = scaled panel width, height and header height; b = border width
   int W=SC(PWc()), Hd=SC(H), Hh=SC(HDRc()), r=SC(g_cmp?8:10), b=MathMax(1,SC(1));
   g_cv.Erase(0);
   BgRound(0,0,W,Hd,r,p.border,false);
   BgRound(b,b,W-2*b,Hd-2*b,r-b,p.bg,false);
   BgRound(b,b,W-2*b,onlyHead?Hd-2*b:Hh-b,r-b,p.head,!onlyHead);
   if(!onlyHead) { uint bc=ColorToARGB(p.border,255); for(int y=Hh-b;y<Hh;y++) for(int x=b;x<W-b;x++) g_cv.PixelSet(x,y,bc); }
   DrawLogo(SC(g_cmp?5:6),SC(g_cmp?5:3));
   g_cv.Update(false);
  }

//---------------------------------------------------------------- combo boxes (drop-down lists)
string g_cmbIds[]={"b_rm","tr_name","b_trtf","b_tord","c_p3","c_theme","c_prA","c_prDT","c_prMT","c_prDD","c_prDB","c_apTA","c_nwI","c_nwC","c_lang","c_ctTF","c_ctPos"};
string g_dd="";                       // id of the open combo ("" = closed)
int    g_ddx=0, g_ddy=0, g_ddw=0, g_ddh=0;

bool IsCmb(string id) { for(int i=0;i<ArraySize(g_cmbIds);i++) if(g_cmbIds[i]==id) return true; return false; }
int CmbN(string id)
  {
   if(id=="b_rm") return 8; if(id=="tr_name") return 7; if(id=="b_trtf") return 8; if(id=="b_tord") return 7; if(id=="c_p3") return 4;
   if(id=="c_theme") return 4;
   if(id=="c_prA" || id=="c_prDT" || id=="c_prMT" || id=="c_prDD" || id=="c_prDB" || id=="c_apTA" || id=="c_nwC" || id=="c_lang") return 2;
   if(id=="c_nwI") return 3;
   if(id=="c_ctTF") return 9; if(id=="c_ctPos") return 5;
   return 0;
  }
string CmbItem(string id,int i)
  {
   if(id=="b_rm")    return g_rmN[i];
   if(id=="tr_name") return g_trN[i];
   if(id=="b_trtf")  return g_tfN[i];
   if(id=="b_tord")  return g_actN[i];
   if(id=="c_p3")    return g_maN[i];
   if(id=="c_theme") return g_thN[i];
   if(id=="c_prA")   return g_prAN[i];
   if(id=="c_prDT" || id=="c_prMT") return g_pctN[i];
   if(id=="c_prDD")  return g_prDDN[i];
   if(id=="c_prDB")  return g_prDBN[i];
   if(id=="c_apTA")  return g_apTAN[i];
   if(id=="c_nwI")   return g_nwIN[i];
   if(id=="c_nwC")   return g_nwCN[i];
   if(id=="c_lang")  return g_langN[i];
   if(id=="c_ctTF")  return g_ctTFN[i];
   if(id=="c_ctPos")
     {
      if(i==0) return "Right of candle"; if(i==1) return "Top left"; if(i==2) return "Top right"; if(i==3) return "Bottom left";
      return "Bottom right";
     }
   return "";
  }
int CmbSel(string id)
  {
   if(id=="b_rm")    return g_rm;
   if(id=="tr_name") return g_trT;
   if(id=="b_trtf")  return g_trTFi;
   if(id=="b_tord")  return g_tact;
   if(id=="c_p3")    { int m=(int)g_trD[TR_MA][2]; return (m<0||m>3)?0:m; }
   if(id=="c_theme") return g_th;
   if(id=="c_prA")   return g_prA;
   if(id=="c_prDT")  return g_prDT;
   if(id=="c_prMT")  return g_prMT;
   if(id=="c_prDD")  return g_prDD;
   if(id=="c_prDB")  return g_prDB;
   if(id=="c_apTA")  return g_apTA;
   if(id=="c_nwI")   return g_nwI;
   if(id=="c_nwC")   return g_nwC;
   if(id=="c_lang")  return g_lang;
   if(id=="c_ctTF")  return g_ctTF;
   if(id=="c_ctPos") return g_ctPos;
   return 0;
  }
void RefreshCombos() { for(int i=0;i<ArraySize(g_cmbIds);i++) { string id=g_cmbIds[i]; SetT(id,CmbItem(id,CmbSel(id))+"   "+ShortToString(0x25BC)); } }   // ▼ is in the WGL4 set every Windows/Wine font has (▾ is not)

void DDObj(string nm,ENUM_OBJECT t,int x,int y,int w,int h,string txt,color bg,color fg,color bd)
  {
   ObjectCreate(0,nm,t,0,0,0);
   ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,SC(x)); ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,SC(y));
   ObjectSetInteger(0,nm,OBJPROP_XSIZE,SC(w));     ObjectSetInteger(0,nm,OBJPROP_YSIZE,SC(h));
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false); ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,nm,OBJPROP_ZORDER,60);
   ObjectSetInteger(0,nm,OBJPROP_BGCOLOR,bg);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,"\n");
   if(t==OBJ_RECTANGLE_LABEL) { ObjectSetInteger(0,nm,OBJPROP_BORDER_TYPE,BORDER_FLAT); ObjectSetInteger(0,nm,OBJPROP_COLOR,bd); }
   else
     {
      ObjectSetString(0,nm,OBJPROP_FONT,"Segoe UI"); ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(9));
      ObjectSetString(0,nm,OBJPROP_TEXT,Bd(txt)); ObjectSetInteger(0,nm,OBJPROP_COLOR,fg);
      ObjectSetInteger(0,nm,OBJPROP_BORDER_COLOR,bg); ObjectSetInteger(0,nm,OBJPROP_STATE,false);
     }
  }

void CloseDD()
  {
   if(g_dd=="") return;
   ObjectsDeleteAll(0,"TA_DD_"); g_dd=""; ChartRedraw();
  }

void OpenDD(string id)
  {
   CloseDD();
   int i=Find("TA_"+id); if(i<0) return;
   int n=CmbN(id), ih=20, w=g_ow[i], sel=CmbSel(id);
   int x=g_px+g_ox[i], y=g_py+g_oy[i]+g_oh[i]+2;
   int ch=g_ch;
   if(y+n*ih+4>ch) y=g_py+g_oy[i]-n*ih-6;
   if(y<0) y=0;
   g_dd=id; g_ddx=x; g_ddy=y; g_ddw=w; g_ddh=n*ih+4;
   Pal p=g_pal[g_th];
   DDObj("TA_DD_bg",OBJ_RECTANGLE_LABEL,x,y,w,g_ddh,"",p.edit,p.editTxt,p.border);
   for(int k=0;k<n;k++)
      DDObj("TA_DD_"+IntegerToString(k),OBJ_BUTTON,x+2,y+2+k*ih,w-4,ih,CmbItem(id,k),k==sel?p.tabAct:p.edit,k==sel?clrWhite:p.editTxt,p.border);
   ChartRedraw();
  }

void CmbSet(string id,int k)
  {
   if(k<0 || k>=CmbN(id)) return;
   if(id=="b_rm")         { g_rm=k; UpdateLive(); }
   else if(id=="tr_name") { SetTrailType(k); }
   else if(id=="b_trtf")  { g_trTFi=k; }
   else if(id=="b_tord")  { g_tact=k; }
   else if(id=="c_p3")    { g_trD[TR_MA][2]=k; }
   else if(id=="c_theme") { g_th=k; ApplyTheme(); }
   else if(id=="c_prA")   g_prA=k;
   else if(id=="c_prDT")  g_prDT=k;
   else if(id=="c_prMT")  g_prMT=k;
   else if(id=="c_prDD")  g_prDD=k;
   else if(id=="c_prDB")  { g_prDB=k; GlobalVariableDel(K(PrK("prDay"))); }
   else if(id=="c_apTA")  g_apTA=k;
   else if(id=="c_lang")  { if(k!=g_lang) { g_lang=k; PutG("lang",k); g_relang=true; return; } }   // panel is rebuilt on the next timer tick
   else if(id=="c_nwI" || id=="c_nwC") { if(id=="c_nwI") g_nwI=k; else g_nwC=k; g_nwChk=0; }
   else if(id=="c_ctTF")  { g_ctTF=k; UpdateCandleTimer(); }
   else if(id=="c_ctPos") { g_ctPos=k; UpdateCandleTimer(); }
   RefreshCombos();
   SaveState();
   UpdateLive();
   UpdateLines();
  }

//---------------------------------------------------------------- visibility / paging / dynamic height
bool VisOf(int i)
  {
   if(g_hid[i]) return false;
   int pg=g_pg[i];
   if(g_on[i]=="TA_bg") return true;
   if(pg==-6 || pg==-7 || pg==-8)                     // v2.6.1 compact bar
     {
      if(!g_cmp) return false;
      if(g_min) return pg==-6 && g_on[i]!="TA_cfoot";
      return pg==-6 || pg==(g_cTrade?-8:-7);
     }
   if(g_cmp) return false;                              // compact: nothing of the full dashboard
   if(pg==-2) return true;
   if(g_min)  return false;
   if(pg==-1 || pg==-4) return true;
   if(pg==-3)  return g_page==0 && (g_on[i]!="TA_lb_info3" || g_info3);
   if(pg==100) return g_page==0 && Tg("t_fn");          // v2.6.4: Fn decides, also with a trade (FnAuto turns it on when one opens)
   return pg==g_page;
  }

// v2.6.4 (owner's report: Fn did nothing with an open trade - the management buttons were forced on by g_hasTr).
// Now Fn alone shows / hides them. When the symbol gets a trade or order, Fn turns on by itself and its previous state
// is kept in per-chart GV "fnb"; when the last one is gone, that state comes back. "fnArm" = 1 while Fn was turned on
// this way, so a restart with a trade still open does not overwrite the saved state.
bool g_fnFirst=true;                   // set again in OnInit
void FnAuto(bool ht)
  {
   bool arm=(GetG("fnArm",0)>0);
   if(ht)
     {
      if(!arm) { PutG("fnb",Tg("t_fn")?1:0); PutG("fnArm",1); }
      if(!Tg("t_fn")) { SetTg("t_fn",true); SaveOne("t_fn"); }
     }
   else if(arm)
     {
      bool b=(GetG("fnb",0)>0); PutG("fnArm",0);
      if(Tg("t_fn")!=b) { SetTg("t_fn",b); SaveOne("t_fn"); }
     }
  }

void ShowPage()
  {
   CloseDD();
   int bottom=88;
   for(int i=0;i<g_n;i++)
     {
      bool v=VisOf(i); int vv=v?1:0;
      if(g_vz[i]!=vv) { g_vz[i]=vv; ObjectSetInteger(0,g_on[i],OBJPROP_TIMEFRAMES,v?OBJ_ALL_PERIODS:OBJ_NO_PERIODS); }   // v2.5.0: only changes
      int pg=g_pg[i];
      if(v && pg!=-2 && pg!=-3 && pg!=-4 && g_oy[i]+g_oh[i]>bottom) bottom=g_oy[i]+g_oh[i];
     }
   int H=HDR;
   if(g_cmp) H=g_min?CHB:CH;
   else if(!g_min)
     {
      int fy=bottom+10;
      if(g_page==0) { SetY("lb_info",fy); fy+=15; SetY("lb_info2",fy); fy+=15; if(g_info3) { SetY("lb_info3",fy); fy+=15; } }
      SetY("lb_msg",fy); fy+=15; SetY("lb_msg2",fy); fy+=15;
      if(!g_nwShow) { SetY("nw_bg",fy); SetY("nw_t",fy+4); }
      else { SetY("nw_bg",fy); SetY("nw_t",fy+4); fy+=26; }
      H=fy+5;
     }
   g_panelH=H;
   DrawBg(H);
   int at=(g_page==0 || g_page==1 || g_page==3 || g_page==4)?g_page:PG_SET;   // sub-pages light up the Setup tab
   for(int k=0;k<NPAGES;k++) SetAct("tab"+IntegerToString(k),k==at);
   ChartRedraw();
  }

void MovePanel(int nx,int ny)
  {
   CloseDD();
   long w=g_cw, h=g_ch;
   if(nx<0) nx=0; if(ny<0) ny=0;
   if(nx>w-60) nx=(int)w-60; if(ny>h-30) ny=(int)h-30;
   g_px=nx; g_py=ny;
   for(int i=0;i<g_n;i++)
     {
      ObjectSetInteger(0,g_on[i],OBJPROP_XDISTANCE,SC(g_px+g_ox[i]));
      ObjectSetInteger(0,g_on[i],OBJPROP_YDISTANCE,SC(g_py+g_oy[i]));
     }
   ChartRedraw();
  }

// v2.4.9: the saved panel position (GV px / py, shared by every panel of the terminal) was never checked against
// the chart size: after a drag on a big chart, the panel of a smaller chart opened below / right of its edge and could
// not be seen at all. Called at start (before the panel exists) and when the chart size changes; same limits as MovePanel.
void KeepPanelInChart()
  {
   if(g_drag || g_cw<120 || g_ch<60) return;          // dragging, or chart minimized / not laid out yet: keep the position
   int x=g_px, y=g_py;
   if(x>g_cw-60) x=g_cw-60; if(y>g_ch-30) y=g_ch-30;
   if(x<0) x=0; if(y<0) y=0;
   if(x==g_px && y==g_py) return;
   PrintFormat("AysaTrade: panel was outside the chart (x=%d y=%d, chart %dx%d) - moved to x=%d y=%d",g_px,g_py,g_cw,g_ch,x,y);
   if(g_n>0) MovePanel(x,y); else { g_px=x; g_py=y; }
  }

//---------------------------------------------------------------- v2.6.1 compact dashboard
// One bar: top band (y 0-32) with an idle row (-7) or a trade row (-8), the full / minimize buttons (-6) and a footer line (-6).
// Every control maps onto the full dashboard's state and actions (OnClickObj / OnEditEnd); UpdateCompact mirrors it.
void BuildCompact()
  {
   int I=-7, T=-8, C=-6;
   AddLbl("crl",I,30,9,"Risk",8,ANCHOR_LEFT_UPPER,false,R_MUT);
   AddEdt("cr",I,72,5,36,22,"1");                      // after the "Risk %" label (owner's screenshot: the label was cut)
   AddLbl("csl",I,112,9,"SL",8,ANCHOR_LEFT_UPPER,false,R_MUT);
   AddEdt("cs",I,128,5,40,22,"200");
   AddLbl("cll",I,172,9,"Lot",8,ANCHOR_LEFT_UPPER,false,R_MUT);
   AddLbl("cl",I,194,8,"0.00",9,ANCHOR_LEFT_UPPER,true);
   AddBtn("c_lines",I,232,4,42,24,"Lines",R_TOG);
   AddBtn("c_draw",I,278,4,24,24,"!",R_TOG);
   ObjectSetString(0,"TA_c_draw",OBJPROP_FONT,"Wingdings"); ObjectSetInteger(0,"TA_c_draw",OBJPROP_FONTSIZE,FS(12));
   AddBtn("c_sell",I,308,4,44,24,"Sell",R_SELL);
   AddBtn("c_buy",I,356,4,44,24,"Buy",R_BUY);
   AddLbl("cpl",T,30,8,"0.00",9,ANCHOR_LEFT_UPPER,true);
   AddBtn("c_ca",T,112,4,58,24,"Close All");
   AddBtn("c_cp",T,174,4,34,24,"50%");
   AddBtn("c_be",T,212,4,28,24,"BE");
   AddBtn("c_ap",T,244,4,52,24,"Pilot",R_AP);
   AddBtn("c_draw2",T,300,4,24,24,"!",R_TOG);
   ObjectSetString(0,"TA_c_draw2",OBJPROP_FONT,"Wingdings"); ObjectSetInteger(0,"TA_c_draw2",OBJPROP_FONTSIZE,FS(12));
   AddBtn("c_sell2",T,328,4,44,24,"Sell",R_SELL);
   AddBtn("c_buy2",T,376,4,44,24,"Buy",R_BUY);
   AddBtn("c_full",C,CW-46,7,18,18,ShortToString(0x25A1));
   AddBtn("c_min",C,CW-24,7,18,18,"_");
   AddLbl("cfoot",C,10,CHB+3,"",8,ANCHOR_LEFT_UPPER,false,R_MUT);
  }

// full <-> compact
void SetCompact(bool on)
  {
   CloseDD();
   g_cmp=on;
   g_min=false;                      // v2.6.2: the other layout always opens expanded
   SaveState();
   KeepPanelInChart();
   if(g_n>0) MovePanel(g_px,g_py);
   UpdateLive(); ShowPage(); UpdateLines();
   ShowMsg(on?L("Compact dashboard: □ = full dashboard","داشبورد فشرده: دکمه □ = داشبورد کامل"):L("Full dashboard","داشبورد کامل"));
  }

// set a mirrored toggle only when it differs (no chart writes every second)
void MirrorTg(string id,bool v) { if(Find("TA_"+id)>=0 && Tg(id)!=v) SetTg(id,v); }
void SetIfNew(string id,string t) { int i=Find("TA_"+id); if(i>=0 && g_ct[i]!=t) SetT(id,t); }

int g_cplSign=2, g_cfC=-1;           // last colors sent (reset when the theme changes: the labels get the normal color then)
void UpdateCompact()
  {
   if(Find("TA_cfoot")<0) return;
   string s=_Symbol; string cu=Cur();
   int n=0; double vol=0, pl=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=s) continue;
      if(!Tg("t_idall") && PositionGetInteger(POSITION_MAGIC)!=(long)InpMagic) continue;
      n++; vol+=PositionGetDouble(POSITION_VOLUME); pl+=PosPL();
     }
   bool tr=(n>0);
   if(tr!=g_cTrade) { g_cTrade=tr; if(g_cmp) ShowPage(); }
   if(!g_cmp) return;
   MirrorTg("c_lines",Tg("t_lines")); MirrorTg("c_draw",Tg("t_dentry")); MirrorTg("c_draw2",Tg("t_dentry")); MirrorTg("c_ap",Tg("t_ap"));
   string foot;
   if(!tr)
     {
      SetIfNew("cr",GetT("e_risk"));
      SetIfNew("cs",DoubleToString(g_sl,0));
      SetIfNew("crl",g_rm==RM_CURRENCY?"Risk $":"Risk %");
      double lot=(Tg("t_lot") && g_sl>0)?CalcLot(s,g_ldir>0,g_sl):NormLot(s,Ed("e_lot"));
      SetIfNew("cl",DoubleToString(lot,LotDg(SymbolInfoDouble(s,SYMBOL_VOLUME_STEP))));
      double loss=(g_sl>0)?LossPerLot(s,g_ldir>0,g_sl)*lot:0;
      foot="Risk "+Money(RiskMoney())+" "+cu+"   Loss at SL "+Money(loss)+"   Spread "+(string)SymbolInfoInteger(s,SYMBOL_SPREAD);
     }
   else
     {
      string t=(pl>=0?"+":"")+Money(pl); if(StringLen(t)<=9) t+=" "+cu;
      SetIfNew("cpl",t);
      int sg=(pl>0)?1:(pl<0?-1:0);
      if(sg!=g_cplSign) { g_cplSign=sg; Pal p=g_pal[g_th]; SetC("cpl",sg>0?p.good:(sg<0?p.bad:p.txt)); }
      SetIfNew("c_cp",Fmt(Ed("e_fcp"))+"%");
      foot=IntegerToString(n)+" pos   "+DoubleToString(vol,2)+" lot   Spread "+(string)SymbolInfoInteger(s,SYMBOL_SPREAD);
     }
   // a recent message, then the news warning, take the footer line
   bool news=g_nwShow;
   if(g_msgT>0 && TimeCurrent()-g_msgT<=20) { foot=Tx(g_msg); news=false; }
   else if(news) foot=GetT("nw_t");
   if(StringLen(foot)>82) foot=StringSubstr(foot,0,80)+"..";
   SetIfNew("cfoot",foot);
   int nc=news?1:0;
   if(nc!=g_cfC) { g_cfC=nc; Pal p=g_pal[g_th]; SetC("cfoot",news?p.news:p.muted); }
  }

//---------------------------------------------------------------- panel construction
void BuildPanel()
  {
   g_n=0; g_fm.Clear(); g_cplSign=2; g_cfC=-1;
   g_cvOk=false; g_bgH=-1;
   g_ctKey1=""; g_ctKey2=""; g_ctTx1=""; g_ctTx2="";   // the timer labels were deleted with the panel objects
   DrawBg(400,true);
   Reg("bg",-2,0,0,PW,HDR,R_BG);
   AddLbl("ti",-2,32,6,TA_NAME+"  "+TA_VER,9,ANCHOR_LEFT_UPPER,true);
   ObjectSetString(0,"TA_ti",OBJPROP_TOOLTIP,L("Aysa Trade","آیسا ترید")+"  -  "+TA_SITE);
   AddBtn("shot",-2,PW-90,4,38,20,"Shot");
   AddBtn("cmp",-2,PW-50,4,20,20,ShortToString(0x25AC));      // v2.6.1: compact dashboard
   AddBtn("min",-2,PW-28,4,20,20,"_");

   AddEdt("e_sym",-1,8,34,84,22,_Symbol);
   AddBtn("sp",-1,95,34,22,22,"<");
   AddBtn("sn",-1,119,34,22,22,">");
   AddBtn("t_allch",-1,144,34,64,22,"All charts",R_TOG);
   AddLbl("clk",-1,RX,32,"Brk 00:00:00",8,ANCHOR_RIGHT_UPPER);
   AddLbl("clk2",-1,RX,45,"Loc 00:00:00",8,ANCHOR_RIGHT_UPPER,false,R_MUT);

   int tp[5]={0,1,3,4,PG_SET}; string tn[5]={"Trade","Close","Trail","BE/Lim","Setup"};
   for(int k=0;k<5;k++)
      AddBtn("tab"+IntegerToString(tp[k]),-1,X5(k),62,W5,22,tn[k],R_TAB);

   BuildTrade(); BuildClose(); BuildParts(); BuildTrail(); BuildBE(); BuildTime(); BuildProp(); BuildSettings(); BuildGuard(); BuildStats(); BuildInfo(); BuildCompact(); BuildColors(); BuildAP(); BuildTimer(); BuildPick();
   AddNote("lb_info",-3,10,0,"");
   AddNote("lb_info2",-3,10,0,"");
   AddNote("lb_info3",-3,10,0,"");
   AddLbl("lb_msg",-4,10,0,"",8);
   AddLbl("lb_msg2",-4,10,0,"",8);
   AddSw("nw_bg",-4,8,0,RX-8,22);
   AddLbl("nw_t",-4,14,0,"",8,ANCHOR_LEFT_UPPER,true,R_SW);
   SetHid("nw_bg",true); SetHid("nw_t",true);
   for(int i=0;i<g_n;i++)
     {
      ObjectSetInteger(0,g_on[i],OBJPROP_XDISTANCE,SC(g_px+g_ox[i]));
      ObjectSetInteger(0,g_on[i],OBJPROP_YDISTANCE,SC(g_py+g_oy[i]));
     }
  }

void BuildTrade()
  {
   int P=0, y=116;
   LF("l1","e_risk",P,0,y,"Risk",DoubleToString(InpRisk,2));  AddCmb("b_rm",P,X2(1),y,W2,22);                      y+=26;
   LF("l4","e_lot",P,0,y,"Lot",DoubleToString(InpLot,2));     LF("l5","e_entry",P,1,y,"Entry",DoubleToString(g_ent,0)); y+=26;
   LF("l6","e_sl",P,0,y,"SL",DoubleToString(g_sl,0));         LF("l7","e_tp",P,1,y,"TP",DoubleToString(g_tp,0));      y+=26;
   LF("l3","e_rsl",P,0,y,"R/SL",DoubleToString(InpRSL,2));    LF("l2","e_rtp",P,1,y,"R/TP",DoubleToString(InpRR,2));  y+=30;
   AddBtn("t_lot",P,X4(0),y,W4,22,"Lot calc",R_TOG);
   AddBtn("t_rr",P,X4(1),y,W4,22,"RR",R_TOG);
   AddBtn("t_price",P,X4(2),y,W4,22,"Price",R_TOG);
   AddBtn("t_lines",P,X4(3),y,W4,22,"Lines",R_TOG);                                                                    y+=26;
   AddLbl("l8",P,10,y+4,"Note");  AddEdt("e_cmt",P,48,y,RX-48,22,TA_CMT); y+=30;   // default order comment: EA name + version
   AddBtn("ot0",P,X4(0),y,W4,22,"Market",R_TAB);
   AddBtn("ot1",P,X4(1),y,W4,22,"Stop",R_TAB);
   AddBtn("ot2",P,X4(2),y,W4,22,"Limit",R_TAB);
   AddBtn("t_virt",P,X4(3),y,W4,22,"Virtual",R_TOG);                                                                  y+=28;
   AddBtn("b_sell",P,8,y,124,30,"Sell",R_SELL);
   AddBtn("t_fn",P,136,y,24,30,"Fn",R_TOG);
   AddBtn("b_buy",P,164,y,124,30,"Buy",R_BUY);                                                                        y+=36;
   AddBtn("b_oco",P,X3(0),y,W3,22,"OCO (Stop)");
   AddBtn("t_alert",P,X3(1),y,W3,22,"S/R alert",R_TOG);
   AddBtn("t_dentry",P,X3(2),y,W3,22,"!",R_TOG);
   ObjectSetString(0,"TA_t_dentry",OBJPROP_FONT,"Wingdings"); ObjectSetInteger(0,"TA_t_dentry",OBJPROP_FONTSIZE,FS(13)); y+=30;   // pencil icon
   // quick functions block (shown with the Fn button)
   AddBtn("f_cs",100,X3(0),y,W3,22,"Close Sell");
   AddBtn("f_ca",100,X3(1),y,W3,22,"Close All");
   AddBtn("f_cb",100,X3(2),y,W3,22,"Close Buy");                                                                      y+=26;
   AddBtn("f_do",100,X2(0),y,W2,22,"Delete Orders");
   AddBtn("f_cp",100,X2(1),y,W2-40,22,"Close %");
   AddEdt("e_fcp",100,X2(1)+W2-38,y,38,22,"50");                                                                       y+=26;
   AddBtn("f_be",100,X2(0),y,W2,22,"Breakeven");
   AddBtn("t_becost",100,X2(1),y,W2,22,"+ Commission & Swap",R_TOG);                                              y+=26;
   AddBtn("t_ap",100,8,y,RX-8,24,"EMERGENCY AUTO PILOT",R_AP);
  }

void BuildClose()
  {
   int P=1;
   AddNote("c0",P,10,116,"Action"); AddLbl("c1",P,180,116,"Profit",8,ANCHOR_RIGHT_UPPER,false,R_MUT);
   AddLbl("c2",P,232,116,"%",8,ANCHOR_RIGHT_UPPER,false,R_MUT); AddLbl("c3",P,RX,116,"Count",8,ANCHOR_RIGHT_UPPER,false,R_MUT);
   string nm[5]={"Close Buy","Close Sell","Close Profit","Close Loss","Close All"};
   string id[5]={"cbuy","csell","cprof","closs","call"};
   for(int i=0;i<5;i++)
     {
      int y=134+i*26;
      AddBtn(id[i],P,8,y,W3,22,nm[i]);
      AddLbl("cp"+IntegerToString(i),P,180,y+4,"0.00",9,ANCHOR_RIGHT_UPPER);
      AddLbl("cq"+IntegerToString(i),P,232,y+4,"0.00",9,ANCHOR_RIGHT_UPPER);
      AddLbl("cn"+IntegerToString(i),P,RX,y+4,"0",9,ANCHOR_RIGHT_UPPER);
     }
   AddBtn("dbs",P,X2(0),268,W2,22,"Delete Buy Stop");   AddBtn("dbl",P,X2(1),268,W2,22,"Delete Buy Limit");
   AddBtn("dss",P,X2(0),294,W2,22,"Delete Sell Stop");  AddBtn("dsl",P,X2(1),294,W2,22,"Delete Sell Limit");
   AddBtn("dst",P,X2(0),320,W2,22,"Delete Stop");       AddBtn("dlm",P,X2(1),320,W2,22,"Delete Limit");
   AddBtn("dall",P,8,346,RX-8,22,"Delete All Pending");
   AddBtn("t_symall",P,X2(0),374,W2,22,"All symbols",R_TOG);
   AddBtn("t_idall",P,X2(1),374,W2,22,"All magics",R_TOG);
   AddNote("l9",P,10,406,"Close all if total P/L reaches");
   AddLbl("l9b",P,X4(1)+W4/2,422,"Currency",8,ANCHOR_UPPER,false,R_MUT); AddLbl("l9c",P,X4(2)+W4/2,422,"% Balance",8,ANCHOR_UPPER,false,R_MUT);
   AddLbl("l10",P,10,442,"Profit");
   AddEdt("e_cpv",P,X4(1),438,W4,22,"0.00"); AddEdt("e_cpp",P,X4(2),438,W4,22,"0.00");
   AddBtn("t_cpon",P,X4(3),438,W4,22,"On",R_TOG);
   AddLbl("l12",P,10,468,"Loss");
   AddEdt("e_clv",P,X4(1),464,W4,22,"0.00"); AddEdt("e_clp",P,X4(2),464,W4,22,"0.00");
   AddBtn("t_clon",P,X4(3),464,W4,22,"On",R_TOG);
  }

void BuildParts()
  {
   int P=2;
   AddBtn("t_tpp",P,X2(0),116,W2,22,"TP in parts",R_TOG);
   AddBtn("t_slp",P,X2(1),116,W2,22,"SL in parts",R_TOG);
   for(int c=0;c<2;c++)
     {
      string cs=IntegerToString(c);
      AddNote("pa"+cs,P,X2(c)+2,146,"Level");
      AddLbl("pb"+cs,P,X2(c)+28+26,146,"% vol",8,ANCHOR_UPPER,false,R_MUT);
      AddLbl("pc"+cs,P,X2(c)+84+27,146,"Points",8,ANCHOR_UPPER,false,R_MUT);
     }
   double dtp[5]={50,25,15,0,0};
   for(int i=0;i<5;i++)
     {
      int y=164+i*26; string k=IntegerToString(i+1);
      AddLbl("lt"+k,P,X2(0)+2,y+4,"TP"+k);
      AddEdt("e_tpp"+k,P,X2(0)+28,y,52,22,DoubleToString(dtp[i],0));
      AddEdt("e_tpd"+k,P,X2(0)+84,y,54,22,"0");
      AddLbl("ls"+k,P,X2(1)+2,y+4,"SL"+k);
      AddEdt("e_slp"+k,P,X2(1)+28,y,52,22,i==0?"50":"0");
      AddEdt("e_sld"+k,P,X2(1)+84,y,54,22,"0");
     }
   AddBtn("t_be1",P,X2(0),300,W2,22,"SL to BE after TP1",R_TOG);
   AddBtn("b_apply",P,X2(1),300,W2,22,"Apply to open");
   AddLbl("pu",P,10,334,"Distance unit");
   AddBtn("u_pt0",P,X4(2),330,W4,22,"Points",R_TAB); AddBtn("u_pt1",P,X4(3),330,W4,22,"R",R_TAB);
   AddNote("pn",P,10,360,"0 = auto (evenly spaced in TP/SL).");
   AddNote("pn2",P,10,375,"Toggle ON = plan for every new position.");
  }

void BuildTrail()
  {
   int P=3;
   AddBtn("t_trail",P,X4(0),116,W4,22,"Trail",R_TOG);
   AddCmb("tr_name",P,X4(1),116,RX-X4(1),22);
   AddLbl("tu",P,10,146,"Units");
   AddBtn("u_tr0",P,X4(2),142,W4,22,"Points",R_TAB); AddBtn("u_tr1",P,X4(3),142,W4,22,"R",R_TAB);
   for(int i=0;i<4;i++)
     {
      string k=IntegerToString(i+1);
      AddLbl("trl"+k,P,10,0,"-");
      AddEdt("e_p"+k,P,X2(1),0,W2,22,DoubleToString(g_trD[0][i],2));
     }
   AddCmb("c_p3",P,X2(1),0,W2,22);
   AddLbl("l13",P,10,0,"Indicator TF");
   AddCmb("b_trtf",P,X2(1),0,W2,22);
   AddNote("tn1",P,10,0,"Start = profit needed before trailing begins.");
   AddNote("tn2",P,10,0,"Uses symbol / magic filters of the Close tab.");
   AddNote("tn3",P,10,0,"R = the trade's own initial SL distance.");
  }

// show only the parameters the selected trailing type really uses
void RelayoutTrail()
  {
   int y=174+PGDY;
   for(int i=0;i<4;i++)
     {
      string k=IntegerToString(i+1), lb=g_trL[g_trT][i];
      bool show=(lb!=""), cmb=(g_trT==TR_MA && i==2);
      SetHid("trl"+k,!show); SetHid("e_p"+k,!show || cmb);
      if(i==2) SetHid("c_p3",!(show && cmb));
      if(show) { SetY("trl"+k,y+4); SetY("e_p"+k,y); if(i==2) SetY("c_p3",y); y+=26; }
     }
   bool tf=(g_trT!=TR_PIPS && g_trT!=TR_PARTIAL);
   SetHid("l13",!tf); SetHid("b_trtf",!tf);
   if(tf) { SetY("l13",y+4); SetY("b_trtf",y); y+=26; }
   y+=6;
   SetY("tn1",y); SetY("tn2",y+15); SetY("tn3",y+30);
  }

void BuildBE()
  {
   int P=4;
   AddBtn("t_be",P,X2(0),116,W2,22,"Breakeven+",R_TOG);
   AddBtn("u_be0",P,X4(2),116,W4,22,"Points",R_TAB); AddBtn("u_be1",P,X4(3),116,W4,22,"R",R_TAB);
   AddLbl("l14",P,10,148,"Trigger (pts)");      AddEdt("e_betrig",P,X2(1),144,W2,22,"150");
   AddLbl("l15",P,10,174,"Lock profit (pts)");  AddEdt("e_belock",P,X2(1),170,W2,22,"10");
   AddBtn("t_ltr",P,X2(0),204,W2,22,"Limit trailing",R_TOG);
   AddLbl("l16",P,10,236,"Min step (pts)");     AddEdt("e_lstep",P,X2(1),232,W2,22,"10");
   AddNote("tl",P,10,260,"Limit orders follow the price, never away from it.");
   AddBtn("t_vsl",P,8,284,RX-8,22,"Virtual SL/TP for new orders",R_TOG);
   AddBtn("b_hide",P,X2(0),310,W2,22,"Hide SL/TP (open)");
   AddBtn("b_unhide",P,X2(1),310,W2,22,"Show SL/TP (open)");
   AddNote("tv",P,10,338,"Virtual levels work only while the EA runs.");
  }

void BuildTime()
  {
   int P=5;
   AddLbl("l17",P,10,120,"Time");
   AddEdt("e_ttime",P,50,116,X4(3)-4-50,22,TimeToString(TimeCurrent()+300,TIME_DATE|TIME_MINUTES));
   AddBtn("b_tnow",P,X4(3),116,W4,22,"Now +5m");
   AddLbl("l18",P,10,146,"Action");
   AddCmb("b_tord",P,50,142,X4(3)-4-50,22);
   AddBtn("b_tadd",P,X4(3),142,W4,22,"Add");
   AddNote("l19",P,10,172,"Repeat");
   for(int d=0;d<7;d++) AddBtn("rp"+IntegerToString(d),P,50+d*34,168,31,22,g_dayN[d],R_TOG);
   for(int i=0;i<6;i++)
     {
      int y=200+i*26;
      AddLbl("tt"+IntegerToString(i),P,10,y+4,"",8);
      AddBtn("tx"+IntegerToString(i),P,RX-24,y,24,22,"X");
     }
  }

void BuildProp()
  {
   int P=PG_PROP, y=116;
   AddBtn("t_prop",P,X2(0),y,W2,22,"Prop rules",R_TOG);   AddCmb("c_prA",P,X2(1),y,W2,22);                      y+=30;
   AddLbl("q1",P,10,y+4,"Daily loss");        AddEdt("e_prDL",P,X4(2),y,W4,22,"5");   AddCmb("c_prDT",P,X4(3),y,W4,22); y+=26;
   AddLbl("q2",P,10,y+4,"Max loss");          AddEdt("e_prML",P,X4(2),y,W4,22,"10");  AddCmb("c_prMT",P,X4(3),y,W4,22); y+=26;
   AddLbl("q9",P,10,y+4,"Max open risk (% bal.)"); AddEdt("e_prOR",P,X4(3),y,W4,22,"2");                          y+=26;
   AddLbl("q10",P,10,y+4,"Min hold, profit (sec)"); AddEdt("e_prMH",P,X4(3),y,W4,22,"0");                         y+=26;
   AddLbl("q3",P,10,y+4,"Max loss mode");     AddCmb("c_prDD",P,X2(1),y,W2,22);                                     y+=26;
   AddLbl("q4",P,10,y+4,"Daily base");        AddCmb("c_prDB",P,X2(1),y,W2,22);                                     y+=26;
   AddLbl("q5",P,10,y+4,"Initial balance");   AddEdt("e_prIB",P,X2(1),y,W2,22,"0");                                y+=26;
   AddLbl("q6",P,10,y+4,"Profit target %");   AddEdt("e_prPT",P,X2(1),y,W2,22,"10");                               y+=26;
   AddLbl("q7",P,10,y+4,"Warn / act at %");   AddEdt("e_prW",P,X4(2),y,W4,22,"70");  AddEdt("e_prX",P,X4(3),y,W4,22,"90"); y+=26;
   AddLbl("q8",P,10,y+4,"Day start (srv h)"); AddEdt("e_prH",P,X4(3),y,W4,22,"0");                                 y+=30;
   for(int i=0;i<6;i++) { AddNote("pr"+IntegerToString(i<5?i:6),P,10,y,""); y+=15; }
   AddLbl("pr5",P,10,y+2,Tx("Prop rules OFF"),9,ANCHOR_LEFT_UPPER,true);
   AddBtn("b_prU",P,X4(3),y,W4,20,"Unlock"); SetHid("b_prU",true);                  // v2.6.5: shown only while trading is blocked
  }

void BuildSettings()
  {
   int P=PG_SET, D=26;                                    // v2.6.0: second row of page buttons (Guard, Stats)
   AddBtn("go2",P,X6(0),116,W6,22,"Parts");
   AddBtn("go5",P,X6(1),116,W6,22,"Time");
   AddBtn("go6",P,X6(2),116,W6,22,"Prop");
   AddBtn("go10",P,X6(3),116,W6,22,"Pilot");
   AddBtn("go8",P,X6(4),116,W6,22,"Info");
   AddBtn("go11",P,X6(5),116,W6,22,"Timer");
   AddBtn("go13",P,X6(0),142,W6,22,"Guard");
   AddBtn("go14",P,X6(1),142,W6,22,"Stats");
   AddLbl("l20",P,10,152+D,"Theme");          AddCmb("c_theme",P,X4(1),148+D,X4(3)-4-X4(1),22); AddBtn("go9",P,X4(3),148+D,W4,22,"Colors");
   AddLbl("l21",P,10,178+D,"Custom % base");  AddEdt("e_cust",P,X2(1),174+D,W2,22,DoubleToString(InpCustomBase,2));
   AddLbl("l22",P,10,204+D,"Slippage (pts)"); AddEdt("e_slip",P,X2(1),200+D,W2,22,IntegerToString(InpSlippage));
   AddLbl("l25",P,10,230+D,L("Help language","زبان توضیحات"));       AddCmb("c_lang",P,X2(1),226+D,W2,22);
   AddBtn("t_conf",P,X2(0),258+D,W2,22,"Confirm orders",R_TOG);
   AddBtn("t_snd",P,X2(1),258+D,W2,22,"Sound alerts",R_TOG);
   AddBtn("t_ashot",P,X2(0),284+D,W2,22,"Auto screenshot",R_TOG);
   AddBtn("t_hk",P,X2(1),284+D,W2,22,"Hotkeys",R_TOG);
   AddBtn("t_posvis",P,X2(0),310+D,W2,22,"Position visuals",R_TOG);
   AddBtn("t_news",P,X2(1),310+D,W2,22,"News alert",R_TOG);
   AddBtn("t_age",P,X2(0),336+D,W2,22,"Trade age timer",R_TOG);                       // v2.6.3
   AddLbl("l26",P,X2(1),340+D,"Red for (s)");      AddEdt("e_ageF",P,X4(3),336+D,W4,22,"60");
   AddLbl("l23",P,10,366+D,"News impact / min");  AddCmb("c_nwI",P,X4(2),362+D,W4,22); AddEdt("e_nwM",P,X4(3),362+D,W4,22,"30");
   AddLbl("l24",P,10,392+D,"News currencies");    AddCmb("c_nwC",P,X2(1),388+D,W2,22);
   AddNote("hk1",P,10,420+D,"Hotkeys = Ctrl+Shift + key (change in EA inputs):");
   AddNote("hk2",P,10,435+D,HkTxt());
   AddNote("site",P,10,458+D,TA_NAME+"  -  "+TA_SITE);
  }

// v2.6.0: Guard page (Setup > Guard)
void BuildGuard()
  {
   int P=PG_GRD, y=116;
   AddLbl("gl0",P,10,y,"Trade guards   (0 = off)",9,ANCHOR_LEFT_UPPER,true);                        y+=22;
   AddLbl("gl1",P,10,y+4,"Max spread (pts)");       AddEdt("e_gSpr",P,X4(3),y,W4,22,"0");           y+=26;
   AddLbl("gl2",P,10,y+4,"Max lot");                AddEdt("e_gLot",P,X4(3),y,W4,22,"0");           y+=26;
   AddLbl("gl3",P,10,y+4,"Max new trades / day");   AddEdt("e_gTrd",P,X4(3),y,W4,22,"0");           y+=26;
   AddLbl("gl4",P,10,y+4,"Pending expiry (min)");   AddEdt("e_gExp",P,X4(3),y,W4,22,"0");           y+=30;
   AddBtn("b_gAtr",P,X2(0),y,W2,22,"SL = ATR  x");  AddEdt("e_gAtrM",P,X4(2),y,W4,22,"1.5"); AddEdt("e_gAtrP",P,X4(3),y,W4,22,"14"); y+=30;
   AddBtn("t_ssl",P,X2(0),y,W2,22,"Smart SL (close)",R_TOG);
   AddBtn("t_avg",P,X2(1),y,W2,22,"Basket BE line",R_TOG);                                          y+=26;
   AddBtn("t_tgm",P,X2(0),y,W2,22,"Telegram",R_TOG);
   AddBtn("b_tgT",P,X2(1),y,W2,22,"Telegram test");                                                 y+=30;
   AddLbl("gl5",P,10,y,"Presets   (all settings of this panel)",9,ANCHOR_LEFT_UPPER,true);          y+=22;
   for(int k=1;k<=3;k++) AddBtn("b_ps"+IntegerToString(k),P,X3(k-1),y,W3,22,"Save "+IntegerToString(k));   y+=26;
   for(int k=1;k<=3;k++) AddBtn("b_pl"+IntegerToString(k),P,X3(k-1),y,W3,22,"Load "+IntegerToString(k));   y+=30;
   AddNote("gn1",P,10,y,L("Guards act on new orders sent from this panel.","محافظ‌ها روی سفارش‌های جدید همین پنل اثر دارند."));       y+=15;
   AddNote("gn2",P,10,y,L("Smart SL works on a hidden (virtual) SL only.","حالت Smart SL فقط روی SL مخفی کار می‌کند."));       y+=15;
   AddNote("gn3",P,10,y,L("Parts TP + Lines: drag a part level for that trade only.","سطح‌های Parts روی Lines: کشیدن فقط برای همان معامله."));
  }

// v2.6.0: Stats page (Setup > Stats)
void BuildStats()
  {
   int P=PG_STAT, y=116;
   AddLbl("gs0",P,10,y,L("Closed trades of this account","معاملات بسته‌شده این حساب"),9,ANCHOR_LEFT_UPPER,true);   y+=24;
   for(int i=1;i<=9;i++) { AddLbl("gs"+IntegerToString(i),P,10,y,"",8); y+=18; }
   AddBtn("b_gsR",P,X2(0),y+6,W2,22,"Refresh");
  }

void BuildInfo()
  {
   int P=PG_INFO;
   for(int i=0;i<15;i++) AddLbl("in"+IntegerToString(i),P,10,116+i*17,"",8);
   AddNote("in_site",P,10,116+15*17+8,TA_NAME+" "+TA_VER+"  -  "+TA_SITE);
   AddNote("in_mail",P,10,116+15*17+8+15,TA_MAIL);
  }

void BuildAP()
  {
   int P=PG_AP, y=116;
   AddLbl("ap0",P,10,y,"Emergency Auto Pilot",9,ANCHOR_LEFT_UPPER,true);                         y+=22;
   AddLbl("ap1",P,10,y+4,"Breakeven at (R)");         AddEdt("e_apBE",P,X4(3),y,W4,22,"1");    y+=26;
   AddLbl("ap2",P,10,y+4,"Trail start (R)");          AddEdt("e_apTS",P,X4(3),y,W4,22,"1.5");  y+=26;
   AddLbl("ap3",P,10,y+4,"Trail distance (R)");       AddEdt("e_apTD",P,X4(3),y,W4,22,"1");    y+=26;
   AddLbl("ap4",P,10,y+4,"Close % at 1R (0 = off)");  AddEdt("e_apPC",P,X4(3),y,W4,22,"50");   y+=26;
   AddLbl("ap5",P,10,y+4,"Lock profit: at / to (R)"); AddEdt("e_apLA",P,X4(2),y,W4,22,"2"); AddEdt("e_apLT",P,X4(3),y,W4,22,"1"); y+=26;
   AddLbl("ap6",P,10,y+4,"Max floating loss");         AddEdt("e_apML",P,X4(3),y,W4,22,"0");    y+=26;
   AddLbl("ap7",P,10,y+4,"Time (srv hh:mm)");          AddEdt("e_apTM",P,X4(2),y,W4,22,"");  AddCmb("c_apTA",P,X4(3),y,W4,22); y+=26;
   AddBtn("t_apFR",P,X2(0),y,W2,22,"Time: Fridays only",R_TOG);
   AddBtn("t_apPN",P,X2(1),y,W2,22,"Push to mobile",R_TOG);                                       y+=26;
   AddBtn("t_apDP",P,X2(0),y,W2,22,"Delete pendings",R_TOG);
   AddBtn("t_apSL",P,X2(1),y,W2,22,"Add SL if missing",R_TOG);                                    y+=30;
   AddNote("apn1",P,10,y,"R = initial SL distance of each trade. 0 = off.");                     y+=15;
   AddNote("apn2",P,10,y,"Push needs MetaQuotes ID in Tools > Options.");
  }

void BuildColors()
  {
   int P=PG_COL, nr=(NPC+1)/2;
   for(int i=0;i<NPC;i++)
     {
      int c=(i<nr)?0:1, r=(i<nr)?i:i-nr, y=116+r*22, x=X2(c); string k=IntegerToString(i);
      AddLbl("cn"+k+"l",P,x,y+3,g_pcN[i],8);
      AddSw("cs"+k,P,x+62,y+2,14,16);
      AddEdt("e_cl"+k,P,x+80,y,W2-80,20,"#000000");
     }
   AddBtn("b_cdark",P,X2(0),116+nr*22+4,W2,22,"Copy from Dark");
   AddBtn("b_clight",P,X2(1),116+nr*22+4,W2,22,"Copy from Light");
   AddNote("cnote",P,10,116+nr*22+32,"#RRGGBB or R,G,B. Editing selects Custom.");
   AddNote("cnote2",P,10,116+nr*22+47,L("Click a color square to open the color picker.","برای انتخابگر رنگ روی مربع رنگ کلیک کنید."));
  }

void BuildTimer()
  {
   int P=PG_TMR, y=116;
   AddLbl("ct0",P,10,y,"Candle timer",9,ANCHOR_LEFT_UPPER,true);                                   y+=22;
   AddBtn("t_ct1",P,X2(0),y,W2,22,"Timer 1: chart TF",R_TOG);
   AddBtn("t_ct2",P,X2(1),y,W2,22,"Timer 2",R_TOG);                                                 y+=30;
   AddLbl("ct1",P,10,y+4,"Timer 2 timeframe");  AddCmb("c_ctTF",P,X2(1),y,W2,22);                   y+=26;
   AddLbl("ct2",P,10,y+4,"Position");           AddCmb("c_ctPos",P,X2(1),y,W2,22);                  y+=26;
   AddLbl("ct3",P,10,y+4,"Font size 1 / 2");    AddEdt("e_ctf1",P,X4(2),y,W4,22,"10"); AddEdt("e_ctf2",P,X4(3),y,W4,22,"9"); y+=26;
   AddLbl("ct4",P,10,y+4,"Color 1");            AddSw("ctw1",P,X2(1)-20,y+3,14,16); AddEdt("e_ctc1",P,X2(1),y,W2,22,Hex(g_ctC1)); y+=26;
   AddLbl("ct5",P,10,y+4,"Color 2");            AddSw("ctw2",P,X2(1)-20,y+3,14,16); AddEdt("e_ctc2",P,X2(1),y,W2,22,Hex(g_ctC2)); y+=26;
   AddLbl("ct6",P,10,y+4,"Timer 2 angle (deg)"); AddEdt("e_cta2",P,X4(3),y,W4,22,"0");                y+=30;
   AddNote("ctn1",P,10,y,L("Timer 2 is drawn next to timer 1.","تایمر ۲ کنار تایمر ۱ نمایش داده می‌شود."));   y+=15;
   AddNote("ctn2",P,10,y,L("Timer colors are the same in every theme.","رنگ تایمرها در همه تم‌ها یکسان است."));   y+=15;
   AddNote("ctn3",P,10,y,L("Click a color square to open the color picker.","برای انتخابگر رنگ روی مربع رنگ کلیک کنید."));
  }

void RefreshTimerPage()
  {
   SetT("e_ctc1",Hex(g_ctC1)); SetT("e_ctc2",Hex(g_ctC2));
   ObjectSetInteger(0,"TA_ctw1",OBJPROP_BGCOLOR,g_ctC1); ObjectSetInteger(0,"TA_ctw2",OBJPROP_BGCOLOR,g_ctC2);
   Pal p=g_pal[g_th];
   ObjectSetInteger(0,"TA_ctw1",OBJPROP_COLOR,p.border); ObjectSetInteger(0,"TA_ctw2",OBJPROP_COLOR,p.border);
  }

//---------------------------------------------------------------- server time without the PC clock (v2.4.8)
// TimeTradeServer() is computed from the Windows clock: a PC clock a few seconds ahead made the candle timer
// reach 0 early and show "--:--" until the next candle opened. CtNow() = time of the last tick of this symbol
// (server, milliseconds) + time passed since it arrived (local monotonic counter, not the wall clock).
long  g_ctMsc=0;        // server time of the last tick seen (ms)
ulong g_ctLoc=0;        // GetTickCount64() when that tick was seen
void CtAnchor()
  {
   MqlTick t;
   if(SymbolInfoTick(_Symbol,t) && t.time_msc>0 && t.time_msc!=g_ctMsc) { g_ctMsc=t.time_msc; g_ctLoc=GetTickCount64(); }
  }
datetime CtNow()
  {
   CtAnchor();
   if(g_ctMsc<=0) return TimeCurrent();
   return (datetime)((g_ctMsc+(long)(GetTickCount64()-g_ctLoc))/1000);
  }

//---------------------------------------------------------------- candle timer
// seconds left until the current candle of tf closes (server time); -1 = unknown / market closed
int CtLeft(ENUM_TIMEFRAMES tf)
  {
   datetime op=iTime(_Symbol,tf,0); if(op<=0) return -1;
   datetime now=CtNow();
   datetime cl;
   if(tf==PERIOD_MN1)
     {
      MqlDateTime t; TimeToStruct(op,t); t.mon++; if(t.mon>12) { t.mon=1; t.year++; }
      t.day=1; t.hour=0; t.min=0; t.sec=0; cl=StructToTime(t);
     }
   else cl=op+PeriodSeconds(tf);
   long left=(long)(cl-now);
   if(left<0 && tf!=PERIOD_MN1)
     {
      // the candle has closed but the first tick of the next one has not arrived yet: count down the next candle.
      // Long after the close (no ticks: market closed / weekend) -> "--:--"
      long ps=PeriodSeconds(tf), lim=(ps<60)?ps:60;
      if(-left<=lim) left+=ps; else return -1;
     }
   return (left<0)?-1:(int)left;
  }

string CtFmt(int sec)
  {
   if(sec<0) return "--:--";
   int d=sec/86400, h=(sec%86400)/3600, m=(sec%3600)/60, x=sec%60;
   if(d>0) return StringFormat("%dd %02d:%02d:%02d",d,h,m,x);
   if(h>0) return StringFormat("%d:%02d:%02d",h,m,x);
   return StringFormat("%d:%02d",m,x);
  }

string TfName(ENUM_TIMEFRAMES tf) { string n=EnumToString(tf); StringReplace(n,"PERIOD_",""); return n; }

// one timer label; geometry/style are sent only when they change, the text only when it changes
void CtLabel(string nm,string &key,string &tx,string txt,color c,int fs,double ang,ENUM_BASE_CORNER cn,ENUM_ANCHOR_POINT an,int x,int y)
  {
   string k=StringFormat("%d|%d|%d|%d|%d|%d|%.1f",(int)c,fs,(int)cn,(int)an,x,y,ang);
   if(key=="")
     {
      ObjectCreate(0,nm,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false); ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nm,OBJPROP_BACK,false);       ObjectSetString(0,nm,OBJPROP_FONT,"Segoe UI Semibold");
      ObjectSetString(0,nm,OBJPROP_TOOLTIP,"\n");
      tx="";
     }
   if(k!=key)
     {
      ObjectSetInteger(0,nm,OBJPROP_CORNER,cn);   ObjectSetInteger(0,nm,OBJPROP_ANCHOR,an);
      ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,x); ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,y);
      ObjectSetInteger(0,nm,OBJPROP_COLOR,c);     ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(fs));
      ObjectSetDouble(0,nm,OBJPROP_ANGLE,ang);
      key=k;
     }
   if(txt!=tx) { ObjectSetString(0,nm,OBJPROP_TEXT,txt); tx=txt; }
  }

void CtDel(string nm,string &key,string &tx) { if(key=="") return; ObjectDelete(0,nm); key=""; tx=""; }

void UpdateCandleTimer()
  {
   bool on1=Tg("t_ct1"), on2=Tg("t_ct2");
   if(!on1) CtDel("TA_CT1",g_ctKey1,g_ctTx1);
   if(!on2) CtDel("TA_CT2",g_ctKey2,g_ctTx2);
   if(!on1 && !on2) return;
   int f1=(int)Ed("e_ctf1"), f2=(int)Ed("e_ctf2");
   if(f1<6) f1=6; if(f1>40) f1=40; if(f2<6) f2=6; if(f2>40) f2=40;
   double ang=Ed("e_cta2");
   ENUM_TIMEFRAMES tf2=g_ctTFs[(g_ctTF<0||g_ctTF>8)?4:g_ctTF];
   string t1=CtFmt(CtLeft((ENUM_TIMEFRAMES)_Period)), t2=TfName(tf2)+"  "+CtFmt(CtLeft(tf2));
   int line1=on1?SC((int)MathRound(f1*2.0)):0, line2=on2?SC((int)MathRound(f2*2.0)):0, m=SC(10), mt=SC(26);   // mt: below the chart's own top line / EA name
   // timer 2 turned by an angle is placed by its centre, using the size of its turned box (estimated for "TF  0:00:00", so it does not jump every second)
   bool rot=(on2 && MathAbs(ang)>0.01);
   double ar=ang*M_PI/180.0, tw=SC((int)MathRound((StringLen(TfName(tf2))+9)*f2*0.78)), th=SC((int)MathRound(f2*1.6));
   int bw=(int)MathRound(MathAbs(tw*MathCos(ar))+MathAbs(th*MathSin(ar))), bh=(int)MathRound(MathAbs(tw*MathSin(ar))+MathAbs(th*MathCos(ar)));
   if(rot) line2=bh+SC(4);
   ENUM_BASE_CORNER cn=CORNER_LEFT_UPPER; ENUM_ANCHOR_POINT an=ANCHOR_LEFT_UPPER, an2;
   int x=m, x2, y1=mt, y2=mt+line1;
   bool lower=(g_ctPos==3 || g_ctPos==4);
   if(g_ctPos==0)                                  // right of the current candle, at the bid price
     {
      int cx=0, cy=0;
      if(!ChartTimePriceToXY(0,0,iTime(_Symbol,_Period,0),SymbolInfoDouble(_Symbol,SYMBOL_BID),cx,cy)) return;
      an=ANCHOR_LEFT; x=cx+SC(14); y1=cy; y2=on1?cy+(line1+line2)/2:cy;
     }
   else if(g_ctPos==2) { cn=CORNER_RIGHT_UPPER; an=ANCHOR_RIGHT_UPPER; }
   else if(g_ctPos==3) { cn=CORNER_LEFT_LOWER;  an=ANCHOR_LEFT_LOWER;  y2=m; y1=m+line2; }
   else if(g_ctPos==4) { cn=CORNER_RIGHT_LOWER; an=ANCHOR_RIGHT_LOWER; y2=m; y1=m+line2; }
   an2=an; x2=x;
   if(rot)
     {
      an2=ANCHOR_CENTER; x2=x+bw/2;
      if(g_ctPos==0)  y2=on1?y1+line1/2+bh/2+SC(2):y1;
      else if(lower)  y2=m+bh/2;
      else            y2=mt+line1+bh/2;
     }
   if(on1) CtLabel("TA_CT1",g_ctKey1,g_ctTx1,t1,g_ctC1,f1,0,cn,an,x,y1);
   if(on2) CtLabel("TA_CT2",g_ctKey2,g_ctTx2,t2,g_ctC2,f2,ang,cn,an2,x2,y2);
  }

//---------------------------------------------------------------- commission estimate (history only)
// round-turn commission per lot: all commissions + fees of the last closed position of this symbol / its volume.
// Without a closed position, the last entry deal x 2. -1 = no history. Cached 5 minutes (reset on new deals).
double CommPerLot()
  {
   if(g_cmSym==_Symbol && g_cmT>0 && TimeLocal()-g_cmT<300) return g_cmPerLot;
   g_cmSym=_Symbol; g_cmT=TimeLocal(); g_cmPerLot=-1;
   datetime to=TimeCurrent()+86400, from=to-86400*180;
   if(!HistorySelect(from,to)) return -1;
   long pid=-1; double inC=0, inV=0;
   int n=HistoryDealsTotal();
   for(int i=n-1;i>=0;i--)
     {
      ulong d=HistoryDealGetTicket(i); if(d==0) continue;
      if(HistoryDealGetString(d,DEAL_SYMBOL)!=_Symbol) continue;
      long e=HistoryDealGetInteger(d,DEAL_ENTRY);
      if(e==DEAL_ENTRY_OUT || e==DEAL_ENTRY_OUT_BY) { pid=HistoryDealGetInteger(d,DEAL_POSITION_ID); break; }
      if(e==DEAL_ENTRY_IN && inV==0) { inC=HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_FEE); inV=HistoryDealGetDouble(d,DEAL_VOLUME); }
     }
   if(pid>0)
     {
      double c=0, v=0;
      for(int i=0;i<n;i++)
        {
         ulong d=HistoryDealGetTicket(i); if(d==0 || HistoryDealGetInteger(d,DEAL_POSITION_ID)!=pid) continue;
         c+=HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_FEE);
         if(HistoryDealGetInteger(d,DEAL_ENTRY)==DEAL_ENTRY_IN) v+=HistoryDealGetDouble(d,DEAL_VOLUME);
        }
      if(v>0) g_cmPerLot=MathAbs(c)/v;
     }
   else if(inV>0) g_cmPerLot=MathAbs(inC)/inV*2.0;
   return g_cmPerLot;
  }

//---------------------------------------------------------------- color picker
CCanvas g_pk; bool g_pkOk=false;

// color at a point of the picker image (layout pixels inside it)
color PkAt(double x,double y)
  {
   double v=MathMax(0.0,MathMin(1.0,y/(PK_H-1)));
   if(x>=PK_BOX+4) { int g=(int)MathRound(255*(1.0-v)); return (color)(g|(g<<8)|(g<<16)); }   // gray strip: white .. black
   double h=MathMax(0.0,MathMin(1.0,x/(PK_BOX-1)))*6.0;
   int k=(int)MathFloor(h); if(k>5) k=5; double f=h-k;
   double r=0,g=0,b=0;
   switch(k) { case 0: r=1; g=f; break; case 1: r=1-f; g=1; break; case 2: g=1; b=f; break;
               case 3: g=1-f; b=1; break; case 4: r=f; b=1; break; default: r=1; b=1-f; }
   if(v<0.5) { double t=v/0.5; r=1-(1-r)*t; g=1-(1-g)*t; b=1-(1-b)*t; }        // top: white .. pure hue
   else      { double t=(v-0.5)/0.5; r*=1-t; g*=1-t; b*=1-t; }                  // bottom: pure hue .. black
   return (color)((int)MathRound(r*255)|((int)MathRound(g*255)<<8)|((int)MathRound(b*255)<<16));
  }

void BuildPick()
  {
   int P=PG_PICK;
   AddLbl("pk0",P,10,116,"Pick a color",9,ANCHOR_LEFT_UPPER,true);
   int i=Reg("PK",P,PK_X,PK_Y,PK_W,PK_H,R_SW);
   if(g_pkOk) { g_pk.Destroy(); g_pkOk=false; }
   int W=SC(PK_W), H=SC(PK_H);
   if(g_pk.CreateBitmapLabel(0,0,"TA_PK",SC(g_px+g_ox[i]),SC(g_py+g_oy[i]),W,H,COLOR_FORMAT_ARGB_NORMALIZE))
     {
      g_pkOk=true;
      ObjectSetInteger(0,"TA_PK",OBJPROP_SELECTABLE,false); ObjectSetInteger(0,"TA_PK",OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,"TA_PK",OBJPROP_ZORDER,9);        ObjectSetString(0,"TA_PK",OBJPROP_TOOLTIP,TipFor("PK"));
      g_pk.Erase(0);
      for(int py=0;py<H;py++)
         for(int px=0;px<W;px++)
           {
            double lx=px*(double)PK_W/W, ly=py*(double)PK_H/H;
            if(lx>=PK_BOX && lx<PK_BOX+4) continue;            // gap stays transparent
            g_pk.PixelSet(px,py,ColorToARGB(PkAt(lx,ly),255));
           }
      g_pk.Update(false);
     }
   int y=PK_Y+PK_H+8;
   AddLbl("pk1",P,10,y+3,"Old",8);  AddSw("pkO",P,36,y+2,30,16);
   AddLbl("pk2",P,76,y+3,"New",8);  AddSw("pkN",P,104,y+2,30,16);
   AddEdt("e_pkh",P,X2(1),y,W2,20,"#000000");                                   y+=28;
   AddBtn("b_pkok",P,X3(0),y,W3,22,"OK");
   AddBtn("b_pkdef",P,X3(1),y,W3,22,"Default");
   AddBtn("b_pkno",P,X3(2),y,W3,22,"Cancel");                                    y+=30;
   AddNote("pkn1",P,10,y,L("Click the colors, then OK. You can also type #RRGGBB.","روی رنگ‌ها کلیک کنید و بعد OK. تایپ #RRGGBB هم ممکن است."));
  }

void PkShow()
  {
   Pal p=g_pal[g_th];
   ObjectSetInteger(0,"TA_pkO",OBJPROP_BGCOLOR,g_pkOld); ObjectSetInteger(0,"TA_pkO",OBJPROP_COLOR,p.border);
   ObjectSetInteger(0,"TA_pkN",OBJPROP_BGCOLOR,g_pkNew); ObjectSetInteger(0,"TA_pkN",OBJPROP_COLOR,p.border);
   SetT("e_pkh",Hex(g_pkNew));
   ChartRedraw();
  }

// kind: 0 = Colors page entry idx, 1/2 = candle timer 1/2, 3 = tool color of trade/order tk
void OpenPick(int kind,int idx,ulong tk,color cur)
  {
   if(g_page!=PG_PICK) g_pkBack=g_page;
   g_pkKind=kind; g_pkIdx=idx; g_pkTk=tk; g_pkOld=cur; g_pkNew=cur;
   string t="";
   if(kind==0) t=g_pcN[(idx>=0 && idx<NPC)?idx:0];
   else if(kind==1) t="Timer 1"; else if(kind==2) t="Timer 2";
   else t="#"+(string)tk;
   SetT("pk0","Color: "+t);
   g_min=false; g_page=PG_PICK; ShowPage(); PkShow();
  }

void ClosePick()
  {
   g_pkKind=-1; g_page=g_pkBack; ShowPage(); RefreshColorPage(); UpdateLive();
  }

// def = true: back to the default (theme / built-in / automatic)
void PickApply(bool def)
  {
   color c=g_pkNew;
   if(g_pkKind==0)
     {
      if(def) c=PalGet(g_pal[0],g_pkIdx);                        // default = the Dark theme's color
      if(g_th!=3) { g_pal[3]=g_pal[g_th]; g_th=3; }
      PalSet(g_pal[3],g_pkIdx,c); SaveCustomPal(); ApplyTheme(); SaveState();
     }
   else if(g_pkKind==1 || g_pkKind==2)
     {
      if(def) c=(g_pkKind==1)?C'158,158,158':C'230,162,60';
      if(g_pkKind==1) g_ctC1=c; else g_ctC2=c;
      SaveState(); RefreshTimerPage(); UpdateCandleTimer();
     }
   else if(g_pkKind==3)
     {
      string k="TA_CL_"+(string)g_pkTk;
      if(def) GlobalVariableDel(k); else GlobalVariableSet(k,100.0+(int)c);
      g_mfill=true; UpdateLines();
     }
   ClosePick();
  }

// fill the Colors page with the colors of the active theme
void RefreshColorPage()
  {
   Pal p=g_pal[g_th];
   for(int i=0;i<NPC;i++)
     {
      string k=IntegerToString(i); color c=PalGet(p,i);
      SetT("e_cl"+k,Hex(c));
      ObjectSetInteger(0,"TA_cs"+k,OBJPROP_BGCOLOR,c);
      ObjectSetInteger(0,"TA_cs"+k,OBJPROP_COLOR,p.border);
     }
   RefreshTimerPage();
  }


//+------------------------------------------------------------------+
//| Part 2 : symbol helpers, risk, orders, closing, lines, live UI   |
//+------------------------------------------------------------------+
CTrade g_trade;

//---------------------------------------------------------------- v2.6.5 account / connection state
// Right after the terminal starts (or another login) the EA already runs while the account is not loaded yet: balance and
// equity are 0 and the position / order lists are empty. Without a check, that looked like "every trade is closed"
// (hidden SL/TP, part plans and OCO links were deleted) and like a 100 % loss (prop limit reached).
// g_acctUp = account data can be trusted (prop, caps, virtual pendings, auto pilot time);
// g_ready  = connected for 5 s without a break: missing trades are really gone (clean-ups).
bool  g_acctUp=false, g_ready=false, g_upOnce=false;
ulong g_upT=0; long g_upAcc=0;
void ConnCheck()
  {
   long acc=AccountInfoInteger(ACCOUNT_LOGIN);
   bool up=(TerminalInfoInteger(TERMINAL_CONNECTED)!=0 && acc>0 && AccountInfoDouble(ACCOUNT_EQUITY)!=0);
   if(acc!=g_upAcc) { g_upAcc=acc; g_upOnce=false; g_upT=0; }
   if(!up) { g_upT=0; g_acctUp=false; g_ready=false; return; }
   if(acc!=g_dataAcc) DataAccount(acc);                 // the files of this account were not loaded yet
   if(g_upT==0) g_upT=GetTickCount64();
   g_ready=(GetTickCount64()-g_upT>=5000 || MQLInfoInteger(MQL_TESTER)!=0);   // Strategy Tester: always loaded, and its time runs faster than this counter
   if(g_ready) g_upOnce=true;
   g_acctUp=g_upOnce;                                   // a short break later: trusted again at once
  }

// true when the item k (a ticket that can no longer be found) has been missing for 5 s: while a pending order is being
// filled it is for a moment neither an order nor a position
string g_goK[]; ulong g_goT[];
bool GoneFor(string k)
  {
   int n=ArraySize(g_goK);
   for(int i=0;i<n;i++) if(g_goK[i]==k) return GetTickCount64()-g_goT[i]>=5000;
   ArrayResize(g_goK,n+1); ArrayResize(g_goT,n+1); g_goK[n]=k; g_goT[n]=GetTickCount64();
   return false;
  }
void GoneClear(string k)
  {
   int n=ArraySize(g_goK);
   for(int i=0;i<n;i++)
      if(g_goK[i]==k) { g_goK[i]=g_goK[n-1]; g_goT[i]=g_goT[n-1]; ArrayResize(g_goK,n-1); ArrayResize(g_goT,n-1); return; }
  }
bool   g_mdown=false;
double g_epx=0;            // pending entry price used by the entry line

double PtOf(string s) { return SymbolInfoDouble(s,SYMBOL_POINT); }
int    DgOf(string s) { return (int)SymbolInfoInteger(s,SYMBOL_DIGITS); }
string Cur()          { return AccountInfoString(ACCOUNT_CURRENCY); }

// v2.6.5: price on the symbol's tick grid (index CFDs / futures: tick size can be bigger than the point; such a price was refused)
double NormPx(string s,double p)
  {
   double ts=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE);
   if(ts>0) p=MathRound(p/ts)*ts;
   return NormalizeDouble(p,DgOf(s));
  }

int LotDg(double step)
  {
   int d=0; double st=step;
   while(d<8 && MathAbs(st-MathRound(st))>1e-9) { st*=10.0; d++; }
   return d;
  }

double NormLot(string s,double lot)
  {
   double st=SymbolInfoDouble(s,SYMBOL_VOLUME_STEP), mn=SymbolInfoDouble(s,SYMBOL_VOLUME_MIN), mx=SymbolInfoDouble(s,SYMBOL_VOLUME_MAX);
   if(st<=0) st=0.01;
   lot=MathFloor(lot/st+1e-9)*st;
   if(lot<mn) lot=mn;
   if(lot>mx) lot=mx;
   return NormalizeDouble(lot,LotDg(st));
  }

// v2.6.5: volume of a partial close that leaves the trade open: at least the minimum lot closed AND the minimum lot left.
// 0 = not possible. Before, 50 % of a minimum-lot trade closed the whole trade without a word.
double PartVol(string s,double cur,double want)
  {
   double mn=SymbolInfoDouble(s,SYMBOL_VOLUME_MIN), v=NormLot(s,want);
   if(v>cur-mn+1e-9) { if(cur-mn<mn-1e-9) return 0; v=NormLot(s,cur-mn); }
   return v;
  }

// symbol kept in a 16-character field of the files: a longer name is found again by its first 15 characters
string SymOf(const uchar &a[])
  {
   string t=CharArrayToString(a,0,15);
   if(StringLen(t)<15 || StringSubstr(_Symbol,0,15)==t) return StringLen(t)<15?t:_Symbol;
   for(int i=SymbolsTotal(true)-1;i>=0;i--) { string n=SymbolName(i,true); if(StringSubstr(n,0,15)==t) return n; }
   return t;
  }

//---------------------------------------------------------------- risk
double PeriodStartBalance(ENUM_TIMEFRAMES tf)
  {
   datetime st=iTime(_Symbol,tf,0);
   double bal=AccountInfoDouble(ACCOUNT_BALANCE);
   if(st<=0 || !HistorySelect(st,TimeCurrent()+86400)) return bal;
   double sum=0;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      sum+=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION)+HistoryDealGetDouble(tk,DEAL_FEE);
     }
   return bal-sum;
  }

double RiskMoney()
  {
   double v=Ed("e_risk");
   switch(g_rm)
     {
      case RM_CURRENCY:   return v;
      case RM_BALANCE:    return AccountInfoDouble(ACCOUNT_BALANCE)*v/100.0;
      case RM_EQUITY:     return AccountInfoDouble(ACCOUNT_EQUITY)*v/100.0;
      case RM_FREEMARGIN: return AccountInfoDouble(ACCOUNT_MARGIN_FREE)*v/100.0;
      case RM_CUSTOM:     return Ed("e_cust")*v/100.0;
      case RM_AB_DAY:     return PeriodStartBalance(PERIOD_D1)*v/100.0;
      case RM_AB_WEEK:    return PeriodStartBalance(PERIOD_W1)*v/100.0;
      case RM_AB_MONTH:   return PeriodStartBalance(PERIOD_MN1)*v/100.0;
     }
   return v;
  }

double LossPerLot(string s,bool buy,double slPts)
  {
   double pt=PtOf(s), price=buy?SymbolInfoDouble(s,SYMBOL_ASK):SymbolInfoDouble(s,SYMBOL_BID);
   double p2=buy?price-slPts*pt:price+slPts*pt, prof=0;
   if(OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,1.0,price,p2,prof)) return MathAbs(prof);
   double tv=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_VALUE_LOSS); if(tv<=0) tv=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_VALUE);
   double ts=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE); if(ts<=0) return 0;
   return slPts*pt/ts*tv;
  }

// v2.6.0: the risk gives a volume below the broker's minimum. The minimum lot was used silently and risked more
// than asked (e.g. risk 5, SL 2000 pts: 0.0025 lot -> 0.01 lot = risk 20). Now the order is not sent.
bool LotBelowMin(string s,bool buy,double slPts)
  {
   double loss=LossPerLot(s,buy,slPts), mn=SymbolInfoDouble(s,SYMBOL_VOLUME_MIN);
   if(slPts<=0 || loss<=0 || mn<=0) return false;
   double raw=RiskMoney()/loss;
   if(raw>=mn-1e-9) return false;
   ShowMsg(StringFormat(L("Lot below the minimum - not sent (risk gives %.4f, minimum %.2f would risk %.2f %s)",
                          "لات کمتر از حداقل - ثبت نشد (ریسک شما %.4f لات می‌شود؛ حداقل %.2f یعنی ریسک %.2f %s)"),raw,mn,loss*mn,Cur()),true);
   return true;
  }

double CalcLot(string s,bool buy,double slPts)
  {
   if(slPts<=0) return NormLot(s,Ed("e_lot"));
   double loss=LossPerLot(s,buy,slPts);
   if(loss<=0) return NormLot(s,Ed("e_lot"));
   return NormLot(s,RiskMoney()/loss);
  }

//---------------------------------------------------------------- virtual stops / pendings storage
int FindVS(ulong t) { for(int i=0;i<ArraySize(g_vs);i++) if(g_vs[i].ticket==t) return i; return -1; }
void AddVS(ulong t,double sl,double tp)
  {
   if(t==0 || (sl<=0 && tp<=0)) return;
   int i=FindVS(t);
   if(i<0) { i=ArraySize(g_vs); ArrayResize(g_vs,i+1); }
   g_vs[i].ticket=t; g_vs[i].sl=sl; g_vs[i].tp=tp;
  }
void DelVSat(int i)
  {
   int n=ArraySize(g_vs); if(i<0||i>=n) return;
   for(int k=i;k<n-1;k++) g_vs[k]=g_vs[k+1];
   ArrayResize(g_vs,n-1);
  }
void DelVPat(int i)
  {
   int n=ArraySize(g_vp); if(i<0||i>=n) return;
   ObjectDelete(0,"TA_VP_"+IntegerToString(g_vp[i].id));
   for(int k=i;k<n-1;k++) g_vp[k]=g_vp[k+1];
   ArrayResize(g_vp,n-1);
  }

ulong ResultPosId(string s)
  {
   // v2.6.5: on a netting account the position keeps the ticket of its first order
   if(AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING && PositionSelect(s)) return (ulong)PositionGetInteger(POSITION_TICKET);
   ulong d=g_trade.ResultDeal();
   if(d>0 && HistoryDealSelect(d)) return (ulong)HistoryDealGetInteger(d,DEAL_POSITION_ID);
   return g_trade.ResultOrder();
  }

// v2.6.5: "Confirm orders" = click the same button again. The old dialog stopped the EA (hidden SL, trailing...) until it was
// answered, and the order then went out with the SL of the old price.
string g_cfK=""; ulong g_cfT=0; bool g_noAsk=false;
bool ConfirmOrder(string key,string t)
  {
   if(!Tg("t_conf") || g_noAsk) return true;
   ulong now=GetTickCount64();
   if(key==g_cfK && now-g_cfT<400) return false;                    // a double click is not a confirmation
   if(key==g_cfK && now-g_cfT<=8000) { g_cfK=""; return true; }
   g_cfK=key; g_cfT=now;
   ShowMsg(L("CONFIRM: ","تأیید: ")+t+L(" - press again within 8 s"," - تا ۸ ثانیه دوباره بزنید"),true);
   return false;
  }

void Shot()
  {
   string fn="AysaTrade_"+_Symbol+"_"+TimeToString(TimeLocal(),TIME_DATE|TIME_SECONDS)+".png";
   StringReplace(fn,":","-"); StringReplace(fn," ","_");
   if(ChartScreenShot(0,fn,1280,720,ALIGN_RIGHT)) ShowMsg("Screenshot saved: MQL5\\Files\\"+fn);
   else ShowMsg("Screenshot failed");
  }

//---------------------------------------------------------------- item locks (protect against automatic changes, never against the mouse)
bool LkS(ulong tk) { return GlobalVariableCheck("TA_LS_"+(string)tk); }
bool LkT(ulong tk) { return GlobalVariableCheck("TA_LT_"+(string)tk); }
bool LkE(ulong tk) { return GlobalVariableCheck("TA_LE_"+(string)tk); }

//---------------------------------------------------------------- breakeven costs (commission both ways + negative swap) in points
// call with the position selected
double BeCostPts(ulong tk)
  {
   if(!Tg("t_becost")) return 0;
   string s=PositionGetString(POSITION_SYMBOL);
   double vol=PositionGetDouble(POSITION_VOLUME), swap=PositionGetDouble(POSITION_SWAP);
   double comm=0, inVol=0;
   if(HistorySelectByPosition(tk))
      for(int i=0;i<HistoryDealsTotal();i++)
        {
         ulong d=HistoryDealGetTicket(i); if(d==0) continue;
         if(HistoryDealGetInteger(d,DEAL_ENTRY)!=DEAL_ENTRY_IN) continue;
         comm+=HistoryDealGetDouble(d,DEAL_COMMISSION)+HistoryDealGetDouble(d,DEAL_FEE);
         inVol+=HistoryDealGetDouble(d,DEAL_VOLUME);
        }
   PositionSelectByTicket(tk);
   double share=(inVol>0)?vol/inVol:1.0;
   double cost=MathAbs(comm)*share*2.0+(swap<0?-swap:0);
   if(cost<=0 || vol<=0) return 0;
   double pt=PtOf(s), tv=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_VALUE), ts=SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE);
   if(tv<=0 || ts<=0 || pt<=0) return 0;
   return MathCeil(cost/(vol*tv*pt/ts));
  }

// breakeven price of the selected position (+ lock points + costs)
double BePrice(ulong tk,double lockPts)
  {
   string s=PositionGetString(POSITION_SYMBOL); double pt=PtOf(s);
   bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
   double op=PositionGetDouble(POSITION_PRICE_OPEN), add=(lockPts+BeCostPts(tk))*pt;
   return NormPx(s,buy?op+add:op-add);
  }

//---------------------------------------------------------------- prop firm guard
int    g_prState=0;            // 0 ok, 1 warning, 2 limit reached
bool   g_prBlocked=false;
string g_prWhy="";

datetime PropDayStart()
  {
   int h=(int)Ed("e_prH"); if(h<0 || h>23) h=0;
   datetime now=CtNow();                   // server time, independent of the PC clock
   MqlDateTime d; TimeToStruct(now,d);
   datetime st=now-(d.hour*3600+d.min*60+d.sec)+h*3600;
   if(st>now) st-=86400;
   return st;
  }

double BalanceAt(datetime st)
  {
   double bal=AccountInfoDouble(ACCOUNT_BALANCE);
   if(!HistorySelect(st,TimeCurrent()+86400)) return bal;
   double sum=0;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      if((datetime)HistoryDealGetInteger(tk,DEAL_TIME)<st) continue;
      // v2.6.5: a deposit / withdrawal is not a trading result. On the day of a deposit (every new account) the day base was
      // the balance before it, about 0, so the daily loss limit did nothing that day
      long ty=HistoryDealGetInteger(tk,DEAL_TYPE); if(ty==DEAL_TYPE_BALANCE || ty==DEAL_TYPE_CREDIT) continue;
      sum+=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION)+HistoryDealGetDouble(tk,DEAL_FEE);
     }
   return bal-sum;
  }

// equity if every open position hits its SL (positions without SL make it unknown)
double EquityAtSL(bool &noSL)
  {
   noSL=false; double v=AccountInfoDouble(ACCOUNT_BALANCE);
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL); double sl=PositionGetDouble(POSITION_SL);
      int vi=FindVS(tk); if(vi>=0 && g_vs[vi].sl>0) sl=g_vs[vi].sl;
      v+=PositionGetDouble(POSITION_SWAP);
      if(sl<=0) { noSL=true; v+=PositionGetDouble(POSITION_PROFIT); continue; }
      double pr=0; bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      if(OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,PositionGetDouble(POSITION_VOLUME),PositionGetDouble(POSITION_PRICE_OPEN),sl,pr)) v+=pr;
     }
   return v;
  }

void CloseEverything()
  {
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      g_trade.SetTypeFillingBySymbol(PositionGetString(POSITION_SYMBOL)); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
      g_trade.PositionClose(tk);
     }
   for(int j=OrdersTotal()-1;j>=0;j--) { ulong t=OrderGetTicket(j); if(t>0) g_trade.OrderDelete(t); }
   for(int k=ArraySize(g_vp)-1;k>=0;k--) DelVPat(k);
  }

double g_prv[10];   // 0 dayBase 1 dailyLimit 2 dailyFloor 3 maxFloor 4 maxLimit 5 used% 6 eqAtSL 7 target 8 initBal 9 noSL

// v2.6.0: the prop state (day, day base, block, equity peak, initial balance) is kept per trading account.
// Before, one copy served the whole terminal: after a login to another account the old account's initial balance
// and block were applied to it, and with "Close all + block" its positions could be closed.
string PrK(string k) { return k+"_"+(string)AccountInfoInteger(ACCOUNT_LOGIN); }
// v2.6.5: deposits / withdrawals. The day base moves with them (a withdrawal looked like a loss and closed everything).
// A withdrawal of capital (more than the profit above the initial balance) also lowers the initial balance and the peak.
ulong g_prBalT=0;
void PropOps(double &ib,double bal)
  {
   static double lb=-1; static long la=0; static ulong scan=0; long acc=AccountInfoInteger(ACCOUNT_LOGIN); ulong now=GetTickCount64();
   if(bal!=lb || acc!=la) { if(lb>=0 && acc==la) g_prBalT=now; lb=bal; la=acc; scan=0; }
   else if(now-g_prBalT>3000 && scan>0) return;
   if(scan>0 && now-scan<250) return;
   scan=now;
   if(!HistorySelect(TimeCurrent()-30*86400,TimeCurrent()+86400)) return;
   double last=GetG(PrK("prOpK"),-1), mx=MathMax(0,last), sum=0;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong d=HistoryDealGetTicket(i); if(d==0 || HistoryDealGetInteger(d,DEAL_TYPE)!=DEAL_TYPE_BALANCE) continue;
      if((double)d>last) sum+=HistoryDealGetDouble(d,DEAL_PROFIT);
      if((double)d>mx) mx=(double)d;
     }
   if(mx!=last) PutG(PrK("prOpK"),mx);
   if(last<0 || sum==0) return;                          // first run: what is already there is part of the balance
   PutG(PrK("prDayBase"),GetG(PrK("prDayBase"),bal-sum)+sum);
   double cap=(sum<0)?MathMax(0,-sum-MathMax(0,bal-sum-ib)):0;
   if(cap>0)
     {
      ib-=cap; PutG(PrK("prIB"),ib); PutG(PrK("prPeak"),GetG(PrK("prPeak"),ib+cap)-cap);
      CfgSync(); SetT("e_prIB",DoubleToString(ib,2)); CfgBump();
     }
   ShowMsg((sum<0?L("Prop: withdrawal ","پراپ: برداشت "):L("Prop: deposit ","پراپ: واریز "))+DoubleToString(MathAbs(sum),2)+L(" - the day base was adjusted"," - مبنای روز اصلاح شد"));
  }

// v2.6.5: only the main panel records the prop state, warns and closes; the other panels show it and block their own orders
// (every panel did everything: double alerts and closes, and panels could disagree about the trading day)
void ManageProp()
  {
   if(Find("TA_t_prop")<0) return;
   if(!Tg("t_prop")) { g_prState=0; g_prBlocked=false; return; }
   if(!g_acctUp) { g_prBlocked=(GetG(PrK("prBlk"),0)!=0); return; }   // v2.6.5: no account data yet (equity 0 is not a loss); a saved block stays
   bool act=g_master;
   double bal=AccountInfoDouble(ACCOUNT_BALANCE), eq=AccountInfoDouble(ACCOUNT_EQUITY);
   // state saved by v2.5.x or older (one copy for the terminal) is given once to the account logged in now
   if(act && !GlobalVariableCheck(K("prMig")))
     {
      PutG("prMig",1);
      string o[4]={"prDay","prDayBase","prBlk","prPeak"}; bool leg=false;
      for(int q=0;q<4;q++) if(GlobalVariableCheck(K(o[q]))) { leg=true; PutG(PrK(o[q]),GlobalVariableGet(K(o[q]))); GlobalVariableDel(K(o[q])); }
      if(leg && Ed("e_prIB")>0 && !GlobalVariableCheck(K(PrK("prIB")))) PutG(PrK("prIB"),Ed("e_prIB"));
     }
   // first pass, or another account was logged in: the Initial balance box shows the value of THIS account
   static long lastAcc=0; long acc=AccountInfoInteger(ACCOUNT_LOGIN);
   if(acc!=lastAcc) { lastAcc=acc; double v0=GetG(PrK("prIB"),0); SetT("e_prIB",Fmt(v0)); PutG("e_prIB",v0); g_prState=0; }
   if(!act) { double v1=GetG(PrK("prIB"),0); if(v1>0 && MathAbs(v1-Ed("e_prIB"))>0.005) SetT("e_prIB",Fmt(v1)); }
   // initial balance
   double ib=Ed("e_prIB");
   if(ib<=0) { ib=bal; if(act) { SetT("e_prIB",DoubleToString(ib,2)); PutG("e_prIB",ib); } }
   if(act) { PutG(PrK("prIB"),ib); PropOps(ib,bal); }
   // trading day and its base
   datetime st=PropDayStart();
   if(act && (datetime)GetG(PrK("prDay"),0)!=st)
     {
      double b0=BalanceAt(st);
      if(g_prDB==1) b0=MathMax(b0,eq);
      PutG(PrK("prDay"),(double)st); PutG(PrK("prDayBase"),b0);
      if(GetG(PrK("prBlk"),0)>0) PutG(PrK("prBlk"),0);     // daily block ends with the day
      g_prState=0;
     }
   if(act && GetG(PrK("prUnl"),0)>0) { PutG(PrK("prUnl"),0); PutG(PrK("prBlk"),0); g_prState=0; }   // Unlock button: the limits are judged again below
   double base=GetG(PrK("prDayBase"),bal);
   double peak=MathMax(GetG(PrK("prPeak"),ib),MathMax(eq,bal)); if(act) PutG(PrK("prPeak"),peak);
   double dv=Ed("e_prDL"), mv=Ed("e_prML");
   double dLim=(g_prDT==0)?base*dv/100.0:dv, mLim=(g_prMT==0)?ib*mv/100.0:mv;
   double dFloor=base-dLim, mFloor=(g_prDD==0)?ib-mLim:MathMin(peak-mLim,ib);
   double dPct=(dLim>0)?(base-eq)/dLim*100.0:0, mPct=(mLim>0)?((mFloor+mLim)-eq)/mLim*100.0:0;
   double used=MathMax(0,MathMax(dPct,mPct));
   bool noSL; double eqSL=EquityAtSL(noSL);
   g_prv[0]=base; g_prv[1]=dLim; g_prv[2]=dFloor; g_prv[3]=mFloor; g_prv[4]=mLim; g_prv[5]=used; g_prv[6]=eqSL;
   g_prv[7]=ib*(1.0+Ed("e_prPT")/100.0); g_prv[8]=ib; g_prv[9]=noSL?1:0;
   double wP=Ed("e_prW"), xP=Ed("e_prX"); if(wP<=0) wP=70; if(xP<=0) xP=90;
   double blk=GetG(PrK("prBlk"),0);
   g_prBlocked=(blk==-1 || (blk>0 && blk==GetG(PrK("prDay"),0)));
   int ns=0; string why="";
   if(used>=xP)      { ns=2; why=(dPct>=mPct)?"Daily loss limit":"Max loss limit"; }
   else if(used>=wP) { ns=1; why=(dPct>=mPct)?"Daily loss warning":"Max loss warning"; }
   else if(eqSL<MathMax(dFloor,mFloor)) { ns=1; why="If all SLs hit, the limit is broken"; }
   if(!act) { g_prState=ns; g_prWhy=why; return; }
   // the balance has just changed: wait until its deal is in the history (a withdrawal must not be taken for a loss)
   if(ns==2 && g_prState!=2 && g_prBalT>0 && GetTickCount64()-g_prBalT<2500 && !MQLInfoInteger(MQL_TESTER)) return;
   if(ns!=g_prState)
     {
      if(ns==2)
        {
         if(g_prA==0)
           {
            AutoReset(2); AutoSent(2); CloseEverything();
            PutG(PrK("prBlk"),(mPct>dPct)?-1:(double)st);
            g_prBlocked=true;
            Notify("PROP: "+why+" reached ("+DoubleToString(used,0)+"%) - all trades closed, trading blocked");
           }
         else Notify("PROP: "+why+" reached ("+DoubleToString(used,0)+"% of the limit)");
        }
      else if(ns==1) Notify("PROP warning: "+why+" ("+DoubleToString(used,0)+"% of the limit used)");
      g_prState=ns; g_prWhy=why;
     }
   double orl=OpenRiskLimit();
   if(orl>0)
     {
      static bool orWarn=false; bool ns2; double orm=OpenRiskMoney(ns2);
      bool over=(orm>orl+0.005) || ns2;
      if(over && !orWarn) Notify(ns2?"PROP: a trade without SL - open risk is unlimited!":"PROP: open risk "+DoubleToString(orm,2)+" is above the "+DoubleToString(Ed("e_prOR"),1)+"% limit!");
      orWarn=over;
     }
   // blocked: nothing may stay open. v2.6.5: a refused close is sent again after 3 s (60 s after 10 attempts), not on every tick
   if(g_prBlocked && g_prA==0)
     {
      if(PositionsTotal()+OrdersTotal()==0) AutoReset(2);
      else if(AutoDue(2)) { AutoSent(2); CloseEverything(); }
     }
  }

// Unlock button of the Prop page: second click within 8 s. If a limit is still used up, the main panel blocks again at once.
void PropUnlock()
  {
   static ulong t=0; ulong now=GetTickCount64();
   if(!g_prBlocked) return;
   if(t==0 || now-t>8000 || now-t<400) { t=now; ShowMsg(L("Unlock trading? Press Unlock again within 8 s","قفل معامله باز شود؟ تا ۸ ثانیه دوباره Unlock را بزنید"),true); return; }
   t=0; PutG(PrK("prUnl"),1); ManageProp(); UpdateLive();
   ShowMsg(g_prBlocked && g_master?L("Still blocked: the loss limit is still used up","هنوز قفل است: حد ضرر همچنان پر است"):L("Prop: unlock requested","پراپ: درخواست باز شدن قفل ثبت شد"));
  }

// money lost if every SL of open positions and pending orders is hit; noSL = something has no SL
double OpenRiskMoney(bool &noSL)
  {
   noSL=false; double r=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL); double sl=PositionGetDouble(POSITION_SL);
      int vi=FindVS(tk); if(vi>=0 && g_vs[vi].sl>0) sl=g_vs[vi].sl;
      if(sl<=0) { noSL=true; continue; }
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY); double pr=0;
      if(OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,PositionGetDouble(POSITION_VOLUME),PositionGetDouble(POSITION_PRICE_OPEN),sl,pr) && pr<0) r-=pr;
     }
   for(int j=OrdersTotal()-1;j>=0;j--)
     {
      ulong tk=OrderGetTicket(j); if(tk==0) continue;
      long ty=OrderGetInteger(ORDER_TYPE); if(!KindHit(ty,6)) continue;
      string s=OrderGetString(ORDER_SYMBOL); double sl=OrderGetDouble(ORDER_SL);
      int vi=FindVS(tk); if(vi>=0 && g_vs[vi].sl>0) sl=g_vs[vi].sl;
      if(sl<=0) { noSL=true; continue; }
      bool buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT); double pr=0;
      if(OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,OrderGetDouble(ORDER_VOLUME_CURRENT),OrderGetDouble(ORDER_PRICE_OPEN),sl,pr) && pr<0) r-=pr;
     }
   for(int k=0;k<ArraySize(g_vp);k++)
     {
      if(g_vp[k].sl<=0) { noSL=true; continue; }
      string s=SymOf(g_vp[k].sym); int ty=g_vp[k].type; bool buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT); double pr=0;
      if(OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,g_vp[k].lot,g_vp[k].price,g_vp[k].sl,pr) && pr<0) r-=pr;
     }
   return r;
  }

double OpenRiskLimit() { double v=Ed("e_prOR"); return (Tg("t_prop") && v>0)?AccountInfoDouble(ACCOUNT_BALANCE)*v/100.0:0; }

// prop rule check before a new order / a wider SL: extra = additional risk money
bool PropRiskOK(double extra,bool hasSL,bool fresh=true)
  {
   double lim=OpenRiskLimit(); if(lim<=0) return true;
   if(!hasSL) { ShowMsg("Prop open-risk rule: an SL is required",true); return false; }
   bool ns; double cur=OpenRiskMoney(ns);
   if(ns && fresh) { ShowMsg(L("Prop open-risk rule: a trade or order without SL is open - give it an SL first","قانون ریسک باز پراپ: یک معامله یا سفارش بدون SL باز است - اول برایش SL بگذارید"),true); return false; }   // v2.6.5: was counted as 0
   if(cur+extra>lim+0.005)
     {
      ShowMsg(StringFormat("Prop open-risk limit: %.2f + %.2f > %.2f %s (%.1f%%) - blocked",cur,extra,lim,Cur(),Ed("e_prOR")),true);
      return false;
     }
   return true;
  }

void UpdatePropPage()
  {
   string c=" "+Cur(); Pal p=g_pal[g_th];
   int iu=Find("TA_b_prU"); if(iu>=0 && g_hid[iu]==g_prBlocked) { g_hid[iu]=!g_prBlocked; ShowPage(); }
   if(!Tg("t_prop")) { for(int i=0;i<7;i++) if(i!=5) SetT("pr"+IntegerToString(i),""); SetT("pr5",Tx("Prop rules OFF")); SetC("pr5",p.muted); return; }
   double eq=AccountInfoDouble(ACCOUNT_EQUITY);
   SetT("pr0",Tx("Day base "+DoubleToString(g_prv[0],2)+"   Daily floor "+DoubleToString(g_prv[2],2)));
   SetT("pr1",Tx("Today P/L "+DoubleToString(eq-g_prv[0],2)+c+"   Left "+DoubleToString(eq-MathMax(g_prv[2],g_prv[3]),2)));
   SetT("pr2",Tx("Max-loss floor "+DoubleToString(g_prv[3],2)+"   Limit used "+DoubleToString(g_prv[5],0)+"%"));
   SetT("pr3",Tx("Equity if all SL hit "+(g_prv[9]>0?"? (trade without SL)":DoubleToString(g_prv[6],2))));
   double ib=g_prv[8], tg=g_prv[7]; double prog=(tg>ib)?(eq-ib)/(tg-ib)*100.0:0;
   SetT("pr4",Tx("Target "+DoubleToString(tg,2)+"   Progress "+DoubleToString(prog,0)+"%"));
   bool ns; double orm=OpenRiskMoney(ns), lim=OpenRiskLimit(), bl=AccountInfoDouble(ACCOUNT_BALANCE);
   SetT("pr6",Tx("Open risk "+DoubleToString(orm,2)+" ("+DoubleToString(bl>0?orm/bl*100:0,2)+"%)"+(lim>0?"  limit "+DoubleToString(Ed("e_prOR"),1)+"%":"")+(ns?"  - trade without SL!":"")));
   SetC("pr6",(ns || (lim>0 && orm>lim))?p.bad:p.muted);
   string st=g_prBlocked?"LIMIT HIT - trading blocked":(g_prState==2?"LIMIT REACHED":(g_prState==1?"WARNING: "+g_prWhy:"OK - within limits"));
   SetT("pr5",Tx(st)); SetC("pr5",(g_prBlocked||g_prState==2)?p.bad:(g_prState==1?p.warn:p.good));
  }

//---------------------------------------------------------------- R = initial SL distance of a trade (points), recorded once
double RPts(ulong tk)
  {
   string k="TA_RR_"+(string)tk;
   if(GlobalVariableCheck(k)) return GlobalVariableGet(k);
   if(!PositionSelectByTicket(tk)) return 0;
   string s=PositionGetString(POSITION_SYMBOL); double pt=PtOf(s);
   bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
   double op=PositionGetDouble(POSITION_PRICE_OPEN), sl=PositionGetDouble(POSITION_SL);
   int vi=FindVS(tk); if(vi>=0 && g_vs[vi].sl>0) sl=g_vs[vi].sl;
   if(sl<=0 || pt<=0) return 0;
   double d=buy?(op-sl)/pt:(sl-op)/pt;
   if(d<=0) return 0;                     // SL already at / beyond the entry: R unknown
   GlobalVariableSet(k,d);
   return d;
  }

void RecordR() { for(int i=PositionsTotal()-1;i>=0;i--) { ulong tk=PositionGetTicket(i); if(tk>0) RPts(tk); } }

// value (points or R) -> points for trade tk; -1 = cannot convert (no R)
double ToPts(double v,int unit,ulong tk)
  {
   if(unit==0) return v;
   double r=RPts(tk); if(r<=0) return -1;
   return v*r;
  }

// trailing parameter i in points for trade tk
double TPp(int i,ulong tk) { if(!g_trP[g_trT][i]) return P(i); return ToPts(P(i),g_trU,tk); }

// effective trailing start / BE trigger (points) for a trade: mouse override > Auto Pilot > page settings
double TrailStartPts(ulong tk)
  {
   if(GlobalVariableCheck("TA_TS_"+(string)tk)) return GlobalVariableGet("TA_TS_"+(string)tk);
   if(Tg("t_ap")) return ToPts(Ed("e_apTS"),1,tk);
   return TPp(0,tk);
  }
double BeTrigPts(ulong tk)
  {
   if(GlobalVariableCheck("TA_BT_"+(string)tk)) return GlobalVariableGet("TA_BT_"+(string)tk);
   if(Tg("t_ap")) return ToPts(Ed("e_apBE"),1,tk);
   return ToPts(Ed("e_betrig"),g_beU,tk);
  }

// unit switch: convert the values on the page (reference: 1R = current SL of the panel)
double RefR() { return (g_sl>0)?g_sl:100.0; }
string UnitTxt(string lb,int unit) { if(unit==1) StringReplace(lb,"(pts)","(R)"); return lb; }

void SetUnits(int page,int u)
  {
   double r=RefR();
   if(page==3 && u!=g_trU)
     {
      for(int t=0;t<7;t++) for(int i=0;i<4;i++) if(g_trP[t][i]) g_trD[t][i]=(u==1)?NormalizeDouble(g_trD[t][i]/r,2):MathRound(g_trD[t][i]*r);
      g_trU=u; RefreshTrailUI();
     }
   else if(page==4 && u!=g_beU)
     {
      string id[2]={"e_betrig","e_belock"};
      for(int k=0;k<2;k++) { double v=Ed(id[k]); SetT(id[k],(u==1)?Fmt(NormalizeDouble(v/r,2)):Fmt(MathRound(v*r))); SaveOne(id[k]); }
      g_beU=u;
     }
   else if(page==2 && u!=g_ptU)
     {
      for(int k=1;k<=5;k++)
        {
         string a="e_tpd"+IntegerToString(k), b="e_sld"+IntegerToString(k);
         double va=Ed(a), vb=Ed(b);
         SetT(a,(u==1)?Fmt(NormalizeDouble(va/r,2)):Fmt(MathRound(va*r))); SetT(b,(u==1)?Fmt(NormalizeDouble(vb/r,2)):Fmt(MathRound(vb*r)));
         SaveOne(a); SaveOne(b);
        }
      g_ptU=u;
     }
   RefreshUnits();
   SaveState();
  }

void RefreshUnits()
  {
   SetAct("u_tr0",g_trU==0); SetAct("u_tr1",g_trU==1);
   SetAct("u_be0",g_beU==0); SetAct("u_be1",g_beU==1);
   SetAct("u_pt0",g_ptU==0); SetAct("u_pt1",g_ptU==1);
   SetT("l14",UnitTxt("Trigger (pts)",g_beU)); SetT("l15",UnitTxt("Lock profit (pts)",g_beU));
   SetT("pc0",g_ptU==1?"R":"Points"); SetT("pc1",g_ptU==1?"R":"Points");
   SetT("tu","Units   (1R now = "+DoubleToString(RefR(),0)+" pts)");
  }

//---------------------------------------------------------------- stop-loss change of a position (real or virtual)
bool SetPosSL(ulong tk,double sl)
  {
   int vi=FindVS(tk);
   if(vi>=0) { g_vs[vi].sl=sl; return true; }
   return PositionSelectByTicket(tk) && g_trade.PositionModify(tk,sl,PositionGetDouble(POSITION_TP));
  }

// v2.6.5: SL change of an automatic manager; a refusal is reported once and tried again after 3 s
bool SlTry(ulong tk,double sl,string rq)
  {
   if(SetPosSL(tk,sl)) { RqClear(rq); return true; }
   if(RqFail(rq)==1) ShowMsg("Modify failed: #"+(string)tk+" "+g_trade.ResultRetcodeDescription(),true);
   return false;
  }

//---------------------------------------------------------------- Emergency Auto Pilot
void APStart()
  {
   if(Tg("t_apDP")) DelPend(6);
   if(Tg("t_apPN")) SendNotification(TA_NAME+" "+_Symbol+": Auto Pilot ON");
   APArm();
   Notify("AUTO PILOT ON  (BE "+Fmt(Ed("e_apBE"))+"R, trail "+Fmt(Ed("e_apTS"))+"R)");
   ManageAP();
   APTimeNote();
  }

// auto pilot event: panel message + sound (+ push to mobile when enabled)
void APNote(string m)
  {
   Notify("AUTO PILOT: "+m);
   if(Tg("t_apPN")) SendNotification(TA_NAME+" "+_Symbol+": "+m);
  }

// "hh:mm" -> minutes of the day, -1 = off / invalid
int ParseHM(string t)
  {
   StringTrimLeft(t); StringTrimRight(t); if(t=="") return -1;
   string p[]; if(StringSplit(t,':',p)!=2) return -1;
   int h=(int)StringToInteger(p[0]), m=(int)StringToInteger(p[1]);
   if(h<0 || h>23 || m<0 || m>59) return -1;
   return h*60+m;
  }

// v2.6.5: automatic closing shared by the time action and the profit / loss caps: a refused close is sent again
// (every 3 s, after 10 attempts every 60 s) and the action counts as done only when no trade is left.
// mgr = true: trades managed by this panel, false: the filters of the Close page. who: 0 caps, 1 auto pilot time, 2 prop block
ulong g_auT[3]={0,0,0}; int g_auN[3]={0,0,0};
bool AutoDue(int who)   { return g_auN[who]==0 || GetTickCount64()-g_auT[who]>=(ulong)(g_auN[who]<10?3000:60000); }
void AutoSent(int who)  { g_auT[who]=GetTickCount64(); g_auN[who]++; }
void AutoReset(int who) { g_auN[who]=0; }
bool AutoPass(bool mgr) { string s=PositionGetString(POSITION_SYMBOL); long m=PositionGetInteger(POSITION_MAGIC); return mgr?MPass(s,m):Pass(s,m); }
int AutoLeft(bool mgr)
  {
   int n=0;
   for(int i=PositionsTotal()-1;i>=0;i--) if(PositionGetTicket(i)>0 && AutoPass(mgr)) n++;
   return n;
  }
void AutoClose(int who,bool mgr)
  {
   bool asy=(AutoLeft(mgr)>=3); int fail=0, hold=0; string why="";
   AutoSent(who);
   g_trade.SetDeviationInPoints((int)Ed("e_slip"));
   if(asy) { g_trade.SetAsyncMode(true); g_asyncT=GetTickCount(); }
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0 || !AutoPass(mgr)) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(HoldLeft(tk)>0 && PosPL()>0) { hold++; continue; }     // prop minimum hold: closed on a later pass
      g_trade.SetTypeFillingBySymbol(s);
      if(!g_trade.PositionClose(tk)) { fail++; why=g_trade.ResultRetcodeDescription(); }
     }
   if(asy) g_trade.SetAsyncMode(false);
   if((fail>0 || hold>0) && (g_auN[who]==1 || g_auN[who]%10==0))
      ShowMsg(fail>0?L("Automatic close: "+(string)fail+" failed ("+why+") - trying again","بستن خودکار: "+(string)fail+" ناموفق ("+why+") - دوباره تلاش می‌شود")
                    :L("Automatic close: "+(string)hold+" waiting for the prop min hold","بستن خودکار: "+(string)hold+" معامله منتظر حداقل زمان پراپ"),true);
  }

// v2.6.5 time action. It runs only if its time comes AFTER the auto pilot was turned on or its settings were changed
// (GV apTMa); before, typing 10:00 at 15:00 closed everything at once. Each symbol's managing panel does its own trades
// and keeps its own "done" mark (apTMd_<symbol>), written only when nothing is left to do.
void APArm() { datetime n=TimeCurrent(); if(n>0) PutG("apTMa",(double)n); }
datetime APDue()
  {
   int tm=ParseHM(GetT("e_apTM")); if(tm<0) return 0;
   datetime now=TimeCurrent(); MqlDateTime d; TimeToStruct(now,d);
   if(Tg("t_apFR") && d.day_of_week!=5) return 0;
   return now-(d.hour*3600+d.min*60+d.sec)+tm*60;
  }
void APTimeNote()
  {
   datetime due=APDue(); if(due<=0 || TimeCurrent()<due) return;
   ShowMsg(L("Auto Pilot: "+GetT("e_apTM")+" has already passed today - the time action starts on the next day","اتوپایلت: ساعت "+GetT("e_apTM")+" امروز گذشته است - اقدام زمانی از روز بعد اجرا می‌شود"));
  }
void APTimeAction()
  {
   if(!g_symMaster || !g_acctUp) return;
   datetime due=APDue(); if(due<=0 || TimeCurrent()<due) return;
   if(!HasG("apTMa")) { APArm(); return; }
   if(due<=(datetime)GetG("apTMa",0)) return;
   string dk="apTMd_"+_Symbol;
   if((datetime)GetG(dk,0)>=due) return;
   static datetime cur=0; static int nb=0, nc=0;
   if(cur!=due) { cur=due; nb=0; nc=0; AutoReset(1); }
   if(g_apTA==0)
     {
      if(AutoLeft(true)>0)
        {
         if(!AutoDue(1)) return;
         AutoClose(1,true);
         if(AutoLeft(true)>0) return;
        }
      PutG(dk,(double)due);
      if(g_auN[1]>0) APNote("time "+GetT("e_apTM")+" - all positions closed");
      return;
     }
   if(!AutoDue(1)) return;
   AutoSent(1);
   int bad=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0 || !AutoPass(true)) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double sl=PositionGetDouble(POSITION_SL), pt=PtOf(s); int vi=FindVS(tk); if(vi>=0) sl=g_vs[vi].sl;
      double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK), md=MinStopDist(s);
      double be=BePrice(tk,0);
      if(sl>0 && (buy?sl>=be-pt/2:sl<=be+pt/2)) continue;         // already at breakeven or better
      if((buy && be<bid-md) || (!buy && be>ask+md)) { if(SetPosSL(tk,be)) nb++; else bad++; continue; }
      if(!PositionSelectByTicket(tk)) continue;
      if(HoldLeft(tk)>0 && PosPL()>0) { bad++; continue; }
      if(CloseTicket(tk)) nc++; else bad++;
     }
   if(bad>0)
     {
      if(g_auN[1]==1 || g_auN[1]%10==0) ShowMsg(L("Auto Pilot time action: "+(string)bad+" trade(s) not done yet - trying again","اقدام زمانی اتوپایلت: "+(string)bad+" معامله هنوز انجام نشده - دوباره تلاش می‌شود"),true);
      return;
     }
   PutG(dk,(double)due);
   if(nb+nc>0) APNote("time "+GetT("e_apTM")+" - breakeven "+IntegerToString(nb)+", closed "+IntegerToString(nc));
  }

void ManageAP()
  {
   if(Find("TA_t_ap")<0 || !Tg("t_ap")) return;
   double apBE=Ed("e_apBE"), apTD=Ed("e_apTD"), apPC=Ed("e_apPC"), apLA=Ed("e_apLA"), apLT=Ed("e_apLT"), apML=Ed("e_apML");
   // max floating loss of the managed positions
   if(apML>0)
     {
      double fl=0; int n=0;
      for(int i=PositionsTotal()-1;i>=0;i--)
        { ulong t=PositionGetTicket(i); if(t==0) continue; if(MPass(PositionGetString(POSITION_SYMBOL),PositionGetInteger(POSITION_MAGIC))) { fl+=PosPL(); n++; } }
      if(n>0 && fl<=-apML) { CloseSel(4); APNote("floating loss "+DoubleToString(fl,2)+" reached the limit - all positions closed"); return; }
     }
   APTimeAction();
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(!MPass(s,PositionGetInteger(POSITION_MAGIC))) continue;
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double pt=PtOf(s);
      double op=PositionGetDouble(POSITION_PRICE_OPEN), sl=PositionGetDouble(POSITION_SL);
      int vi=FindVS(tk); if(vi>=0) sl=g_vs[vi].sl;
      double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK), md=MinStopDist(s);
      if(sl<=0)
        {
         if(Tg("t_apSL") && g_sl>0)
           {
            double ns=NormPx(s,buy?op-g_sl*pt:op+g_sl*pt);
            if(buy && ns>bid-md) ns=NormPx(s,bid-md-g_sl*pt);
            if(!buy && ns<ask+md) ns=NormPx(s,ask+md+g_sl*pt);
            string rn="TA_sl"+(string)tk; if(RqDue(rn)) SlTry(tk,ns,rn);
           }
         continue;
        }
      double R=RPts(tk); if(R<=0) continue;
      if(!PositionSelectByTicket(tk)) continue;
      double prof=(buy?bid-op:op-ask)/pt;
      // partial close at 1R (once)
      if(apPC>0 && prof>=R && !GlobalVariableCheck("TA_AP_"+(string)tk))
        {
         string rp="TA_ap"+(string)tk; double cur=PositionGetDouble(POSITION_VOLUME), pv=(apPC>=100)?cur:PartVol(s,cur,cur*apPC/100.0);
         if(pv<=0) { GlobalVariableSet("TA_AP_"+(string)tk,1); APNote("#"+(string)tk+" "+Fmt(apPC)+"%: "+g_tooS()); }
         else if(HoldLeft(tk)<=0 && RqDue(rp))            // v2.6.5: done only when it is really closed (a refused or held close was reported as done)
           {
            g_trade.SetTypeFillingBySymbol(s); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
            if(TradeDone(pv>=cur-1e-9?g_trade.PositionClose(tk):g_trade.PositionClosePartial(tk,pv))) { RqClear(rp); GlobalVariableSet("TA_AP_"+(string)tk,1); APNote("#"+(string)tk+" "+Fmt(apPC)+"% closed at 1R"); continue; }
            if(RqFail(rp)==1) ShowMsg("Close failed #"+(string)tk+": "+g_trade.ResultRetcodeDescription(),true);
           }
         if(!PositionSelectByTicket(tk)) continue;
        }
      string rq="TA_sl"+(string)tk; if(!RqDue(rq)) continue;     // the last SL change was refused: wait 3 s
      // breakeven
      if(prof>=BeTrigPts(tk) && apBE>0)
        {
         double be=BePrice(tk,0);
         if(buy  && be>sl+pt/2 && be<bid-md) { if(!SlTry(tk,be,rq)) continue; sl=be; APNote("#"+(string)tk+" stop moved to breakeven"); }
         if(!buy && be<sl-pt/2 && be>ask+md) { if(!SlTry(tk,be,rq)) continue; sl=be; APNote("#"+(string)tk+" stop moved to breakeven"); }
        }
      // profit lock: at apLA R the stop goes to at least apLT R
      if(apLA>0 && apLT>0 && apLT<apLA && prof>=apLA*R)
        {
         double lp=NormPx(s,buy?op+apLT*R*pt:op-apLT*R*pt);
         if(buy  && lp>sl+pt/2 && lp<bid-md) { if(!SlTry(tk,lp,rq)) continue; sl=lp; APNote("#"+(string)tk+" "+Fmt(apLT)+"R profit locked"); }
         if(!buy && lp<sl-pt/2 && lp>ask+md) { if(!SlTry(tk,lp,rq)) continue; sl=lp; APNote("#"+(string)tk+" "+Fmt(apLT)+"R profit locked"); }
        }
      // trailing
      double ts=TrailStartPts(tk);
      if(ts>0 && prof>=ts && apTD>0)
        {
         double cand=NormPx(s,buy?bid-apTD*R*pt:ask+apTD*R*pt), step=MathMax(1,0.1*R)*pt;
         bool mv=false;
         if(buy  && cand>=sl+step && cand<bid-md) mv=SlTry(tk,cand,rq);
         if(!buy && cand<=sl-step && cand>ask+md) mv=SlTry(tk,cand,rq);
         if(mv && !GlobalVariableCheck("TA_AT_"+(string)tk)) { GlobalVariableSet("TA_AT_"+(string)tk,1); APNote("#"+(string)tk+" trailing started"); }
        }
     }
  }

//---------------------------------------------------------------- draw-to-trade: drag from entry to SL on the chart
bool g_dwOn=false, g_dwlOn=false;    // TA_DW / TA_DWL exist (kept here instead of ObjectFind on every mouse move)
string g_dl[];                       // draw-trade lines TA_DL_<key> kept until their pending order is gone
void DWLine(datetime t1,double p1)
  {
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s);
   bool buy=(p1<g_dwP0); double slPts=MathAbs(g_dwP0-p1)/pt;
   if(!g_dwOn)
     {
      g_dwOn=true;
      ObjectCreate(0,"TA_DW",OBJ_TREND,0,g_dwT0,g_dwP0,t1,p1);
      ObjectSetInteger(0,"TA_DW",OBJPROP_WIDTH,2); ObjectSetInteger(0,"TA_DW",OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,"TA_DW",OBJPROP_SELECTABLE,false); ObjectSetInteger(0,"TA_DW",OBJPROP_HIDDEN,true); ObjectSetInteger(0,"TA_DW",OBJPROP_BACK,true);   // v2.6.3: behind the dashboard
     }
   ObjectMove(0,"TA_DW",0,g_dwT0,g_dwP0); ObjectMove(0,"TA_DW",1,t1,p1);
   ObjectSetInteger(0,"TA_DW",OBJPROP_COLOR,buy?g_pal[g_th].vBuy:g_pal[g_th].vSell);
   double rsl=Ed("e_rsl"); if(rsl<=0) rsl=1;
   double lot=CalcLot(s,buy,slPts), tp=slPts*Ed("e_rtp")/rsl;
   string t=StringFormat("%s  | SL %.0f | Lot %.2f | TP %.0f | %s",buy?"Buy":"Sell",slPts,lot,tp,DoubleToString(g_dwP0,dg));
   if(!g_dwlOn)
     {
      g_dwlOn=true;
      ObjectCreate(0,"TA_DWL",OBJ_TEXT,0,t1,p1);
      ObjectSetString(0,"TA_DWL",OBJPROP_FONT,"Segoe UI Semibold"); ObjectSetInteger(0,"TA_DWL",OBJPROP_FONTSIZE,FS(9));
      ObjectSetInteger(0,"TA_DWL",OBJPROP_ANCHOR,ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0,"TA_DWL",OBJPROP_SELECTABLE,false); ObjectSetInteger(0,"TA_DWL",OBJPROP_HIDDEN,true);
     }
   ObjectMove(0,"TA_DWL",0,t1,p1);
   ObjectSetString(0,"TA_DWL",OBJPROP_TEXT,t);
   ObjectSetInteger(0,"TA_DWL",OBJPROP_COLOR,buy?g_pal[g_th].vBuy:g_pal[g_th].vSell);
   ChartRedraw();
  }

void DWEnd(datetime t1,double p1)
  {
   g_dw=false; g_dwOn=false; g_dwlOn=false;
   ObjectDelete(0,"TA_DWL");
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s);
   double e=NormPx(s,g_dwP0), sl=NormPx(s,p1);
   if(pt<=0 || MathAbs(e-sl)/pt<10) { ObjectDelete(0,"TA_DW"); ShowMsg("Draw trade: line too short - cancelled"); ChartRedraw(); return; }
   bool buy=(sl<e);
   double ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID), mk=buy?ask:bid;
   int ym=0, om=0, ot=0;
   bool snap=(PYc(mk,ym,om) && MathAbs(g_dwY0-ym)<=InpMagnet);
   if(snap) { ot=0; e=mk; }
   else ot=buy?((e>ask)?1:2):((e<bid)?1:2);
   if((buy && sl>=mk && ot==0) || (!buy && sl<=mk && ot==0)) { ObjectDelete(0,"TA_DW"); ShowMsg("Draw trade: SL is on the wrong side of the price",true); ChartRedraw(); return; }
   double slPts=MathAbs(e-sl)/pt, rsl=Ed("e_rsl"); if(rsl<=0) rsl=1;
   if(LotBelowMin(s,buy,slPts)) { ObjectDelete(0,"TA_DW"); ChartRedraw(); return; }
   double tpPts=slPts*Ed("e_rtp")/rsl, lot=CalcLot(s,buy,slPts);
   g_epx=(ot==0)?0:e;
   int nvp=ArraySize(g_vp);
   g_noAsk=true;                                         // owner's decision: the pencil never asks
   bool ok=OpenOrder(buy,ot,slPts,tpPts,lot,NoteOr(GetT("e_cmt")),true);
   g_noAsk=false;
   string key="";
   if(ok && ot!=0) key=(ArraySize(g_vp)>nvp)?"V"+IntegerToString(g_vp[ArraySize(g_vp)-1].id):"O"+(string)g_trade.ResultOrder();
   if(key!="") ObjectSetString(0,"TA_DW",OBJPROP_NAME,"TA_DL_"+key);   // keep the line until the pending order is filled / deleted
   ObjectDelete(0,"TA_DW");
   if(key!="" && ObjectFind(0,"TA_DL_"+key)<0)
     {
      ObjectCreate(0,"TA_DL_"+key,OBJ_TREND,0,g_dwT0,e,t1,sl);
      ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_WIDTH,2); ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_SELECTABLE,false); ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_HIDDEN,true); ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_BACK,true);   // v2.6.3: behind the dashboard
      ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_STYLE,STYLE_DASH);
      ObjectSetInteger(0,"TA_DL_"+key,OBJPROP_COLOR,buy?g_pal[g_th].vBuy:g_pal[g_th].vSell);
     }
   if(key!="") { int n=ArraySize(g_dl); ArrayResize(g_dl,n+1); g_dl[n]=key; }
   g_epx=0;
   DrawOff();
   ChartRedraw();
  }

// v2.6.4: Draw trade (pencil) off - after every order sent from the panel and after 60 s without use (owner's report, 10 Dec:
// the pencil stayed on after a Buy-button order, and dragging the trade's lines drew and sent a second, unwanted trade)
void DrawOff()
  {
   SetTg("t_dentry",false); MirrorTg("c_draw",false); MirrorTg("c_draw2",false); ChartSetInteger(0,CHART_MOUSE_SCROLL,true);
  }

uint g_dentT=0; bool g_dentOn=false;   // when the pencil was turned on / last used
void DrawAutoOff()
  {
   if(!Tg("t_dentry")) { g_dentOn=false; return; }
   if(!g_dentOn || g_dw) { g_dentOn=true; g_dentT=GetTickCount(); return; }   // just turned on, or drawing now
   if(GetTickCount()-g_dentT<60000) return;
   g_dentOn=false; DrawOff(); ShowMsg("Draw trade OFF: not used for 60 s");
  }

// remove draw lines whose pending order no longer exists (filled or deleted)
// v2.5.0: from the panel's own list - the chart's trend lines (the user's drawings too) are no longer scanned every
// second with ObjectName(), a synchronous call that made charts with many drawn lines slow on macOS/Wine
void CleanDrawLines()
  {
   for(int i=ArraySize(g_dl)-1;i>=0;i--)
     {
      string k=g_dl[i]; bool alive;
      if(StringGetCharacter(k,0)=='V') alive=(FindVP((int)StringToInteger(StringSubstr(k,1)))>=0);
      else alive=OrderSelect((ulong)StringToInteger(StringSubstr(k,1)));
      if(alive) continue;
      ObjectDelete(0,"TA_DL_"+k);
      ArrayRemove(g_dl,i,1);
     }
  }

//---------------------------------------------------------------- economic news warning (MT5 calendar, server time)
bool NewsImpOK(ENUM_CALENDAR_EVENT_IMPORTANCE im)
  {
   if(g_nwI==0) return im==CALENDAR_IMPORTANCE_HIGH;
   if(g_nwI==1) return im==CALENDAR_IMPORTANCE_HIGH || im==CALENDAR_IMPORTANCE_MODERATE;
   return im!=CALENDAR_IMPORTANCE_NONE;
  }

void NewsScanCur(string cur,datetime from,datetime to)
  {
   MqlCalendarValue v[];
   int n=(cur=="")?CalendarValueHistory(v,from,to):CalendarValueHistory(v,from,to,NULL,cur);
   for(int k=0;k<n;k++)
     {
      if(g_nwTime>0 && v[k].time>=g_nwTime) continue;
      MqlCalendarEvent ev; if(!CalendarEventById(v[k].event_id,ev)) continue;
      if(!NewsImpOK(ev.importance)) continue;
      MqlCalendarCountry c; string cc=(CalendarCountryById(ev.country_id,c))?c.currency:"";
      g_nwTime=v[k].time; g_nwName=cc+" "+ev.name;
     }
  }

void NewsScan()
  {
   g_nwTime=0; g_nwName="";
   datetime now=CtNow();                   // server time, independent of the PC clock
   datetime from=now-180, to=now+2*86400;
   if(g_nwC==1) { NewsScanCur("",from,to); return; }
   string a=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE), b=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_PROFIT);
   NewsScanCur(a,from,to);
   if(b!=a) NewsScanCur(b,from,to);
  }

void NewsUpdate()
  {
   bool on=(Find("TA_t_news")>=0 && Tg("t_news"));
   datetime now=CtNow();                   // server time, independent of the PC clock
   if(on && now-g_nwChk>=60) { g_nwChk=now; NewsScan(); }
   int win=(int)Ed("e_nwM"); if(win<=0) win=30;
   bool show=on && g_nwTime>0 && (g_nwTime-now)<=win*60 && (now-g_nwTime)<=120;
   if(show)
     {
      long left=(long)(g_nwTime-now); string nm=g_nwName; if(StringLen(nm)>30) nm=StringSubstr(nm,0,29)+".";
      string tm=(left>0)?StringFormat("%02d:%02d",(int)(left/60),(int)(left%60)):"NOW";
      SetT("nw_t",Tx("NEWS")+"  "+nm+"   "+Tx(tm));
      ObjectSetInteger(0,"TA_nw_bg",OBJPROP_BGCOLOR,g_pal[g_th].news); ObjectSetInteger(0,"TA_nw_bg",OBJPROP_COLOR,g_pal[g_th].news);
      SetC("nw_t",clrWhite);
     }
   if(show!=g_nwShow)
     {
      g_nwShow=show; SetHid("nw_bg",!show); SetHid("nw_t",!show);
      if(show) Snd("news.wav");
      ShowPage();
     }
  }

//---------------------------------------------------------------- opening orders
// lot<=0 : use panel logic (risk calc or lot edit). cmt may carry OCO tag. conf=false skips the confirmation dialog.
string NoteOr(string c) { StringTrimLeft(c); StringTrimRight(c); return (c=="")?TA_CMT:c; }

// v2.6.0 trade guards (Setup > Guard): checked for every new order of the panel (buttons, hotkeys, Draw trade, OCO, Time tasks)
int TradesToday()
  {
   datetime now=TimeCurrent(); MqlDateTime d; TimeToStruct(now,d);
   datetime day=now-(d.hour*3600+d.min*60+d.sec); int n=0;
   if(!HistorySelect(day,now+86400)) return 0;
   for(int i=HistoryDealsTotal()-1;i>=0;i--)
     {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      long ty=HistoryDealGetInteger(tk,DEAL_TYPE);
      if((ty==DEAL_TYPE_BUY || ty==DEAL_TYPE_SELL) && HistoryDealGetInteger(tk,DEAL_ENTRY)==DEAL_ENTRY_IN) n++;
     }
   return n;
  }

// waiting pending orders (an OCO pair counts as one trade)
int PendCount()
  {
   int n2=0;
   for(int i=OrdersTotal()-1;i>=0;i--) { if(OrderGetTicket(i)==0 || !KindHit(OrderGetInteger(ORDER_TYPE),6)) continue; n2+=(StringFind(OrderGetString(ORDER_COMMENT),"OCO#")==0)?1:2; }
   for(int k=0;k<ArraySize(g_vp);k++) n2+=(StringFind(CharArrayToString(g_vp[k].cmt),"OCO#")==0)?1:2;
   return n2/2;
  }

// trig = true: a virtual pending order is being triggered (it is already counted; no message here)
bool GuardOK(string s,int ot,double lot,bool trig=false)
  {
   if(Find("TA_e_gSpr")<0) return true;
   double ms=Ed("e_gSpr"), ml=Ed("e_gLot"); int mt=(int)Ed("e_gTrd");
   long spr=SymbolInfoInteger(s,SYMBOL_SPREAD);
   if(ms>0 && ot==0 && spr>ms)
     { if(trig) return false; ShowMsg(StringFormat(L("Guard: spread %d is above the maximum %.0f - not sent","محافظ: اسپرد %d از حداکثر %.0f بیشتر است - ثبت نشد"),(int)spr,ms),true); return false; }
   if(ml>0 && lot>ml+1e-9)
     { if(trig) return false; ShowMsg(StringFormat(L("Guard: lot %.2f is above the maximum %.2f - not sent","محافظ: لات %.2f از حداکثر %.2f بیشتر است - ثبت نشد"),lot,ml),true); return false; }
   if(mt>0)
     {
      int n=TradesToday()+(trig?0:PendCount());
      if(n>=mt) { if(trig) return false; ShowMsg(StringFormat(L("Guard: %d trades today (waiting orders included), maximum %d - not sent","محافظ: امروز %d معامله (با سفارش‌های منتظر)، حداکثر %d - ثبت نشد"),n,mt),true); return false; }
     }
   return true;
  }

bool OpenOrder(bool buy,int ot,double slPts,double tpPts,double lot,string cmt,bool conf=true)
  {
   if(g_prBlocked) { ShowMsg("Prop limit reached: trading is blocked",true); return false; }
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s);
   double ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
   double off=g_ent*pt, price=buy?ask:bid;
   ENUM_ORDER_TYPE type;
   if(ot==0) type=buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL;
   else
     {
      if(g_epx>0) price=g_epx;
      else if(ot==1) price=buy?ask+off:bid-off;
      else           price=buy?ask-off:bid+off;
      price=NormPx(s,price);
      if(buy)  type=(price>ask)?ORDER_TYPE_BUY_STOP:ORDER_TYPE_BUY_LIMIT;
      else     type=(price<bid)?ORDER_TYPE_SELL_STOP:ORDER_TYPE_SELL_LIMIT;
      if((buy && price==ask)||(!buy && price==bid)) { ShowMsg("Pending price equals market price",true); return false; }
      double lv=MathMax((double)SymbolInfoInteger(s,SYMBOL_TRADE_STOPS_LEVEL),(double)SymbolInfoInteger(s,SYMBOL_TRADE_FREEZE_LEVEL))*pt;
      double spr=(double)SymbolInfoInteger(s,SYMBOL_SPREAD)*pt;
      if(!Tg("t_virt") && MathAbs(price-(buy?ask:bid))<MathMax(lv,pt))
        { ShowMsg("Entry too close to the price (min "+DoubleToString(MathMax(lv,pt)/pt,0)+" pts, spread "+DoubleToString(spr/pt,0)+")",true); return false; }
     }
   double minD=MathMax((double)SymbolInfoInteger(s,SYMBOL_TRADE_STOPS_LEVEL),(double)SymbolInfoInteger(s,SYMBOL_TRADE_FREEZE_LEVEL))*pt;
   if((slPts>0 && slPts*pt<minD) || (tpPts>0 && tpPts*pt<minD)) { ShowMsg("SL/TP too close. Min distance: "+DoubleToString(minD/pt,0)+" pts",true); return false; }
   double sl=slPts>0?NormPx(s,buy?price-slPts*pt:price+slPts*pt):0;
   double tp=tpPts>0?NormPx(s,buy?price+tpPts*pt:price-tpPts*pt):0;
   if(lot<=0)
     {
      if(Tg("t_lot")) { if(slPts<=0) { ShowMsg("Lot calc needs an SL",true); return false; } if(LotBelowMin(s,buy,slPts)) return false; lot=CalcLot(s,buy,slPts); }
      else lot=NormLot(s,Ed("e_lot"));
     }
   else lot=NormLot(s,lot);
   if(!GuardOK(s,ot,lot)) return false;
   double marg=0;
   if(OrderCalcMargin(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,lot,price,marg) && marg>AccountInfoDouble(ACCOUNT_MARGIN_FREE))
     { ShowMsg("Not enough free margin ("+DoubleToString(marg,2)+" needed)",true); return false; }
   double risk=(slPts>0)?LossPerLot(s,buy,slPts)*lot:0;
   if(!PropRiskOK(risk,slPts>0)) return false;
   if(conf)
     {
      string t=TypeName(type)+" "+DoubleToString(lot,2)+" "+s+" @ "+DoubleToString(price,dg)+"  SL "+(sl>0?DoubleToString(sl,dg):"-")+"  "+L("risk ","ریسک ")+DoubleToString(risk,2)+" "+Cur();
      if(!ConfirmOrder(TypeName(type)+s,t)) return false;
     }
   // virtual pending order: kept inside the EA
   if(ot!=0 && Tg("t_virt"))
     {
      int n=ArraySize(g_vp); ArrayResize(g_vp,n+1);
      g_vp[n].id=(int)(GetTickCount()%900000000)+n; g_vp[n].type=(int)type; g_vp[n].price=price; g_vp[n].lot=lot; g_vp[n].sl=sl; g_vp[n].tp=tp;
      StringToCharArray(s,g_vp[n].sym,0,15); StringToCharArray(cmt,g_vp[n].cmt,0,23);
      int vxm=(Find("TA_e_gExp")>=0)?(int)Ed("e_gExp"):0;      // v2.6.7: the Guard expiry counts for virtual orders too
      g_vp[n].exp=(vxm>0)?CtNow()+vxm*60:0;
      PpoSave((ulong)g_vp[n].id); PlanItemX((ulong)g_vp[n].id,cmt);
      ShowMsg("Virtual pending added @ "+DoubleToString(price,dg)+(vxm>0?L(", expires ","، انقضا ")+TimeToString(g_vp[n].exp,TIME_DATE|TIME_MINUTES):""));
      if(conf) AfterOrder();
      return true;
     }
   bool vsl=Tg("t_vsl");
   g_trade.SetDeviationInPoints((int)Ed("e_slip")); g_trade.SetTypeFillingBySymbol(s); g_trade.SetExpertMagicNumber(InpMagic);
   bool ok;
   if(ot==0) ok=g_trade.PositionOpen(s,type,lot,price,vsl?0:sl,vsl?0:tp,cmt);
   else
     {
      // v2.6.0: life of the pending order in minutes (Guard page); only where the symbol accepts an expiration time
      ENUM_ORDER_TYPE_TIME ott=ORDER_TIME_GTC; datetime oex=0; int exm=(Find("TA_e_gExp")>=0)?(int)Ed("e_gExp"):0;
      if(exm>0)
        {
         if(((int)SymbolInfoInteger(s,SYMBOL_EXPIRATION_MODE)&SYMBOL_EXPIRATION_SPECIFIED)!=0) { ott=ORDER_TIME_SPECIFIED; oex=TimeCurrent()+exm*60; }
         else Print("AysaTrade: this symbol does not accept an expiration time - the pending order is sent without one");
        }
      ok=g_trade.OrderOpen(s,type,lot,0,price,vsl?0:sl,vsl?0:tp,ott,oex,cmt);
     }
   uint rc=g_trade.ResultRetcode();
   if(!ok || (rc!=TRADE_RETCODE_DONE && rc!=TRADE_RETCODE_PLACED && rc!=TRADE_RETCODE_DONE_PARTIAL))
     { ShowMsg("Order failed: "+g_trade.ResultRetcodeDescription(),true); return false; }
   ulong key=(ot==0)?ResultPosId(s):g_trade.ResultOrder();
   if(vsl) { AddVS(key,sl,tp); SyncData(); }              // v2.6.5: the managing panel gets the hidden SL without waiting for the timer
   PpoSave(key); PlanItemX(key,cmt);
   // v2.6.3: the new trade's box takes the trades place (right of the Lines tool), not the Lines box place:
   // Lines stays on after the order, so the two boxes would cover each other
   ShowMsg(EnumToString(type)+" "+DoubleToString(lot,2)+" "+s+" OK"); Snd("ok.wav");
   TgSend(TypeName(type)+" "+DoubleToString(lot,2)+" "+s+" @ "+DoubleToString(price,dg)+(sl>0?"  SL "+DoubleToString(sl,dg):"")+(tp>0?"  TP "+DoubleToString(tp,dg):""));
   if(Tg("t_ashot")) Shot();
   if(conf) AfterOrder();
   return true;
  }

void PlaceOCO()
  {
   double sl=g_sl, tp=g_tp, off=g_ent;
   if(off<=0) { ShowMsg("Set Entry distance for the OCO pair",true); return; }
   string tag="OCO#"+IntegerToString((int)(TimeCurrent()%1000000));
   int sv=g_ot; g_ot=1; g_epx=0;   // pair uses distances
   bool virt=Tg("t_virt");
   if(!ConfirmOrder("oco"+_Symbol,"OCO  +/- "+DoubleToString(off,0)+L(" pts"," پوینت"))) { g_ot=sv; return; }
   int nv=ArraySize(g_vp);
   if(!OpenOrder(true,1,sl,tp,-1,tag,false)) { g_ot=sv; return; }
   ulong a=virt?0:g_trade.ResultOrder(); int va=(virt && ArraySize(g_vp)>nv)?g_vp[ArraySize(g_vp)-1].id:0;
   g_ot=1; g_epx=0;
   if(OpenOrder(false,1,sl,tp,-1,tag,false))
     {
      ulong b=virt?0:g_trade.ResultOrder();
      // link the two tickets: whichever fills first deletes the other (does not depend on the broker keeping the comment)
      if(a>0 && b>0) { GlobalVariableSet("TA_OC_"+(string)a,(double)b); GlobalVariableSet("TA_OC_"+(string)b,(double)a); }
     }
   else
     {
      // v2.6.5: the second order was refused: the first one must not stay alone
      string why=Tx(g_msg); bool gone=virt;
      if(virt) { int i=FindVP(va); if(i>=0) DelVPat(i); } else if(a>0) gone=g_trade.OrderDelete(a);
      ShowMsg(gone?L("OCO cancelled, second order refused: ","سفارش OCO لغو شد، سفارش دوم رد شد: ")+why
                  :L("OCO: second order refused, DELETE order #"+(string)a+" yourself: ","سفارش دوم OCO رد شد، سفارش #"+(string)a+" را خودتان حذف کنید: ")+why,true);
     }
   AfterOrder();
  }

//---------------------------------------------------------------- closing / deleting
bool Pass(string sym,long magic)
  {
   if(!Tg("t_symall") && sym!=_Symbol) return false;
   if(!Tg("t_idall") && magic!=(long)InpMagic) return false;
   return true;
  }

double PosPL() { return PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP); }

// mode 0 buy, 1 sell, 2 profit, 3 loss, 4 all
// prop rule: a profitable trade may not be closed before the minimum holding time (position must be selectable)
int HoldLeft(ulong tk)
  {
   if(Find("TA_t_prop")<0 || !Tg("t_prop")) return 0;
   double mh=Ed("e_prMH"); if(mh<=0 || !PositionSelectByTicket(tk)) return 0;
   long age=(long)(TimeCurrent()-(datetime)PositionGetInteger(POSITION_TIME));
   return (age<mh)?(int)(mh-age):0;
  }

bool HoldOK(ulong tk)
  {
   int left=HoldLeft(tk); if(left<=0) return true;
   if(PosPL()<=0) return true;                       // losing trades may always be closed
   ShowMsg("Prop min hold: #"+(string)tk+" can be closed in "+IntegerToString(left)+" s",true);
   return false;
  }

uint g_asyncT=0;        // GetTickCount() of the last asynchronous close-all (0 = never)
void CloseSel(int mode)
  {
   g_trade.SetDeviationInPoints((int)Ed("e_slip"));
   // v2.6.0: 3 or more positions are closed with asynchronous requests (all sent at once, no waiting for each answer);
   // a refused request is reported from OnTradeTransaction
   bool asy=(PositionsTotal()>=3);
   if(asy) { g_trade.SetAsyncMode(true); g_asyncT=GetTickCount(); }
   int done=0, fail=0, hold=0, fSym=0, fMag=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      long ty=PositionGetInteger(POSITION_TYPE); double pl=PosPL();
      bool hit=(mode==4)||(mode==0&&ty==POSITION_TYPE_BUY)||(mode==1&&ty==POSITION_TYPE_SELL)||(mode==2&&pl>0)||(mode==3&&pl<0);
      if(!hit) continue;
      if(!Tg("t_symall") && s!=_Symbol) { fSym++; continue; }
      if(!Tg("t_idall") && PositionGetInteger(POSITION_MAGIC)!=(long)InpMagic) { fMag++; continue; }
      if(!HoldOK(tk)) { hold++; continue; }
      g_trade.SetTypeFillingBySymbol(s);
      if(g_trade.PositionClose(tk)) done++;
      else { fail++; ShowMsg("Close failed #"+(string)tk+": "+g_trade.ResultRetcodeDescription(),true); }
     }
   if(asy) g_trade.SetAsyncMode(false);
   // always say what happened: a close that silently skips trades is dangerous
   string m=L("Closed ","بسته شد: ")+(string)done;
   if(fail>0) m+=L(" | failed ",(" | ناموفق "))+(string)fail;
   if(hold>0) m+=L(" | prop hold ",(" | زمان پراپ "))+(string)hold;
   if(fSym>0) m+=L(" | other symbol ",(" | نماد دیگر "))+(string)fSym;
   if(fMag>0) m+=L(" | other magic ",(" | مجیک دیگر "))+(string)fMag;
   if(done+fail+hold+fSym+fMag==0) m=L("No positions to close","معامله‌ای برای بستن نیست");
   if(fSym+fMag>0) Print("AysaTrade: positions of other symbols / magics are skipped; turn on All symbols / All magics on the Close page to include them");
   if(fail==0) ShowMsg(m,(fSym+fMag+hold)>0);
   if(Tg("t_ashot")) Shot();
  }

// kind 0 buystop 1 buylimit 2 sellstop 3 selllimit 4 any stop 5 any limit 6 all
bool KindHit(long t,int kind)
  {
   switch(kind)
     {
      case 0: return t==ORDER_TYPE_BUY_STOP;
      case 1: return t==ORDER_TYPE_BUY_LIMIT;
      case 2: return t==ORDER_TYPE_SELL_STOP;
      case 3: return t==ORDER_TYPE_SELL_LIMIT;
      case 4: return t==ORDER_TYPE_BUY_STOP||t==ORDER_TYPE_SELL_STOP;
      case 5: return t==ORDER_TYPE_BUY_LIMIT||t==ORDER_TYPE_SELL_LIMIT;
     }
   return (t==ORDER_TYPE_BUY_STOP||t==ORDER_TYPE_SELL_STOP||t==ORDER_TYPE_BUY_LIMIT||t==ORDER_TYPE_SELL_LIMIT);
  }

void DelPend(int kind)
  {
   for(int i=OrdersTotal()-1;i>=0;i--)
     {
      ulong tk=OrderGetTicket(i); if(tk==0) continue;
      if(!Pass(OrderGetString(ORDER_SYMBOL),OrderGetInteger(ORDER_MAGIC))) continue;
      if(!KindHit(OrderGetInteger(ORDER_TYPE),kind)) continue;
      if(!g_trade.OrderDelete(tk)) ShowMsg("Delete failed #"+(string)tk,true);
     }
   for(int k=ArraySize(g_vp)-1;k>=0;k--)
     {
      string s=SymOf(g_vp[k].sym);
      if(Tg("t_symall")||s==_Symbol) if(KindHit(g_vp[k].type,kind)) DelVPat(k);
     }
  }

bool CloseTicket(ulong tk,bool say=false)
  {
   if(!HoldOK(tk)) return false;
   string s=PositionGetString(POSITION_SYMBOL);
   g_trade.SetTypeFillingBySymbol(s); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
   if(g_trade.PositionClose(tk)) return true;
   if(say) ShowMsg("Close failed #"+(string)tk+": "+g_trade.ResultRetcodeDescription(),true);
   return false;
  }

//---------------------------------------------------------------- entry price / fields / order type
double EntryPrice()
  {
   string s=_Symbol; double pt=PtOf(s), ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
   bool buy=(g_ldir>0);
   if(g_ot==0) return buy?ask:bid;
   if(g_epx>0) return g_epx;
   double off=g_ent*pt;
   return buy?(g_ot==1?ask+off:ask-off):(g_ot==1?bid-off:bid+off);
  }

// pending entry fixed at g_epx: Stop or Limit depends on side of market
void RetypePending()
  {
   if(g_ot==0 || g_epx<=0) return;
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK), bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   bool buy=(g_ldir>0);
   int nt=buy?((g_epx>ask)?1:2):((g_epx<bid)?1:2);
   if(nt!=g_ot) { g_ot=nt; RefreshActs(); }
  }

// user moved the entry: market when snapped (magnet) or touching price, otherwise Stop / Limit automatically
void SetEntryPrice(double p,bool snap=false)
  {
   string s=_Symbol; double pt=PtOf(s), ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
   bool buy=(g_ldir>0);
   double mk=buy?ask:bid;
   if(snap || MathAbs(p-mk)<=2*pt) { g_ot=0; g_epx=0; }
   else
     {
      g_epx=p; g_ent=MathAbs(p-mk)/pt;
      g_ot=buy?((p>ask)?1:2):((p<bid)?1:2);
     }
   RefreshActs();
  }

void RefreshFields()
  {
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s);
   if(!g_pm)
     {
      SetT("e_sl",DoubleToString(g_sl,0)); SetT("e_tp",DoubleToString(g_tp,0)); SetT("e_entry",DoubleToString(g_ent,0));
      return;
     }
   bool buy=(g_ldir>0); double e=EntryPrice();
   SetT("e_entry",DoubleToString(e,dg));
   SetT("e_sl",DoubleToString(buy?e-g_sl*pt:e+g_sl*pt,dg));
   SetT("e_tp",DoubleToString(buy?e+g_tp*pt:e-g_tp*pt,dg));
  }

bool g_lkE=false, g_lkS=false, g_lkT=false;   // plan locks (entry / SL / TP), each one separate
double g_lkSp=0, g_lkTp=0;                     // locked SL / TP prices

void SyncRR()
  {
   bool rr=Tg("t_rr");
   SetRO("e_tp",rr && !g_lkT);
   if(rr && !g_lkT)
     {
      double rsl=Ed("e_rsl"); if(rsl<=0) rsl=1;
      g_tp=g_sl*Ed("e_rtp")/rsl;
     }
   RefreshFields();
  }

// keep the locked prices in step when the user types a new SL / TP
void RelockFromFields()
  {
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s); bool buy=(g_ldir>0); double e=EntryPrice();
   if(g_lkS) g_lkSp=(g_sl>0)?NormalizeDouble(buy?e-g_sl*pt:e+g_sl*pt,dg):0;
   if(g_lkT) g_lkTp=(g_tp>0)?NormalizeDouble(buy?e+g_tp*pt:e-g_tp*pt,dg):0;
   if(g_lkS && g_lkSp<=0) g_lkS=false;
   if(g_lkT && g_lkTp<=0) g_lkT=false;
  }

void ParseField(string id)
  {
   double v=Ed(id), pt=PtOf(_Symbol);
   if(!g_pm)
     {
      v=MathAbs(v);
      if(id=="e_sl") g_sl=v;
      else if(id=="e_tp") g_tp=v;
      else if(id=="e_entry") { g_ent=v; g_epx=0; }
     }
   else
     {
      double e=EntryPrice();
      if(id=="e_entry") SetEntryPrice(v);
      else if(id=="e_sl") { if(v!=e) g_ldir=(v<e)?1:-1; g_sl=MathAbs(e-v)/pt; }
      else if(id=="e_tp") { if(v!=e) g_ldir=(v>e)?1:-1; g_tp=MathAbs(e-v)/pt; }
      RetypePending();
     }
   if(id=="e_sl" || id=="e_tp") { SyncRR(); RelockFromFields(); }
   SyncRR();
  }

//---------------------------------------------------------------- chart visuals (draggable objects)
// drag vertically = change price, drag horizontally = move the box left / right
// chart box width: 290 full, 132 in the compact mode (v2.6.1)
int VWd() { return g_cmp?132:290; }
#define VH 18
int g_tn=0;                        // visuals drawn in the current pass
// ---- v2.5.0: cache of the chart visuals (TA_X*) this panel created, with the properties it last sent.
// Replaces one synchronous ObjectFind per object per pass (ms each on macOS/Wine) and the resending of ~10
// unchanged properties; it also gives the boxes' rectangles to VDragStart without ObjectGetInteger.
// Valid because every TA_ object is deleted in OnInit / Relang (VcReset) and TA_X objects only by SweepV.
CHashMap<string,int> g_vcm;
string vc_nm[]; int vc_x[],vc_y[],vc_w[],vc_h[],vc_vis[],vc_fs[]; color vc_bg[],vc_fg[]; string vc_tx[],vc_tp[]; double vc_pr[]; uint vc_gen[];
int    vc_n=0, vc_free[], vc_nf=0; uint g_vgen=1;
int VcFind(string nm) { int k=-1; return g_vcm.TryGetValue(nm,k)?k:-1; }
int VcAdd(string nm)
  {
   int k;
   if(vc_nf>0) k=vc_free[--vc_nf];
   else
     {
      k=vc_n++;
      if(vc_n>ArraySize(vc_nm))
        {
         int m=vc_n+64;
         ArrayResize(vc_nm,m); ArrayResize(vc_x,m); ArrayResize(vc_y,m); ArrayResize(vc_w,m); ArrayResize(vc_h,m); ArrayResize(vc_vis,m);
         ArrayResize(vc_fs,m); ArrayResize(vc_bg,m); ArrayResize(vc_fg,m); ArrayResize(vc_tx,m); ArrayResize(vc_tp,m); ArrayResize(vc_pr,m); ArrayResize(vc_gen,m);
        }
     }
   vc_nm[k]=nm; vc_x[k]=INT_MIN; vc_y[k]=INT_MIN; vc_w[k]=INT_MIN; vc_h[k]=INT_MIN; vc_vis[k]=-1; vc_fs[k]=-1;
   vc_bg[k]=clrNONE; vc_fg[k]=clrNONE; vc_tx[k]="~unset~"; vc_tp[k]="~unset~"; vc_pr[k]=-1; vc_gen[k]=0;
   g_vcm.Add(nm,k);
   return k;
  }
void VcDel(int k)
  {
   if(k<0 || vc_nm[k]=="") return;
   ObjectDelete(0,vc_nm[k]); g_vcm.Remove(vc_nm[k]); vc_nm[k]="";
   if(vc_nf>=ArraySize(vc_free)) ArrayResize(vc_free,vc_nf+64);
   vc_free[vc_nf++]=k;
  }
string g_vpress="";                 // chart visual button clicked (its pressed state is cleared on the next pass)
string g_plPrev[]; int g_plPrevN=0;  // parts-plan level lines drawn last second (DrawLevels)
// once a minute: if the chart visuals were deleted from outside (a script, "delete all objects"), forget the cache
// so the next pass creates them again (one synchronous ObjectFind a minute instead of one per object per pass)
void VcCheck()
  {
   for(int k=0;k<vc_n;k++)
     {
      if(vc_nm[k]=="") continue;
      if(ObjectFind(0,vc_nm[k])>=0) return;
      ObjectsDeleteAll(0,"TA_X"); g_vcm.Clear(); vc_n=0; vc_nf=0;
      UpdateLines();
      return;
     }
  }
void VcReset() { g_vcm.Clear(); vc_n=0; vc_nf=0; g_plPrevN=0; ArrayResize(g_dl,0); g_dwOn=false; g_dwlOn=false; }   // after ObjectsDeleteAll(0,"TA_")
// registry of draggable buttons: kind 1 plan entry, 2 plan SL, 3 plan TP, 5 item SL, 6 item TP,
//                                7 pending entry, 8 position entry (x only), 9 virtual pending entry
// src: 0 position, 1 pending order, 2 virtual pending
string r_nm[160]; int r_kind[160]; ulong r_tk[160]; int r_src[160]; bool r_lk[160]; string r_key[160]; int r_n=0;
bool   g_vdrag=false, g_vmoved=false, g_vlk=false;
int    g_vaxis=0;                  // 1 = sideways (box position only), 2 = vertical (price)
string g_vnm="", g_vkey="";
int    g_vkind=0, g_vsrc=0; ulong g_vtk=0;
int    g_vmx0=0, g_vmy0=0, g_voy0=0, g_vix0=0, g_vlx=0, g_vly=0;
string g_vgrp[12]; int g_vgx[12]; int g_vgn=0;
string g_pvKey=""; int g_pvKind=0; double g_pvPrice=0; int g_pvX=-1;
int    g_pvx=-1;                              // plan box x (-1 = default)
// part TP levels moved with the mouse on the Lines tool: distance in points for the NEXT order only (0 = Parts page).
// Kept for the order in GV TA_P<k>_<ticket> and read by CreatePlan; the Parts page settings are never changed.
double g_ppo[6], g_pps[6];          // TP levels / SL levels (v2.6.2)
void PpoReset() { ArrayInitialize(g_ppo,0); ArrayInitialize(g_pps,0); }
string PartGV(bool isTP,int k,ulong key) { return (isTP?"TA_P":"TA_S")+IntegerToString(k)+"_"+(string)key; }
void PpoSave(ulong key)
  {
   if(key==0 || !Tg("t_lines")) return;
   for(int k=1;k<=5;k++)
     {
      if(Tg("t_tpp") && g_ppo[k]>0) GlobalVariableSet(PartGV(true,k,key),g_ppo[k]);
      if(Tg("t_slp") && g_pps[k]>0) GlobalVariableSet(PartGV(false,k,key),g_pps[k]);
     }
  }

// ---- v2.6.0: MetaTrader's own SL / TP / pending-order lines can be dragged with the mouse even through the objects
// of an EA. A press on the dashboard header (or on a chart box of the EA) that happened to lie on such a line grabbed
// the line too: it moved together with the dashboard and the terminal changed the level at the broker (seen in the
// Journal as a "modify" with no matching line of the EA in the Experts tab; a drag of an EA box sent two modifies).
// While the mouse is over the dashboard, a drop-down list, the trade menu or a chart box of the EA, and during every
// drag of the EA, the chart option "drag trade levels" is switched off; it is switched on again when the mouse leaves.
// Nothing is touched when the user keeps the option off. GV TAdtl_<chart id> marks a chart whose option the EA has
// switched off (so it is given back at the next start if the terminal was closed meanwhile).
int  g_ax[400]; int g_ay[400]; int g_aw[400]; int g_ah[400]; int g_an=0;   // areas of the EA's chart boxes and menu (layout pixels), refilled by DrawVisuals
bool g_lvOrig=true, g_lvOff=false;
string LvGV() { return "TAdtl_"+(string)ChartID(); }
void LvInit()
  {
   g_lvOff=false;
   if(GlobalVariableCheck(LvGV())) { GlobalVariableDel(LvGV()); ChartSetInteger(0,CHART_DRAG_TRADE_LEVELS,true); g_lvOrig=true; }
   else g_lvOrig=(bool)ChartGetInteger(0,CHART_DRAG_TRADE_LEVELS);
  }
void LvGuard(bool over)
  {
   if(over==g_lvOff || !g_lvOrig) return;
   g_lvOff=over;
   if(over) GlobalVariableSet(LvGV(),1); else GlobalVariableDel(LvGV());
   ChartSetInteger(0,CHART_DRAG_TRADE_LEVELS,!over);
  }
void AreaAdd(int x,int y,int w,int h) { if(g_an<400) { g_ax[g_an]=x; g_ay[g_an]=y; g_aw[g_an]=w; g_ah[g_an]=h; g_an++; } }
bool OverArea(int x,int y)
  {
   for(int i=0;i<g_an;i++) if(x>=g_ax[i]-2 && x<=g_ax[i]+g_aw[i]+2 && y>=g_ay[i]-2 && y<=g_ay[i]+g_ah[i]+2) return true;
   return false;
  }

void HL(string nm,double price,color c,string txt,bool sel,bool exists=false)
  {
   if(!exists)
     {
      ObjectCreate(0,nm,OBJ_HLINE,0,0,price);
      ObjectSetInteger(0,nm,OBJPROP_STYLE,STYLE_DASHDOT);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
     }
   // v2.6.3 (owner's report): in the background like the other lines of the EA. With BACK=false the partial-close
   // lines (TP1-5 / SL1-5 of open trades) were drawn over the dashboard. Set on every call: also fixes old lines.
   ObjectSetInteger(0,nm,OBJPROP_BACK,true);
   ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,sel);
   ObjectSetInteger(0,nm,OBJPROP_SELECTED,sel);
   ObjectSetInteger(0,nm,OBJPROP_COLOR,c);
   ObjectSetString(0,nm,OBJPROP_TEXT,txt);
   ObjectSetString(0,nm,OBJPROP_TOOLTIP,txt);     // v2.6.2: readable without "Show object descriptions"
   ObjectSetDouble(0,nm,OBJPROP_PRICE,price);
  }

// v2.6.3 (owner's choice): the boxes start in the middle of the chart, so they do not cover the last candles
// (was: near the right edge). A box moved with the mouse keeps its own place.
int XMargin() { return Tg("t_age")?81:50; }      // room right of the box: lock / "..." (+ trade age box)
// The Lines tool (plan) and the trades / orders sit side by side around the middle - plan on the left, trades on
// the right - so that they do not cover each other when both are shown (owner's report from the doc screenshot).
int VX(bool plan=false)
  {
   int g=VWd()+XMargin(), gap=20, w=g_cw, x=(w-2*g-gap)/2, mn=g_px+PWc()+12;
   if(x<mn) x=mn;
   return plan?x:x+g+gap;
  }

int ClampX(int x)
  {
   int cw=g_cw;
   if(x>cw-VWd()-XMargin()) x=cw-VWd()-XMargin();
   if(x<0) x=0;
   return x;
  }

// v2.6.7: where the Lines box opens: its default place, or the nearest place where it covers no box of a trade / order of this
// chart (an order takes over the place of the Lines box, so the next Lines box would open exactly on it). Only the Lines box
// looks for a place; the boxes of trades and orders stay. No free place: the one that covers the fewest boxes
void UsedX(int &a[],ulong id)
  {
   string n="TA_VX_"+(string)id; int k=ArraySize(a); ArrayResize(a,k+1);
   a[k]=ClampX(GlobalVariableCheck(n)?(int)GlobalVariableGet(n):VX());
  }
int PlanFreeX()
  {
   int d=ClampX(VX(true)), w=VWd()+XMargin(), gap=8, mx=g_cw-w, mn=(int)MathMin(d,g_px+PWc()+12);
   if(!Tg("t_posvis")) return d;                          // no boxes on the chart
   int a[]; ArrayResize(a,0);
   for(int i=PositionsTotal()-1;i>=0;i--)
     { ulong tk=PositionGetTicket(i); if(tk>0 && PositionGetString(POSITION_SYMBOL)==_Symbol && (Tg("t_idall") || PositionGetInteger(POSITION_MAGIC)==(long)InpMagic)) UsedX(a,tk); }
   for(int i=OrdersTotal()-1;i>=0;i--)
     { ulong tk=OrderGetTicket(i); if(tk>0 && OrderGetString(ORDER_SYMBOL)==_Symbol && (Tg("t_idall") || OrderGetInteger(ORDER_MAGIC)==(long)InpMagic)) UsedX(a,tk); }
   for(int i=0;i<ArraySize(g_vp);i++) if(SymOf(g_vp[i].sym)==_Symbol) UsedX(a,(ulong)g_vp[i].id);
   int n=ArraySize(a), best=d, bh=-1;
   for(int c=-1;c<2*n;c++)                                // the default place, then right and left of every box
     {
      int x=(c<0)?d:((c%2==0)?a[c/2]+w+gap:a[c/2]-w-gap), h=0;
      if(c>=0 && (x<mn || x>mx)) continue;
      for(int j=0;j<n;j++) if(MathAbs(x-a[j])<w) h++;
      if(bh<0 || h<bh || (h==bh && MathAbs(x-d)<MathAbs(best-d))) { best=x; bh=h; }
     }
   return best;
  }

// v2.6.7 (owner's rule): the box of a trade / order never moves by itself, only with the mouse. The default place is therefore
// stored the first time the box is drawn (before, it was computed on every pass, so it moved with the panel or the chart width).
// ClampX only keeps a box visible on a narrower chart; the stored place does not change and comes back with the width.
int ItemX(string key)
  {
   int x=-1;
   if(key=="PLAN") x=g_pvx;
   else if(g_vdrag && g_vmoved && key==g_pvKey && g_pvX>=0) x=g_pvX;          // live position while dragging
   else if(GlobalVariableCheck("TA_VX_"+StringSubstr(key,1))) x=(int)GlobalVariableGet("TA_VX_"+StringSubstr(key,1));
   if(x<0)
     {
      x=(key=="PLAN")?PlanFreeX():ClampX(VX());
      if(g_cw>=VWd()+XMargin()+100) SetItemX(key,x);      // not while the chart has no real size
     }
   return ClampX(x);
  }

void SetItemX(string key,int x)
  {
   x=ClampX(x);
   if(key=="PLAN") g_pvx=x; else GvSet("TA_VX_"+StringSubstr(key,1),x);
  }
// v2.6.7: a triggered virtual order gets a new ticket; its box stays exactly where it was. On a netting account the position
// may have been open before: then it keeps its own place
bool KeepsX(ulong to) { return AccountInfoInteger(ACCOUNT_MARGIN_MODE)!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING && GlobalVariableCheck("TA_VX_"+(string)to); }
// v2.6.7 (owner's report): an order sent while the Lines box is shown takes over the place of that box (before, the Lines box
// disappeared and the order's box appeared at the default place, right of the middle). Not for Time tasks
void PlanItemX(ulong to,string cmt)
  {
   if(to==0 || !Tg("t_lines") || cmt=="TimeMgr" || KeepsX(to)) return;
   GvSet("TA_VX_"+(string)to,ItemX("PLAN"));
  }
void MoveItemX(ulong from,ulong to)
  {
   string a="TA_VX_"+(string)from, b="TA_VX_"+(string)to;
   if(from==0 || to==0 || !GlobalVariableCheck(a)) return;
   if(!KeepsX(to)) GvSet(b,GlobalVariableGet(a));
   GlobalVariableDel(a);
  }

// price -> y; levels outside the visible chart are pinned to the top / bottom edge (off = -1 / +1)
// v2.5.0: during a drawing pass the price scale is read once (2 calls) and y is computed from it, instead of one
// synchronous ChartTimePriceToXY per level (3 per trade / order)
bool g_pyOn=false; double g_pyMax=0, g_pyMin=0; int g_pyH=0;
void PYBegin()
  {
   g_pyMax=ChartGetDouble(0,CHART_PRICE_MAX,0); g_pyMin=ChartGetDouble(0,CHART_PRICE_MIN,0);
   g_pyH=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   g_pyOn=(g_pyMax>g_pyMin && g_pyH>0);
  }
bool PYc(double price,int &y,int &off)
  {
   if(g_pyOn)
     {
      off=0;
      y=UN((int)MathRound((g_pyMax-price)/(g_pyMax-g_pyMin)*g_pyH));
      if(y<0) off=-1; else if(y>g_ch) off=1;
      return true;
     }
   off=0; int x=0; datetime t=iTime(_Symbol,PERIOD_CURRENT,0);
   if(t<=0) return false;
   if(!ChartTimePriceToXY(0,0,t,price,x,y)) return false;
   x=UN(x); y=UN(y);
   int h=g_ch;
   if(y<0) off=-1; else if(y>h) off=1;
   return true;
  }

string Arrow(int off) { return ""; }

double YP(int y)
  {
   datetime t; double p=0; int sw=0;
   if(!ChartXYToTimePrice(0,SC(200),SC(y),sw,t,p)) return 0;
   return p;
  }

void RegV(string nm,int kind,ulong tk,int src,bool lock,string key)
  {
   if(r_n>=160) return;
   r_nm[r_n]=nm; r_kind[r_n]=kind; r_tk[r_n]=tk; r_src[r_n]=src; r_lk[r_n]=lock; r_key[r_n]=key; r_n++;
  }

// cut the part of a chart visual that lies under the dashboard; false = completely covered
// parts of a rectangle that are NOT under the dashboard (up to 4 pieces: above, below, left, right)
int OutsidePanel(int x,int y,int w,int h,int &px[],int &py[],int &pw[],int &ph[])
  {
   ArrayResize(px,4); ArrayResize(py,4); ArrayResize(pw,4); ArrayResize(ph,4);
   int L=g_px-1, R=g_px+PWc()+1, T=g_py-1, B=g_py+g_panelH+1, n=0;
   if(y+h<=T || y>=B || x+w<=L || x>=R) { px[0]=x; py[0]=y; pw[0]=w; ph[0]=h; return 1; }
   if(y<T)   { px[n]=x; py[n]=y; pw[n]=w; ph[n]=T-y; n++; }
   if(y+h>B) { px[n]=x; py[n]=B; pw[n]=w; ph[n]=y+h-B; n++; }
   int y0=MathMax(y,T), y1=MathMin(y+h,B);
   if(y1>y0)
     {
      if(x<L)   { px[n]=x; py[n]=y0; pw[n]=L-x;     ph[n]=y1-y0; n++; }
      if(x+w>R) { px[n]=R; py[n]=y0; pw[n]=x+w-R;   ph[n]=y1-y0; n++; }
     }
   return n;
  }

void VObjRaw(string nm,ENUM_OBJECT t,int x,int y,int w,int h,string txt,color bg,color fg,string tip,bool back,bool vis,int fs=8)
  {
   int k=VcFind(nm);
   if(k<0)
     {
      k=VcAdd(nm);
      ObjectCreate(0,nm,t,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      ObjectSetString(0,nm,OBJPROP_FONT,"Segoe UI Semibold");
      ObjectSetInteger(0,nm,OBJPROP_BACK,back);
      ObjectSetInteger(0,nm,OBJPROP_ZORDER,back?0:20);
      if(t==OBJ_RECTANGLE_LABEL) ObjectSetInteger(0,nm,OBJPROP_BORDER_TYPE,BORDER_FLAT);
     }
   // only what changed since the last pass is sent to the chart
   if(vc_fs[k]!=fs) { vc_fs[k]=fs; ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(fs)); }
   if(vc_x[k]!=x) { vc_x[k]=x; ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,SC(x)); }
   if(vc_y[k]!=y) { vc_y[k]=y; ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,SC(y)); }
   if(vc_w[k]!=w) { vc_w[k]=w; ObjectSetInteger(0,nm,OBJPROP_XSIZE,SC(w)); }
   if(vc_h[k]!=h) { vc_h[k]=h; ObjectSetInteger(0,nm,OBJPROP_YSIZE,SC(h)); }
   color fc=(t==OBJ_BUTTON)?fg:bg;
   if(vc_bg[k]!=bg) { vc_bg[k]=bg; ObjectSetInteger(0,nm,OBJPROP_BGCOLOR,bg); if(t==OBJ_BUTTON) ObjectSetInteger(0,nm,OBJPROP_BORDER_COLOR,bg); }
   if(vc_fg[k]!=fc) { vc_fg[k]=fc; ObjectSetInteger(0,nm,OBJPROP_COLOR,fc); }
   if(t==OBJ_BUTTON)
     {
      if(vc_tx[k]!=txt) { vc_tx[k]=txt; ObjectSetString(0,nm,OBJPROP_TEXT,txt); }
      if(!g_vdrag && g_vpress==nm) { ObjectSetInteger(0,nm,OBJPROP_STATE,false); g_vpress=""; }   // a click left the button pressed
     }
   string tp=(tip=="")?"\n":tip;
   if(vc_tp[k]!=tp) { vc_tp[k]=tp; ObjectSetString(0,nm,OBJPROP_TOOLTIP,tp); }
   int vv=vis?1:0;
   if(vc_vis[k]!=vv) { vc_vis[k]=vv; ObjectSetInteger(0,nm,OBJPROP_TIMEFRAMES,vis?OBJ_ALL_PERIODS:OBJ_NO_PERIODS); }
   vc_gen[k]=g_vgen; g_tn++;
   if(vis && !back) AreaAdd(x,y,w,h);                 // boxes, buttons and the menu (not the zones behind the candles)
  }

// chart visual: the part outside the chart window and the part under the dashboard are hidden
void VObj(string nm,ENUM_OBJECT t,int x,int y,int w,int h,string txt,color bg,color fg,string tip,bool back,int fs=8)
  {
   if(StringFind(nm,"TA_XM_")==0) { VObjRaw(nm,t,x,y,w,h,txt,bg,fg,tip,back,true,fs); return; }
   int ch=g_ch;
   if(y<0) { h+=y; y=0; }
   if(y+h>ch) h=ch-y;
   if(h<=0) { VObjRaw(nm,t,x,0,w,1,txt,bg,fg,tip,back,false,fs); return; }
   int px[],py[],pw[],ph[];
   int n=OutsidePanel(x,y,w,h,px,py,pw,ph);
   if(n==0) { VObjRaw(nm,t,x,y,w,h,txt,bg,fg,tip,back,false,fs); return; }
   if(t==OBJ_BUTTON)
     {
      int b=0; for(int k=1;k<n;k++) if(pw[k]*ph[k]>pw[b]*ph[b]) b=k;   // a button keeps its biggest visible piece
      VObjRaw(nm,t,px[b],py[b],pw[b],ph[b],txt,bg,fg,tip,back,true,fs);
      return;
     }
   VObjRaw(nm,t,px[0],py[0],pw[0],ph[0],txt,bg,fg,tip,back,true,fs);
   for(int k=1;k<n;k++) VObjRaw(nm+"~"+IntegerToString(k),t,px[k],py[k],pw[k],ph[k],txt,bg,fg,tip,back,true,fs);
  }

void LockBtn(string nm,int x,int y,bool lk,string tip)
  {
   VObj(nm,OBJ_BUTTON,x,y,18,VH,"L",lk?g_pal[g_th].lockOn:g_pal[g_th].lockOff,lk?clrBlack:clrWhite,tip,false);
  }

double LevelMoney(string s,bool buy,double vol,double from,double to)
  {
   double pr=0;
   if(!OrderCalcProfit(buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,vol,from,to,pr)) pr=0;
   return pr;
  }

string LvlTxt(string tag,double pts,double money,double bal,string cu,string px)
  {
   return StringFormat("%s %.0f | %.2f %s | %.2f%% | %s",tag,pts,money,cu,bal>0?money/bal*100.0:0.0,px);
  }

// ---- live drag preview of a position / order (applied to the broker only on mouse release)

// thin dashed guide line behind the visual, so the level stays visible where the boxes cover the candles
void GuideLine(string nm,double price,color c=clrNONE)
  {
   if(price<=0) return;
   if(c==clrNONE) c=g_pal[g_th].guide;
   int k=VcFind(nm);
   if(k<0)
     {
      k=VcAdd(nm);
      ObjectCreate(0,nm,OBJ_HLINE,0,0,price);
      ObjectSetInteger(0,nm,OBJPROP_STYLE,STYLE_DOT);
      ObjectSetInteger(0,nm,OBJPROP_WIDTH,1);
      ObjectSetInteger(0,nm,OBJPROP_BACK,true);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      ObjectSetString(0,nm,OBJPROP_TEXT,"");
      ObjectSetString(0,nm,OBJPROP_TOOLTIP,"\n");
     }
   if(vc_fg[k]!=c)     { vc_fg[k]=c; ObjectSetInteger(0,nm,OBJPROP_COLOR,c); }
   if(vc_pr[k]!=price) { vc_pr[k]=price; ObjectSetDouble(0,nm,OBJPROP_PRICE,price); }
   vc_gen[k]=g_vgen; g_tn++;
  }

// v2.6.1 compact chart boxes: money with its sign, R:R as 1:3
string Sgn(double m) { return (m>=0?"+":"")+DoubleToString(m,2); }
string RRs(double op,double sl,double tp)
  {
   if(sl<=0 || tp<=0) return "";
   double r=MathAbs(op-sl); if(r<=0) return "";
   return " "+ShortToString(0x00B7)+" 1:"+Fmt(NormalizeDouble(MathAbs(tp-op)/r,1));
  }
// compact mode: the short text on the box, the full text in front of the tooltip
string CmpTip(string full,string tip) { return g_cmp?full+"\n"+tip:tip; }

// reward : risk text
string RRtxt(double op,double sl,double tp)
  {
   if(sl<=0 || tp<=0) return "";
   double r=MathAbs(op-sl); if(r<=0) return "";
   return " | 1:"+DoubleToString(MathAbs(tp-op)/r,2);
  }

// Lines switched on: entry = market price, SL from the user's price / distance, TP from RR (or the user's TP)
void ResetPlan()
  {
   string s=_Symbol; double pt=PtOf(s), ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
   g_ot=0; g_epx=0; g_lkE=false; g_lkS=false; g_lkT=false; g_pvx=-1; PpoReset();
   if(g_pm && pt>0)
     {
      double ps=Ed("e_sl"), ptp=Ed("e_tp");
      if(ps>0 && ps<bid)      { g_ldir=1;  g_sl=(ask-ps)/pt; }
      else if(ps>0 && ps>ask) { g_ldir=-1; g_sl=(ps-bid)/pt; }
      if(!Tg("t_rr") && ptp>0)
        {
         if(g_ldir>0 && ptp>ask) g_tp=(ptp-ask)/pt;
         if(g_ldir<0 && ptp<bid) g_tp=(bid-ptp)/pt;
        }
     }
   RefreshActs();
   SyncRR();
  }

// ---- planning visual (green / red): entry, SL, TP + zones, one lock per level
void DrawPlan()
  {
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s);
   double osl=g_sl, otp=g_tp; int odir=g_ldir;
   double e=EntryPrice();
   // a locked level fixes the side of the trade
   if(g_lkS && g_lkSp>0 && MathAbs(g_lkSp-e)>pt/2) g_ldir=(g_lkSp<e)?1:-1;
   else if(g_lkT && g_lkTp>0 && MathAbs(g_lkTp-e)>pt/2) g_ldir=(g_lkTp>e)?1:-1;
   bool buy=(g_ldir>0);
   RetypePending();
   e=NormalizeDouble(EntryPrice(),dg);
   if(g_lkS && g_lkSp>0) g_sl=MathAbs(e-g_lkSp)/pt;
   if(g_lkT && g_lkTp>0) { double d=(buy?g_lkTp-e:e-g_lkTp)/pt; g_tp=(d>0)?d:0; }
   else if(Tg("t_rr")) { double rsl=Ed("e_rsl"); if(rsl<=0) rsl=1; g_tp=g_sl*Ed("e_rtp")/rsl; }
   if(MathAbs(osl-g_sl)>0.4 || MathAbs(otp-g_tp)>0.4 || odir!=g_ldir) RefreshFields();

   double lot=Tg("t_lot")?CalcLot(s,buy,g_sl):NormLot(s,Ed("e_lot"));
   double bal=AccountInfoDouble(ACCOUNT_BALANCE), risk=(g_sl>0)?LossPerLot(s,buy,g_sl)*lot:0; string cu=Cur();
   Pal pp=g_pal[g_th]; color c=buy?pp.vBuy:pp.vSell;
   int ix=ItemX("PLAN");
   int ye=0, oe=0; if(!PYc(e,ye,oe)) return;
   string tn=(g_ot==0)?(buy?"Buy":"Sell"):((buy?"Buy ":"Sell ")+(g_ot==1?"Stop":"Limit"));
   double slP=(g_sl>0)?NormalizeDouble(buy?e-g_sl*pt:e+g_sl*pt,dg):0;
   double tpP=(g_tp>0)?NormalizeDouble(buy?e+g_tp*pt:e-g_tp*pt,dg):0;
   int yt=0, ot=0, ys=0, os=0; bool hasT=(tpP>0 && PYc(tpP,yt,ot)), hasS=(slP>0 && PYc(slP,ys,os));
   if(hasT) VObj("TA_XZ_PLAN_T",OBJ_RECTANGLE_LABEL,ix,MathMin(ye,yt),VWd(),MathMax(1,MathAbs(yt-ye)),"",pp.zTP,pp.zTP,"",true);
   if(hasS) VObj("TA_XZ_PLAN_S",OBJ_RECTANGLE_LABEL,ix,MathMin(ye,ys),VWd(),MathMax(1,MathAbs(ys-ye)),"",pp.zSL,pp.zSL,"",true);
   string ef=StringFormat("%s | %.2f | %.2f %s%s | %s",tn,lot,risk,cu,RRtxt(e,slP,tpP),DoubleToString(e,dg));
   VObj("TA_XB_PLAN_E",OBJ_BUTTON,ix,ye-VH/2,VWd(),VH,Arrow(oe)+(g_cmp?StringFormat("%s %.2f%s",tn,lot,RRs(e,slP,tpP)):ef),c,clrWhite,
        CmpTip(ef,L("Entry. Up/down: becomes Stop/Limit (near the current price it snaps to Market). Left/right: moves the box","نقطه ورود. بالا/پایین: تبدیل به Stop/Limit (نزدیک قیمت فعلی، مگنت به Market). چپ/راست: جابه‌جایی کادر")),false);
   RegV("TA_XB_PLAN_E",1,0,-1,g_lkE,"PLAN");
   GuideLine("TA_XH_PLAN_E",e); GuideLine("TA_XH_PLAN_S",slP); GuideLine("TA_XH_PLAN_T",tpP);
   VObj("TA_XR_PLAN",OBJ_BUTTON,ix+VWd()+3,ye-VH/2,18,VH,"R",g_pal[g_th].rBtn,clrWhite,L("Reverse: Buy <-> Sell (SL and TP distances are kept)","معکوس کردن: Buy به Sell و برعکس (فاصله SL و TP حفظ می‌شود)"),false);
   if(hasS)
     {
      double m=LossPerLot(s,buy,g_sl)*lot;
      string sf=LvlTxt("SL",g_sl,-m,bal,cu,DoubleToString(slP,dg));
      VObj("TA_XB_PLAN_S",OBJ_BUTTON,ix,ys-VH/2,VWd(),VH,Arrow(os)+(g_cmp?"SL  "+Sgn(-m):sf),c,clrWhite,CmpTip(sf,L("Stop loss. Drag to change","حد ضرر. برای تغییر بکشید")),false);
      RegV("TA_XB_PLAN_S",2,0,-1,g_lkS,"PLAN");
      LockBtn("TA_XL_PLAN_S",ix+VWd()+3,ys-VH/2,g_lkS,L("SL lock: does not change when the entry, the price or RR changes; can still be moved with the mouse","قفل SL: با جابه‌جایی ورود، تغییر قیمت یا RR تغییر نمی‌کند؛ با ماوس همچنان قابل جابه‌جایی است"));
     }
   if(hasT)
     {
      double pr=LevelMoney(s,buy,lot,e,tpP);
      bool tl=g_lkT || (Tg("t_rr") && g_lkS);   // with RR on and SL locked, TP follows SL
      string tf=LvlTxt("TP",g_tp,pr,bal,cu,DoubleToString(tpP,dg));
      VObj("TA_XB_PLAN_T",OBJ_BUTTON,ix,yt-VH/2,VWd(),VH,Arrow(ot)+(g_cmp?"TP  "+Sgn(pr):tf),c,clrWhite,CmpTip(tf,L("Take profit. Drag to change","حد سود. برای تغییر بکشید")),false);
      RegV("TA_XB_PLAN_T",3,0,-1,tl,"PLAN");
      LockBtn("TA_XL_PLAN_T",ix+VWd()+3,yt-VH/2,g_lkT,L("TP lock: does not change when the entry, the price or RR changes; can still be moved with the mouse","قفل TP: با جابه‌جایی ورود، تغییر قیمت یا RR تغییر نمی‌کند؛ با ماوس همچنان قابل جابه‌جایی است"));
     }
   // v2.6.0: partial-close TP levels of the Parts page (TP toggle on) are shown on the tool and can be dragged
   if(Tg("t_tpp"))
     {
      int nT=0, na=0;
      for(int k=1;k<=5;k++) if(Ed("e_tpp"+IntegerToString(k))>0) nT++;
      for(int k=1;k<=5;k++)
        {
         string ks=IntegerToString(k); double pc=Ed("e_tpp"+ks); if(pc<=0) continue;
         na++;
         double pts=Ed("e_tpd"+ks); if(g_ptU==1) pts*=g_sl;
         if(pts<=0 && g_tp>0) pts=g_tp*na/(nT+1);
         bool own=(g_ppo[k]>0); if(own) pts=g_ppo[k];          // moved with the mouse: this trade only
         if(pts<=0) continue;
         double lv=NormalizeDouble(buy?e+pts*pt:e-pts*pt,dg); int yl=0, ol=0;
         if(!PYc(lv,yl,ol) || ol!=0) continue;
         string nm="TA_XP_PLAN_"+ks;
         int plw=g_cmp?64:170;
         VObj(nm,OBJ_BUTTON,ix+VWd()-plw,yl-8,plw,16,g_cmp?"TP"+ks+" "+Fmt(pc)+"%"+(own?" *":""):"TP"+ks+"   "+Fmt(pc)+"%   |   "+DoubleToString(pts,0)+" pts"+(own?"  *":""),pp.prTP,clrWhite,
              L("Partial close level (Parts page). Drag up/down: changes it for THIS trade only (marked *); the Parts page settings stay as they are","سطح بستن جزئی (صفحه Parts). با کشیدن بالا/پایین فقط برای همین معامله عوض می‌شود (با علامت *)؛ تنظیمات صفحه Parts تغییر نمی‌کند"),false,7);
         RegV(nm,20+k,0,-1,false,"PLAN");
         GuideLine("TA_XH_PLAN_P"+ks,lv,pp.prTP);
        }
     }
   if(Tg("t_slp"))                                   // v2.6.2: partial-close SL levels on the tool too
     {
      int nS=0, na=0;
      for(int k=1;k<=5;k++) if(Ed("e_slp"+IntegerToString(k))>0) nS++;
      for(int k=1;k<=5;k++)
        {
         string ks=IntegerToString(k); double pc=Ed("e_slp"+ks); if(pc<=0) continue;
         na++;
         double pts=Ed("e_sld"+ks); if(g_ptU==1) pts*=g_sl;
         if(pts<=0 && g_sl>0) pts=g_sl*na/(nS+1);
         bool own=(g_pps[k]>0); if(own) pts=g_pps[k];
         if(pts<=0) continue;
         double lv=NormalizeDouble(buy?e-pts*pt:e+pts*pt,dg); int yl=0, ol=0;
         if(!PYc(lv,yl,ol) || ol!=0) continue;
         string nm="TA_XP_PLAN_S"+ks;
         int plw=g_cmp?64:170;
         VObj(nm,OBJ_BUTTON,ix+VWd()-plw,yl-8,plw,16,g_cmp?"SL"+ks+" "+Fmt(pc)+"%"+(own?" *":""):"SL"+ks+"   "+Fmt(pc)+"%   |   "+DoubleToString(pts,0)+" pts"+(own?"  *":""),pp.prSL,clrWhite,
              L("Partial close level on the loss side (Parts page). Drag up/down: changes it for THIS trade only (marked *)","سطح بستن جزئی در سمت ضرر (صفحه Parts). با کشیدن بالا/پایین فقط برای همین معامله عوض می‌شود (با علامت *)"),false,7);
         RegV(nm,25+k,0,-1,false,"PLAN");
         GuideLine("TA_XH_PLAN_Q"+ks,lv,pp.prSL);
        }
     }
  }

// ---- visual for open positions (blue / purple), pending orders (orange) and virtual pending (gold)
// ---- v2.6.2: partial-close levels of an open position / pending order, draggable (kind 31-35 TP1-5, 36-40 SL1-5)
// distance in points of a level of a pending order (not planned yet): Parts page, or the value dragged for this order
double PartPts(bool isTP,int k,ulong key,double tpD,double slD)
  {
   string pre=isTP?"e_tpp":"e_slp", ks=IntegerToString(k);
   if(!Tg(isTP?"t_tpp":"t_slp") || Ed(pre+ks)<=0) return 0;
   int n=0, a=0;
   for(int i=1;i<=5;i++) if(Ed(pre+IntegerToString(i))>0) { n++; if(i<=k) a++; }
   double pts=Ed((isTP?"e_tpd":"e_sld")+ks); if(g_ptU==1) pts*=slD;
   double base=isTP?tpD:slD;
   if(pts<=0 && base>0) pts=base*a/(n+1);
   string gv=PartGV(isTP,k,key); if(GlobalVariableCheck(gv)) pts=GlobalVariableGet(gv);
   return pts;
  }

void DrawParts(string key,ulong tk,int src,bool buy,double op,double sl,double tp,int ix)
  {
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s); if(pt<=0) return;
   int pi=(src==0)?FindPlan(tk):-1;
   if(src==0 && pi<0) return;
   Pal pp=g_pal[g_th];
   for(int side=0;side<2;side++)
      for(int k=1;k<=5;k++)
        {
         bool isTP=(side==0); string ks=IntegerToString(k), nmL=(isTP?"TP":"SL")+ks;
         int kind=(isTP?30:35)+k;
         double pc=0, lv=0;
         if(src==0)
           {
            int bit=1<<(k-1);
            if(((isTP?g_pl[pi].tpMask:g_pl[pi].slMask)&bit)!=0) continue;       // already executed
            pc=isTP?g_pl[pi].tpPct[k-1]:g_pl[pi].slPct[k-1];
            lv=isTP?g_pl[pi].tpPrice[k-1]:g_pl[pi].slPrice[k-1];
            if(pc<=0 || lv<=0) continue;
           }
         else
           {
            double pts=PartPts(isTP,k,tk,tp>0?MathAbs(tp-op)/pt:0,sl>0?MathAbs(sl-op)/pt:0);
            if(pts<=0) continue;
            pc=Ed((isTP?"e_tpp":"e_slp")+ks);
            lv=NormalizeDouble((buy==isTP)?op+pts*pt:op-pts*pt,dg);
           }
         if(g_vdrag && g_vmoved && key==g_pvKey && g_pvKind==kind && g_pvPrice>0) lv=g_pvPrice;
         int y=0, o=0; if(!PYc(lv,y,o) || o!=0) continue;
         double dist=MathAbs(lv-op)/pt;
         bool own=GlobalVariableCheck(PartGV(isTP,k,tk));
         string nm="TA_XP_"+key+(isTP?"_T":"_S")+ks;
         color c=isTP?pp.prTP:pp.prSL;
         int plw=g_cmp?64:170;
         VObj(nm,OBJ_BUTTON,ix,y-8,plw,16,g_cmp?nmL+" "+Fmt(pc)+"%"+(own?" *":""):nmL+"   "+Fmt(pc)+"%   |   "+DoubleToString(dist,0)+" pts"+(own?"  *":""),c,clrWhite,
              L("Partial close level of this trade. Drag up/down to change it","سطح بستن جزئی همین معامله. با ماوس بالا/پایین بکشید تا تغییر کند"),false,7);
         RegV(nm,kind,tk,src,false,key);
         GuideLine("TA_XH_"+key+(isTP?"_PT":"_PS")+ks,lv,c);
        }
  }

void MovePart(ulong tk,int src,int kind,double price)
  {
   bool isTP=(kind<=35); int k=isTP?kind-30:kind-35;
   string nmL=(isTP?"TP":"SL")+IntegerToString(k), s=_Symbol;
   double pt=PtOf(s), op=0, brk=0; bool buy=true;
   if(src==0)
     {
      if(!PositionSelectByTicket(tk)) return;
      op=PositionGetDouble(POSITION_PRICE_OPEN);
      buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      brk=PositionGetDouble(isTP?POSITION_TP:POSITION_SL);
     }
   else if(src==1)
     {
      if(!OrderSelect(tk)) return;
      op=OrderGetDouble(ORDER_PRICE_OPEN);
      long ty=OrderGetInteger(ORDER_TYPE); buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT);
      brk=OrderGetDouble(isTP?ORDER_TP:ORDER_SL);
     }
   else
     {
      int v=FindVP((int)tk); if(v<0) return;
      op=g_vp[v].price; buy=(g_vp[v].type==ORDER_TYPE_BUY_STOP||g_vp[v].type==ORDER_TYPE_BUY_LIMIT);
      brk=isTP?g_vp[v].tp:g_vp[v].sl;
     }
   int vi=FindVS(tk); if(vi>=0) brk=isTP?g_vs[vi].tp:g_vs[vi].sl;
   bool up=(buy==isTP);                             // the level lives above the entry
   double pts=MathRound((up?price-op:op-price)/pt);
   if(pts<1) { ShowMsg(L(nmL+" is on the wrong side of the entry - not changed",nmL+": سمت اشتباه نقطه ورود - تغییر نکرد"),true); return; }
   if(src==0)
     {
      double px=buy?SymbolInfoDouble(s,SYMBOL_BID):SymbolInfoDouble(s,SYMBOL_ASK);
      if(up?price<=px:price>=px) { ShowMsg(L(nmL+" is past the current price (it would close at once) - not changed",nmL+": از قیمت فعلی رد شده و فوراً می‌بست - تغییر نکرد"),true); return; }
      SyncData();                                   // take the latest plans of the other panels first
      int pi=FindPlan(tk); if(pi<0) return;
      if(((isTP?g_pl[pi].tpMask:g_pl[pi].slMask)&(1<<(k-1)))!=0) return;
      if(isTP) g_pl[pi].tpPrice[k-1]=price; else g_pl[pi].slPrice[k-1]=price;
      SyncData();
      PrintFormat("AysaTrade: %s of position #%I64u set by you to %s",nmL,tk,DoubleToString(price,DgOf(s)));
     }
   GlobalVariableSet(PartGV(isTP,k,tk),pts);
   if(brk>0 && (up?price>=brk:price<=brk))
      ShowMsg(L(nmL+" is beyond the "+(isTP?"TP":"SL")+" of the trade: the trade closes before it",nmL+": آن‌طرف "+(isTP?"TP":"SL")+" اصلی است و معامله قبل از آن بسته می‌شود"),true);
   else ShowMsg(nmL+" "+DoubleToString(price,DgOf(s)));
   if(src==0) DrawLevels();
  }

void DrawItem(string key,string tag,ulong tk,int src,bool buy,double op,double sl,double tp,double vol,double pl)
  {
   string s=_Symbol; int dg=DgOf(s); double pt=PtOf(s), bal=AccountInfoDouble(ACCOUNT_BALANCE); string cu=Cur();
   string id=StringSubstr(key,1);
   bool drag=(g_vdrag && g_vmoved && key==g_pvKey && g_pvPrice>0);
   if(drag)
     {
      if(g_pvKind==5) sl=g_pvPrice;
      else if(g_pvKind==6) tp=g_pvPrice;
      else if(g_pvKind==7 || g_pvKind==9) { double d=g_pvPrice-op; op=g_pvPrice; if(sl>0 && !LkS(tk)) sl=NormalizeDouble(sl+d,dg); if(tp>0 && !LkT(tk)) tp=NormalizeDouble(tp+d,dg); }
     }
   bool lkE=(src!=0) && GlobalVariableCheck("TA_LE_"+id), lkS=GlobalVariableCheck("TA_LS_"+id), lkT=GlobalVariableCheck("TA_LT_"+id);
   bool hv=GlobalVariableCheck("TA_HV_"+id);           // SL / TP display hidden
   Pal pp=g_pal[g_th]; color c=buy?pp.vBuy:pp.vSell, zt=pp.zTP, zs=pp.zSL;
   if(GlobalVariableCheck("TA_CL_"+id)) c=MCol((int)GlobalVariableGet("TA_CL_"+id));
   int ix=ItemX(key);
   int yo=0, oo=0; if(!PYc(op,yo,oo)) return;
   int yt=0, ot=0, ys=0, os=0;
   bool hasT=(!hv && tp>0 && PYc(tp,yt,ot)), hasS=(!hv && sl>0 && PYc(sl,ys,os));
   if(hasT) VObj("TA_XZ_"+key+"_T",OBJ_RECTANGLE_LABEL,ix,MathMin(yo,yt),VWd(),MathMax(1,MathAbs(yt-yo)),"",zt,zt,"",true);
   if(hasS) VObj("TA_XZ_"+key+"_S",OBJ_RECTANGLE_LABEL,ix,MathMin(yo,ys),VWd(),MathMax(1,MathAbs(ys-yo)),"",zs,zs,"",true);
   string rr=RRtxt(op,sl,tp), txt;
   if(src==0)
     {
      txt=StringFormat("%s | %.2f | %s%.2f %s%s | %s",buy?"Buy":"Sell",vol,pl>=0?"+":"",pl,cu,rr,DoubleToString(op,dg));
      int hl=HoldLeft(tk); if(hl>0 && !Tg("t_age")) txt="Hold "+IntegerToString(hl)+"s | "+txt;     // prop minimum holding time (the age box shows it when on)
     }
   else
     {
      double rk=(sl>0)?MathAbs(LevelMoney(s,buy,vol,op,sl)):0;
      txt=(sl>0)?StringFormat("%s | %.2f | %.2f %s%s | %s",tag,vol,rk,cu,rr,DoubleToString(op,dg)):StringFormat("%s | %.2f%s | %s",tag,vol,rr,DoubleToString(op,dg));
     }
   string fullTxt=txt;
   if(g_cmp)
     {
      string tg=tag; StringReplace(tg,"Virtual ","V ");
      if(src==0) { txt=StringFormat("%s %.2f %s",buy?"Buy":"Sell",vol,Sgn(pl)); int hl2=HoldLeft(tk); if(hl2>0 && !Tg("t_age")) txt="Hold "+IntegerToString(hl2)+"s "+txt; }
      else txt=StringFormat("%s %.2f",tg,vol);
     }
   string tip=(src==0)?L("Entry of the open trade (fixed). Click: hide/show SL and TP. Left/right: moves the box","قیمت ورود معامله باز (ثابت). کلیک: مخفی/نمایش SL و TP. چپ/راست: جابه‌جایی کادر"):L("Pending order (prices fixed; change them with ... > Edit). Click: hide/show SL and TP. Left/right: moves the box","سفارش معلق (قیمت‌ها ثابت؛ برای تغییر از منوی ... گزینه Edit). کلیک: مخفی/نمایش SL و TP. چپ/راست: جابه‌جایی کادر");
   VObj("TA_XB_"+key+"_E",OBJ_BUTTON,ix,yo-VH/2,VWd(),VH,Arrow(oo)+txt,c,clrWhite,CmpTip(fullTxt,tip),false);
   RegV("TA_XB_"+key+"_E",src==0?8:(src==1?7:9),tk,src,lkE,key);
   GuideLine("TA_XH_"+key+"_E",op);
   if(!hv) { GuideLine("TA_XH_"+key+"_S",sl); GuideLine("TA_XH_"+key+"_T",tp); }
   int bx=ix+VWd()+3;
   if(src!=0) { LockBtn("TA_XL_"+key+"_E",bx,yo-VH/2,lkE,L("Entry lock: limit trailing does not move it","قفل ورود: تریلینگ لیمیت آن را جابه‌جا نمی‌کند")); bx+=21; }
   if(src==0 && Tg("t_age")) DrawAge(key,tk,bx+25,yo-VH/2);    // v2.6.3
   if(src==2) VObj("TA_XV_"+id,OBJ_BUTTON,bx,yo-VH/2,22,VH,"X",g_pal[g_th].vSell,clrWhite,L("Delete the virtual order","حذف سفارش مجازی"),false);
   else       VObj("TA_XD_"+key,OBJ_BUTTON,bx,yo-VH/2,22,VH,"...",g_pal[g_th].dots,clrWhite,L("Menu of this trade / order (Delete, Hide SL TP, OCO, Expiration, Edit, Trailing, Break Even, Partial Close, Color)","منوی این معامله / سفارش (Delete, Hide SL TP, OCO, Expiration, Edit, Trailing, Break Even, Partial Close, Color)"),false);
   if(hasS)
     {
      double m=LevelMoney(s,buy,vol,op,sl);
      string sf=LvlTxt("SL",MathAbs(op-sl)/pt,m,bal,cu,DoubleToString(sl,dg));
      VObj("TA_XB_"+key+"_S",OBJ_BUTTON,ix,ys-VH/2,VWd(),VH,Arrow(os)+(g_cmp?"SL  "+Sgn(m):sf),c,clrWhite,CmpTip(sf,L("Stop loss. Drag to change","حد ضرر. برای تغییر بکشید")),false);
      RegV("TA_XB_"+key+"_S",5,tk,src,lkS,key);
      if(src!=0) LockBtn("TA_XL_"+key+"_S",ix+VWd()+3,ys-VH/2,lkS,L("SL lock: limit trailing does not move it","قفل SL: با تریلینگ لیمیت جابه‌جا نمی‌شود"));
     }
   if(hasT)
     {
      double m2=LevelMoney(s,buy,vol,op,tp);
      string tf=LvlTxt("TP",MathAbs(tp-op)/pt,m2,bal,cu,DoubleToString(tp,dg));
      VObj("TA_XB_"+key+"_T",OBJ_BUTTON,ix,yt-VH/2,VWd(),VH,Arrow(ot)+(g_cmp?"TP  "+Sgn(m2):tf),c,clrWhite,CmpTip(tf,L("Take profit. Drag to change","حد سود. برای تغییر بکشید")),false);
      RegV("TA_XB_"+key+"_T",6,tk,src,lkT,key);
      if(src!=0) LockBtn("TA_XL_"+key+"_T",ix+VWd()+3,yt-VH/2,lkT,L("TP lock: limit trailing does not move it","قفل TP: با تریلینگ لیمیت جابه‌جا نمی‌شود"));
     }
   if(src==0) DrawAutoLines(key,tk,buy,op,ix);
   if(!hv) DrawParts(key,tk,src,buy,op,sl,tp,ix);
  }

// ---- v2.6.3: trade age box, right of the "..." button of an open position. Red when the trade is new, it fades to the
// normal color in "Red for (s)" seconds (Setup page) - or in the prop Min hold when Prop rules are on and it is set.
string AgeTxt(long s)
  {
   if(s<60) return IntegerToString(s)+"s";
   if(s<3600) return StringFormat("%d:%02d",(int)(s/60),(int)(s%60));
   if(s<86400) return StringFormat("%dh %02dm",(int)(s/3600),(int)((s%3600)/60));
   return StringFormat("%dd %dh",(int)(s/86400),(int)((s%86400)/3600));
  }
color MixCol(color a,color b,double f)
  {
   if(f<=0) return a; if(f>=1) return b;
   int ra=a&0xFF, ga=(a>>8)&0xFF, ba=(a>>16)&0xFF, rb=b&0xFF, gb=(b>>8)&0xFF, bb=(b>>16)&0xFF;
   return (color)(((int)MathRound(ra+(rb-ra)*f)) | (((int)MathRound(ga+(gb-ga)*f))<<8) | (((int)MathRound(ba+(bb-ba)*f))<<16));
  }
void DrawAge(string key,ulong tk,int x,int y)
  {
   if(!PositionSelectByTicket(tk)) return;
   datetime ot=(datetime)PositionGetInteger(POSITION_TIME);
   long age=(long)(TimeTradeServer()-ot); if(age<0) age=0;          // server clock: it runs on also when no tick comes
   double fade=Ed("e_ageF");
   bool prop=(Find("TA_t_prop")>=0 && Tg("t_prop") && Ed("e_prMH")>0);
   if(prop) fade=Ed("e_prMH");
   Pal pp=g_pal[g_th];
   color bg=(fade<=0)?pp.ageOld:MixCol(pp.ageNew,pp.ageOld,age/fade);
   string tip=L("Open for ","باز از ")+AgeTxt(age)+L(" (opened "," (باز شده ")+TimeToString(ot,TIME_DATE|TIME_SECONDS)+L(" server time)"," به وقت سرور)");
   int hl=HoldLeft(tk);
   if(hl>0) tip+=L(". Prop min hold: the EA can close it in "+IntegerToString(hl)+" s",". حداقل زمان پراپ: اکسپرت تا "+IntegerToString(hl)+" ثانیه دیگر آن را نمی‌بندد");
   VObj("TA_XA_"+key,OBJ_BUTTON,x,y,g_cmp?40:48,VH,AgeTxt(age),bg,clrWhite,tip,false);
  }

// a trailing start / BE trigger lies between the entry (profit side) and the TP
double ClampAuto(ulong tk,double pts)
  {
   double mx=1e9;
   if(PositionSelectByTicket(tk))
     {
      double pt=PtOf(PositionGetString(POSITION_SYMBOL)), op=PositionGetDouble(POSITION_PRICE_OPEN), tp=PositionGetDouble(POSITION_TP);
      int vi=FindVS(tk); if(vi>=0 && g_vs[vi].tp>0) tp=g_vs[vi].tp;
      if(tp>0 && pt>0) mx=MathAbs(tp-op)/pt-1;
     }
   if(pts>mx) pts=mx;
   if(pts<1) pts=1;
   return MathRound(pts);
  }

// trailing already working on this trade?
// v2.6.6: trailing / breakeven of one trade (GV TA_TR_ / TA_BE_ <ticket>): no variable = follows the panel's switch, > 0 = On, < 0 = Off.
// Off wins over the switch of the Trail / BE page. Auto Pilot is separate and does not look at it.
int  OwnSt(string p,ulong tk) { string k=p+(string)tk; if(!GlobalVariableCheck(k)) return 0; return GlobalVariableGet(k)<0?-1:1; }
bool AutoOn(string p,ulong tk,bool glob) { int o=OwnSt(p,tk); return o==0?glob:o>0; }
// next state after a click: the first click on "Global" always reverses what happens now, the third one goes back to "Global"
int  OwnNext(int o,bool glob) { int a=glob?-1:1; return o==0?a:(o==a?-a:0); }
bool TrailActive(ulong tk) { return GlobalVariableCheck("TA_AT_"+(string)tk) || GlobalVariableCheck("TA_PT_"+(string)tk); }

// trailing start / breakeven trigger of an open position: a line that can be dragged with the mouse
void AutoLine(string nm,string gl,int kind,string key,ulong tk,bool buy,double op,double pts,int ix,string tag,color c,string tip)
  {
   string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s);
   if(g_vdrag && g_vmoved && key==g_pvKey && g_pvKind==kind && g_pvPrice>0) pts=(buy?g_pvPrice-op:op-g_pvPrice)/pt;
   pts=ClampAuto(tk,pts);
   double lv=NormalizeDouble(buy?op+pts*pt:op-pts*pt,dg);
   int y=0, o=0; if(!PYc(lv,y,o)) return;
   double r=RPts(tk);
   string t=tag+"  "+DoubleToString(pts,0)+" pts"+(r>0?"  |  "+DoubleToString(pts/r,2)+"R":"");
   int aw=g_cmp?70:170;
   if(g_cmp) t=(kind==10?"Trail ":"BE ")+(r>0?Fmt(NormalizeDouble(pts/r,1))+"R":DoubleToString(pts,0));
   VObj(nm,OBJ_BUTTON,ix+VWd()-aw,y-8,aw,16,t,c,clrWhite,CmpTip(tag+"  "+DoubleToString(pts,0)+" pts"+(r>0?"  |  "+DoubleToString(pts/r,2)+"R":""),tip),false,7);
   RegV(nm,kind,tk,0,false,key);
   GuideLine(gl,lv,c);
  }

void DrawAutoLines(string key,ulong tk,bool buy,double op,int ix)
  {
   if(!PositionSelectByTicket(tk)) return;
   string s=PositionGetString(POSITION_SYMBOL); long mg=PositionGetInteger(POSITION_MAGIC);
   double pt=PtOf(s), prof=(buy?SymbolInfoDouble(s,SYMBOL_BID)-op:op-SymbolInfoDouble(s,SYMBOL_ASK))/pt;
   bool ap=Tg("t_ap") && Pass(s,mg);
   bool trOn=ap || AutoOn("TA_TR_",tk,Tg("t_trail") && Pass(s,mg));
   bool beOn=ap || AutoOn("TA_BE_",tk,Tg("t_be") && Pass(s,mg));
   bool drg=(g_vdrag && g_vmoved && key==g_pvKey);
   double sl=PositionGetDouble(POSITION_SL); int vi=FindVS(tk); if(vi>=0) sl=g_vs[vi].sl;
   if(sl>0 && (buy?sl>=op:sl<=op)) beOn=false;          // breakeven already done: no more box
   if(TrailActive(tk)) trOn=false;                       // trailing already started: no more box
   if(trOn)
     {
      double st=TrailStartPts(tk);
      if(st>0 && (prof<st || (drg && g_pvKind==10)))
         AutoLine("TA_XT_"+key,"TA_XH_"+key+"_TS",10,key,tk,buy,op,st,ix,"Trail start",g_pal[g_th].trLine,L("Trailing start of this trade. Drag up/down to change it","شروع تریلینگ این معامله. با ماوس بالا/پایین بکشید تا تغییر کند"));
     }
   if(beOn)
     {
      double bt=BeTrigPts(tk);
      if(bt>0 && (prof<bt || (drg && g_pvKind==11)))
         AutoLine("TA_XE_"+key,"TA_XH_"+key+"_BE",11,key,tk,buy,op,bt,ix,"Breakeven at",g_pal[g_th].beLine,L("Breakeven trigger of this trade. Drag up/down to change it","نقطه فعال شدن بریک‌ایون این معامله. با ماوس بالا/پایین بکشید تا تغییر کند"));
     }
  }

string TypeName(long ty) { string t=EnumToString((ENUM_ORDER_TYPE)ty); StringReplace(t,"ORDER_TYPE_",""); StringReplace(t,"_"," "); return t; }

void DrawPositions()
  {
   string s=_Symbol;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(PositionGetString(POSITION_SYMBOL)!=s) continue;
      if(!Tg("t_idall") && PositionGetInteger(POSITION_MAGIC)!=(long)InpMagic) continue;
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double op=PositionGetDouble(POSITION_PRICE_OPEN), sl=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP);
      double vol=PositionGetDouble(POSITION_VOLUME), pl=PosPL();
      int vi=FindVS(tk); if(vi>=0) { sl=g_vs[vi].sl; tp=g_vs[vi].tp; }
      DrawItem("P"+(string)tk,"",tk,0,buy,op,sl,tp,vol,pl);
     }
   for(int j=OrdersTotal()-1;j>=0;j--)
     {
      ulong tk=OrderGetTicket(j); if(tk==0) continue;
      if(OrderGetString(ORDER_SYMBOL)!=s) continue;
      if(!Tg("t_idall") && OrderGetInteger(ORDER_MAGIC)!=(long)InpMagic) continue;
      long ty=OrderGetInteger(ORDER_TYPE);
      if(!KindHit(ty,6)) continue;
      bool buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT);
      double osl=OrderGetDouble(ORDER_SL), otp=OrderGetDouble(ORDER_TP);
      int ovi=FindVS(tk); if(ovi>=0) { osl=g_vs[ovi].sl; otp=g_vs[ovi].tp; }
      DrawItem("O"+(string)tk,TypeName(ty),tk,1,buy,OrderGetDouble(ORDER_PRICE_OPEN),osl,otp,
               OrderGetDouble(ORDER_VOLUME_CURRENT),0);
     }
   for(int k=0;k<ArraySize(g_vp);k++)
     {
      if(SymOf(g_vp[k].sym)!=s) continue;
      int ty=g_vp[k].type; bool buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT);
      DrawItem("V"+IntegerToString(g_vp[k].id),"Virtual "+TypeName(ty),(ulong)g_vp[k].id,2,buy,g_vp[k].price,g_vp[k].sl,g_vp[k].tp,
               g_vp[k].lot,0);
     }
   // v2.6.0: breakeven price of all positions of this symbol together (Guard page > Basket BE line)
   if(Find("TA_t_avg")>=0 && Tg("t_avg"))
     {
      double bv=0, sv=0, bs=0, ss=0, tpl=0; int np=0;
      for(int i=PositionsTotal()-1;i>=0;i--)
        {
         ulong tk=PositionGetTicket(i); if(tk==0) continue;
         if(PositionGetString(POSITION_SYMBOL)!=s) continue;
         double v=PositionGetDouble(POSITION_VOLUME), op=PositionGetDouble(POSITION_PRICE_OPEN);
         if(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY) { bv+=v; bs+=v*op; } else { sv+=v; ss+=v*op; }
         tpl+=PosPL(); np++;
        }
      double net=bv-sv;
      if(np>=2 && MathAbs(net)>1e-9)
        {
         int dgb=DgOf(s); double be=NormalizeDouble((bs-ss)/net,dgb); int yb=0, ob=0;
         if(be>0 && PYc(be,yb,ob) && ob==0)
           {
            color cb=g_pal[g_th].beLine;
            VObj("TA_XA_NETBE",OBJ_BUTTON,VX(),yb-8,200,16,"BE all   "+DoubleToString(be,dgb)+"   |   "+IntegerToString(np)+" pos   |   "+(tpl>=0?"+":"")+DoubleToString(tpl,2),cb,clrWhite,
                 L("Breakeven price of all positions of this symbol together (swap and commission not included)","قیمت سربه‌سر همه معاملات این نماد با هم (بدون سوآپ و کمیسیون)"),false,7);
            GuideLine("TA_XH_NETBE",be,cb);
           }
        }
     }
  }

// delete the chart visuals that were not drawn in this pass (v2.5.0: from the cache, no scan of the chart's
// object list - the old once-a-minute scan of every object, user lines included, froze macOS/Wine for ~2 s)
void SweepV()
  {
   for(int k=0;k<vc_n;k++)
      if(vc_nm[k]!="" && vc_gen[k]!=g_vgen && StringFind(vc_nm[k],"TA_X")==0) VcDel(k);
  }

uint g_vdrawT=0; bool g_vdrawPend=false;
void DrawVisuals()
  {
   g_vgen++; if(g_vgen==0) g_vgen=1;
   g_tn=0; r_n=0; g_an=0;
   PYBegin();
   if(Tg("t_lines")) DrawPlan();
   g_mwd=0;
   if(Tg("t_posvis")) { DrawPositions(); DrawMenu(); } else g_mk="";
   g_pyOn=false;
   SweepV();
   ChartRedraw();
   g_vdrawT=GetTickCount(); g_vdrawPend=false;
  }

void UpdateLines()
  {
   if(g_vdrag) return;
   DrawVisuals();
  }

// R button of the Lines tool: Buy <-> Sell, distances kept, locked levels mirrored around the entry
void ReversePlan()
  {
   int dg=DgOf(_Symbol); double e=EntryPrice();
   if(g_lkS && g_lkSp>0) g_lkSp=NormalizeDouble(2*e-g_lkSp,dg);
   if(g_lkT && g_lkTp>0) g_lkTp=NormalizeDouble(2*e-g_lkTp,dg);
   g_ldir=-g_ldir;
   RetypePending();
   SyncRR(); UpdateLive(); UpdateLines();
  }

void ToggleLock(string rest)
  {
   int n=StringLen(rest); if(n<3) return;
   string key=StringSubstr(rest,0,n-2), L=StringSubstr(rest,n-1);
   if(key=="PLAN")
     {
      string s=_Symbol; double pt=PtOf(s); int dg=DgOf(s); bool buy=(g_ldir>0); double e=EntryPrice();
      if(L=="E") g_lkE=!g_lkE;
      else if(L=="S") { g_lkS=!g_lkS; if(g_lkS) { g_lkSp=(g_sl>0)?NormalizeDouble(buy?e-g_sl*pt:e+g_sl*pt,dg):0; if(g_lkSp<=0) g_lkS=false; } }
      else if(L=="T") { g_lkT=!g_lkT; if(g_lkT) { g_lkTp=(g_tp>0)?NormalizeDouble(buy?e+g_tp*pt:e-g_tp*pt,dg):0; if(g_lkTp<=0) g_lkT=false; } }
      SyncRR();
     }
   else
     {
      string gk="TA_L"+L+"_"+StringSubstr(key,1);
      if(GlobalVariableCheck(gk)) GlobalVariableDel(gk); else GlobalVariableSet(gk,1);
     }
   UpdateLines();
  }

// ---- applying a drag
void ModifyLevel(ulong tk,bool isOrd,bool isSL,double price)
  {
   int vi=FindVS(tk);
   if(!isOrd)
     {
      if(!PositionSelectByTicket(tk)) return;
      double sl=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP);
      if(vi>=0) { sl=g_vs[vi].sl; tp=g_vs[vi].tp; }      // v2.6.5: a hidden level goes through the same checks (it was accepted anywhere)
      string sy=PositionGetString(POSITION_SYMBOL); bool bu=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      if(price>0)
        {
         double bd=SymbolInfoDouble(sy,SYMBOL_BID), ak=SymbolInfoDouble(sy,SYMBOL_ASK);
         if(isSL?(bu?price>=bd:price<=ak):(bu?price<=bd:price>=ak)) { ShowMsg((isSL?"SL":"TP")+" on the wrong side of the price - not changed",true); return; }
        }
      if(isSL && OpenRiskLimit()>0 && sl>0)              // giving a trade its first SL always lowers the risk
        {
         double vol=PositionGetDouble(POSITION_VOLUME), op=PositionGetDouble(POSITION_PRICE_OPEN), a=0, b=0;
         if(price<=0) { ShowMsg("Prop open-risk rule: an SL is required",true); return; }
         if(!OrderCalcProfit(bu?ORDER_TYPE_BUY:ORDER_TYPE_SELL,sy,vol,op,sl,a)) a=0;
         if(!OrderCalcProfit(bu?ORDER_TYPE_BUY:ORDER_TYPE_SELL,sy,vol,op,price,b)) b=0;
         double extra=MathMax(0,-b)-MathMax(0,-a);
         if(extra>0 && !PropRiskOK(extra,true,false)) return;
         if(!PositionSelectByTicket(tk)) return;
        }
      if(vi>=0) { if(isSL) g_vs[vi].sl=price; else g_vs[vi].tp=price; ShowMsg("Virtual level moved"); return; }
      if(isSL) sl=price; else tp=price;
      if(!g_trade.PositionModify(tk,sl,tp)) ShowMsg("Modify failed: "+g_trade.ResultRetcodeDescription(),true);
     }
   else if(vi>=0) { if(isSL) g_vs[vi].sl=price; else g_vs[vi].tp=price; ShowMsg("Virtual level moved"); }
   else
     {
      if(!OrderSelect(tk)) return;
      double op=OrderGetDouble(ORDER_PRICE_OPEN), sl2=OrderGetDouble(ORDER_SL), tp2=OrderGetDouble(ORDER_TP);
      if(isSL) sl2=price; else tp2=price;
      PrintFormat("AysaTrade: %s of pending order #%I64u set by you to %s",isSL?"SL":"TP",tk,DoubleToString(price,DgOf(OrderGetString(ORDER_SYMBOL))));
      if(!OrdMod(tk,op,sl2,tp2)) ShowMsg("Modify failed: "+g_trade.ResultRetcodeDescription(),true);
     }
  }

void MovePending(ulong tk,double price)
  {
   if(!OrderSelect(tk)) return;
   double op=OrderGetDouble(ORDER_PRICE_OPEN), sl=OrderGetDouble(ORDER_SL), tp=OrderGetDouble(ORDER_TP), d=price-op;
   int dg=DgOf(OrderGetString(ORDER_SYMBOL));
   bool ls=LkS(tk), lt=LkT(tk);
   PrintFormat("AysaTrade: pending order #%I64u moved by you from %s to %s",tk,DoubleToString(op,dg),DoubleToString(price,dg));
   int vv=FindVS(tk); if(vv>=0) { if(g_vs[vv].sl>0 && !ls) g_vs[vv].sl=NormalizeDouble(g_vs[vv].sl+d,dg); if(g_vs[vv].tp>0 && !lt) g_vs[vv].tp=NormalizeDouble(g_vs[vv].tp+d,dg); }
   if(!OrdMod(tk,price,(sl>0 && !ls)?NormalizeDouble(sl+d,dg):sl,(tp>0 && !lt)?NormalizeDouble(tp+d,dg):tp))
      ShowMsg("Modify failed: "+g_trade.ResultRetcodeDescription(),true);
   else GlobalVariableDel("TA_LD_"+(string)tk);           // v2.6.5: limit trailing measures the new distance (it undid a manual move)
  }

int FindVP(int id) { for(int i=0;i<ArraySize(g_vp);i++) if(g_vp[i].id==id) return i; return -1; }

void VpMove(int id,double price)
  {
   int i=FindVP(id); if(i<0) return;
   string s=SymOf(g_vp[i].sym); int dg=DgOf(s);
   double d=price-g_vp[i].price, ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
   int ty=g_vp[i].type; bool buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT);
   g_vp[i].price=NormalizeDouble(price,dg);
   if(g_vp[i].sl>0 && !LkS((ulong)id)) g_vp[i].sl=NormalizeDouble(g_vp[i].sl+d,dg);
   if(g_vp[i].tp>0 && !LkT((ulong)id)) g_vp[i].tp=NormalizeDouble(g_vp[i].tp+d,dg);
   g_vp[i].type=buy?((price>ask)?ORDER_TYPE_BUY_STOP:ORDER_TYPE_BUY_LIMIT):((price<bid)?ORDER_TYPE_SELL_STOP:ORDER_TYPE_SELL_LIMIT);
  }

void VpLevel(int id,bool isSL,double price)
  {
   int i=FindVP(id); if(i<0) return;
   if(isSL) g_vp[i].sl=price; else g_vp[i].tp=price;
  }

// plan drag is applied live (local state only)
void PlanDragTo(int kind,double p,int yc)
  {
   string s=_Symbol; double pt=PtOf(s); p=NormalizeDouble(p,DgOf(s));
   if(kind==1)
     {
      bool buy=(g_ldir>0); double mk=buy?SymbolInfoDouble(s,SYMBOL_ASK):SymbolInfoDouble(s,SYMBOL_BID);
      int ym=0, om=0; bool snap=(PYc(mk,ym,om) && om==0 && MathAbs(yc-ym)<=InpMagnet);
      SetEntryPrice(p,snap);
      RefreshFields();
     }
   else if(kind==2)
     {
      double e=EntryPrice();
      int nd=(p<e)?1:-1;
      if(p==e || (g_lkT && nd!=g_ldir)) return;      // TP locked: SL may not cross to the other side
      g_ldir=nd; g_sl=MathAbs(e-p)/pt; if(g_lkS) g_lkSp=p;
      RetypePending(); SyncRR();
     }
   else if(kind==3)
     {
      double e=EntryPrice();
      int nd=(p>e)?1:-1;
      if(p==e || (g_lkS && nd!=g_ldir)) return;      // SL locked: TP may not cross to the other side
      g_ldir=nd; g_tp=MathAbs(e-p)/pt; if(g_lkT) g_lkTp=p;
      if(Tg("t_rr") && !g_lkS) { double r=Ed("e_rtp"); if(r>0) g_sl=g_tp*Ed("e_rsl")/r; }
      RetypePending(); SyncRR();
     }
   else if(kind>=21 && kind<=25)                   // v2.6.0: part TP level k of the next order (the Parts page is not changed)
     {
      double e=EntryPrice(); bool buy=(g_ldir>0);
      double pts=(buy?p-e:e-p)/pt; if(pts<1) return;
      g_ppo[kind-20]=MathRound(pts);
     }
   else if(kind>=26 && kind<=30)                   // v2.6.2: part SL level of the next order
     {
      double e=EntryPrice(); bool buy=(g_ldir>0);
      double pts=(buy?e-p:p-e)/pt; if(pts<1) return;
      g_pps[kind-25]=MathRound(pts);
     }
  }

void ApplyItemDrag(double p)
  {
   p=NormPx(_Symbol,p);
   int k=g_vkind;
   if(k==5 || k==6) { if(g_vsrc==2) VpLevel((int)g_vtk,k==5,p); else ModifyLevel(g_vtk,g_vsrc==1,(k==5),p); }
   else if(k==7) MovePending(g_vtk,p);
   else if(k==9) VpMove((int)g_vtk,p);
   else if(k>=31 && k<=40) MovePart(g_vtk,g_vsrc,k,p);
   else if(k==10 || k==11)
     {
      if(!PositionSelectByTicket(g_vtk)) return;
      string s=PositionGetString(POSITION_SYMBOL); double pt=PtOf(s), op=PositionGetDouble(POSITION_PRICE_OPEN);
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double d=ClampAuto(g_vtk,(buy?p-op:op-p)/pt);
      GlobalVariableSet((k==10?"TA_TS_":"TA_BT_")+(string)g_vtk,d);
      ShowMsg((k==10?"Trailing start ":"Breakeven trigger ")+DoubleToString(d,0)+" pts");
     }
  }

void VDragStart(int x,int y)
  {
   if(g_mwd>0 && x>=g_mx && x<=g_mx+g_mwd && y>=g_my && y<=g_my+g_mh) return;
   int best=-1, bd=1000000;
   for(int i=0;i<r_n;i++)
     {
      int c=VcFind(r_nm[i]); if(c<0 || vc_vis[c]!=1) continue;          // rectangles from the cache (no chart reads)
      int ox=vc_x[c], oy=vc_y[c], ow=vc_w[c], oh=vc_h[c];
      if(x>=ox && x<=ox+ow && y>=oy && y<=oy+oh)
        {
         int d=MathAbs(y-(oy+oh/2));          // overlapping buttons: take the one closest to the mouse
         if(r_key[i]=="PLAN") d-=100000;      // ...but the Lines tool always wins over a real trade / order under it
         if(d<=bd) { bd=d; best=i; }
        }
     }
   if(best<0) return;
   g_vdrag=true; g_vmoved=false; g_vaxis=0;
   g_vnm=r_nm[best]; g_vkind=r_kind[best]; g_vtk=r_tk[best]; g_vsrc=r_src[best]; g_vlk=r_lk[best]; g_vkey=r_key[best];
   g_vmx0=x; g_vmy0=y; g_vlx=x; g_vly=y;
   { int c=VcFind(g_vnm); g_voy0=(c>=0)?vc_y[c]:UN((int)ObjectGetInteger(0,g_vnm,OBJPROP_YDISTANCE)); }
   g_vix0=ItemX(g_vkey);
   g_pvKey=g_vkey; g_pvKind=g_vkind; g_pvPrice=0; g_pvX=-1;
   ChartSetInteger(0,CHART_MOUSE_SCROLL,false);
  }

void VDragMove(int x,int y)
  {
   g_vlx=x; g_vly=y;
   int dx=x-g_vmx0, dy=y-g_vmy0;
   bool va=(g_vkind>=31 || (g_vkind!=8 && g_vsrc!=1 && g_vsrc!=2));      // open-position entry and pending-order levels: sideways only (part levels move)
   if(!g_vmoved)
     {
      if(MathAbs(dx)<4 && MathAbs(dy)<4) return;
      g_vmoved=true;
      g_vaxis=(va && MathAbs(dy)>MathAbs(dx))?2:1;     // the first clear movement decides the axis for the whole drag
     }
   if(g_vaxis==1) dy=0; else dx=0;
   bool vert=(g_vaxis==2);
   int yc=g_voy0+VH/2+dy;
   if(g_vkey=="PLAN")
     {
      g_pvx=ClampX(g_vix0+dx);
      if(vert) { double p=YP(yc); if(p>0) PlanDragTo(g_vkind,p,yc); }
      UpdateLive();
     }
   else
     {
      g_pvX=g_vix0+dx;
      if(vert) { double p=YP(yc); if(p>0) g_pvPrice=NormalizeDouble(p,DgOf(_Symbol)); }
     }
   // labels (money, %, R:R) refresh while the mouse is still down; v2.5.0: at most every 40 ms, so the mouse-move
   // events do not pile up behind the drawing (VDragEnd draws the final position)
   if(GetTickCount()-g_vdrawT>=40) DrawVisuals();
  }

void VDragEnd(bool cancel=false)
  {
   bool moved=g_vmoved;
   g_vdrag=false; g_mfill=true;
   ChartSetInteger(0,CHART_MOUSE_SCROLL,true);
   if(VcFind(g_vnm)>=0) ObjectSetInteger(0,g_vnm,OBJPROP_STATE,false);
   if(moved && !cancel && g_vkey!="PLAN")
     {
      int dx=g_vlx-g_vmx0, dy=g_vly-g_vmy0;
      if(g_vaxis==1 && MathAbs(dx)>=4) SetItemX(g_vkey,g_vix0+dx);
      if(g_vaxis==2 && MathAbs(dy)>=4 && g_pvPrice>0) ApplyItemDrag(g_pvPrice);
     }
   // a plain click (no movement) on the entry bar of a trade / order toggles its SL / TP display
   if(!moved && !cancel && g_vkey!="PLAN" && (g_vkind==7 || g_vkind==8 || g_vkind==9))
      GvTog("TA_HV_",(ulong)StringToInteger(StringSubstr(g_vkey,1)));
   g_vmoved=false; g_vaxis=0; g_pvKey=""; g_pvPrice=0; g_pvX=-1;
   UpdateLines();
  }

//---------------------------------------------------------------- after an order / quick functions
void AfterOrder()
  {
   g_epx=0; g_ot=0; g_lkE=false; g_lkS=false; g_lkT=false; PpoReset();
   SetTg("t_lines",false); SaveOne("t_lines");
   DrawOff();                                   // v2.6.4: an order sent from the panel ends Draw trade mode
   SyncRR();
   RefreshActs();
   UpdateLines();
  }


string g_tooS() { return L("volume too small","حجم کم"); }
void ClosePct(double pct)
  {
   if(pct<=0 || pct>100) { ShowMsg("Percent must be between 0 and 100",true); return; }
   int done=0, fail=0, hold=0, small=0; string why="";
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(!Pass(s,PositionGetInteger(POSITION_MAGIC))) continue;
      if(HoldLeft(tk)>0 && PosPL()>0) { hold++; continue; }
      double cur=PositionGetDouble(POSITION_VOLUME), vol=(pct>=100)?cur:PartVol(s,cur,cur*pct/100.0);
      if(vol<=0) { small++; continue; }                 // v2.6.5: never the whole trade instead of a part
      g_trade.SetTypeFillingBySymbol(s); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
      if(vol>=cur-1e-9?g_trade.PositionClose(tk):g_trade.PositionClosePartial(tk,vol)) done++; else { fail++; why=g_trade.ResultRetcodeDescription(); }
     }
   string m=Fmt(pct)+"%: "+L("done ","انجام شد ")+(string)done;
   if(fail>0)  m+=L(" | failed "," | ناموفق ")+(string)fail+" ("+why+")";
   if(hold>0)  m+=L(" | prop hold "," | زمان پراپ ")+(string)hold;
   if(small>0) m+=" | "+g_tooS()+" "+(string)small;
   if(done+fail+hold+small==0) m=L("No positions to close","معامله‌ای برای بستن نیست");
   ShowMsg(m,fail+hold+small>0);
  }

void BreakevenNow()
  {
   int done=0, fail=0, no=0; string why="";
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(!Pass(s,PositionGetInteger(POSITION_MAGIC))) continue;
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double sl=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP), be=BePrice(tk,0);
      int vi=FindVS(tk); if(vi>=0) { sl=g_vs[vi].sl; tp=g_vs[vi].tp; }     // v2.6.0: hidden SL - the virtual level is moved
      double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK), md=MinStopDist(s);
      if((buy && (sl==0||be>sl) && be<bid-md) || (!buy && (sl==0||be<sl) && be>ask+md))
        { if(vi>=0) { g_vs[vi].sl=be; done++; } else if(g_trade.PositionModify(tk,be,tp)) done++; else { fail++; why=g_trade.ResultRetcodeDescription(); } }
      else no++;
     }
   string m=L("Breakeven: moved ","سربه‌سر: جابه‌جا شد ")+(string)done;
   if(no>0)   m+=L(" | not in profit enough / already there "," | سود کافی نیست یا قبلاً انجام شده ")+(string)no;
   if(fail>0) m+=L(" | failed "," | ناموفق ")+(string)fail+" ("+why+")";
   if(done+no+fail==0) m=L("No open positions","معامله بازی نیست");
   ShowMsg(m,fail>0);
  }


//---------------------------------------------------------------- item context menu ("..." button on every position / pending order)
#define MW 236
#define MR 24
string g_mk="";            // open menu key: "P<ticket>" or "O<ticket>"
bool   g_mfill=true, g_medit=false;
int    g_mx=0, g_my=0, g_mwd=0, g_mh=0;
double g_mpc=50;
string g_mfP="", g_mfS="", g_mfT="";     // what the menu edit fields showed when they were filled

color MCol(int i)
  {
   if(i>=100) return (color)(i-100);          // picked with the color picker
   switch(i)
     {
      case 0: return C'30,90,190';
      case 1: return C'130,60,170';
      case 2: return C'200,120,20';
      case 3: return C'40,150,80';
      case 4: return C'200,60,60';
      case 5: return C'0,150,160';
      case 6: return C'100,100,110';
     }
   return C'210,80,150';
  }

bool OrdMod(ulong tk,double price,double sl,double tp)
  {
   if(!OrderSelect(tk)) return false;
   ENUM_ORDER_TYPE_TIME tt=(ENUM_ORDER_TYPE_TIME)OrderGetInteger(ORDER_TYPE_TIME);
   datetime ex=(datetime)OrderGetInteger(ORDER_TIME_EXPIRATION);
   return g_trade.OrderModify(tk,price,sl,tp,tt,ex);
  }

void ClosePartTicket(ulong tk,double pct)
  {
   if(!PositionSelectByTicket(tk) || !HoldOK(tk)) return;
   if(pct<=0 || pct>100) { ShowMsg("Percent must be between 0 and 100",true); return; }
   string s=PositionGetString(POSITION_SYMBOL);
   double cur=PositionGetDouble(POSITION_VOLUME), vol=(pct>=100)?cur:PartVol(s,cur,cur*pct/100.0);
   if(vol<=0) { ShowMsg(Fmt(pct)+"%: "+g_tooS()+L(" - nothing closed"," - چیزی بسته نشد"),true); return; }
   g_trade.SetTypeFillingBySymbol(s); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
   if(!(vol>=cur-1e-9?g_trade.PositionClose(tk):g_trade.PositionClosePartial(tk,vol))) ShowMsg("Close failed #"+(string)tk+": "+g_trade.ResultRetcodeDescription(),true);
  }

bool GvOn(string p,ulong tk) { return GlobalVariableCheck(p+(string)tk); }
void GvTog(string p,ulong tk)
  {
   string k=p+(string)tk;
   if(GlobalVariableCheck(k)) GlobalVariableDel(k); else GlobalVariableSet(k,1);
  }

// v2.6.6: does the switch of the Trail / BE page reach this trade or order (Close page filters included)?
bool GlobFor(string p,ulong tk,bool isOrd)
  {
   if(!Tg(p=="TA_TR_"?"t_trail":"t_be")) return false;
   if(isOrd) return OrderSelect(tk) && Pass(OrderGetString(ORDER_SYMBOL),OrderGetInteger(ORDER_MAGIC));
   return PositionSelectByTicket(tk) && Pass(PositionGetString(POSITION_SYMBOL),PositionGetInteger(POSITION_MAGIC));
  }
string OwnTxt(int o,bool glob) { return o>0?"On":(o<0?"Off":(glob?"Global on":"Global off")); }
void OwnClick(string p,ulong tk,bool isOrd)
  {
   bool gl=GlobFor(p,tk,isOrd), tr=(p=="TA_TR_"); string k=p+(string)tk;
   int o=OwnNext(OwnSt(p,tk),gl);
   if(o==0) GlobalVariableDel(k); else GlobalVariableSet(k,o);
   g_gvDirty=true;
   bool on=(o==0?gl:o>0);
   string m=(tr?"Trailing #":"Breakeven #")+(string)tk+": "+OwnTxt(o,gl);
   // the Auto Pilot has its own trailing and breakeven: say so instead of letting the user believe that the SL stands still
   bool ap=(!isOrd && Tg("t_ap") && PositionSelectByTicket(tk) && Pass(PositionGetString(POSITION_SYMBOL),PositionGetInteger(POSITION_MAGIC)));
   if(!on && ap) ShowMsg(m+L(" - but Auto Pilot is ON and still moves the SL"," - ولی Auto Pilot روشن است و SL را جابه‌جا می‌کند"),true);
   else ShowMsg(m);
  }

bool MEdit(string nm,int x,int y,int w,int h,string txt,string tip)
  {
   int k=VcFind(nm);
   bool nw=(k<0);
   if(nw)
     {
      k=VcAdd(nm);
      ObjectCreate(0,nm,OBJ_EDIT,0,0,0);
      ObjectSetInteger(0,nm,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,nm,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,nm,OBJPROP_SELECTABLE,false);
      ObjectSetString(0,nm,OBJPROP_FONT,"Segoe UI Semibold");
      ObjectSetInteger(0,nm,OBJPROP_FONTSIZE,FS(8));
      ObjectSetInteger(0,nm,OBJPROP_ALIGN,ALIGN_CENTER);
      ObjectSetInteger(0,nm,OBJPROP_BGCOLOR,C'62,66,76');
      ObjectSetInteger(0,nm,OBJPROP_COLOR,clrWhite);
      ObjectSetInteger(0,nm,OBJPROP_BORDER_COLOR,C'90,95,108');
      ObjectSetInteger(0,nm,OBJPROP_ZORDER,40);
      ObjectSetInteger(0,nm,OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);
     }
   if(vc_x[k]!=x) { vc_x[k]=x; ObjectSetInteger(0,nm,OBJPROP_XDISTANCE,SC(x)); }
   if(vc_y[k]!=y) { vc_y[k]=y; ObjectSetInteger(0,nm,OBJPROP_YDISTANCE,SC(y)); }
   if(vc_w[k]!=w) { vc_w[k]=w; ObjectSetInteger(0,nm,OBJPROP_XSIZE,SC(w)); }
   if(vc_h[k]!=h) { vc_h[k]=h; ObjectSetInteger(0,nm,OBJPROP_YSIZE,SC(h)); }
   if(vc_tp[k]!=tip) { vc_tp[k]=tip; ObjectSetString(0,nm,OBJPROP_TOOLTIP,tip); }
   bool f=(nw || g_mfill);
   if(f) ObjectSetString(0,nm,OBJPROP_TEXT,txt);
   vc_gen[k]=g_vgen; g_tn++;
   AreaAdd(x,y,w,h);
   return f;
  }

void MBtn(string nm,int x,int y,int w,int h,string txt,color bg,color fg,string tip)
  {
   bool nw=(VcFind(nm)<0);
   VObj(nm,OBJ_BUTTON,x,y,w,h,txt,bg,fg,tip,false);
   if(nw) ObjectSetInteger(0,nm,OBJPROP_ZORDER,40);
  }

void MRow(string act,int x,int y,string name,string st,color sbg,color sfg,bool dis,string tip)
  {
   color rb=C'44,47,55';
   MBtn("TA_XM_"+act,x,y,MW-72,MR-2,name,rb,dis?C'120,124,134':clrWhite,tip);
   MBtn("TA_XM_"+act+"_v",x+MW-72,y,72,MR-2,st,sbg,sfg,tip);
  }

void DrawMenu()
  {
   g_mwd=0;
   if(g_mk=="") return;
   bool isOrd=(StringGetCharacter(g_mk,0)=='O');
   ulong tk=(ulong)StringToInteger(StringSubstr(g_mk,1));
   string s=_Symbol; int dg=DgOf(s);
   double op,sl,tp,vol; string title,cmt; bool buy;
   if(isOrd)
     {
      if(!OrderSelect(tk)) { g_mk=""; return; }
      op=OrderGetDouble(ORDER_PRICE_OPEN); sl=OrderGetDouble(ORDER_SL); tp=OrderGetDouble(ORDER_TP); vol=OrderGetDouble(ORDER_VOLUME_CURRENT);
      title=EnumToString((ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE)); StringReplace(title,"ORDER_TYPE_",""); StringReplace(title,"_"," ");
      cmt=OrderGetString(ORDER_COMMENT);
      long ty=OrderGetInteger(ORDER_TYPE); buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT);
     }
   else
     {
      if(!PositionSelectByTicket(tk)) { g_mk=""; return; }
      op=PositionGetDouble(POSITION_PRICE_OPEN); sl=PositionGetDouble(POSITION_SL); tp=PositionGetDouble(POSITION_TP); vol=PositionGetDouble(POSITION_VOLUME);
      buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY); title=buy?"Buy":"Sell"; cmt=PositionGetString(POSITION_COMMENT);
     }
   int vi=FindVS(tk); bool hid=(vi>=0); if(hid) { sl=g_vs[vi].sl; tp=g_vs[vi].tp; }
   int yo=0, oo=0; if(!PYc(op,yo,oo)) yo=60;
   int rows=11+(g_medit?(isOrd?3:2):0);
   int h=rows*MR+8, w=MW+8;
   int cw=g_cw, ch=g_ch;
   int bx=ItemX(g_mk); int x=bx+VWd()+80; if(x+w>cw) x=bx-w-8; if(x<0) x=0;
   int y=yo-VH/2; if(y+h>ch) y=ch-h; if(y<0) y=0;
   g_mx=x; g_my=y; g_mwd=w; g_mh=h;
   VObj("TA_XM_bg",OBJ_RECTANGLE_LABEL,x,y,w,h,"",C'30,32,38',C'30,32,38',"",false);
   ObjectSetInteger(0,"TA_XM_bg",OBJPROP_ZORDER,35);
   int rx=x+4, ry=y+4;
   MBtn("TA_XM_hd",rx,ry,MW-26,MR-2,StringFormat("#%I64u  %s %.2f",tk,title,vol),C'30,32,38',clrWhite,"");
   MBtn("TA_XM_x",rx+MW-24,ry,24,MR-2,"X",C'30,32,38',C'200,200,200',L("Close the menu","بستن منو")); ry+=MR;
   color on=C'40,150,80', off=C'80,84,96', wh=clrWhite;
   MRow("del",rx,ry,"Delete",isOrd?"Order":"Close",C'200,60,60',wh,false,isOrd?L("Delete the order","حذف سفارش"):L("Close the trade","بستن معامله")); ry+=MR;
   MRow("hide",rx,ry,"Hide SL TP",hid?"On":"Off",hid?on:off,wh,false,L("Hide SL/TP from the broker (kept virtually in the EA)","پنهان‌کردن SL/TP از بروکر (مجازی داخل اکسپرت)")); ry+=MR;
   bool oc=GvOn("TA_OC_",tk);
   MRow("oco",rx,ry,"OCO order",isOrd?(oc?"On":"Off"):"-",oc?on:off,wh,!isOrd,L("Link to an opposite pending order; when one is filled the other is deleted","اتصال به یک سفارش معلق مخالف؛ با فعال‌شدن یکی، دیگری حذف می‌شود")); ry+=MR;
   string et="-";
   if(isOrd) { datetime ex=(datetime)OrderGetInteger(ORDER_TIME_EXPIRATION); et=(ex>0)?TimeToString(ex,TIME_DATE|TIME_MINUTES):"Off"; }
   MRow("exp",rx,ry,"Expiration",StringSubstr(et,0,16),(isOrd && et!="Off")?on:off,wh,!isOrd,L("Pending-order expiration (click: off, 1 hour, 4 hours, 1 day)","انقضای سفارش معلق (کلیک: خاموش، ۱ ساعت، ۴ ساعت، ۱ روز)")); ry+=MR;
   MRow("edit",rx,ry,"Edit",g_medit?"v":">",off,wh,false,L("Edit price / SL / TP by typing","ویرایش قیمت / SL / TP با تایپ قیمت")); ry+=MR;
   if(g_medit)
     {
      if(isOrd) { MBtn("TA_XM_lP",rx,ry,72,MR-2,"Price",C'44,47,55',C'170,174,184',""); if(MEdit("TA_XM_fP",rx+72,ry,MW-72,MR-2,DoubleToString(op,dg),L("Entry price","قیمت ورود"))) g_mfP=DoubleToString(op,dg); ry+=MR; }
      MBtn("TA_XM_lS",rx,ry,72,MR-2,"SL",C'44,47,55',C'170,174,184',""); 
      string tS=sl>0?DoubleToString(sl,dg):"0", tT=tp>0?DoubleToString(tp,dg):"0";
      if(MEdit("TA_XM_fS",rx+72,ry,MW-72,MR-2,tS,L("Stop loss (price). 0 = remove. Applied only with Enter after typing","حد ضرر (قیمت). صفر = حذف. فقط با Enter بعد از تایپ اعمال می‌شود"))) g_mfS=tS; ry+=MR;
      MBtn("TA_XM_lT",rx,ry,72,MR-2,"TP",C'44,47,55',C'170,174,184',"");
      if(MEdit("TA_XM_fT",rx+72,ry,MW-72,MR-2,tT,L("Take profit (price). 0 = remove. Applied only with Enter after typing","حد سود (قیمت). صفر = حذف. فقط با Enter بعد از تایپ اعمال می‌شود"))) g_mfT=tT; ry+=MR;
     }
   int trS=OwnSt("TA_TR_",tk), beS=OwnSt("TA_BE_",tk);
   bool glT=GlobFor("TA_TR_",tk,isOrd), glB=GlobFor("TA_BE_",tk,isOrd);
   string cyc=L(" Off = only this trade stops. Global = as the page's button. Auto Pilot is separate."," Off = فقط همین معامله متوقف. Global = طبق دکمه صفحه. Auto Pilot جداست.");
   MRow("trl",rx,ry,"Trailing Stop",OwnTxt(trS,glT),AutoOn("TA_TR_",tk,glT)?on:off,wh,false,L("Trailing of this trade: click to change.","تریلینگ همین معامله: برای تغییر کلیک کنید.")+cyc); ry+=MR;
   MRow("be",rx,ry,"Break Even",OwnTxt(beS,glB),AutoOn("TA_BE_",tk,glB)?on:off,wh,false,L("Breakeven of this trade: click to change.","بریک‌ایون همین معامله: برای تغییر کلیک کنید.")+cyc); ry+=MR;
   MBtn("TA_XM_pc",rx,ry,MW-72,MR-2,"Partial Close  (%)",C'44,47,55',isOrd?C'120,124,134':clrWhite,L("Close a percentage of this trade: type the percent in the box and click the name","بستن درصدی از همین معامله: درصد را در کادر کناری بنویس و روی نام بزن"));
   MEdit("TA_XM_fPC",rx+MW-72,ry,72,MR-2,DoubleToString(g_mpc,0),L("Percent to close","درصد بستن")); ry+=MR;
   int ci=GlobalVariableCheck("TA_CL_"+(string)tk)?(int)GlobalVariableGet("TA_CL_"+(string)tk):-1;
   MRow("col",rx,ry,"Color",ci>=0?"":"auto",ci>=0?MCol(ci):off,wh,false,L("Tool color: opens the color picker on the panel","رنگ ابزار: انتخابگر رنگ روی پنل باز می‌شود")); ry+=MR;
   MRow("cm",rx,ry,"Comment",StringSubstr(cmt,0,11),C'44,47,55',C'170,174,184',true,cmt==""?L("No comment","بدون کامنت"):cmt);
   g_mfill=false;
  }

void MenuAction(string act)
  {
   if(g_mk=="") return;
   if(StringLen(act)>2 && StringSubstr(act,StringLen(act)-2)=="_v") act=StringSubstr(act,0,StringLen(act)-2);
   bool isOrd=(StringGetCharacter(g_mk,0)=='O');
   ulong tk=(ulong)StringToInteger(StringSubstr(g_mk,1));
   if(act=="x") { g_mk=""; g_medit=false; }
   else if(act=="del")
     {
      // v2.6.0: the hidden SL/TP is dropped only when the trade / order is really gone. Before, a close that failed
      // or was refused by the prop holding time still deleted it and left the trade without any stop
      bool gone=true;
      if(isOrd) { gone=g_trade.OrderDelete(tk); if(!gone) ShowMsg("Delete failed: "+g_trade.ResultRetcodeDescription(),true); }
      else if(PositionSelectByTicket(tk)) gone=CloseTicket(tk,true);
      if(gone) { int vi=FindVS(tk); if(vi>=0) DelVSat(vi); g_mk=""; g_medit=false; }
     }
   else if(act=="hide")
     {
      int vi=FindVS(tk);
      if(vi>=0)
        {
         bool ok=isOrd?(OrderSelect(tk) && OrdMod(tk,OrderGetDouble(ORDER_PRICE_OPEN),g_vs[vi].sl,g_vs[vi].tp)):g_trade.PositionModify(tk,g_vs[vi].sl,g_vs[vi].tp);
         if(ok) DelVSat(vi); else ShowMsg("Restore failed: "+g_trade.ResultRetcodeDescription(),true);
        }
      else
        {
         double sl,tp,op=0; bool ok;
         if(isOrd) { if(!OrderSelect(tk)) return; sl=OrderGetDouble(ORDER_SL); tp=OrderGetDouble(ORDER_TP); op=OrderGetDouble(ORDER_PRICE_OPEN); }
         else { if(!PositionSelectByTicket(tk)) return; sl=PositionGetDouble(POSITION_SL); tp=PositionGetDouble(POSITION_TP); }
         if(sl<=0 && tp<=0) { ShowMsg("No SL/TP to hide",true); return; }
         ok=isOrd?OrdMod(tk,op,0,0):g_trade.PositionModify(tk,0,0);
         if(ok) AddVS(tk,sl,tp); else ShowMsg("Hide failed: "+g_trade.ResultRetcodeDescription(),true);
        }
     }
   else if(act=="oco")
     {
      if(!isOrd) return;
      if(GvOn("TA_OC_",tk))
        {
         ulong pr=(ulong)GlobalVariableGet("TA_OC_"+(string)tk);
         GlobalVariableDel("TA_OC_"+(string)tk); GlobalVariableDel("TA_OC_"+(string)pr);
        }
      else
        {
         if(!OrderSelect(tk)) return;
         string s=OrderGetString(ORDER_SYMBOL); long ty=OrderGetInteger(ORDER_TYPE);
         bool buy=(ty==ORDER_TYPE_BUY_STOP||ty==ORDER_TYPE_BUY_LIMIT);
         ulong pk=0;
         for(int i=OrdersTotal()-1;i>=0;i--)
           {
            ulong t2=OrderGetTicket(i); if(t2==0 || t2==tk) continue;
            if(OrderGetString(ORDER_SYMBOL)!=s || GvOn("TA_OC_",t2)) continue;
            long t3=OrderGetInteger(ORDER_TYPE);
            if(!KindHit(t3,6)) continue;
            bool b2=(t3==ORDER_TYPE_BUY_STOP||t3==ORDER_TYPE_BUY_LIMIT);
            if(b2!=buy) { pk=t2; break; }
           }
         if(pk==0) { ShowMsg("OCO: no free pending order in the opposite direction",true); return; }
         GlobalVariableSet("TA_OC_"+(string)tk,(double)pk); GlobalVariableSet("TA_OC_"+(string)pk,(double)tk);
         ShowMsg("OCO linked with #"+(string)pk);
        }
     }
   else if(act=="exp")
     {
      if(!isOrd || !OrderSelect(tk)) return;
      datetime ex=(datetime)OrderGetInteger(ORDER_TIME_EXPIRATION), nw=0; double op=OrderGetDouble(ORDER_PRICE_OPEN);
      double rem=(ex>0)?(double)(ex-TimeCurrent()):-1;
      if(ex<=0) nw=TimeCurrent()+3600; else if(rem<=7200) nw=TimeCurrent()+4*3600; else if(rem<=6*3600) nw=TimeCurrent()+86400; else nw=0;
      bool ok=g_trade.OrderModify(tk,op,OrderGetDouble(ORDER_SL),OrderGetDouble(ORDER_TP),nw>0?ORDER_TIME_SPECIFIED:ORDER_TIME_GTC,nw);
      if(!ok) ShowMsg("Expiration failed: "+g_trade.ResultRetcodeDescription(),true);
     }
   else if(act=="edit") { g_medit=!g_medit; g_mfill=true; }
   else if(act=="trl") OwnClick("TA_TR_",tk,isOrd);
   else if(act=="be")  OwnClick("TA_BE_",tk,isOrd);
   else if(act=="pc")  { if(!isOrd) { ClosePartTicket(tk,g_mpc); } }
   else if(act=="col")
     {
      string k="TA_CL_"+(string)tk;
      int ci=GlobalVariableCheck(k)?(int)GlobalVariableGet(k):-1;
      Pal pp=g_pal[g_th];
      color cur=(ci>=0)?MCol(ci):(isOrd?pp.vBuy:pp.vBuy);
      if(ci<0)
        {
         bool buy=true;
         if(isOrd) { if(OrderSelect(tk)) { long ot=OrderGetInteger(ORDER_TYPE); buy=(ot==ORDER_TYPE_BUY_LIMIT || ot==ORDER_TYPE_BUY_STOP || ot==ORDER_TYPE_BUY_STOP_LIMIT); } }
         else if(PositionSelectByTicket(tk)) buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
         cur=buy?pp.vBuy:pp.vSell;
        }
      OpenPick(3,0,tk,cur);
     }
   UpdateLines();
  }

void MenuEdit(string full)
  {
   if(g_mk=="") return;
   bool isOrd=(StringGetCharacter(g_mk,0)=='O');
   ulong tk=(ulong)StringToInteger(StringSubstr(g_mk,1));
   string txt=ObjectGetString(0,full,OBJPROP_TEXT); StringTrimLeft(txt); StringTrimRight(txt); StringReplace(txt,",",".");
   double v=StringToDouble(txt); if(full!="TA_XM_fPC") v=NormPx(_Symbol,v);
   if(full=="TA_XM_fPC") { g_mpc=MathMax(1,MathMin(100,v)); g_mfill=true; UpdateLines(); return; }
   // a field only loses focus (MT5 still sends "end edit"): nothing typed -> nothing changes
   string shown=(full=="TA_XM_fP")?g_mfP:((full=="TA_XM_fS")?g_mfS:g_mfT);
   if(txt==shown || txt=="" || (v<=0 && txt!="0")) { g_mfill=true; UpdateLines(); return; }
   bool isSL=(full=="TA_XM_fS");
   if(!isOrd && full!="TA_XM_fP" && v>0 && PositionSelectByTicket(tk))
     {
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID), ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
      bool bad=isSL?(buy?v>=bid:v<=ask):(buy?v<=bid:v>=ask);
      if(bad) { ShowMsg((isSL?"SL":"TP")+" "+txt+" is on the wrong side of the price - not changed",true); g_mfill=true; UpdateLines(); return; }
     }
   if(full=="TA_XM_fP" && isOrd) MovePending(tk,v);
   else if(full=="TA_XM_fS" || full=="TA_XM_fT") ModifyLevel(tk,isOrd,isSL,v);
   g_mfill=true;
   UpdateLines();
  }

//---------------------------------------------------------------- live panel refresh
string Money(double v) { return DoubleToString(v,2); }

void UpdateCloseTable()
  {
   double pf[5]; int ct[5]; ArrayInitialize(pf,0); ArrayInitialize(ct,0);
   for(int i=0;i<PositionsTotal();i++)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(!Pass(PositionGetString(POSITION_SYMBOL),PositionGetInteger(POSITION_MAGIC))) continue;
      double pl=PosPL(); long ty=PositionGetInteger(POSITION_TYPE);
      if(ty==POSITION_TYPE_BUY)  { pf[0]+=pl; ct[0]++; } else { pf[1]+=pl; ct[1]++; }
      if(pl>0) { pf[2]+=pl; ct[2]++; } else if(pl<0) { pf[3]+=pl; ct[3]++; }
      pf[4]+=pl; ct[4]++;
     }
   double bal=AccountInfoDouble(ACCOUNT_BALANCE); Pal p=g_pal[g_th];
   for(int k=0;k<5;k++)
     {
      string ks=IntegerToString(k);
      SetT("cp"+ks,Money(pf[k])); SetT("cq"+ks,DoubleToString(bal>0?pf[k]/bal*100.0:0,2)); SetT("cn"+ks,IntegerToString(ct[k]));
      SetC("cp"+ks,pf[k]>0?p.good:(pf[k]<0?p.bad:p.txt)); SetC("cq"+ks,pf[k]>0?p.good:(pf[k]<0?p.bad:p.txt));
     }
  }

double TodayProfit()
  {
   datetime st=iTime(_Symbol,PERIOD_D1,0); double sum=0;
   if(!HistorySelect(st,TimeCurrent()+86400)) return 0;
   for(int i=0;i<HistoryDealsTotal();i++)
     {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      long ty=HistoryDealGetInteger(tk,DEAL_TYPE); if(ty!=DEAL_TYPE_BUY && ty!=DEAL_TYPE_SELL) continue;
      sum+=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION)+HistoryDealGetDouble(tk,DEAL_FEE);
     }
   return sum;
  }

// v2.6.0: statistics of the closed trades (all symbols and magic numbers), read from the account history
uint g_stT=0;
void UpdateStats(bool force=false)
  {
   if(!force && g_stT>0 && GetTickCount()-g_stT<15000) return;
   g_stT=GetTickCount();
   datetime now=TimeCurrent(); MqlDateTime d; TimeToStruct(now,d);
   datetime st[4];
   st[0]=now-(d.hour*3600+d.min*60+d.sec);                  // today (server day)
   st[1]=st[0]-((d.day_of_week+6)%7)*86400;                 // this week (from Monday)
   st[2]=st[0]-(d.day-1)*86400;                             // this month
   st[3]=st[0]-365*86400;                                   // last 12 months
   double net[4], gp[4], gl[4], wd[7]; int nt[4], nw[4], wn[7];
   ArrayInitialize(net,0); ArrayInitialize(gp,0); ArrayInitialize(gl,0); ArrayInitialize(wd,0);
   ArrayInitialize(nt,0); ArrayInitialize(nw,0); ArrayInitialize(wn,0);
   // v2.6.5: one trade = one position with all its deals (part closes, commission of the entry); it counts when it is fully closed.
   // Before, each part close was a trade of its own and the entry commission was missing in win rate and PF.
   if(HistorySelect(st[3]-90*86400,now+86400))
     {
      int n=HistoryDealsTotal(), np=0;
      CHashMap<long,int> ix; double pr[], vi[], vo[]; datetime tl[];
      for(int i=0;i<n;i++)
        {
         ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
         long ty=HistoryDealGetInteger(tk,DEAL_TYPE); if(ty!=DEAL_TYPE_BUY && ty!=DEAL_TYPE_SELL) continue;
         datetime t=(datetime)HistoryDealGetInteger(tk,DEAL_TIME);
         double r=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION)+HistoryDealGetDouble(tk,DEAL_FEE);
         for(int k=0;k<4;k++) if(t>=st[k]) net[k]+=r;         // net = money booked in the period
         long pid=HistoryDealGetInteger(tk,DEAL_POSITION_ID), en=HistoryDealGetInteger(tk,DEAL_ENTRY); int j=-1;
         if(!ix.TryGetValue(pid,j))
           {
            j=np++; ix.Add(pid,j);
            if(np>ArraySize(pr)) { ArrayResize(pr,np+500); ArrayResize(vi,np+500); ArrayResize(vo,np+500); ArrayResize(tl,np+500); }
            pr[j]=0; vi[j]=0; vo[j]=0; tl[j]=0;
           }
         pr[j]+=r;
         if(en==DEAL_ENTRY_IN) vi[j]+=HistoryDealGetDouble(tk,DEAL_VOLUME); else { vo[j]+=HistoryDealGetDouble(tk,DEAL_VOLUME); tl[j]=t; }
        }
      for(int j=0;j<np;j++)
        {
         if(vo[j]<=0 || vo[j]<vi[j]-1e-8) continue;           // still open
         for(int k=0;k<4;k++) if(tl[j]>=st[k]) { nt[k]++; if(pr[j]>0) { nw[k]++; gp[k]+=pr[j]; } else gl[k]-=pr[j]; }
         if(tl[j]>=st[3]) { MqlDateTime dd; TimeToStruct(tl[j],dd); wd[dd.day_of_week]+=pr[j]; wn[dd.day_of_week]++; }
        }
     }
   // every line must fit the 280 px panel: one short header line, then numbers only
   string pn[4]; pn[0]=L("Today","امروز"); pn[1]=L("Week","هفته"); pn[2]=L("Month","ماه"); pn[3]=L("12 months","دوازده ماه");
   SetT("gs1",L("Period:  trades | win | net | PF","دوره:  تعداد | برد | خالص | PF"));
   for(int k=0;k<4;k++)
     {
      string pf=(gl[k]>0)?DoubleToString(gp[k]/gl[k],2):"-";
      string wr=(nt[k]>0)?DoubleToString(100.0*nw[k]/nt[k],0)+"%":"-";
      SetT("gs"+IntegerToString(k+2),pn[k]+":  "+IntegerToString(nt[k])+" | "+wr+" | "+(net[k]>=0?"+":"")+DoubleToString(net[k],2)+" | "+pf);
      SetC("gs"+IntegerToString(k+2),net[k]>0?g_pal[g_th].good:(net[k]<0?g_pal[g_th].bad:g_pal[g_th].txt));
     }
   string dnE[7]={"Sun","Mon","Tue","Wed","Thu","Fri","Sat"};
   string dnF[7]={"یکشنبه","دوشنبه","سه‌شنبه","چهارشنبه","پنجشنبه","جمعه","شنبه"};
   int bi=-1, wi=-1;
   for(int k=0;k<7;k++) { if(wn[k]==0) continue; if(bi<0 || wd[k]>wd[bi]) bi=k; if(wi<0 || wd[k]<wd[wi]) wi=k; }
   SetT("gs6",bi<0?" ":L("Best day: ","بهترین روز: ")+L(dnE[bi],dnF[bi])+"  "+(wd[bi]>=0?"+":"")+DoubleToString(wd[bi],2)+"  ("+IntegerToString(wn[bi])+")");
   SetT("gs7",wi<0?" ":L("Worst day: ","بدترین روز: ")+L(dnE[wi],dnF[wi])+"  "+(wd[wi]>=0?"+":"")+DoubleToString(wd[wi],2)+"  ("+IntegerToString(wn[wi])+")");
   SetT("gs8",g_lang==1?"مبلغ‌ها به ارز حساب و با هزینه‌ها؛ همه نمادها.":"In "+Cur()+", costs included. All symbols.");
   SetT("gs9",L("Best / worst day: last 12 months.","بهترین / بدترین روز: دوازده ماه اخیر."));
  }

void UpdateInfoPage()
  {
   string s=_Symbol, c=Cur();
   SetT("in0",Tx("Account: "+(string)AccountInfoInteger(ACCOUNT_LOGIN)+"  "+AccountInfoString(ACCOUNT_SERVER)));
   SetT("in1",Tx("Balance: "+Money(AccountInfoDouble(ACCOUNT_BALANCE))+" "+c));
   SetT("in2",Tx("Equity: "+Money(AccountInfoDouble(ACCOUNT_EQUITY))+" "+c));
   SetT("in3",Tx("Margin: "+Money(AccountInfoDouble(ACCOUNT_MARGIN))+"   Free: "+Money(AccountInfoDouble(ACCOUNT_MARGIN_FREE))));
   SetT("in4",Tx("Margin level: "+DoubleToString(AccountInfoDouble(ACCOUNT_MARGIN_LEVEL),1)+" %   Leverage 1:"+(string)AccountInfoInteger(ACCOUNT_LEVERAGE)));
   SetT("in5",Tx("Today closed P/L: "+Money(TodayProfit())+" "+c));
   SetT("in6",Tx("Symbol: "+s+"   Spread: "+(string)SymbolInfoInteger(s,SYMBOL_SPREAD)+" pts"));
   SetT("in7",Tx("Point: "+DoubleToString(PtOf(s),DgOf(s))+"   Digits: "+(string)DgOf(s)));
   SetT("in8",Tx("Tick value: "+DoubleToString(SymbolInfoDouble(s,SYMBOL_TRADE_TICK_VALUE),4)+"  size: "+DoubleToString(SymbolInfoDouble(s,SYMBOL_TRADE_TICK_SIZE),DgOf(s))));
   SetT("in9",Tx("Lot min/step/max: "+DoubleToString(SymbolInfoDouble(s,SYMBOL_VOLUME_MIN),2)+" / "+DoubleToString(SymbolInfoDouble(s,SYMBOL_VOLUME_STEP),2)+" / "+DoubleToString(SymbolInfoDouble(s,SYMBOL_VOLUME_MAX),2)));
   SetT("in10",Tx("Stops level: "+(string)SymbolInfoInteger(s,SYMBOL_TRADE_STOPS_LEVEL)+" pts   Freeze: "+(string)SymbolInfoInteger(s,SYMBOL_TRADE_FREEZE_LEVEL)));
   SetT("in11",Tx("Open positions: "+(string)PositionsTotal()+"   Pending: "+(string)OrdersTotal()));
   SetT("in12",Tx("Virtual SL/TP: "+(string)ArraySize(g_vs)+"   Virtual pending: "+(string)ArraySize(g_vp)));
   SetT("in13",Tx("Managed plans (parts): "+(string)ArraySize(g_pl)+"   Time tasks: "+(string)ArraySize(g_tt)));
   SetT("in14",g_nInst<=1?L("Aysa Trade panels: 1","پنل‌های آیسا ترید: ۱")
                         :L("Panels: "+(string)g_nInst+"   This chart manages "+_Symbol+": "+(g_symMaster?"yes":"no"),
                            "پنل‌ها: "+(string)g_nInst+"   مدیریت "+_Symbol+" با این نمودار: "+(g_symMaster?"بله":"خیر")));
  }

void UpdateLive()
  {
   string s=_Symbol; int dg=DgOf(s);
   double ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
   SetT("clk","Brk "+TimeToString(TimeCurrent(),TIME_SECONDS));
   SetT("clk2","Loc "+TimeToString(TimeLocal(),TIME_SECONDS));
   SetT("b_sell","Sell  |  "+DoubleToString(bid,dg));
   SetT("b_buy","Buy  |  "+DoubleToString(ask,dg));
   double rm=RiskMoney(), sl=g_sl;
   bool lc=Tg("t_lot");
   SetRO("e_lot",lc);
   if(lc && sl>0) SetEd("e_lot",CalcLot(s,g_ldir>0,sl),LotDg(SymbolInfoDouble(s,SYMBOL_VOLUME_STEP)));
   double lot=NormLot(s,Ed("e_lot")), mg=0;
   if(!OrderCalcMargin(g_ldir>0?ORDER_TYPE_BUY:ORDER_TYPE_SELL,s,lot,ask,mg)) mg=0;
   string pc=(g_rm>=1)?"  ("+DoubleToString(Ed("e_risk"),2)+" %)":"";
   SetT("lb_info","Risk "+Money(rm)+" "+Cur()+pc+"   Loss at SL "+Money(sl>0?LossPerLot(s,g_ldir>0,sl)*lot:0));
   string pr="";
   if(Tg("t_prop")) pr=g_prBlocked?"   PROP: blocked":"   Prop left "+Money(AccountInfoDouble(ACCOUNT_EQUITY)-MathMax(g_prv[2],g_prv[3]));
   string cm="";
   if(sl>0 && lot>0) { double cpl=CommPerLot(); cm=(cpl<0)?"   Comm ?":"   Comm "+Money(cpl*lot)+" "+Cur(); }
   SetT("lb_info2","Margin "+Money(mg)+"   Spread "+(string)SymbolInfoInteger(s,SYMBOL_SPREAD));
   string l3=cm+pr; StringTrimLeft(l3);
   SetT("lb_info3",l3);                         // commission and prop on their own line, so the footer fits the panel
   bool i3=(l3!="");
   if(i3!=g_info3) { g_info3=i3; ShowPage(); }      // ShowPage shows / hides lb_info3 (VisOf)
   UpdateDirLock();
   bool ht=(ArraySize(g_vp)>0);
   for(int i=PositionsTotal()-1;i>=0 && !ht;i--) if(PositionGetTicket(i)>0 && PositionGetString(POSITION_SYMBOL)==s) ht=true;
   for(int j=OrdersTotal()-1;j>=0 && !ht;j--)    if(OrderGetTicket(j)>0 && OrderGetString(ORDER_SYMBOL)==s) ht=true;
   if(ht!=g_hasTr || g_fnFirst) { g_fnFirst=false; FnAuto(ht); g_hasTr=ht; ShowPage(); }   // first pass: a trade closed while the EA was off restores Fn too
   if(g_page==1) UpdateCloseTable();
   if(g_page==PG_PROP) UpdatePropPage();
   if(g_page==PG_INFO) UpdateInfoPage();
   if(g_page==PG_STAT) UpdateStats();
   UpdateCompact();
   if(g_msgT>0 && TimeCurrent()-g_msgT>20) { SetT("lb_msg",""); SetT("lb_msg2",""); g_msgT=0; }
  }



//+------------------------------------------------------------------+
//| Part 3 : position management (BE, trailing, parts, virtual,      |
//|          OCO, limit trailing, time manager, alerts)              |
//+------------------------------------------------------------------+
string g_hk[]; int g_hh[];
datetime g_lastBar=0;
uint g_mouseT=0;

int GetH(string s,ENUM_TIMEFRAMES tf,int type,double a,double b)
  {
   string key=s+"|"+IntegerToString((int)tf)+"|"+IntegerToString(type)+"|"+DoubleToString(a,4)+"|"+DoubleToString(b,4);
   for(int i=0;i<ArraySize(g_hk);i++) if(g_hk[i]==key) return g_hh[i];
   int h=INVALID_HANDLE;
   if(type==TR_FRACTAL)  h=iFractals(s,tf);
   else if(type==TR_MA)  h=iMA(s,tf,(int)MathMax(1,a),0,(ENUM_MA_METHOD)(int)b,PRICE_CLOSE);
   else if(type==TR_SAR) h=iSAR(s,tf,a,b);
   else if(type==TR_ATR) h=iATR(s,tf,(int)MathMax(1,a));
   if(h==INVALID_HANDLE) return h;
   int n=ArraySize(g_hk); ArrayResize(g_hk,n+1); ArrayResize(g_hh,n+1); g_hk[n]=key; g_hh[n]=h;
   return h;
  }

double Buf(int h,int buf,int shift)
  {
   if(h==INVALID_HANDLE) return 0;
   double v[]; if(CopyBuffer(h,buf,shift,1,v)!=1) return 0;
   if(v[0]>1e300) return 0;
   return v[0];
  }

ENUM_TIMEFRAMES TTF() { return g_tfs[g_trTFi]; }

double MinStopDist(string s)
  {
   double pt=PtOf(s);
   return (MathMax((double)SymbolInfoInteger(s,SYMBOL_TRADE_STOPS_LEVEL),(double)SymbolInfoInteger(s,SYMBOL_TRADE_FREEZE_LEVEL))+2.0)*pt;
  }

//---------------------------------------------------------------- trailing stop (7 types)
double TrailSL(string s,bool buy,ulong tk)
  {
   double pt=PtOf(s); int dg=DgOf(s);
   double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK);
   double p2=TPp(1,tk), p3=TPp(2,tk), p4=TPp(3,tk), v=0, cand=0;
   if(p2<0 || p3<0 || p4<0) return 0;
   ENUM_TIMEFRAMES tf=TTF();
   if(g_trT==TR_PIPS)        cand=buy?bid-p2*pt:ask+p2*pt;
   else if(g_trT==TR_FRACTAL)
     {
      int h=GetH(s,tf,TR_FRACTAL,0,0); if(h==INVALID_HANDLE) return 0;
      double u[],l[]; ArraySetAsSeries(u,true); ArraySetAsSeries(l,true);
      if(CopyBuffer(h,0,0,100,u)<=0 || CopyBuffer(h,1,0,100,l)<=0) return 0;
      for(int i=2;i<100;i++) { double x=buy?l[i]:u[i]; if(x>0 && x<1e300) { v=x; break; } }
      if(v<=0) return 0;
      cand=buy?v-p2*pt:v+p2*pt;
     }
   else if(g_trT==TR_MA)
     {
      v=Buf(GetH(s,tf,TR_MA,p2,p3),0,1); if(v<=0) return 0;
      cand=buy?v-p4*pt:v+p4*pt;
     }
   else if(g_trT==TR_SAR)
     {
      v=Buf(GetH(s,tf,TR_SAR,p2,p3),0,1); if(v<=0) return 0;
      cand=buy?v-p4*pt:v+p4*pt;
     }
   else if(g_trT==TR_ATR)
     {
      v=Buf(GetH(s,tf,TR_ATR,p2,0),0,1); if(v<=0) return 0;
      cand=buy?bid-v*p3:ask+v*p3;
     }
   else if(g_trT==TR_HILO)
     {
      int n=(int)MathMax(1,p2);
      int idx=buy?iLowest(s,tf,MODE_LOW,n,1):iHighest(s,tf,MODE_HIGH,n,1); if(idx<0) return 0;
      v=buy?iLow(s,tf,idx):iHigh(s,tf,idx);
      cand=buy?v-p3*pt:v+p3*pt;
     }
   return NormPx(s,cand);
  }

void TrailPartial(ulong tk,string s,double profPts,double start)
  {
   double every=TPp(1,tk), pct=P(2); if(every<=0 || pct<=0) return;
   string gk="TA_PT_"+(string)tk, ik="TA_IV_"+(string)tk;
   int done=GlobalVariableCheck(gk)?(int)GlobalVariableGet(gk):0;
   int due=(int)MathFloor((profPts-start)/every)+1;
   if(due<=done) return;
   if(!HoldOK(tk)) return;
   double iv; if(GlobalVariableCheck(ik)) iv=GlobalVariableGet(ik); else { iv=PositionGetDouble(POSITION_VOLUME); GlobalVariableSet(ik,iv); }
   double cur=PositionGetDouble(POSITION_VOLUME), vol=((done+1)*pct>=99.99)?cur:PartVol(s,cur,iv*pct/100.0);
   if(vol<=0) { GlobalVariableSet(gk,done+1); return; }   // v2.6.5: too small to split: the trade stays open
   string rq="TA_tp"+(string)tk; if(!RqDue(rq)) return;
   g_trade.SetTypeFillingBySymbol(s); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
   bool ok;
   if(vol>=cur-1e-9) ok=g_trade.PositionClose(tk); else ok=g_trade.PositionClosePartial(tk,vol);
   if(ok) { RqClear(rq); GlobalVariableSet(gk,done+1); } else RqFail(rq);
  }

void ManageTrail()
  {
   bool gT=Tg("t_trail");
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(!Mgr(s)) continue;                               // another panel manages this symbol
      if(!AutoOn("TA_TR_",tk,gT && Pass(s,PositionGetInteger(POSITION_MAGIC)))) continue;   // v2.6.6: Off of this trade wins
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double pt=PtOf(s), open=PositionGetDouble(POSITION_PRICE_OPEN), sl=PositionGetDouble(POSITION_SL);
      int vi=FindVS(tk); if(vi>=0) sl=g_vs[vi].sl;         // v2.6.0: hidden SL/TP - the virtual level is moved
      double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK);
      double prof=(buy?bid-open:open-ask)/pt, start=TrailStartPts(tk), step=TPp(2,tk);
      if(start<0 || prof<start) continue;
      if(!PositionSelectByTicket(tk)) continue;
      if(g_trT==TR_PARTIAL) { TrailPartial(tk,s,prof,start); continue; }
      double cand=TrailSL(s,buy,tk); if(cand<=0) continue;
      double md=MinStopDist(s);
      if(buy)
        {
         if(cand>bid-md) continue;
         if(sl>0 && cand<=sl) continue;
         if(g_trT==TR_PIPS && sl>0 && cand-sl<step*pt) continue;
        }
      else
        {
         if(cand<ask+md) continue;
         if(sl>0 && cand>=sl) continue;
         if(g_trT==TR_PIPS && sl>0 && sl-cand<step*pt) continue;
        }
      string rq="TA_sl"+(string)tk; if(!RqDue(rq)) continue;
      if(SlTry(tk,cand,rq)) GlobalVariableSet("TA_AT_"+(string)tk,1);
     }
  }

//---------------------------------------------------------------- break-even
void ManageBE()
  {
   bool gB=Tg("t_be");
   double lockV=Ed("e_belock");
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(!Mgr(s)) continue;                               // another panel manages this symbol
      if(!AutoOn("TA_BE_",tk,gB && Pass(s,PositionGetInteger(POSITION_MAGIC)))) continue;   // v2.6.6: Off of this trade wins
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double pt=PtOf(s), open=PositionGetDouble(POSITION_PRICE_OPEN), sl=PositionGetDouble(POSITION_SL);
      int vi=FindVS(tk); if(vi>=0) sl=g_vs[vi].sl;         // v2.6.0: hidden SL/TP - the virtual level is moved
      double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK), md=MinStopDist(s);
      double trig=BeTrigPts(tk), lock=ToPts(lockV,g_beU,tk);
      if(trig<0 || lock<0) continue;
      double prof=(buy?bid-open:open-ask)/pt; if(prof<trig) continue;
      if(!PositionSelectByTicket(tk)) continue;
      double ns=BePrice(tk,lock);
      if((buy && (sl==0||ns>sl) && ns<bid-md) || (!buy && (sl==0||ns<sl) && ns>ask+md))
        { string rq="TA_sl"+(string)tk; if(RqDue(rq)) SlTry(tk,ns,rq); }
     }
  }

//---------------------------------------------------------------- partial close plans
int FindPlan(ulong t) { for(int i=0;i<ArraySize(g_pl);i++) if(g_pl[i].ticket==t) return i; return -1; }
void DelPlanAt(int i)
  {
   int n=ArraySize(g_pl); if(i<0||i>=n) return;
   for(int k=i;k<n-1;k++) g_pl[k]=g_pl[k+1];
   ArrayResize(g_pl,n-1);
  }

void CreatePlan(ulong tk)
  {
   if(!PositionSelectByTicket(tk)) return;
   string s=PositionGetString(POSITION_SYMBOL); double pt=PtOf(s);
   double open=PositionGetDouble(POSITION_PRICE_OPEN), sl=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP);
   bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
   int vi=FindVS(tk); if(vi>=0) { if(sl<=0) sl=g_vs[vi].sl; if(tp<=0) tp=g_vs[vi].tp; }
   double tpD=(tp>0)?MathAbs(tp-open)/pt:0, slD=(sl>0)?MathAbs(sl-open)/pt:0;
   // v2.6.2: R is the INITIAL stop distance (recorded once per trade), not the current SL - after breakeven that is ~0
   double r0=RPts(tk), rD=(r0>0)?r0:slD;
   bool slLoss=(sl>0 && (buy?sl<open:sl>open));
   double slSpan=slLoss?slD:r0;                        // evenly spaced SL levels: up to the SL, or 1R once it is past the entry
   if(!PositionSelectByTicket(tk)) return;
   PartPlan pl; ZeroMemory(pl);
   pl.ticket=tk; pl.initVol=PositionGetDouble(POSITION_VOLUME); pl.beAfter=Tg("t_be1")?1:0;
   int nT=0,nS=0;
   for(int k=1;k<=5;k++) { if(Ed("e_tpp"+IntegerToString(k))>0) nT++; if(Ed("e_slp"+IntegerToString(k))>0) nS++; }
   int a=0,b=0;
   for(int k=0;k<5;k++)
     {
      string ks=IntegerToString(k+1);
      double pc=Ed("e_tpp"+ks);
      if(Tg("t_tpp") && pc>0)
        {
         a++; double pts=Ed("e_tpd"+ks); if(g_ptU==1) pts*=rD; if(pts<=0 && tpD>0) pts=tpD*a/(nT+1);
         string pk="TA_P"+ks+"_"+(string)tk; if(GlobalVariableCheck(pk)) pts=GlobalVariableGet(pk);   // level moved on the Lines tool for this trade
         if(pts>0) { pl.tpPct[k]=pc; pl.tpPrice[k]=NormPx(s,buy?open+pts*pt:open-pts*pt); }
        }
      double ps=Ed("e_slp"+ks);
      if(Tg("t_slp") && ps>0)
        {
         b++; double pts2=Ed("e_sld"+ks); if(g_ptU==1) pts2*=rD; if(pts2<=0 && slSpan>0) pts2=slSpan*b/(nS+1);
         string pk2=PartGV(false,k+1,tk); if(GlobalVariableCheck(pk2)) pts2=GlobalVariableGet(pk2);
         if(pts2>0) { pl.slPct[k]=ps; pl.slPrice[k]=NormPx(s,buy?open-pts2*pt:open+pts2*pt); }
        }
     }
   // v2.6.5: no TP / SL yet, so automatic levels could not be placed: bit 2 / 4 = this side waits (see FillPlan)
   bool hT=false, hS=false; for(int k=0;k<5;k++) { if(pl.tpPct[k]>0) hT=true; if(pl.slPct[k]>0) hS=true; }
   if(Tg("t_tpp") && nT>0 && !hT) pl.beAfter|=2;
   if(Tg("t_slp") && nS>0 && !hS) pl.beAfter|=4;
   int n=ArraySize(g_pl); ArrayResize(g_pl,n+1); g_pl[n]=pl;
  }

// v2.6.5: called with the position selected. A side that waited for a TP / SL gets its levels when the trade has one, and levels
// dragged on the Lines tool of another chart (GV written a moment after the order) are taken over in the first seconds.
void FillPlan(int i,ulong tk,string s,bool buy,double bid,double ask)
  {
   int w=g_pl[i].beAfter&6; double pt=PtOf(s), op=PositionGetDouble(POSITION_PRICE_OPEN);
   if(TimeCurrent()-(datetime)PositionGetInteger(POSITION_TIME)<10)
      for(int k=0;k<5;k++) for(int sd=0;sd<2;sd++)
        {
         string gv=PartGV(sd==0,k+1,tk); if(!GlobalVariableCheck(gv)) continue;
         double lv=NormPx(s,(buy==(sd==0))?op+GlobalVariableGet(gv)*pt:op-GlobalVariableGet(gv)*pt);
         if(sd==0) { if(g_pl[i].tpPct[k]>0 && (g_pl[i].tpMask&(1<<k))==0) g_pl[i].tpPrice[k]=lv; }
         else      { if(g_pl[i].slPct[k]>0 && (g_pl[i].slMask&(1<<k))==0) g_pl[i].slPrice[k]=lv; }
        }
   if(w==0) return;
   double sl=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP); int vi=FindVS(tk); if(vi>=0) { sl=g_vs[vi].sl; tp=g_vs[vi].tp; }
   if(((w&2)==0 || tp<=0) && ((w&4)==0 || sl<=0)) return;
   int n=ArraySize(g_pl); CreatePlan(tk); if(ArraySize(g_pl)<=n) return;
   PartPlan x=g_pl[n]; ArrayResize(g_pl,n);
   bool gT=false, gS=false; double px=buy?bid:ask;
   for(int k=0;k<5;k++)
     {
      if((w&2)!=0 && x.tpPct[k]>0) { gT=true; if(buy?px<x.tpPrice[k]:px>x.tpPrice[k]) { g_pl[i].tpPct[k]=x.tpPct[k]; g_pl[i].tpPrice[k]=x.tpPrice[k]; } }   // a passed level is left out
      if((w&4)!=0 && x.slPct[k]>0) { gS=true; if(buy?px>x.slPrice[k]:px<x.slPrice[k]) { g_pl[i].slPct[k]=x.slPct[k]; g_pl[i].slPrice[k]=x.slPrice[k]; } }
     }
   if(gT) g_pl[i].beAfter&=~2; if(gS) g_pl[i].beAfter&=~4;
   if(!PositionSelectByTicket(tk)) return;
  }

// ---- v2.6.3: retry timing for trade requests that were refused (part closes, virtual pending orders)
string g_rqK[]; uint g_rqT[]; int g_rqN[];
int RqIdx(string k) { for(int i=0;i<ArraySize(g_rqK);i++) if(g_rqK[i]==k) return i; return -1; }
bool RqDue(string k) { int i=RqIdx(k); return (i<0 || GetTickCount()-g_rqT[i]>=3000); }    // one attempt every 3 s
int RqFail(string k)
  {
   int i=RqIdx(k);
   if(i<0) { i=ArraySize(g_rqK); ArrayResize(g_rqK,i+1); ArrayResize(g_rqT,i+1); ArrayResize(g_rqN,i+1); g_rqK[i]=k; g_rqN[i]=0; }
   g_rqT[i]=GetTickCount(); g_rqN[i]++; return g_rqN[i];
  }
void RqWait(string k)                                       // wait 3 s before the next attempt, without counting a failure
  {
   int i=RqIdx(k);
   if(i<0) { i=ArraySize(g_rqK); ArrayResize(g_rqK,i+1); ArrayResize(g_rqT,i+1); ArrayResize(g_rqN,i+1); g_rqK[i]=k; g_rqN[i]=0; }
   g_rqT[i]=GetTickCount();
  }
int RqClear(string k)
  {
   int i=RqIdx(k); if(i<0) return 0;
   int n=g_rqN[i], last=ArraySize(g_rqK)-1;
   g_rqK[i]=g_rqK[last]; g_rqT[i]=g_rqT[last]; g_rqN[i]=g_rqN[last];
   ArrayResize(g_rqK,last); ArrayResize(g_rqT,last); ArrayResize(g_rqN,last);
   return n;
  }
// the request went through (filled, partly filled or placed)
bool TradeDone(bool ok) { uint rc=g_trade.ResultRetcode(); return ok && (rc==TRADE_RETCODE_DONE || rc==TRADE_RETCODE_DONE_PARTIAL || rc==TRADE_RETCODE_PLACED); }

// ---- v2.6.3: partial close levels. Before, a level was marked done BEFORE the close was sent, so a refused close
// (requote, no connection, Algo Trading off, prop minimum hold) was never tried again. Now the volume the position
// must come down to is kept in GV TA_Q<x>_<ticket> (x = a..e TP1-5, f..j SL1-5) and the level is done only when the
// position volume has really reached it. A refused close is sent again every 3 s; a close that was carried out but
// not confirmed is recognised by the volume and never sent twice. Only one level of a trade is closed at a time.
string PartQ(int k,bool isTP,ulong tk) { return "TA_Q"+CharToString((uchar)('a'+k+(isTP?0:5)))+"_"+(string)tk; }
bool PartBusy(ulong tk,string self)
  {
   for(int x=0;x<5;x++) for(int sd=0;sd<2;sd++) { string q=PartQ(x,sd==0,tk); if(q!=self && GlobalVariableCheck(q)) return true; }
   return false;
  }
void PartDone(int i,ulong tk,int k,bool isTP,string q)
  {
   bool first=(isTP && g_pl[i].tpMask==0);
   if(isTP) g_pl[i].tpMask|=(1<<k); else g_pl[i].slMask|=(1<<k);
   GlobalVariableDel(q);
   string nm=(isTP?"TP":"SL")+IntegerToString(k+1);
   if(RqClear(q)>0) ShowMsg(L("Part "+nm+" closed after a retry (#"+(string)tk+")","بستن جزئی "+nm+" با تلاش دوباره انجام شد (#"+(string)tk+")"));
   if(first && (g_pl[i].beAfter&1)!=0 && PositionSelectByTicket(tk)) SetPosSL(tk,BePrice(tk,0));
  }
// returns true when a close was sent or is waiting: the other levels of this trade wait for the next pass
bool PartStep(int i,ulong tk,string s,bool buy,double bid,double ask,int k,bool isTP)
  {
   double pc=isTP?g_pl[i].tpPct[k]:g_pl[i].slPct[k];
   int msk=isTP?g_pl[i].tpMask:g_pl[i].slMask;
   if(pc<=0 || (msk&(1<<k))!=0) return false;
   string q=PartQ(k,isTP,tk);
   bool pend=GlobalVariableCheck(q);
   double lv=isTP?g_pl[i].tpPrice[k]:g_pl[i].slPrice[k];
   bool hit=isTP?(buy?bid>=lv:ask<=lv):(buy?bid<=lv:ask>=lv);
   if(!pend && !hit) return false;
   if(!PositionSelectByTicket(tk)) return true;
   double cur=PositionGetDouble(POSITION_VOLUME), st=SymbolInfoDouble(s,SYMBOL_VOLUME_STEP); if(st<=0) st=0.01;
   if(pend && cur<=GlobalVariableGet(q)+st*0.5) { PartDone(i,tk,k,isTP,q); return true; }
   if(!pend && PartBusy(tk,q)) return true;
   if(!RqDue(q)) return true;
   string nm=(isTP?"TP":"SL")+IntegerToString(k+1);
   if(!pend)
     {
      // v2.6.5: the whole trade is closed only when the levels up to this one add up to 100 %; a part that is too small is skipped
      double cum=pc; for(int j=0;j<5;j++) if((msk&(1<<j))!=0) cum+=isTP?g_pl[i].tpPct[j]:g_pl[i].slPct[j];
      double pv=(cum>=99.99)?cur:PartVol(s,cur,g_pl[i].initVol*pc/100.0);
      if(pv<=0) { ShowMsg(L("Part ","بستن جزئی ")+nm+" #"+(string)tk+": "+g_tooS()+L(" - nothing closed"," - چیزی بسته نشد")); PartDone(i,tk,k,isTP,q); return true; }
      GlobalVariableSet(q,MathMax(0.0,cur-pv));
     }
   int left=HoldLeft(tk);
   if(left>0 && PosPL()>0)                           // prop minimum hold: the close waits, it is not dropped
     {
      if(RqFail(q)==1) ShowMsg(L("Part "+nm+" waits for the prop min hold: #"+(string)tk+" in "+IntegerToString(left)+" s",
                                 "بستن جزئی "+nm+" منتظر حداقل زمان پراپ است: #"+(string)tk+" تا "+IntegerToString(left)+" ثانیه"),true);
      return true;
     }
   double vol=NormLot(s,cur-GlobalVariableGet(q));
   g_trade.SetTypeFillingBySymbol(s); g_trade.SetDeviationInPoints((int)Ed("e_slip"));
   bool ok=(vol>=cur-st*0.5)?g_trade.PositionClose(tk):g_trade.PositionClosePartial(tk,vol);
   if(TradeDone(ok))
     {
      // filled: done now (the position volume can still show the old value for a moment, so it is not checked here).
      // Partly filled / only placed: the volume confirms it on a later pass, and nothing is sent again for 3 s.
      if(g_trade.ResultRetcode()==TRADE_RETCODE_DONE) PartDone(i,tk,k,isTP,q); else RqWait(q);
      return true;
     }
   int n=RqFail(q);
   if(n==1 || n%10==0)
      ShowMsg(L("Part "+nm+" close failed (#"+(string)tk+"): "+g_trade.ResultRetcodeDescription()+" - retrying every 3 s",
                "بستن جزئی "+nm+" ناموفق بود (#"+(string)tk+"): "+g_trade.ResultRetcodeDescription()+" - هر ۳ ثانیه دوباره امتحان می‌شود"),true);
   return true;
  }

void ManageParts()
  {
   for(int i=ArraySize(g_pl)-1;i>=0;i--)
     {
      ulong tk=g_pl[i].ticket;
      if(!PositionSelectByTicket(tk)) { if(g_master && g_ready && GoneFor("p"+(string)tk)) { GoneClear("p"+(string)tk); DelPlanAt(i); } continue; }
      GoneClear("p"+(string)tk);
      string s=PositionGetString(POSITION_SYMBOL);
      if(!Mgr(s)) continue;                               // another panel manages this symbol
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK);
      FillPlan(i,tk,s,buy,bid,ask);
      for(int k=0;k<5;k++)
        {
         if(PartStep(i,tk,s,buy,bid,ask,k,true)) break;
         if(PartStep(i,tk,s,buy,bid,ask,k,false)) break;
        }
     }
   if(Tg("t_tpp") || Tg("t_slp"))
      for(int j=PositionsTotal()-1;j>=0;j--)
        {
         ulong t2=PositionGetTicket(j); if(t2==0) continue;
         if(!MPass(PositionGetString(POSITION_SYMBOL),PositionGetInteger(POSITION_MAGIC))) continue;
         if(FindPlan(t2)<0) CreatePlan(t2);
        }
  }

// v2.6.2: re-applying the Parts page keeps what already happened (executed levels, initial volume). A new level that
// the price has already passed would close at once: the old level is kept instead, or it is left out.
void ApplyPlans()
  {
   SyncData();
   int done=0, held=0;
   for(int j=PositionsTotal()-1;j>=0;j--)
     {
      ulong t=PositionGetTicket(j); if(t==0) continue;
      string s=PositionGetString(POSITION_SYMBOL);
      if(!Pass(s,PositionGetInteger(POSITION_MAGIC))) continue;
      int p=FindPlan(t); bool had=(p>=0);
      PartPlan old; ZeroMemory(old);
      if(had) { old=g_pl[p]; DelPlanAt(p); }
      for(int k=1;k<=5;k++) { GlobalVariableDel(PartGV(true,k,t)); GlobalVariableDel(PartGV(false,k,t)); }   // the page values win
      CreatePlan(t);
      p=FindPlan(t); if(p<0 || !PositionSelectByTicket(t)) continue;
      bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
      double px=buy?SymbolInfoDouble(s,SYMBOL_BID):SymbolInfoDouble(s,SYMBOL_ASK);
      if(had) { g_pl[p].initVol=old.initVol; g_pl[p].tpMask=old.tpMask; g_pl[p].slMask=old.slMask; }
      for(int k=0;k<5;k++)
        {
         if(had && (old.tpMask&(1<<k))!=0) { g_pl[p].tpPct[k]=old.tpPct[k]; g_pl[p].tpPrice[k]=old.tpPrice[k]; }
         else if(g_pl[p].tpPct[k]>0 && (buy?px>=g_pl[p].tpPrice[k]:px<=g_pl[p].tpPrice[k]))
           { held++; g_pl[p].tpPct[k]=had?old.tpPct[k]:0; g_pl[p].tpPrice[k]=had?old.tpPrice[k]:0; }
         if(had && (old.slMask&(1<<k))!=0) { g_pl[p].slPct[k]=old.slPct[k]; g_pl[p].slPrice[k]=old.slPrice[k]; }
         else if(g_pl[p].slPct[k]>0 && (buy?px<=g_pl[p].slPrice[k]:px>=g_pl[p].slPrice[k]))
           { held++; g_pl[p].slPct[k]=had?old.slPct[k]:0; g_pl[p].slPrice[k]=had?old.slPrice[k]:0; }
        }
      done++;
     }
   SyncData();
   DrawLevels(); UpdateLines();
   string m=L("Parts plan applied to "+(string)done+" position(s)","طرح Parts روی "+(string)done+" معامله اعمال شد");
   if(held>0) m+=L("; "+(string)held+" passed level(s) not applied","؛ "+(string)held+" سطح ردشده اعمال نشد");
   ShowMsg(m,held>0);
  }

//---------------------------------------------------------------- virtual SL/TP and virtual pending
// v2.6.0 Smart SL (Guard page): a hidden SL is hit only when a candle of this chart's timeframe has CLOSED beyond it.
// Called with the position selected. Without candle data for the symbol the plain price check is used.
// v2.6.5: the timeframe of the chart on which Smart SL was turned on, for every panel (was: the managing chart's own, which could
// be another chart of the symbol)
ENUM_TIMEFRAMES SslTF() { int v=(int)GetG("sslTF",0); return (v>0 && PeriodSeconds((ENUM_TIMEFRAMES)v)>0)?(ENUM_TIMEFRAMES)v:(ENUM_TIMEFRAMES)_Period; }
// v2.6.5: only a candle that closed AFTER the SL got its present price counts (GV TA_SV_ / TA_ST_<ticket>: price and time).
// Before, a trailing or breakeven step above the last close closed the trade at once, far from the SL.
bool SmartSLHit(ulong tk,string s,bool buy,double sl,double px)
  {
   bool now=buy?(px<=sl):(px>=sl);
   if(Find("TA_t_ssl")<0 || !Tg("t_ssl")) return now;
   string kv="TA_SV_"+(string)tk, kt="TA_ST_"+(string)tk;
   if(!GlobalVariableCheck(kt) || !GlobalVariableCheck(kv) || GlobalVariableGet(kv)!=sl) { GlobalVariableSet(kv,sl); GlobalVariableSet(kt,(double)TimeCurrent()); }
   datetime st=(datetime)GlobalVariableGet(kt);
   ENUM_TIMEFRAMES tf=SslTF();
   datetime bt=iTime(s,tf,1); double c=iClose(s,tf,1);
   if(bt<=0 || c<=0) return now;
   if(bt+PeriodSeconds(tf)<=(datetime)PositionGetInteger(POSITION_TIME)) return false;   // that candle closed before the trade was opened
   if(bt+PeriodSeconds(tf)<=st) return false;                                            // ...or before the SL was put here
   return buy?(c<=sl):(c>=sl);
  }

void ManageVS()
  {
   for(int i=ArraySize(g_vs)-1;i>=0;i--)
     {
      ulong tk=g_vs[i].ticket;
      if(PositionSelectByTicket(tk))
        {
         GoneClear("v"+(string)tk);
         string s=PositionGetString(POSITION_SYMBOL);
         if(!Mgr(s)) continue;                            // only one panel may close it
         bool buy=(PositionGetInteger(POSITION_TYPE)==POSITION_TYPE_BUY);
         double bid=SymbolInfoDouble(s,SYMBOL_BID), ask=SymbolInfoDouble(s,SYMBOL_ASK);
         bool hit=false, slh=(g_vs[i].sl>0 && SmartSLHit(tk,s,buy,g_vs[i].sl,buy?bid:ask));
         if(buy)  hit=(slh||(g_vs[i].tp>0 && bid>=g_vs[i].tp));
         else     hit=(slh||(g_vs[i].tp>0 && ask<=g_vs[i].tp));
         // v2.6.5: a refused close is sent again after 0.5 s (after 5 attempts every 3 s, was: every tick) and reported; a hit is announced
         string rq="TA_vs"+(string)tk; int ri=RqIdx(rq);
         if(!hit) { if(ri>=0) RqClear(rq); continue; }
         if(ri>=0 && GetTickCount()-g_rqT[ri]<(uint)(g_rqN[ri]<5?500:3000)) continue;
         double pl=PosPL(); string nm=slh?"SL":"TP"; int hl=HoldLeft(tk);
         if(hl>0 && pl>0)                                 // prop minimum hold: one message, the close waits
           {
            if(RqFail(rq)==1) ShowMsg(L("Hidden "+nm+" #"+(string)tk+" waits for the prop min hold: "+(string)hl+" s","سطح مخفی "+nm+" معامله #"+(string)tk+" منتظر حداقل زمان پراپ: "+(string)hl+" ثانیه"),true);
            continue;
           }
         if(CloseTicket(tk))
           {
            RqClear(rq); RqWait(rq);
            Snd(slh?"stops.wav":"ok.wav");
            string m=L("Hidden "+nm+" hit: ","سطح مخفی "+nm+" خورد: ")+s+"  "+(pl>=0?"+":"")+DoubleToString(pl,2)+" "+Cur();
            ShowMsg(m); TgSend(m);
           }
         else
           {
            int f=RqFail(rq);
            if(f==1 || f%10==0)
              {
               string m=L("HIDDEN "+nm+" #"+(string)tk+" NOT CLOSED: "+g_trade.ResultRetcodeDescription()+" - trying again","سطح مخفی "+nm+" معامله #"+(string)tk+" بسته نشد: "+g_trade.ResultRetcodeDescription()+" - دوباره تلاش می‌شود");
               ShowMsg(m,true); TgSend(m);
              }
           }
        }
      else if(OrderSelect(tk)) GoneClear("v"+(string)tk);
      else if(g_master && g_ready && GoneFor("v"+(string)tk)) { GoneClear("v"+(string)tk); DelVSat(i); }   // v2.6.5: only when it is really gone
     }
  }

// v2.6.7: may a triggered virtual order be opened now?  0 = yes, 1 = never (the price is already past its SL),
// 2 = wait: too far past the entry, 3 = wait: the spread reaches the SL (the trade would be stopped at once)
#define VP_LATE_STOP  0.3      // a Stop: at most this part of the SL distance past the entry (more risk than planned)
#define VP_LATE_LIMIT 0.5      // a Limit: a better price, but at least half of the SL distance must be left
// range = VPRange(), only used for a Stop without SL
int VPCheck(int t,double price,double sl,double tp,double ask,double bid,double range)
  {
   bool buy=(t==ORDER_TYPE_BUY_STOP||t==ORDER_TYPE_BUY_LIMIT), lim=(t==ORDER_TYPE_BUY_LIMIT||t==ORDER_TYPE_SELL_LIMIT);
   double dist=(sl>0)?(buy?price-sl:sl-price):0;
   double late=buy?(lim?price-ask:ask-price):(lim?bid-price:price-bid);      // how far the price went past the entry
   if(tp>0 && (buy?(tp>price && bid>=tp):(tp<price && ask<=tp))) return 2;    // already past the TP: nothing left to win
   if(dist<=0) return (!lim && range>0 && late>VP_LATE_STOP*range)?2:0;       // no SL (or on the wrong side: the server decides)
   if(lim && (buy?ask<=sl:bid>=sl)) return 1;
   if(late>(lim?VP_LATE_LIMIT:VP_LATE_STOP)*dist) return 2;
   if(buy?bid<=sl:ask>=sl) return 3;
   return 0;
  }
// the distance a Stop without SL is measured with: the average size of the last 14 closed H1 candles, the same on every chart
double VPRange(string s)
  {
   double sum=0; int n=0;
   for(int i=1;i<=14;i++) { double h=iHigh(s,PERIOD_H1,i), l=iLow(s,PERIOD_H1,i); if(h>0 && l>0 && h>l) { sum+=h-l; n++; } }
   if(n>=5) return sum/n;
   return MathMax(Ed("e_slip")*PtOf(s),10*(SymbolInfoDouble(s,SYMBOL_ASK)-SymbolInfoDouble(s,SYMBOL_BID)))/VP_LATE_STOP;   // no history yet
  }
void VPRqClear(int id) { string rq="TA_vp"+IntegerToString(id); RqClear(rq); RqClear(rq+"g"); RqClear(rq+"d"); RqClear(rq+"s"); }
void VPDrop(int i,string why)
  {
   string s=SymOf(g_vp[i].sym), p=DoubleToString(g_vp[i].price,DgOf(s));
   VPRqClear(g_vp[i].id); DelVPat(i);
   ShowMsg(L("Virtual pending "+s+" @ "+p+" deleted: ","سفارش مجازی "+s+" @ "+p+" حذف شد: ")+why,true);
  }
// v2.6.7: expired virtual orders. Called before anything is sent, so a retry can never open an expired order, and from the
// timer, so it also works without ticks and with Algo Trading off
void VPExpire()
  {
   if(!g_acctUp) return;
   datetime now=CtNow();
   for(int i=ArraySize(g_vp)-1;i>=0;i--)
      if(g_vp[i].exp>0 && now>=g_vp[i].exp && Mgr(SymOf(g_vp[i].sym))) VPDrop(i,L("expired (Guard, Pending expiry)","منقضی شد (محافظ، Pending expiry)"));
  }

void ManageVP()
  {
   if(!g_acctUp) return;                                  // v2.6.5: account not loaded yet
   VPExpire();
   for(int i=ArraySize(g_vp)-1;i>=0;i--)
     {
      string s=SymOf(g_vp[i].sym);
      if(!Mgr(s)) continue;                               // only one panel may trigger it (no double position)
      double ask=SymbolInfoDouble(s,SYMBOL_ASK), bid=SymbolInfoDouble(s,SYMBOL_BID);
      if(ask<=0 || bid<=0) continue;                      // v2.6.7: no quote yet (0 would look like a very low price)
      int t=g_vp[i].type; bool trig=false, buy=(t==ORDER_TYPE_BUY_STOP||t==ORDER_TYPE_BUY_LIMIT);
      if(t==ORDER_TYPE_BUY_STOP)   trig=(ask>=g_vp[i].price);
      if(t==ORDER_TYPE_BUY_LIMIT)  trig=(ask<=g_vp[i].price);
      if(t==ORDER_TYPE_SELL_STOP)  trig=(bid<=g_vp[i].price);
      if(t==ORDER_TYPE_SELL_LIMIT) trig=(bid>=g_vp[i].price);
      if(!trig) continue;
      if(g_prBlocked) { VPDrop(i,L("prop limit reached, trading is blocked","حد پراپ پر شده و معامله قفل است")); continue; }   // v2.6.7: with the reason
      bool nsl=(g_vp[i].sl<=0 && (t==ORDER_TYPE_BUY_STOP||t==ORDER_TYPE_SELL_STOP));
      int chk=VPCheck(t,g_vp[i].price,g_vp[i].sl,g_vp[i].tp,ask,bid,nsl?VPRange(s):0);
      if(chk==1) { VPDrop(i,L("the price is already past its SL","قیمت از SL آن رد شده است")); continue; }
      string rq="TA_vp"+IntegerToString(g_vp[i].id);
      if(!RqDue(rq)) continue;                           // v2.6.3: a refused order is sent again after 3 s
      // v2.6.5: the guards and the risk are checked again now; a Stop whose price was left far behind (EA was off, gap) would
      // enter with a much bigger risk than planned. The order is kept and opens when the conditions fit.
      {
       string why="", wk="";                              // v2.6.7: each reason has its own counter, so a new reason is reported at once
       if(!GuardOK(s,0,g_vp[i].lot,true)) { wk="g"; why=L("Guard limit (spread / lot / trades per day)","حد محافظ (اسپرد / لات / تعداد روز)"); }
       else if(chk==2) { wk="d"; why=L("the price is too far past the entry","قیمت خیلی از نقطه ورود رد شده"); }
       else if(chk==3) { wk="s"; why=L("the spread reaches its SL","اسپرد به SL آن می‌رسد"); }
       if(why!="")
         {
          RqWait(rq); int f=RqFail(rq+wk);
          if(f==1 || f%200==0) ShowMsg(L("Virtual pending "+s+" waits: ","سفارش مجازی "+s+" منتظر است: ")+why,true);
          continue;
         }
      }
      VPend v=g_vp[i]; string cmt=CharArrayToString(v.cmt);
      VPend oco[]; int no=0;                             // OCO partners, kept until the order is really opened
      DelVPat(i);
      if(StringFind(cmt,"OCO#")==0)
         for(int k=ArraySize(g_vp)-1;k>=0;k--) if(CharArrayToString(g_vp[k].cmt)==cmt) { ArrayResize(oco,no+1); oco[no++]=g_vp[k]; DelVPat(k); }
      i=ArraySize(g_vp);      // the list got shorter (OCO partner removed): continue safely from the new end
      bool vsl=Tg("t_vsl");
      g_trade.SetDeviationInPoints((int)Ed("e_slip")); g_trade.SetTypeFillingBySymbol(s); g_trade.SetExpertMagicNumber(InpMagic);
      double px=buy?ask:bid;
      bool ok=g_trade.PositionOpen(s,buy?ORDER_TYPE_BUY:ORDER_TYPE_SELL,v.lot,px,vsl?0:v.sl,vsl?0:v.tp,cmt);
      if(TradeDone(ok))
        {
         VPRqClear(v.id);
         MoveItemX((ulong)v.id,ResultPosId(s));
         if(vsl) AddVS(ResultPosId(s),v.sl,v.tp);
         for(int q=1;q<=5;q++)                              // part levels moved on the Lines tool follow the trade
           {
            for(int side=0;side<2;side++)
              {
               string po=PartGV(side==0,q,(ulong)v.id);
               if(GlobalVariableCheck(po)) { GlobalVariableSet(PartGV(side==0,q,ResultPosId(s)),GlobalVariableGet(po)); GlobalVariableDel(po); }
              }
           }
         ShowMsg("Virtual pending triggered: "+s);
         if(Tg("t_ashot")) Shot();
        }
      else if(VPRefused(g_trade.ResultRetcode()))
        {
         // v2.6.3: before, the order was already deleted here and was lost. The server refused it, so nothing was
         // opened: the order (and its OCO partners) goes back to the list and is sent again while the price is there.
         int n=ArraySize(g_vp); ArrayResize(g_vp,n+1+no); g_vp[n]=v;
         for(int k=0;k<no;k++) g_vp[n+1+k]=oco[k];
         int f=RqFail(rq);
         if(f==1 || f%10==0)
            ShowMsg(L("Virtual pending "+s+" refused: "+g_trade.ResultRetcodeDescription()+" - kept, retrying every 3 s (delete it to cancel)",
                      "سفارش مجازی "+s+" رد شد: "+g_trade.ResultRetcodeDescription()+" - نگه داشته شد و هر ۳ ثانیه دوباره ارسال می‌شود (برای لغو حذفش کنید)"),true);
        }
      else
        {
         // no clear answer (timeout, unknown result): the order may have been opened, so it is NOT sent again
         VPRqClear(v.id);
         ShowMsg(L("Virtual pending "+s+": no clear answer ("+g_trade.ResultRetcodeDescription()+"). Check the open positions",
                   "سفارش مجازی "+s+": پاسخ روشنی نیامد ("+g_trade.ResultRetcodeDescription()+"). معاملات باز را بررسی کنید"),true);
        }
     }
  }

// v2.6.3: answers that mean the server (or the terminal) did not open anything: safe to send the order again
bool VPRefused(uint rc)
  {
   return rc==TRADE_RETCODE_REQUOTE || rc==TRADE_RETCODE_REJECT || rc==TRADE_RETCODE_CANCEL || rc==TRADE_RETCODE_INVALID ||
          rc==TRADE_RETCODE_INVALID_VOLUME || rc==TRADE_RETCODE_INVALID_PRICE || rc==TRADE_RETCODE_INVALID_STOPS ||
          rc==TRADE_RETCODE_TRADE_DISABLED || rc==TRADE_RETCODE_MARKET_CLOSED || rc==TRADE_RETCODE_NO_MONEY ||
          rc==TRADE_RETCODE_PRICE_CHANGED || rc==TRADE_RETCODE_PRICE_OFF || rc==TRADE_RETCODE_TOO_MANY_REQUESTS ||
          rc==TRADE_RETCODE_SERVER_DISABLES_AT || rc==TRADE_RETCODE_CLIENT_DISABLES_AT || rc==TRADE_RETCODE_LOCKED ||
          rc==TRADE_RETCODE_FROZEN || rc==TRADE_RETCODE_INVALID_FILL || rc==TRADE_RETCODE_CONNECTION ||
          rc==TRADE_RETCODE_LIMIT_VOLUME || rc==TRADE_RETCODE_LIMIT_POSITIONS;
  }

void HideStops()
  {
   int done=0, fail=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
     {
      ulong tk=PositionGetTicket(i); if(tk==0) continue;
      if(!Pass(PositionGetString(POSITION_SYMBOL),PositionGetInteger(POSITION_MAGIC))) continue;
      double sl=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP);
      if(sl<=0 && tp<=0) continue;
      int vi=FindVS(tk); double sl1=sl, tp1=tp; if(vi>=0) { if(sl1<=0) sl1=g_vs[vi].sl; if(tp1<=0) tp1=g_vs[vi].tp; }   // v2.6.5: an already hidden level is kept
      if(g_trade.PositionModify(tk,0,0)) { AddVS(tk,sl1,tp1); done++; } else fail++;
     }
   if(done+fail==0) ShowMsg("No SL/TP to hide",true);
   else ShowMsg(Tx("SL/TP hidden (virtual)")+": "+(string)done+(fail>0?L(" | failed "," | ناموفق ")+(string)fail:""),fail>0);
  }

void ShowStops()
  {
   for(int i=ArraySize(g_vs)-1;i>=0;i--)
     {
      ulong tk=g_vs[i].ticket;
      if(!PositionSelectByTicket(tk)) continue;
      if(g_trade.PositionModify(tk,g_vs[i].sl,g_vs[i].tp)) DelVSat(i);
      else ShowMsg("Restore failed #"+(string)tk+": "+g_trade.ResultRetcodeDescription(),true);
     }
  }

//---------------------------------------------------------------- limit trailing, OCO, caps
void ManageLimitTrail()
  {
   if(!Tg("t_ltr")) return;
   double step=Ed("e_lstep");
   for(int i=OrdersTotal()-1;i>=0;i--)
     {
      ulong tk=OrderGetTicket(i); if(tk==0) continue;
      string s=OrderGetString(ORDER_SYMBOL); long ty=OrderGetInteger(ORDER_TYPE);
      if(ty!=ORDER_TYPE_BUY_LIMIT && ty!=ORDER_TYPE_SELL_LIMIT) continue;
      if(!MPass(s,OrderGetInteger(ORDER_MAGIC)) || LkE(tk)) continue;
      double pt=PtOf(s), op=OrderGetDouble(ORDER_PRICE_OPEN), sl=OrderGetDouble(ORDER_SL), tp=OrderGetDouble(ORDER_TP);
      bool buy=(ty==ORDER_TYPE_BUY_LIMIT);
      double ref=buy?SymbolInfoDouble(s,SYMBOL_ASK):SymbolInfoDouble(s,SYMBOL_BID);
      string gk="TA_LD_"+(string)tk;
      if(!GlobalVariableCheck(gk)) { GlobalVariableSet(gk,MathAbs(ref-op)/pt); continue; }
      double dist=GlobalVariableGet(gk);
      double np=NormPx(s,buy?ref-dist*pt:ref+dist*pt);
      // v2.6.5: only towards the price (Buy Limit up, Sell Limit down). It also ran away from a price that came
      // nearer, so the order was practically never filled
      if((buy?np-op:op-np)<MathMax(1.0,step)*pt-pt/2) continue;
      string rq="TA_lt"+(string)tk; if(!RqDue(rq)) continue;
      double d=np-op;
      PrintFormat("AysaTrade: Limit trailing moves #%I64u %s from %s to %s",tk,s,DoubleToString(op,DgOf(s)),DoubleToString(np,DgOf(s)));
      if(OrdMod(tk,np,(sl>0 && !LkS(tk))?NormPx(s,sl+d):sl,(tp>0 && !LkT(tk))?NormPx(s,tp+d):tp))
        {
         RqClear(rq);
         int vi=FindVS(tk);                               // v2.6.5: a hidden SL / TP moves with the order (it stayed behind: wrong risk)
         if(vi>=0)
           {
            if(g_vs[vi].sl>0 && !LkS(tk)) g_vs[vi].sl=NormalizeDouble(g_vs[vi].sl+d,DgOf(s));
            if(g_vs[vi].tp>0 && !LkT(tk)) g_vs[vi].tp=NormalizeDouble(g_vs[vi].tp+d,DgOf(s));
           }
        }
      else if(RqFail(rq)==1) ShowMsg("Modify failed: "+g_trade.ResultRetcodeDescription(),true);
     }
  }

void ManageOCO()
  {
   for(int i=OrdersTotal()-1;i>=0;i--)
     {
      ulong tk=OrderGetTicket(i); if(tk==0) continue;
      string cm=OrderGetString(ORDER_COMMENT);
      if(StringFind(cm,"OCO#")!=0) continue;
      string s=OrderGetString(ORDER_SYMBOL); bool trig=false;
      for(int j=PositionsTotal()-1;j>=0;j--)
        {
         if(PositionGetTicket(j)==0) continue;
         if(PositionGetString(POSITION_SYMBOL)==s && PositionGetString(POSITION_COMMENT)==cm) { trig=true; break; }
        }
      if(trig) g_trade.OrderDelete(tk);
     }
   for(int g=GlobalVariablesTotal()-1;g>=0;g--)
     {
      string n=GlobalVariableName(g);
      if(StringFind(n,"TA_OC_")!=0) continue;
      ulong a=(ulong)StringToInteger(StringSubstr(n,6)); ulong b=(ulong)GlobalVariableGet(n);
      if(!OrderSelect(a)) { if(g_ready) GlobalVariableDel(n); continue; }       // v2.6.5: not while the orders are not loaded
      if(OrderSelect(b)) { GoneClear("o"+(string)b); continue; }
      // partner is gone: filled (position open, or already closed) -> delete this one; cancelled -> only unlink
      bool filled=PositionSelectByTicket(b);
      if(!filled && HistoryOrderSelect(b)) filled=(HistoryOrderGetInteger(b,ORDER_STATE)==ORDER_STATE_FILLED || HistoryOrderGetInteger(b,ORDER_STATE)==ORDER_STATE_PARTIAL);
      // v2.6.5: the link stays until the other order is really deleted, and "cancelled" is believed only after 5 s
      if(filled)
        {
         string rq="TA_oc"+(string)a; if(!RqDue(rq)) continue;
         if(g_trade.OrderDelete(a)) { RqClear(rq); GoneClear("o"+(string)b); GlobalVariableDel(n); ShowMsg("OCO: partner filled - order #"+(string)a+" deleted"); }
         else if(RqFail(rq)==1) ShowMsg("Delete failed #"+(string)a+": "+g_trade.ResultRetcodeDescription(),true);
        }
      else if(g_ready && GoneFor("o"+(string)b)) { GoneClear("o"+(string)b); GlobalVariableDel(n); }
     }
  }

// v2.6.5: "All symbols" on: the main panel watches all trades together; off: every symbol is watched by its own managing
// panel (before, only the main panel's symbol was watched). The switch goes off only after the trades are really closed.
int g_capAct=0;                                           // 0 = watching, 1 = profit target reached, 2 = loss limit reached: closing
void CheckCaps()
  {
   bool all=Tg("t_symall");
   if(!(all?g_master:g_symMaster)) { g_capAct=0; return; }
   if(!g_acctUp) return;
   bool p=Tg("t_cpon"), l=Tg("t_clon");
   if((g_capAct==1 && !p) || (g_capAct==2 && !l)) g_capAct=0;       // turned off by the user while closing
   if(g_capAct==0)
     {
      if(!p && !l) return;
      double tot=0, bal=AccountInfoDouble(ACCOUNT_BALANCE);
      for(int i=0;i<PositionsTotal();i++) if(PositionGetTicket(i)>0 && AutoPass(false)) tot+=PosPL();
      double pv=Ed("e_cpv"), pp=Ed("e_cpp"), lv=Ed("e_clv"), lp=Ed("e_clp");
      if(p && ((pv>0 && tot>=pv)||(pp>0 && bal>0 && tot/bal*100.0>=pp))) g_capAct=1;
      else if(l && ((lv>0 && tot<=-lv)||(lp>0 && bal>0 && tot/bal*100.0<=-lp))) g_capAct=2;
      if(g_capAct==0) return;
      AutoReset(0);
     }
   if(AutoLeft(false)>0)
     {
      if(!AutoDue(0)) return;
      AutoClose(0,false);
      if(AutoLeft(false)>0) return;
     }
   bool prof=(g_capAct==1); g_capAct=0;
   // the switch is shared: it stays on while another symbol with its own panel still has open trades to protect
   bool others=false;
   if(!all)
      for(int i=PositionsTotal()-1;i>=0 && !others;i--)
        {
         if(PositionGetTicket(i)==0) continue;
         string s=PositionGetString(POSITION_SYMBOL);
         if(s!=_Symbol && (Tg("t_idall") || PositionGetInteger(POSITION_MAGIC)==(long)InpMagic) && SymHasPanel(s)) others=true;
        }
   if(!others) { CfgSync(); SetTg(prof?"t_cpon":"t_clon",false); CfgBump(); }
   Notify(prof?"Profit target reached - positions closed":"Loss limit reached - positions closed");
  }

//---------------------------------------------------------------- time manager
string TaskText(int i)
  {
   string r="";
   for(int d=0;d<7;d++) if((g_tt[i].rep&(1<<d))!=0) r+=g_dayN[d]+" ";
   string sy=SymOf(g_tt[i].sym);
   return (sy!=_Symbol?sy+"  ":"")+TimeToString(g_tt[i].t,TIME_DATE|TIME_MINUTES)+"  "+g_actN[g_tt[i].act]+(r!=""?"  ["+r+"]":"");
  }

void RefreshTasks()
  {
   for(int i=0;i<6;i++)
     {
      string k=IntegerToString(i); bool has=(i<ArraySize(g_tt));
      SetT("tt"+k,has?TaskText(i):"");
      SetHid("tt"+k,!has); SetHid("tx"+k,!has);
     }
   if(g_page==5 && !g_min) ShowPage();
  }

// next time of a weekly task after now
datetime NextRep(datetime t,int rep)
  {
   datetime now=TimeCurrent(); if(t<now) t+=(datetime)(((long)(now-t)/86400)*86400);
   for(int g=0;g<9;g++)
     {
      MqlDateTime d; TimeToStruct(t,d);
      if(t>now && (rep&(1<<((d.day_of_week+6)%7)))!=0) return t;
      t+=86400;
     }
   return t;
  }

void AddTask()
  {
   datetime t=StringToTime(GetT("e_ttime"));
   if(t<=0) { ShowMsg("Bad time format. Use yyyy.mm.dd hh:mi",true); return; }
   int rep=0; for(int d=0;d<7;d++) if(Tg("rp"+IntegerToString(d))) rep|=(1<<d);
   // v2.6.5: the list shows 6 tasks; a 7th one ran unseen and could not be removed. A time that has passed was dropped without a word
   if(ArraySize(g_tt)>=6) { ShowMsg(L("Six time tasks at most: remove one first","حداکثر شش کار زمان‌بندی: اول یکی را حذف کنید"),true); return; }
   if(t<=TimeCurrent())
     {
      if(rep==0) { ShowMsg(L("This time has already passed (server time) - not added","این زمان گذشته است (ساعت سرور) - اضافه نشد"),true); return; }
      t=NextRep(t,rep);
     }
   int n=ArraySize(g_tt); ArrayResize(g_tt,n+1);
   g_tt[n].t=t; g_tt[n].act=g_tact; g_tt[n].rep=rep;
   g_tt[n].lot=Tg("t_lot")?-1.0:Ed("e_lot"); g_tt[n].sl=g_sl; g_tt[n].tp=g_tp;
   StringToCharArray(_Symbol,g_tt[n].sym,0,15);
   RefreshTasks();
  }

void RunTask(int i)
  {
   TimeTask k=g_tt[i];
   switch(k.act)
     {
      case 0: OpenOrder(true,0,k.sl,k.tp,k.lot,"TimeMgr",false); break;
      case 1: OpenOrder(false,0,k.sl,k.tp,k.lot,"TimeMgr",false); break;
      case 2: CloseSel(0); break;
      case 3: CloseSel(1); break;
      case 4: CloseSel(4); break;
      case 5: DelPend(6); break;
      case 6: TerminalClose(0); break;
     }
  }

void ManageTasks()
  {
   datetime now=TimeCurrent();
   if(!g_symMaster) return;                            // another panel on this symbol runs the tasks
   for(int i=ArraySize(g_tt)-1;i>=0;i--)
     {
      if(SymOf(g_tt[i].sym)!=_Symbol) continue;   // a task runs on the chart of its own symbol
      if(now<g_tt[i].t) continue;
      if(now-g_tt[i].t<=120) RunTask(i);
      else ShowMsg(L("Time task missed (the EA was not running): ","کار زمان‌بندی از دست رفت (اکسپرت روشن نبود): ")+TaskText(i),true);
      if(g_tt[i].rep!=0)
        {
         datetime nt=NextRep(g_tt[i].t,g_tt[i].rep);
         g_tt[i].t=nt;
        }
      else { int n=ArraySize(g_tt); for(int k=i;k<n-1;k++) g_tt[k]=g_tt[k+1]; ArrayResize(g_tt,n-1); }
      RefreshTasks();
     }
  }

//---------------------------------------------------------------- support/resistance line alerts
void CheckAlerts()
  {
   if(!Tg("t_alert")) return;
   datetime t0=iTime(_Symbol,PERIOD_CURRENT,0); if(t0==g_lastBar) return;
   bool first=(g_lastBar==0); g_lastBar=t0; if(first) return;
   double c1=iClose(_Symbol,PERIOD_CURRENT,1), c2=iClose(_Symbol,PERIOD_CURRENT,2);
   datetime t1=iTime(_Symbol,PERIOD_CURRENT,1), t2=iTime(_Symbol,PERIOD_CURRENT,2);
   for(int ps=0;ps<2;ps++)                      // only horizontal and trend lines (each ObjectName is a synchronous call)
   for(int i=ObjectsTotal(0,-1,(int)(ps==0?OBJ_HLINE:OBJ_TREND))-1;i>=0;i--)
     {
      string n=ObjectName(0,i,-1,(int)(ps==0?OBJ_HLINE:OBJ_TREND)); if(StringFind(n,"TA_")==0) continue;
      double v1,v2;
      if(ps==0) { v1=ObjectGetDouble(0,n,OBJPROP_PRICE); v2=v1; }
      else      { v1=ObjectGetValueByTime(0,n,t1,0); v2=ObjectGetValueByTime(0,n,t2,0); }
      if(v1<=0||v2<=0) continue;
      if(c2<v2 && c1>=v1)      Notify("Price broke ABOVE line '"+n+"' ("+DoubleToString(v1,DgOf(_Symbol))+")");
      else if(c2>v2 && c1<=v1) Notify("Price broke BELOW line '"+n+"' ("+DoubleToString(v1,DgOf(_Symbol))+")");
     }
  }

//---------------------------------------------------------------- chart level drawing (plans, virtual)
// v2.5.0: lines are updated in place and only the ones no longer needed are deleted (was: 4 synchronous
// ObjectsDeleteAll + every line created again, once a second)
bool PlPrev(string nm) { for(int j=0;j<g_plPrevN;j++) if(g_plPrev[j]==nm) return true; return false; }
void PlLine(string nm,double price,color c,string txt,string &cur[],int &n)
  {
   HL(nm,price,c,txt,false,PlPrev(nm));
   ArrayResize(cur,n+1); cur[n++]=nm;
  }
void DrawLevels()
  {
   string cur[]; int n=0;
   for(int i=0;i<ArraySize(g_pl);i++)
     {
      if(!PositionSelectByTicket(g_pl[i].ticket) || PositionGetString(POSITION_SYMBOL)!=_Symbol) continue;
      for(int k=0;k<5;k++)
        {
         if(g_pl[i].tpPct[k]>0 && (g_pl[i].tpMask&(1<<k))==0)
            PlLine("TA_PLN_"+(string)g_pl[i].ticket+"_T"+IntegerToString(k),g_pl[i].tpPrice[k],g_pal[g_th].prTP,"TP"+IntegerToString(k+1)+" "+DoubleToString(g_pl[i].tpPct[k],0)+"%",cur,n);
         if(g_pl[i].slPct[k]>0 && (g_pl[i].slMask&(1<<k))==0)
            PlLine("TA_PLN_"+(string)g_pl[i].ticket+"_S"+IntegerToString(k),g_pl[i].slPrice[k],g_pal[g_th].prSL,"SL"+IntegerToString(k+1)+" "+DoubleToString(g_pl[i].slPct[k],0)+"%",cur,n);
        }
     }
   for(int j=0;j<g_plPrevN;j++)
     {
      bool f=false;
      for(int k=0;k<n;k++) if(cur[k]==g_plPrev[j]) { f=true; break; }
      if(!f) ObjectDelete(0,g_plPrev[j]);
     }
   ArrayResize(g_plPrev,n); for(int k=0;k<n;k++) g_plPrev[k]=cur[k];
   g_plPrevN=n;
  }

bool Alive(ulong t) { return PositionSelectByTicket(t) || OrderSelect(t) || FindVP((int)t)>=0; }

void CleanGV()
  {
   if(!g_ready) return;                                   // v2.6.5: trades not loaded: nothing may be judged "closed"
   for(int i=GlobalVariablesTotal()-1;i>=0;i--)
     {
      string n=GlobalVariableName(i);
      if(StringLen(n)<7 || StringFind(n,"TA_")!=0 || StringFind(n,"TAcfg_")==0) continue;
      string pre=StringSubstr(n,0,6); ulong tk=(ulong)StringToInteger(StringSubstr(n,6));
      if(pre=="TA_PT_" || pre=="TA_IV_") { if(!PositionSelectByTicket(tk)) GlobalVariableDel(n); }
      else if(pre=="TA_LD_") { if(!OrderSelect(tk)) GlobalVariableDel(n); }
      else if(pre=="TA_LK_") GlobalVariableDel(n);    // old single lock (v1.2), replaced by per-level locks
      else if(StringSubstr(n,0,4)=="TA_Q" && StringSubstr(n,5,1)=="_") { if(!Alive(tk)) GlobalVariableDel(n); }   // v2.6.3 part close targets
      else if(pre=="TA_OC_" || pre=="TA_TR_" || pre=="TA_BE_" || pre=="TA_CL_" || pre=="TA_LE_" || pre=="TA_LS_" || pre=="TA_LT_" || pre=="TA_VX_" || pre=="TA_HV_" || pre=="TA_TS_" || pre=="TA_BT_" || pre=="TA_RR_" || pre=="TA_SV_" || pre=="TA_ST_" || pre=="TA_AP_" || pre=="TA_AT_" ||
              pre=="TA_P1_" || pre=="TA_P2_" || pre=="TA_P3_" || pre=="TA_P4_" || pre=="TA_P5_" ||
              pre=="TA_S1_" || pre=="TA_S2_" || pre=="TA_S3_" || pre=="TA_S4_" || pre=="TA_S5_")
        {
         // v2.6.7: only when it is missing for longer: an order placed on another chart a moment ago may not be known here yet
         if(Alive(tk)) GoneClear("g"+n);
         else if(GoneFor("g"+n)) { GoneClear("g"+n); GlobalVariableDel(n); }
        }
     }
  }


//+------------------------------------------------------------------+
//| Part 4 : persistence, UI handlers, entry points                  |
//+------------------------------------------------------------------+
string Fmt(double v)
  {
   string s=DoubleToString(v,6);
   if(StringFind(s,".")>=0)
     {
      while(StringLen(s)>1 && StringGetCharacter(s,StringLen(s)-1)=='0') s=StringSubstr(s,0,StringLen(s)-1);
      if(StringGetCharacter(s,StringLen(s)-1)=='.') s=StringSubstr(s,0,StringLen(s)-1);
     }
   return s;
  }

// ---- settings storage (terminal global variables)
// v2.5.0: each chart keeps its own copy of the "per-chart" settings in "TAc<chart id>_<key>": appearance (theme,
// Custom colors, panel position, page, minimized), candle timer, trade entry (risk + method, lot, R/TP, R/SL, SL, TP,
// entry, order type, lot calc, RR, price mode, slippage), sound / confirm / screenshot / hotkeys / Fn / all charts,
// line alerts, Lines / Virtual / position visuals. Everything else (language, trailing, BE, limit trailing, parts,
// prop, caps, auto pilot, news, tasks...) is shared by every panel of the terminal in "TAcfg_<key>", because one
// panel per symbol manages the trades. The shared copy of a per-chart key is only the default for a new chart.
string g_perK[]={"th","page","px","py","min","ldir","sl","tp","ent","pvx","rm","ot","ctTF","ctPos","ctC1","ctC2",
                 "e_risk","e_rtp","e_rsl","e_lot","e_cust","e_slip","e_ctf1","e_ctf2","e_cta2",
                 "t_lot","t_rr","t_conf","t_snd","t_ashot","t_hk","t_price","t_fn","t_ct1","t_ct2","t_allch","t_alert",
                 "t_lines","t_virt","t_posvis","cmp","t_age","e_ageF","fnb","fnArm"};
bool IsPer(string k)
  {
   if(StringFind(k,"cp")==0 && StringLen(k)<=4) return true;          // Custom theme colors cp0..cp31
   for(int i=0;i<ArraySize(g_perK);i++) if(g_perK[i]==k) return true;
   return false;
  }
string KC(string k) { return "TAc"+(string)ChartID()+"_"+k; }
string K(string k)  { return "TAcfg_"+k; }
bool   g_gvDirty=false, g_sharedDirty=false;
bool   GvSet(string n,double v) { if(GlobalVariableCheck(n) && GlobalVariableGet(n)==v) return false; GlobalVariableSet(n,v); g_gvDirty=true; return true; }
bool   HasG(string k) { return (IsPer(k) && GlobalVariableCheck(KC(k))) || GlobalVariableCheck(K(k)); }
double GetG(string k,double def)
  {
   if(IsPer(k)) { string c=KC(k); if(GlobalVariableCheck(c)) return GlobalVariableGet(c); }
   return GlobalVariableCheck(K(k))?GlobalVariableGet(K(k)):def;
  }
// only changed values are written; a changed shared value makes the other panels pick it up (CfgBump)
void   PutG(string k,double v)
  {
   if(IsPer(k)) { GvSet(KC(k),v); GvSet(K(k),v); }
   else if(GvSet(K(k),v)) g_sharedDirty=true;
  }

string g_edList[]={"e_risk","e_rtp","e_rsl","e_lot","e_fcp","e_cpv","e_cpp","e_clv","e_clp",
                   "e_betrig","e_belock","e_lstep","e_cust","e_slip","e_prDL","e_prML","e_prOR","e_prMH","e_prIB","e_prPT","e_prW","e_prX","e_prH","e_apBE","e_apTS","e_apTD","e_apPC","e_apLA","e_apLT","e_apML","e_nwM","e_ageF",
                   "e_ctf1","e_ctf2","e_cta2","e_gSpr","e_gLot","e_gTrd","e_gExp","e_gAtrP","e_gAtrM",
                   "e_tpp1","e_tpp2","e_tpp3","e_tpp4","e_tpp5","e_tpd1","e_tpd2","e_tpd3","e_tpd4","e_tpd5",
                   "e_slp1","e_slp2","e_slp3","e_slp4","e_slp5","e_sld1","e_sld2","e_sld3","e_sld4","e_sld5"};
string g_tgList[]={"t_lines","t_lot","t_rr","t_virt","t_alert","t_symall","t_idall","t_cpon","t_clon","t_tpp","t_slp","t_be1",
                   "t_trail","t_be","t_ltr","t_vsl","t_conf","t_snd","t_ashot","t_prop","t_becost","t_ap","t_apDP","t_apSL","t_apFR","t_apPN","t_news","t_hk","t_allch","t_price","t_posvis","t_fn","t_ct1","t_ct2","t_ssl","t_avg","t_tgm","t_age"};

bool InList(string id,string &lst[]) { for(int i=0;i<ArraySize(lst);i++) if(lst[i]==id) return true; return false; }

// save one panel field right away (only while the panel object really exists)
void SaveOne(string id)
  {
   if(Find("TA_"+id)<0) return;
   if(InList(id,g_edList))      PutG(id,Ed(id));
   else if(InList(id,g_tgList)) PutG(id,Tg(id)?1:0);
  }

void LoadInts()
  {
   g_th=(int)GetG("th",InpTheme); g_rm=(int)GetG("rm",InpRiskMode); g_ot=(int)GetG("ot",0);
   g_trT=(int)GetG("trT",0); g_trTFi=(int)GetG("trTF",0); g_page=(int)GetG("page",0); g_tact=(int)GetG("tact",0);
   g_lang=(int)GetG("lang",InpLang)%2;
   g_apTA=(int)GetG("apTA",0)%2; g_nwI=(int)GetG("nwI",0)%3; g_nwC=(int)GetG("nwC",0)%2; g_trU=(int)GetG("trU",0)%2; g_beU=(int)GetG("beU",0)%2; g_ptU=(int)GetG("ptU",0)%2;
   g_ctTF=(int)GetG("ctTF",4)%9; g_ctPos=(int)GetG("ctPos",0)%5;
   g_ctC1=(color)(int)GetG("ctC1",(double)(int)g_ctC1); g_ctC2=(color)(int)GetG("ctC2",(double)(int)g_ctC2);
   g_prA=(int)GetG("prA",0)%2; g_prDT=(int)GetG("prDT",0)%2; g_prMT=(int)GetG("prMT",0)%2; g_prDD=(int)GetG("prDD",0)%2; g_prDB=(int)GetG("prDB",0)%2;
   g_px=(int)GetG("px",InpPanelX); g_py=(int)GetG("py",InpPanelY); g_min=(GetG("min",0)>0); g_cmp=(GetG("cmp",0)>0); g_ldir=(int)GetG("ldir",1);
   g_sl=GetG("sl",InpDefSL); g_tp=GetG("tp",InpDefSL*InpRR); g_ent=GetG("ent",InpDefEntry); g_pvx=(int)GetG("pvx",-1);
   for(int t=0;t<7;t++) for(int i=0;i<4;i++) g_trD[t][i]=GetG("trD"+IntegerToString(t)+IntegerToString(i),g_trD[t][i]);
   if(g_th<0||g_th>3) g_th=0; if(g_rm<0||g_rm>7) g_rm=1; if(g_ot<0||g_ot>2) g_ot=0; if(g_tact<0||g_tact>6) g_tact=0;
   if(g_trT<0||g_trT>6) g_trT=0; if(g_trTFi<0||g_trTFi>7) g_trTFi=0; if(g_page<0||g_page>=NPAGES) g_page=0;
   if(g_ldir==0) g_ldir=1;
   if(g_sl<0) g_sl=InpDefSL; if(g_tp<0) g_tp=0; if(g_ent<0) g_ent=InpDefEntry;
  }

void LoadWidgets()
  {
   SetTg("t_conf",InpConfirm); SetTg("t_snd",InpSound);
   SetTg("t_posvis",true);
   SetTg("t_age",true);                                // v2.6.3 trade age timer: on until the user turns it off
   SetTg("t_ashot",InpAutoShot); SetTg("t_hk",InpHotkeys); SetTg("t_idall",InpAllMagics);
   SetTg("t_ct1",true);                                // candle timer 1 is on until the user turns it off (saved below)
   for(int i=0;i<ArraySize(g_edList);i++)
      if(HasG(g_edList[i])) SetT(g_edList[i],Fmt(GetG(g_edList[i],0)));
   for(int i=0;i<ArraySize(g_tgList);i++)
      if(HasG(g_tgList[i])) SetTg(g_tgList[i],GetG(g_tgList[i],0)>0);
   // values that can never be zero: fall back to the input defaults
   if(Ed("e_risk")<=0) SetT("e_risk",Fmt(InpRisk));
   if(Ed("e_rtp")<=0)  SetT("e_rtp",Fmt(InpRR));
   if(Ed("e_rsl")<=0)  SetT("e_rsl",Fmt(InpRSL));
   if(Ed("e_lot")<=0)  SetT("e_lot",Fmt(InpLot));
   if(Ed("e_slip")<=0) SetT("e_slip",IntegerToString(InpSlippage));
   if(Ed("e_cust")<=0) SetT("e_cust",Fmt(InpCustomBase));
   if(Ed("e_prW")<=0)  SetT("e_prW","70");
   if(Ed("e_prX")<=0)  SetT("e_prX","90");
   if(GlobalVariableCheck("TAcfg_apTM")) { int v=(int)GlobalVariableGet("TAcfg_apTM"); SetT("e_apTM",v<0?"":StringFormat("%02d:%02d",v/100,v%100)); }
   if(Ed("e_apBE")<=0) SetT("e_apBE","1");
   if(Ed("e_apTS")<=0) SetT("e_apTS","1.5");
   if(Ed("e_apTD")<=0) SetT("e_apTD","1");
   if(Ed("e_gAtrP")<=0) SetT("e_gAtrP","14");
   if(Ed("e_gAtrM")<=0) SetT("e_gAtrM","1.5");
  }

void SaveState()
  {
   // panel fields are saved only while the panel exists (on terminal close the objects may already be gone,
   // reading them then would store zeros - this was the cause of Risk / R/TP / R/SL being reset)
   if(Find("TA_e_risk")>=0)
     {
      for(int i=0;i<ArraySize(g_edList);i++) SaveOne(g_edList[i]);
      for(int i=0;i<ArraySize(g_tgList);i++) SaveOne(g_tgList[i]);
     }
   PutG("th",g_th); PutG("rm",g_rm); PutG("ot",g_ot); PutG("trT",g_trT); PutG("trTF",g_trTFi); PutG("page",g_page); PutG("tact",g_tact);
   PutG("apTA",g_apTA); PutG("nwI",g_nwI); PutG("nwC",g_nwC); PutG("trU",g_trU); PutG("beU",g_beU); PutG("ptU",g_ptU);
   PutG("ctTF",g_ctTF); PutG("ctPos",g_ctPos); PutG("ctC1",(double)(int)g_ctC1); PutG("ctC2",(double)(int)g_ctC2);
   PutG("prA",g_prA); PutG("prDT",g_prDT); PutG("prMT",g_prMT); PutG("prDD",g_prDD); PutG("prDB",g_prDB);
   PutG("px",g_px); PutG("py",g_py); PutG("min",g_min?1:0); PutG("cmp",g_cmp?1:0); PutG("ldir",g_ldir); PutG("sl",g_sl); PutG("tp",g_tp); PutG("ent",g_ent); PutG("pvx",g_pvx);
   for(int t=0;t<7;t++) for(int i=0;i<4;i++) PutG("trD"+IntegerToString(t)+IntegerToString(i),g_trD[t][i]);
   // v2.5.0: no GlobalVariablesFlush() here (it wrote the variables file to disk on every click); OnTimer flushes
  }

template<typename T>
bool SaveArr(string nm,T &a[])
  {
   int h=FileOpen(nm,FILE_WRITE|FILE_BIN); if(h==INVALID_HANDLE) return false;
   int n=ArraySize(a); FileWriteInteger(h,n,INT_VALUE);
   bool ok=(n<=0 || (int)FileWriteArray(h,a,0,n)==n);
   FileClose(h);
   return ok;
  }

// false = the file is there but could not be opened: the array is left as it is
template<typename T>
bool LoadArr(string nm,T &a[])
  {
   if(!FileIsExist(nm)) { ArrayResize(a,0); return true; }
   int h=FileOpen(nm,FILE_READ|FILE_BIN|FILE_SHARE_READ); if(h==INVALID_HANDLE) return false;
   ArrayResize(a,0);
   int n=(int)FileReadInteger(h,INT_VALUE);
   if(n>0 && n<100000) { ArrayResize(a,n); int got=(int)FileReadArray(h,a,0,n); if(got<n) ArrayResize(a,MathMax(0,got)); }
   FileClose(h);
   return true;
  }

long g_dataAcc=0;                       // v2.6.5: account whose virtual orders / plans are in memory (not simply "the login now")
string FN(string t) { return "TA_"+(string)g_dataAcc+"_"+t+".bin"; }
bool SaveFiles() { bool a=SaveArr(FN("vs"),g_vs), b=SaveArr(FN("vp2"),g_vp), c=SaveArr(FN("pl"),g_pl), d=SaveArr(FN("tt2"),g_tt); return a && b && c && d; }
// v2.6.7: virtual orders have an expiry (file "vp2"). Orders saved by v2.6.6 or older (file "vp") are taken over without one.
// The old file is deleted only after the new one is written, so an older version cannot bring finished orders back
bool LoadVP(VPend &a[])
  {
   if(FileIsExist(FN("vp2")) || !FileIsExist(FN("vp"))) return LoadArr(FN("vp2"),a);
   VPendV1 o[]; if(!LoadArr(FN("vp"),o)) return false;
   int n=ArraySize(o); ArrayResize(a,n);
   for(int i=0;i<n;i++)
     {
      a[i].id=o[i].id; a[i].type=o[i].type; a[i].price=o[i].price; a[i].lot=o[i].lot; a[i].sl=o[i].sl; a[i].tp=o[i].tp; a[i].exp=0;
      ArrayCopy(a[i].sym,o[i].sym); ArrayCopy(a[i].cmt,o[i].cmt);
     }
   if(SaveArr(FN("vp2"),a)) FileDelete(FN("vp")); else FileDelete(FN("vp2"));      // not written: the old file stays and is read again
   return true;
  }
bool LoadFiles()
  {
   bool a=LoadArr(FN("vs"),g_vs), b=LoadVP(g_vp), c=LoadArr(FN("pl"),g_pl), d=LoadArr(FN("tt2"),g_tt);
   if(!FileIsExist(FN("tt2")) && FileIsExist(FN("tt")))      // tasks saved by v2.4.4 or older: they get this chart's symbol
     {
      TimeTaskV1 o[]; LoadArr(FN("tt"),o);
      int n=ArraySize(o); ArrayResize(g_tt,n);
      for(int i=0;i<n;i++)
        {
         g_tt[i].t=o[i].t; g_tt[i].act=o[i].act; g_tt[i].lot=o[i].lot; g_tt[i].sl=o[i].sl; g_tt[i].tp=o[i].tp; g_tt[i].rep=o[i].rep;
         StringToCharArray(_Symbol,g_tt[i].sym,0,15);
        }
      SaveArr(FN("tt2"),g_tt);
      if(n>0) PrintFormat("AysaTrade: %d time task(s) from the older version were assigned to %s",n,_Symbol);
     }
   return a && b && c && d;
  }

//---------------------------------------------------------------- several Aysa Trade panels on one account
// Every panel registers "TAi_<chart id>_<symbol>" (heartbeat = local time) as a terminal global variable.
// - The panel with the lowest chart id is the main panel of the account: it runs OCO, the profit/loss caps and
//   clean-up.
// - For each symbol the panel with the lowest chart id on that symbol runs everything that acts on trades of that
//   symbol (virtual pending / virtual SL TP, trailing, breakeven, parts, limit trailing, auto pilot, time tasks).
//   Trades of a symbol that has no panel are handled by the main panel (Mgr()).
// - Every other panel only places and shows trades, so no trade is ever managed twice.
// - Virtual orders, parts plans and tasks live in shared files (revision "TAdata_rev"); settings changed on one
//   panel are saved at once and picked up by the others (revision "TAcfg_rev").
string InstName() { return "TAi_"+(string)ChartID()+"_"+_Symbol; }
void InstScan()
  {
   GlobalVariableSet(InstName(),(double)TimeLocal());
   long me=ChartID(), lo=me; bool m=true, sm=true; int n=0, ns=0; string ms=_Symbol;
   for(int i=GlobalVariablesTotal()-1;i>=0;i--)
     {
      string nm=GlobalVariableName(i); if(StringFind(nm,"TAi_")!=0) continue;
      if(nm!=InstName() && TimeLocal()-(datetime)GlobalVariableGet(nm)>10) { GlobalVariableDel(nm); continue; }   // closed / crashed panel
      string r=StringSubstr(nm,4); int k=StringFind(r,"_"); if(k<=0) continue;
      long id=StringToInteger(StringSubstr(r,0,k)); string sy=StringSubstr(r,k+1);
      n++; if(sy==_Symbol) ns++;
      if(id<me) { m=false; if(sy==_Symbol) sm=false; }
      if(id<lo) { lo=id; ms=sy; }
     }
   if(TimeLocal()-g_t0<3) { m=false; sm=false; }      // first seconds: wait until every panel has registered
   bool changed=(m!=g_master || sm!=g_symMaster || n!=g_nInst);
   g_master=m; g_symMaster=sm; g_nInst=MathMax(1,n); g_nSym=MathMax(1,ns); g_mainId=lo; g_mainSym=ms;
   if(changed && g_nInst>1)
      ShowMsg(sm?L("Panels: "+(string)g_nInst+". This chart manages the "+_Symbol+" trades",
                   "پنل‌ها: "+(string)g_nInst+". مدیریت معاملات "+_Symbol+" با همین نمودار است")
                :L("Panels: "+(string)g_nInst+". "+_Symbol+" trades are managed by another chart",
                   "پنل‌ها: "+(string)g_nInst+". معاملات "+_Symbol+" را نمودار دیگری مدیریت می‌کند"));
  }
bool SymHasPanel(string sym)
  {
   for(int i=GlobalVariablesTotal()-1;i>=0;i--)
     {
      string nm=GlobalVariableName(i);
      if(StringFind(nm,"TAi_")==0 && StringSubstr(nm,StringLen(nm)-StringLen(sym)-1)=="_"+sym && TimeLocal()-(datetime)GlobalVariableGet(nm)<=10) return true;
     }
   return false;
  }
// this panel runs the automatic managers for trades of sym
bool Mgr(string sym) { if(sym==_Symbol) return g_symMaster; return g_master && !SymHasPanel(sym); }
bool MPass(string sym,long magic) { return Pass(sym,magic) && Mgr(sym); }

// ---- shared files: a change made on any panel is saved at once; the others reload it
VStop g_vs0[]; VPend g_vp0[]; PartPlan g_pl0[]; TimeTask g_tt0[];
double g_dataRev=-1;
template<typename T> void CopyArr(T &d[],T &a[]) { int n=ArraySize(a); ArrayResize(d,n); for(int i=0;i<n;i++) d[i]=a[i]; }
template<typename T> bool SameArr(T &a[],T &b[]) { return ArraySize(a)==ArraySize(b) && (ArraySize(a)==0 || ArrayCompare(a,b)==0); }
void SnapData() { CopyArr(g_vs0,g_vs); CopyArr(g_vp0,g_vp); CopyArr(g_pl0,g_pl); CopyArr(g_tt0,g_tt); }
// v2.6.5: changes of two panels are merged item by item (key = ticket / id). Before, the panel that saved last overwrote the
// whole file: while one chart trailed a hidden SL, the hidden SL of a trade just opened on another chart was lost.
// b = the last common version, m = this panel, t = the file. An item deleted on either side is gone (a triggered virtual order
// must never come back); a field changed here wins over the file, an unchanged field takes the file's value.
ulong KeyOf(VStop &a)    { return a.ticket; }
ulong KeyOf(VPend &a)    { return (ulong)a.id; }
ulong KeyOf(PartPlan &a) { return a.ticket; }
void MergeRec(VStop &t,VStop &m,VStop &b) { if(m.sl!=b.sl) t.sl=m.sl; if(m.tp!=b.tp) t.tp=m.tp; }
void MergeRec(VPend &t,VPend &m,VPend &b)
  {
   if(m.type!=b.type) t.type=m.type; if(m.price!=b.price) t.price=m.price; if(m.lot!=b.lot) t.lot=m.lot;
   if(m.sl!=b.sl) t.sl=m.sl; if(m.tp!=b.tp) t.tp=m.tp;
  }
void MergeRec(PartPlan &t,PartPlan &m,PartPlan &b)
  {
   if(m.initVol!=b.initVol) t.initVol=m.initVol; if(m.beAfter!=b.beAfter) t.beAfter=m.beAfter;
   for(int k=0;k<5;k++)
     {
      if(m.tpPrice[k]!=b.tpPrice[k]) t.tpPrice[k]=m.tpPrice[k]; if(m.tpPct[k]!=b.tpPct[k]) t.tpPct[k]=m.tpPct[k];
      if(m.slPrice[k]!=b.slPrice[k]) t.slPrice[k]=m.slPrice[k]; if(m.slPct[k]!=b.slPct[k]) t.slPct[k]=m.slPct[k];
     }
   t.tpMask|=m.tpMask; t.slMask|=m.slMask;               // an executed level stays executed
  }
template<typename T> int KeyIdx(T &a[],ulong k) { for(int i=0;i<ArraySize(a);i++) if(KeyOf(a[i])==k) return i; return -1; }
template<typename T> void Push(T &a[],T &x) { int n=ArraySize(a); ArrayResize(a,n+1); a[n]=x; }
template<typename T> void Merge3(T &m[],T &b[],T &t[])
  {
   T r[]; ArrayResize(r,0);
   for(int i=0;i<ArraySize(t);i++)
     {
      ulong k=KeyOf(t[i]); int im=KeyIdx(m,k), ib=KeyIdx(b,k);
      if(im<0 && ib>=0) continue;                         // deleted on this panel
      T x=t[i];
      if(im>=0) { if(ib>=0) MergeRec(x,m[im],b[ib]); else x=m[im]; }
      Push(r,x);
     }
   for(int i=0;i<ArraySize(m);i++)
     {
      ulong k=KeyOf(m[i]);
      if(KeyIdx(t,k)<0 && KeyIdx(b,k)<0) { T x=m[i]; Push(r,x); }     // new on this panel (known before but not in the file = deleted there)
     }
   CopyArr(m,r);
  }
// time tasks have no id: the whole record is the key
int TaskIdx(TimeTask &a[],TimeTask &x)
  {
   TimeTask p[1], q[1]; p[0]=x;
   for(int i=0;i<ArraySize(a);i++) { q[0]=a[i]; if(ArrayCompare(p,q)==0) return i; }
   return -1;
  }
void MergeTasks(TimeTask &m[],TimeTask &b[],TimeTask &t[])
  {
   TimeTask r[]; ArrayResize(r,0);
   for(int i=0;i<ArraySize(t);i++) { TimeTask x=t[i]; if(TaskIdx(b,x)>=0 && TaskIdx(m,x)<0) continue; Push(r,x); }
   for(int i=0;i<ArraySize(m);i++) { TimeTask x=m[i]; if(TaskIdx(b,x)<0 && TaskIdx(t,x)<0) Push(r,x); }
   CopyArr(m,r);
  }

// one panel at a time may read-merge-write the files. The lock is a time stamp, so a crashed panel cannot hold it for ever
bool DataLock(bool wait)
  {
   string n="TAdata_lk";
   for(int k=0;k<(wait?25:1);k++)
     {
      if(k>0) Sleep(20);
      if(!GlobalVariableCheck(n)) GlobalVariableTemp(n);
      double v=GlobalVariableGet(n), now=(double)TimeLocal();
      if(v>0 && MathAbs(now-v)<5) continue;
      if(GlobalVariableSetOnCondition(n,now,v)) return true;
     }
   return false;
  }
void DataUnlock() { GlobalVariableSet("TAdata_lk",0); }

void SyncData(bool wait=false)
  {
   double rev=GlobalVariableCheck("TAdata_rev")?GlobalVariableGet("TAdata_rev"):0;
   bool mine=!(SameArr(g_vs,g_vs0) && SameArr(g_vp,g_vp0) && SameArr(g_pl,g_pl0) && SameArr(g_tt,g_tt0));
   if(!mine && rev==g_dataRev) return;
   if(!DataLock(wait)) return;                            // busy: next second (nothing is lost, the change stays in memory)
   rev=GlobalVariableCheck("TAdata_rev")?GlobalVariableGet("TAdata_rev"):0;
   bool other=(rev!=g_dataRev);
   if(other)                                              // another panel saved since our last pass
     {
      VStop f1[]; VPend f2[]; PartPlan f3[]; TimeTask f4[];
      if(!LoadArr(FN("vs"),f1) || !LoadVP(f2) || !LoadArr(FN("pl"),f3) || !LoadArr(FN("tt2"),f4)) { DataUnlock(); return; }
      if(mine) { Merge3(g_vs,g_vs0,f1); Merge3(g_vp,g_vp0,f2); Merge3(g_pl,g_pl0,f3); MergeTasks(g_tt,g_tt0,f4); }
      else     { CopyArr(g_vs,f1); CopyArr(g_vp,f2); CopyArr(g_pl,f3); CopyArr(g_tt,f4); }
      // the file is the new common version, also when the save below fails
      CopyArr(g_vs0,f1); CopyArr(g_vp0,f2); CopyArr(g_pl0,f3); CopyArr(g_tt0,f4); g_dataRev=rev;
     }
   if(mine)
     {
      if(SaveFiles()) { SnapData(); g_dataRev=rev+1; GlobalVariableSet("TAdata_rev",g_dataRev); }
      else Print("AysaTrade: the file of the virtual orders / plans could not be written - trying again");
     }
   DataUnlock();
   if(other) RefreshTasks();
  }

// first load and change of the trading account
void DataAccount(long acc)
  {
   if(g_dataAcc>0) SyncData(true);                        // last changes go to the file of the old account
   g_dataAcc=acc;
   bool lk=DataLock(true), ok=LoadFiles(); SnapData();
   g_dataRev=!ok?-1:(GlobalVariableCheck("TAdata_rev")?GlobalVariableGet("TAdata_rev"):0);     // -1: read again on the next pass
   if(lk) DataUnlock();
   RefreshTasks();
  }

// ---- settings: a change on one panel is saved at once and applied on the others
double g_cfgRev=-1;
void CfgBump()
  {
   SaveState();
   if(!g_sharedDirty) return;                 // v2.5.0: only a change of a shared setting wakes the other panels
   g_sharedDirty=false;
   g_cfgRev=(GlobalVariableCheck("TAcfg_rev")?GlobalVariableGet("TAcfg_rev"):0)+1;
   GlobalVariableSet("TAcfg_rev",g_cfgRev);
  }
void CfgSync(string skip="")
  {
   double rev=GlobalVariableCheck("TAcfg_rev")?GlobalVariableGet("TAcfg_rev"):0;
   if(rev==g_cfgRev) return;
   bool first=(g_cfgRev<0); g_cfgRev=rev;
   if(first) return;                          // start-up: the panel has just loaded the saved values
   for(int i=0;i<ArraySize(g_edList);i++)
     {
      string id=g_edList[i];
      if(id==skip || IsPer(id) || !GlobalVariableCheck(K(id))) continue;   // per-chart settings belong to this chart
      string v=Fmt(GlobalVariableGet(K(id)));
      if(v!=GetT(id)) SetT(id,v);
     }
   for(int i=0;i<ArraySize(g_tgList);i++)
     {
      string id=g_tgList[i];
      if(id==skip || IsPer(id)) continue;
      if(GlobalVariableCheck(K(id))) { bool v=GlobalVariableGet(K(id))>0; if(v!=Tg(id)) SetTg(id,v); }
     }
   if(skip!="e_apTM" && GlobalVariableCheck(K("apTM")))          // v2.6.5: the auto pilot time was not passed on to the other panels
     { int tv=(int)GlobalVariableGet(K("apTM")); string ts=(tv<0)?"":StringFormat("%02d:%02d",tv/100,tv%100); if(ts!=GetT("e_apTM")) SetT("e_apTM",ts); }
   int th=g_th, lg=g_lang;
   g_th=(int)GetG("th",g_th); g_rm=(int)GetG("rm",g_rm); g_trT=(int)GetG("trT",g_trT); g_trTFi=(int)GetG("trTF",g_trTFi); g_tact=(int)GetG("tact",g_tact);
   g_lang=(int)GetG("lang",g_lang)%2;
   g_apTA=(int)GetG("apTA",g_apTA)%2; g_nwI=(int)GetG("nwI",g_nwI)%3; g_nwC=(int)GetG("nwC",g_nwC)%2;
   g_trU=(int)GetG("trU",g_trU)%2; g_beU=(int)GetG("beU",g_beU)%2; g_ptU=(int)GetG("ptU",g_ptU)%2;
   g_ctTF=(int)GetG("ctTF",g_ctTF)%9; g_ctPos=(int)GetG("ctPos",g_ctPos)%5;
   g_ctC1=(color)(int)GetG("ctC1",(double)(int)g_ctC1); g_ctC2=(color)(int)GetG("ctC2",(double)(int)g_ctC2); RefreshTimerPage();
   g_prA=(int)GetG("prA",g_prA)%2; g_prDT=(int)GetG("prDT",g_prDT)%2; g_prMT=(int)GetG("prMT",g_prMT)%2; g_prDD=(int)GetG("prDD",g_prDD)%2; g_prDB=(int)GetG("prDB",g_prDB)%2;
   for(int t=0;t<7;t++) for(int i=0;i<4;i++) g_trD[t][i]=GetG("trD"+IntegerToString(t)+IntegerToString(i),g_trD[t][i]);
   if(g_th<0||g_th>3) g_th=th; if(g_rm<0||g_rm>7) g_rm=1; if(g_trT<0||g_trT>6) g_trT=0; if(g_trTFi<0||g_trTFi>7) g_trTFi=0; if(g_tact<0||g_tact>6) g_tact=0;
   g_pm=Tg("t_price"); RefreshActs(); RefreshTrailUI(); RelayoutTrail(); SyncRR(); RefreshUnits();
   if(g_th!=th) ApplyTheme();
   if(g_lang!=lg) g_relang=true;
   ShowPage(); UpdateLines();
  }

//---------------------------------------------------------------- UI refresh helpers
void RefreshActs()
  {
   for(int k=0;k<3;k++) SetAct("ot"+IntegerToString(k),k==g_ot);
   RefreshCombos();
  }

void RefreshTrailUI()
  {
   for(int i=0;i<4;i++)
     {
      string k=IntegerToString(i+1);
      SetT("trl"+k,g_trL[g_trT][i]==""?"-":UnitTxt(g_trL[g_trT][i],g_trP[g_trT][i]?g_trU:0)); SetT("e_p"+k,Fmt(g_trD[g_trT][i]));
     }
   RefreshCombos();
  }

void SetTrailType(int nt)
  {
   g_trT=(nt+7)%7;
   RefreshTrailUI(); RelayoutTrail(); ShowPage();
  }

// v2.6.5: symbol names are case-sensitive (EURUSDm): the typed name is used as it is, else the broker's spelling is looked up
string FindSym(string t)
  {
   bool cu=false; if(t=="" ) return _Symbol;
   if(SymbolExist(t,cu)) return t;
   string u=t; StringToUpper(u);
   for(int pass=0;pass<2;pass++)
      for(int i=0;i<SymbolsTotal(pass==0);i++) { string n=SymbolName(i,pass==0), v=n; StringToUpper(v); if(v==u) return n; }
   return t;
  }

void ChangeSymbol(string s)
  {
   if(!SymbolSelect(s,true)) { ShowMsg("Symbol not found: "+s,true); SetT("e_sym",_Symbol); return; }
   SaveState(); SyncData();
   if(Tg("t_allch"))
     {
      long id=ChartFirst();
      while(id>=0) { ChartSetSymbolPeriod(id,s,(ENUM_TIMEFRAMES)ChartPeriod(id)); id=ChartNext(id); }
     }
   else ChartSetSymbolPeriod(0,s,PERIOD_CURRENT);
  }

void StepSymbol(int d)
  {
   int n=SymbolsTotal(true); if(n<2) return;
   int idx=0;
   for(int i=0;i<n;i++) if(SymbolName(i,true)==_Symbol) { idx=i; break; }
   ChangeSymbol(SymbolName((idx+d+n)%n,true));
  }

// SL above the entry = Sell only, below = Buy only (Lines tool, or SL typed as a price)
void UpdateDirLock()
  {
   bool nb=false, ns=false;
   if(Tg("t_lines")) { nb=(g_ldir<0); ns=(g_ldir>0); }
   else if(g_pm)
     {
      double ps=Ed("e_sl"), ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK), bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      if(ps>0 && ps>ask) nb=true; else if(ps>0 && ps<bid) ns=true;
     }
   if(nb==g_noBuy && ns==g_noSell) return;
   g_noBuy=nb; g_noSell=ns;
   // v2.6.1 (owner's test): the compact bar's Buy / Sell buttons follow the same lock (they were never recolored)
   string bs[6]={"b_buy","b_sell","c_buy","c_sell","c_buy2","c_sell2"};
   for(int k=0;k<6;k++) { int i=Find("TA_"+bs[k]); if(i>=0) Col(i); }
   SetT_tip();
  }

void SetT_tip()
  {
   string tb=g_noBuy?L("Disabled: the SL is above the entry (Sell only)","غیرفعال: SL بالای نقطه ورود است (فقط Sell)"):L("Buy","خرید");
   string ts=g_noSell?L("Disabled: the SL is below the entry (Buy only)","غیرفعال: SL پایین نقطه ورود است (فقط Buy)"):L("Sell","فروش");
   ObjectSetString(0,"TA_b_buy",OBJPROP_TOOLTIP,tb);  ObjectSetString(0,"TA_b_sell",OBJPROP_TOOLTIP,ts);
   ObjectSetString(0,"TA_c_buy",OBJPROP_TOOLTIP,tb);  ObjectSetString(0,"TA_c_sell",OBJPROP_TOOLTIP,ts);
   ObjectSetString(0,"TA_c_buy2",OBJPROP_TOOLTIP,tb); ObjectSetString(0,"TA_c_sell2",OBJPROP_TOOLTIP,ts);
  }

// v2.6.0: SL box = ATR x multiplier (Guard page)
void AtrSL()
  {
   string s=_Symbol; double pt=PtOf(s);
   int per=(int)Ed("e_gAtrP"); if(per<1) per=14;
   double m=Ed("e_gAtrM"); if(m<=0) m=1.5;
   double v=Buf(GetH(s,PERIOD_CURRENT,TR_ATR,per,0),0,1);
   if(v<=0 || pt<=0) { ShowMsg(L("ATR is not ready yet - click again in a moment","ATR هنوز آماده نیست - چند لحظه بعد دوباره بزنید"),true); return; }
   g_sl=MathMax(1.0,MathRound(v*m/pt));
   SyncRR(); RelockFromFields(); UpdateLive(); UpdateLines();
   ShowMsg(StringFormat(L("SL = ATR(%d) x %s = %.0f points","مقدار SL = ATR(%d) × %s = %.0f پوینت"),per,Fmt(m),g_sl));
  }

// v2.6.0 presets (Guard page): every saved setting of this panel (per-chart and shared) goes to a text file in
// MQL5/Files; loading writes the values back and rebuilds the panel. Not saved: panel position, prop state.
int g_psLoad=0;
string PsFile(int n) { return "AysaTrade_preset"+IntegerToString(n)+".txt"; }
bool PsSkip(string k)
  {
   string ex[13]={"rev","px","py","apTMd","apTMa","prMig","prDay","prBlk","prPeak","prIB","e_prIB","prOpK","prUnl"};
   for(int i=0;i<13;i++) if(StringFind(k,ex[i])==0) return true;
   return false;
  }

void PresetSave(int n)
  {
   if(n<1 || n>3) return;
   SaveState();
   int h=FileOpen(PsFile(n),FILE_WRITE|FILE_TXT|FILE_ANSI);
   if(h==INVALID_HANDLE) { ShowMsg(L("Preset: the file could not be written","پریست: فایل نوشته نشد"),true); return; }
   string pc=KC(""), ps=K(""); int cnt=0;
   for(int i=GlobalVariablesTotal()-1;i>=0;i--)
     {
      string nm=GlobalVariableName(i), k="", tag="";
      if(StringFind(nm,pc)==0)      { k=StringSubstr(nm,StringLen(pc)); tag="c"; }
      else if(StringFind(nm,ps)==0) { k=StringSubstr(nm,StringLen(ps)); tag="s"; }
      else continue;
      if(k=="" || PsSkip(k)) continue;
      FileWriteString(h,tag+"|"+k+"|"+DoubleToString(GlobalVariableGet(nm),8)+"\r\n"); cnt++;
     }
   FileClose(h);
   ShowMsg(L("Preset ","پریست ")+IntegerToString(n)+L(" saved"," ذخیره شد")+"  ("+IntegerToString(cnt)+")");
  }

void PresetLoad(int n)
  {
   if(n<1 || n>3) return;
   if(!FileIsExist(PsFile(n))) { ShowMsg(L("Preset ","پریست ")+IntegerToString(n)+L(" is empty: save it first"," خالی است: اول ذخیره کنید"),true); return; }
   int h=FileOpen(PsFile(n),FILE_READ|FILE_TXT|FILE_ANSI); if(h==INVALID_HANDLE) return;
   int cnt=0;
   while(!FileIsEnding(h))
     {
      string ln=FileReadString(h), p[];
      if(StringSplit(ln,'|',p)!=3 || p[1]=="" || PsSkip(p[1])) continue;
      double v=StringToDouble(p[2]);
      if(p[0]=="c") GlobalVariableSet(KC(p[1]),v); else if(p[0]=="s") GlobalVariableSet(K(p[1]),v); else continue;
      cnt++;
     }
   FileClose(h);
   if(cnt==0) return;
   g_gvDirty=true; APArm();
   g_cfgRev=(GlobalVariableCheck("TAcfg_rev")?GlobalVariableGet("TAcfg_rev"):0)+1;      // the other panels pick up the shared values
   GlobalVariableSet("TAcfg_rev",g_cfgRev);
   Relang(false,L("Preset ","پریست ")+IntegerToString(n)+L(" loaded"," بارگذاری شد"));
  }

void DoTrade(bool buy)
  {
   UpdateDirLock();
   if(buy && g_noBuy)   { ShowMsg("SL is above the entry: only Sell is possible",true); return; }
   if(!buy && g_noSell) { ShowMsg("SL is below the entry: only Buy is possible",true); return; }
   OpenOrder(buy,g_ot,g_sl,g_tp,-1,NoteOr(GetT("e_cmt")),true);
  }

void ApplyTheme() { CloseDD(); for(int i=0;i<g_n;i++) Col(i); g_cplSign=2; g_cfC=-1; DrawBg(g_panelH,true); RefreshColorPage(); RefreshCombos(); UpdateLines(); ChartRedraw(); }

//---------------------------------------------------------------- click / edit / key handlers
void OnClickObj(string full)
  {
   // drop-down list
   if(StringFind(full,"TA_DD_")==0)
     {
      string r=StringSubstr(full,6);
      if(r!="bg" && g_dd!="") { string id0=g_dd; int k0=(int)StringToInteger(r); CloseDD(); CmbSet(id0,k0); }
      ChartRedraw(); return;
     }
   if(StringFind(full,"TA_XD_")==0)
     {
      ObjectSetInteger(0,full,OBJPROP_STATE,false);
      string k=StringSubstr(full,6);
      if(g_mk==k) { g_mk=""; g_medit=false; } else { g_mk=k; g_medit=false; g_mfill=true; }
      UpdateLines(); return;
     }
   if(StringFind(full,"TA_XR_")==0) { ObjectSetInteger(0,full,OBJPROP_STATE,false); ReversePlan(); ChartRedraw(); return; }
   if(StringFind(full,"TA_XV_")==0)
     {
      int vi=FindVP((int)StringToInteger(StringSubstr(full,6)));
      if(vi>=0) { DelVPat(vi); ShowMsg("Virtual pending deleted"); }
      UpdateLines(); return;
     }
   if(StringFind(full,"TA_XM_")==0) { ObjectSetInteger(0,full,OBJPROP_STATE,false); MenuAction(StringSubstr(full,6)); ChartRedraw(); return; }
   if(StringFind(full,"TA_XL_")==0) { ObjectSetInteger(0,full,OBJPROP_STATE,false); ToggleLock(StringSubstr(full,6)); ChartRedraw(); return; }
   if(StringFind(full,"TA_X")==0) { ObjectSetInteger(0,full,OBJPROP_STATE,false); return; }
   int ix=Find(full); if(ix<0) return;
   string id=StringSubstr(full,3);
   if(g_rl[ix]!=R_TOG && g_rl[ix]!=R_AP) { ObjectSetInteger(0,full,OBJPROP_STATE,false); g_cs[ix]=false; }
   else { g_cs[ix]=(bool)ObjectGetInteger(0,full,OBJPROP_STATE); Col(ix); SaveOne(id); }

   if(IsCmb(id)) { if(g_dd==id) CloseDD(); else OpenDD(id); return; }
   CloseDD();

   // color picker
   if(id=="PK")
     {
      int lx=UN((int)g_pkCx)-(g_px+g_ox[Find("TA_PK")]), ly=UN((int)g_pkCy)-(g_py+g_oy[Find("TA_PK")]);
      if(lx>=0 && lx<PK_W && ly>=0 && ly<PK_H && !(lx>=PK_BOX && lx<PK_BOX+4)) { g_pkNew=PkAt(lx,ly); PkShow(); }
      return;
     }
   if(id=="b_pkok")  { PickApply(false); return; }
   if(id=="b_pkdef") { PickApply(true); return; }
   if(id=="b_pkno")  { ClosePick(); return; }
   if(StringFind(id,"cs")==0 && StringLen(id)<=4)
     { int k=(int)StringToInteger(StringSubstr(id,2)); if(k>=0 && k<NPC) OpenPick(0,k,0,PalGet(g_pal[g_th],k)); return; }
   if(id=="ctw1") { OpenPick(1,0,0,g_ctC1); return; }
   if(id=="ctw2") { OpenPick(2,0,0,g_ctC2); return; }
   if(id=="min")  { g_min=!g_min; ShowPage(); return; }
   // ---- v2.6.1 compact bar: every control does what the same control of the full dashboard does
   if(id=="cmp")    { SetCompact(true); return; }
   if(id=="c_full") { SetCompact(false); return; }
   if(id=="c_min")  { g_min=!g_min; ShowPage(); return; }
   if(id=="c_lines") { SetTg("t_lines",Tg("c_lines")); SaveOne("t_lines"); if(Tg("t_lines")) ResetPlan(); UpdateLines(); UpdateDirLock(); UpdateLive(); return; }
   if(id=="c_draw" || id=="c_draw2")
     {
      bool on=Tg(id); SetTg("t_dentry",on); MirrorTg("c_draw",on); MirrorTg("c_draw2",on);
      ChartSetInteger(0,CHART_MOUSE_SCROLL,!on); if(on) ShowMsg("Draw trade: drag on the chart from entry to SL");
      return;
     }
   if(id=="c_ap")   { SetTg("t_ap",Tg("c_ap")); SaveOne("t_ap"); if(Tg("t_ap")) APStart(); else ShowMsg("Auto Pilot OFF"); UpdateLines(); UpdateLive(); return; }
   if(id=="c_sell" || id=="c_sell2") { DoTrade(false); UpdateLive(); return; }
   if(id=="c_buy"  || id=="c_buy2")  { DoTrade(true);  UpdateLive(); return; }
   if(id=="c_ca")   { CloseSel(4); UpdateLive(); return; }
   if(id=="c_cp")   { ClosePct(Ed("e_fcp")); UpdateLive(); return; }
   if(id=="c_be")   { BreakevenNow(); return; }
   if(id=="shot") { Shot(); return; }
   if(StringLen(id)==4 && StringFind(id,"tab")==0)
     { g_page=(int)StringToInteger(StringSubstr(id,3)); ShowPage(); RefreshTasks(); UpdateLive(); return; }
   if((StringLen(id)==3 || StringLen(id)==4) && StringFind(id,"go")==0)
     { g_page=(int)StringToInteger(StringSubstr(id,2)); ShowPage(); RefreshTasks(); RefreshColorPage(); UpdateLive(); return; }
   if(id=="sp") { StepSymbol(-1); return; }
   if(id=="sn") { StepSymbol(1); return; }

   // ---- trade page
   if(id=="t_lines") { if(Tg("t_lines")) ResetPlan(); UpdateLines(); UpdateDirLock(); }
   else if(id=="t_price") { g_pm=Tg("t_price"); RefreshFields(); }
   else if(id=="t_fn") ShowPage();
   else if(id=="t_posvis" || id=="t_age") UpdateLines();
   else if(id=="t_ct1" || id=="t_ct2") UpdateCandleTimer();
   else if(id=="f_cs") CloseSel(1);
   else if(id=="f_cb") CloseSel(0);
   else if(id=="f_ca") CloseSel(4);
   else if(id=="f_do") DelPend(6);
   else if(id=="f_cp") ClosePct(Ed("e_fcp"));
   else if(id=="f_be") BreakevenNow();
   else if(id=="t_lot" || id=="t_rr") { SyncRR(); UpdateLive(); UpdateLines(); }
   else if(id=="ot0"||id=="ot1"||id=="ot2") { g_ot=(int)StringToInteger(StringSubstr(id,2)); g_epx=0; RefreshActs(); RefreshFields(); UpdateLines(); }
   else if(id=="b_sell") DoTrade(false);
   else if(id=="b_buy")  DoTrade(true);
   else if(id=="b_oco")  PlaceOCO();
   else if(id=="t_alert") g_lastBar=0;
   // ---- close page
   else if(id=="cbuy")  CloseSel(0);
   else if(id=="csell") CloseSel(1);
   else if(id=="cprof") CloseSel(2);
   else if(id=="closs") CloseSel(3);
   else if(id=="call")  CloseSel(4);
   else if(id=="dbs") DelPend(0);
   else if(id=="dbl") DelPend(1);
   else if(id=="dss") DelPend(2);
   else if(id=="dsl") DelPend(3);
   else if(id=="dst") DelPend(4);
   else if(id=="dlm") DelPend(5);
   else if(id=="dall") DelPend(6);
   // ---- parts / BE
   else if(id=="b_apply") ApplyPlans();
   else if(id=="b_hide")   HideStops();
   else if(id=="b_unhide") ShowStops();
   // ---- time manager
   else if(id=="b_tnow") SetT("e_ttime",TimeToString(TimeCurrent()+300,TIME_DATE|TIME_MINUTES));
   else if(id=="b_tadd") AddTask();
   else if(StringLen(id)==3 && StringFind(id,"tx")==0)
     {
      int k=(int)StringToInteger(StringSubstr(id,2)), n=ArraySize(g_tt);
      if(k>=0 && k<n) { for(int j=k;j<n-1;j++) g_tt[j]=g_tt[j+1]; ArrayResize(g_tt,n-1); }
      RefreshTasks();
     }
   // ---- settings
   else if(id=="t_snd") { if(Tg("t_snd")) PlaySound("ok.wav"); }
   else if(id=="t_prop") { g_prState=0; ManageProp(); UpdateLive(); }
   else if(id=="b_prU") PropUnlock();
   else if(id=="t_ssl") { if(Tg("t_ssl")) { PutG("sslTF",(double)(int)_Period); ShowMsg(L("Smart SL uses the candles of ","حالت Smart SL با کندل‌های تایم‌فریم ")+TfName((ENUM_TIMEFRAMES)_Period)+L(""," کار می‌کند")); } }
   else if(id=="t_news") { g_nwChk=0; NewsUpdate(); }
   else if(id=="t_ap") { if(Tg("t_ap")) APStart(); else ShowMsg("Auto Pilot OFF"); UpdateLines(); }
   else if(id=="t_apFR") { APArm(); if(Tg("t_ap")) APTimeNote(); }
   else if(id=="t_dentry") { ChartSetInteger(0,CHART_MOUSE_SCROLL,!Tg("t_dentry")); if(Tg("t_dentry")) ShowMsg("Draw trade: drag on the chart from entry to SL"); }
   else if(StringFind(id,"u_")==0 && StringLen(id)==5)
     {
      int u=(int)StringToInteger(StringSubstr(id,4)); string pg=StringSubstr(id,2,2);
      SetUnits(pg=="tr"?3:(pg=="be"?4:2),u); UpdateLines();
     }
   // ---- v2.6.0: guard / stats pages
   else if(id=="b_gAtr") AtrSL();
   else if(id=="b_tgT")  { if(TgSend(L("Test message","پیام آزمایشی"),true)) ShowMsg(L("Telegram: test message sent","تلگرام: پیام آزمایشی فرستاده شد")); }
   else if(id=="b_gsR")  UpdateStats(true);
   else if(StringLen(id)==5 && StringFind(id,"b_ps")==0) PresetSave((int)StringToInteger(StringSubstr(id,4)));
   else if(StringLen(id)==5 && StringFind(id,"b_pl")==0) g_psLoad=(int)StringToInteger(StringSubstr(id,4));   // loaded on the next timer pass
   else if(id=="t_avg" || id=="t_tpp") UpdateLines();
   else if(id=="b_cdark" || id=="b_clight") { g_pal[3]=g_pal[id=="b_cdark"?0:1]; SaveCustomPal(); g_th=3; ApplyTheme(); SaveState(); }
   ChartRedraw();
  }

void OnEditEnd(string full)
  {
   if(StringFind(full,"TA_XM_f")==0) { MenuEdit(full); return; }
   int ei=Find(full); if(ei>=0) g_ct[ei]=ObjectGetString(0,full,OBJPROP_TEXT);   // the user typed it: refresh the cache
   string id=StringSubstr(full,3);
   // v2.6.1 compact bar: Risk and SL are the same values as on the Trade page
   if(id=="cr") { double r=Ed("cr"); if(r>0) { SetT("e_risk",Fmt(r)); SaveOne("e_risk"); } else SetT("cr",GetT("e_risk")); UpdateLive(); UpdateLines(); return; }
   if(id=="cs") { double v=MathAbs(Ed("cs")); if(v>0) { g_sl=v; SyncRR(); RelockFromFields(); RefreshFields(); } else SetT("cs",DoubleToString(g_sl,0)); UpdateLive(); UpdateLines(); return; }
   if(id=="e_sym") { string s=GetT("e_sym"); StringTrimLeft(s); StringTrimRight(s); s=FindSym(s); if(s!=_Symbol) ChangeSymbol(s); else SetT("e_sym",_Symbol); return; }
   if(StringFind(id,"e_cl")==0)
     {
      int k=(int)StringToInteger(StringSubstr(id,4)); color c;
      if(k>=0 && k<NPC && ParseColor(GetT(id),c))
        {
         if(g_th!=3) { g_pal[3]=g_pal[g_th]; g_th=3; }
         PalSet(g_pal[3],k,c); SaveCustomPal(); ApplyTheme(); SaveState();
        }
      else RefreshColorPage();
      return;
     }
   if(id=="e_pkh") { color c; if(ParseColor(GetT(id),c)) g_pkNew=c; PkShow(); return; }
   if(id=="e_ctc1" || id=="e_ctc2")
     {
      color c;
      if(ParseColor(GetT(id),c)) { if(id=="e_ctc1") g_ctC1=c; else g_ctC2=c; SaveState(); }
      RefreshTimerPage(); UpdateCandleTimer(); return;
     }
   if(id=="e_apTM") { int v=ParseHM(GetT(id)); PutG("apTM",v<0?-1:(v/60)*100+v%60); if(v<0 && GetT(id)!="") { SetT(id,""); ShowMsg("Time format: hh:mm",true); } APArm(); if(Tg("t_ap")) APTimeNote(); }
   if(StringFind(id,"e_pr")==0) { SaveOne(id); if(id=="e_prIB") PutG(PrK("prIB"),Ed(id)); if(id=="e_prH") GlobalVariableDel(K(PrK("prDay"))); ManageProp(); }
   if(id=="e_sl" || id=="e_tp" || id=="e_entry") ParseField(id);
   else if(id=="e_rtp" || id=="e_rsl") SyncRR();
   if(StringLen(id)==4 && StringFind(id,"e_p")==0)
     { int k=(int)StringToInteger(StringSubstr(id,3))-1; if(k>=0&&k<4) g_trD[g_trT][k]=Ed(id); SaveState(); }
   SaveOne(id);
   UpdateLive(); UpdateLines(); UpdateCandleTimer();
  }

// key code of a hotkey input ("" = off)
int HkCode(string v) { StringTrimLeft(v); StringTrimRight(v); StringToUpper(v); return (StringLen(v)>0)?(int)StringGetCharacter(v,0):-1; }

string HkTxt()
  {
   string t="";
   string n[10]={"buy","sell","close","lines","draw","min","theme","shot","alert","compact"};
   string v[10]; v[0]=InpHkBuy; v[1]=InpHkSell; v[2]=InpHkClose; v[3]=InpHkLines; v[4]=InpHkDraw; v[5]=InpHkMin; v[6]=InpHkTheme; v[7]=InpHkShot; v[8]=InpHkAlert; v[9]=InpHkCompact;
   for(int i=0;i<10;i++) if(HkCode(v[i])>0) { string c=v[i]; StringTrimLeft(c); StringToUpper(c); t+=StringSubstr(c,0,1)+" "+n[i]+"  "; }
   return t;
  }

bool HkAny(int k)
  {
   return k==HkCode(InpHkBuy) || k==HkCode(InpHkSell) || k==HkCode(InpHkClose) || k==HkCode(InpHkLines) || k==HkCode(InpHkDraw) ||
          k==HkCode(InpHkMin) || k==HkCode(InpHkTheme) || k==HkCode(InpHkShot) || k==HkCode(InpHkAlert) || k==HkCode(InpHkCompact);
  }

void OnKey(int k)
  {
   bool cs=(TerminalInfoInteger(TERMINAL_KEYSTATE_CONTROL)<0 && TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT)<0);
   if(InpDiag) PrintFormat("AysaDiag: key %d ctrl=%d shift=%d",k,TerminalInfoInteger(TERMINAL_KEYSTATE_CONTROL),TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT));
   if(!cs || !HkAny(k)) return;                                       // need Ctrl+Shift + one of the hotkey letters
   if(!Tg("t_hk")) { ShowMsg(L("Hotkeys are off: Setup > Hotkeys","کلیدهای میانبر خاموش است: Setup > Hotkeys"),true); return; }
   PrintFormat("AysaTrade: hotkey Ctrl+Shift+%s",ShortToString((ushort)k));
   if(k==HkCode(InpHkBuy))        DoTrade(true);
   else if(k==HkCode(InpHkSell))  DoTrade(false);
   else if(k==HkCode(InpHkClose)) { if(ConfirmOrder("closeall",L("close ALL positions","بستن همه معاملات"))) CloseSel(4); }
   else if(k==HkCode(InpHkLines)) { SetTg("t_lines",!Tg("t_lines")); SaveOne("t_lines"); if(Tg("t_lines")) ResetPlan(); UpdateLines(); UpdateDirLock(); }
   else if(k==HkCode(InpHkDraw))
     {
      SetTg("t_dentry",!Tg("t_dentry")); ChartSetInteger(0,CHART_MOUSE_SCROLL,!Tg("t_dentry"));
      ShowMsg(Tg("t_dentry")?"Draw trade ON: drag entry -> SL":"Draw trade OFF");
     }
   else if(k==HkCode(InpHkMin))   { g_min=!g_min; ShowPage(); }
   else if(k==HkCode(InpHkTheme)) { g_th=(g_th+1)%4; ApplyTheme(); SaveState(); }
   else if(k==HkCode(InpHkShot))  Shot();
   else if(k==HkCode(InpHkAlert)) { SetTg("t_alert",!Tg("t_alert")); g_lastBar=0; }
   else if(k==HkCode(InpHkCompact)) SetCompact(!g_cmp);
  }

//---------------------------------------------------------------- documentation screenshots
// put an empty file MQL5\Files\AysaDoc\capture.req -> every page is shown in turn and saved as
// MQL5\Files\AysaDoc\<name>.png (full chart) + meta.txt (panel position) for the help file / website
int    g_docStep=-1, g_docPage0=0; bool g_docLines0=false, g_docCmp0=false;
int    g_docPages[]={0,-1,1,3,4,PG_SET,2,5,PG_PROP,PG_AP,PG_INFO,PG_TMR,PG_COL,PG_GRD,PG_STAT,-2};
string g_docNames[]={"trade","trade_lines","close","trail","be","setup","parts","time","prop","pilot","info","timer","colors","guard","stats","compact"};

void DocCapture()
  {
   if(g_docStep<0)
     {
      if(!FileIsExist("AysaDoc\\capture.req")) return;
      if(!ChartGetInteger(0,CHART_BRING_TO_TOP)) return;   // several panels: only the chart in front captures
      if(!FileDelete("AysaDoc\\capture.req")) return;   // ...and only once
      g_docStep=0; g_docPage0=g_page; g_docLines0=Tg("t_lines"); g_docCmp0=g_cmp; g_min=false;
      int h=FileOpen("AysaDoc\\meta.txt",FILE_WRITE|FILE_TXT|FILE_ANSI);
      if(h!=INVALID_HANDLE) { FileWrite(h,"name,px,py,pw,ph,cw,ch,lang,ver"); FileClose(h); }
     }
   int n=ArraySize(g_docPages);
   if(g_docStep>0 && g_docStep<=n)      // screenshot of the page prepared on the previous tick
     {
      int k=g_docStep-1;
      int cw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS), ch=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
      ChartScreenShot(0,"AysaDoc\\"+g_docNames[k]+".png",cw,ch,ALIGN_RIGHT);
      int h=FileOpen("AysaDoc\\meta.txt",FILE_READ|FILE_WRITE|FILE_TXT|FILE_ANSI);
      if(h!=INVALID_HANDLE)
        {
         FileSeek(h,0,SEEK_END);
         FileWrite(h,g_docNames[k]+","+IntegerToString(SC(g_px))+","+IntegerToString(SC(g_py))+","+IntegerToString(SC(PWc()))+","+IntegerToString(SC(g_panelH))+","+
                   IntegerToString(cw)+","+IntegerToString(ch)+","+(g_lang==1?"fa":"en")+","+TA_VER);
         FileClose(h);
        }
     }
   if(g_docStep>=n)                      // done: restore
     {
      g_docStep=-1; g_page=g_docPage0; g_cmp=g_docCmp0; SetTg("t_lines",g_docLines0); UpdateLive(); ShowPage(); UpdateLines();
      int h=FileOpen("AysaDoc\\done.txt",FILE_WRITE|FILE_TXT|FILE_ANSI); if(h!=INVALID_HANDLE) { FileWrite(h,TA_VER); FileClose(h); }
      return;
     }
   int pg=g_docPages[g_docStep];         // prepare the next page
   bool lines=(pg==-1 || pg==-2);
   g_cmp=(pg==-2);                       // the last capture is the compact bar with the Lines tool
   g_page=(pg<0)?0:pg;
   SetTg("t_lines",lines); if(lines) ResetPlan();
   ShowPage(); RefreshTasks(); RefreshColorPage(); UpdateLive(); UpdateLines(); ChartRedraw();
   g_docStep++;
  }

//---------------------------------------------------------------- entry points
int OnInit()
  {
   g_fnFirst=true;
   InitFS();
   InitPal();
   LoadInts();
   ObjectsDeleteAll(0,"TA_"); VcReset();
   g_trade.SetExpertMagicNumber(InpMagic);
   ChartSetInteger(0,CHART_EVENT_MOUSE_MOVE,true);
   LvInit();
   // the panel creates ~600 objects; with these on, a notification for each is queued in front of every click
   ChartSetInteger(0,CHART_EVENT_OBJECT_CREATE,false);
   ChartSetInteger(0,CHART_EVENT_OBJECT_DELETE,false);
   ChartSize();
   KeepPanelInChart();                                 // a saved position outside this chart would hide the panel
   BuildPanel();
   LoadWidgets();
   g_pm=Tg("t_price"); RefreshActs(); RefreshTrailUI(); RelayoutTrail(); SyncRR();
   SetTg("t_dentry",false); RefreshUnits();
   SetTg("t_lines",false); SetTg("t_virt",false);   // always off when the EA starts
   g_trade.LogLevel(LOG_LEVEL_ALL);                   // every order / position change of this EA is written to the Experts tab
   g_t0=TimeLocal(); InstScan();
   if(g_nInst<=1 && Tg("t_ltr")) { SetTg("t_ltr",false); SaveOne("t_ltr"); Print("AysaTrade: Limit trailing is off after start (turn it on again on the BE/Lim page)"); }
   g_dataAcc=0; DataAccount(AccountInfoInteger(ACCOUNT_LOGIN));   // OnDeinit has saved everything; login 0 (not connected yet): ConnCheck loads the files later
   CfgSync();
   SaveState();                                       // v2.5.0: this chart's own copy of its settings exists from the start
   RefreshColorPage();
   RefreshTasks();
   ShowPage();
   UpdateLive(); UpdateLines();
   EventSetTimer(1);
   if(InpDiag) DiagHeader();
   return INIT_SUCCEEDED;
  }

// diagnostics for platforms where the panel misbehaves (macOS/Wine): logs coordinates, flags and click targets
// counters per event type, reported every 3 s, so "no events at all" is visible too
int g_dgMove=0, g_dgDown=0, g_dgObj=0, g_dgClk=0, g_dgOther=0, g_dgX=-1, g_dgY=-1; uint g_dgFl=0, g_dgTmax=0;
// per-section timing of OnTimer / OnTick (slowest pass in the last 3 s, microseconds)
#define DGS 24
ulong g_dgSec[DGS]; string g_dgSecN[DGS]; int g_dgTicks=0; uint g_dgTickMax=0;
void DS(int k,string n,ulong &t)
  {
   if(!InpDiag) return;
   ulong now=GetMicrosecondCount();
   if(now-t>g_dgSec[k]) g_dgSec[k]=now-t;
   g_dgSecN[k]=n; t=now;
  }

void DiagHeader()
  {
   PrintFormat("AysaDiag: build %d  DPI %d  chart %dx%d px  panel x=%d y=%d w=%d h=%d (bottom-right %d,%d)  font scale %.2f  mouse-move events %s",
               (int)TerminalInfoInteger(TERMINAL_BUILD),(int)TerminalInfoInteger(TERMINAL_SCREEN_DPI),
               (int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS),(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS),
               g_px,g_py,PWc(),g_panelH,g_px+PWc(),g_py+g_panelH,g_fsK,
               ChartGetInteger(0,CHART_EVENT_MOUSE_MOVE)?"on":"OFF");
  }

void DiagTick()
  {
   PrintFormat("AysaDiag: last 3s  mouse-move=%d (button down=%d)  object-click=%d  chart-click=%d  other=%d  last mouse x=%d y=%d flags=%u  slowest timer %u ms",
               g_dgMove,g_dgDown,g_dgObj,g_dgClk,g_dgOther,g_dgX,g_dgY,g_dgFl,g_dgTmax);
   string sl="";
   for(int k=0;k<DGS;k++) { if(g_dgSec[k]>=20000) sl+=StringFormat("  %s=%d",g_dgSecN[k],(int)(g_dgSec[k]/1000)); g_dgSec[k]=0; }
   PrintFormat("AysaDiag: slow parts (ms):%s   ticks=%d slowest tick %u ms",sl==""?" none":sl,g_dgTicks,g_dgTickMax);
   g_dgTicks=0; g_dgTickMax=0;
   g_dgTmax=0; g_dgMove=0; g_dgDown=0; g_dgObj=0; g_dgClk=0; g_dgOther=0;
  }

void Diag(int id,long lparam,double dparam,string sparam)
  {
   if(id==CHARTEVENT_MOUSE_MOVE)
     {
      uint fl=(uint)StringToInteger(sparam);
      if(fl!=g_dgFl) PrintFormat("AysaDiag: mouse x=%d y=%d flags=%u (was %u)",(int)lparam,(int)dparam,fl,g_dgFl);
      g_dgMove++; if((fl&1)!=0) g_dgDown++;
      g_dgX=(int)lparam; g_dgY=(int)dparam; g_dgFl=fl;
     }
   else if(id==CHARTEVENT_OBJECT_CLICK) { g_dgObj++; PrintFormat("AysaDiag: object click %s at x=%d y=%d",sparam,(int)lparam,(int)dparam); }
   else if(id==CHARTEVENT_CLICK)        { g_dgClk++; PrintFormat("AysaDiag: chart click x=%d y=%d",(int)lparam,(int)dparam); }
   else if(id==CHARTEVENT_OBJECT_ENDEDIT) { g_dgOther++; PrintFormat("AysaDiag: end edit %s",sparam); }
   else { g_dgOther++; PrintFormat("AysaDiag: event id=%d lparam=%d dparam=%.1f sparam=%s",id,(int)lparam,dparam,sparam); }
  }

// rebuild the whole panel in place after the help language changed (keeps page, Lines and Virtual)
void Relang(bool save=true,string msg="")
  {
   bool ln=Tg("t_lines"), vt=Tg("t_virt"); int pg=g_page;
   if(Tg("t_dentry")) ChartSetInteger(0,CHART_MOUSE_SCROLL,true);
   if(save) SaveState();                               // false: a preset has just been written to the saved values
   SyncData();
   ObjectsDeleteAll(0,"TA_"); VcReset();
   if(g_cvOk) { g_cv.Destroy(); g_cvOk=false; }
   if(g_pkOk) { g_pk.Destroy(); g_pkOk=false; }
   InitPal();
   LoadInts(); g_page=pg;
   BuildPanel();
   LoadWidgets();
   g_pm=Tg("t_price"); RefreshActs(); RefreshTrailUI(); RelayoutTrail(); SyncRR();
   SetTg("t_dentry",false); RefreshUnits();
   SetTg("t_lines",ln); SetTg("t_virt",vt);
   RefreshColorPage();
   RefreshTasks();
   ShowPage();
   UpdateLive(); UpdateLines(); UpdateDirLock();
   ShowMsg(msg==""?L("Help language: English","زبان توضیحات: فارسی"):msg);
   ChartRedraw();
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(Tg("t_dentry") || g_drag || g_vdrag || g_dw) ChartSetInteger(0,CHART_MOUSE_SCROLL,true);     // v2.6.5: scrolling stayed off after a timeframe change with the pencil on
   g_drag=false; g_vdrag=false; g_dw=false;
   LvGuard(false);                                     // give the chart its "drag trade levels" option back
   SaveState(); SyncData(true); GlobalVariablesFlush();
   GlobalVariableDel(InstName());
   for(int i=0;i<ArraySize(g_hh);i++) IndicatorRelease(g_hh[i]);
   ArrayResize(g_hk,0); ArrayResize(g_hh,0);           // v2.6.5: a timeframe change keeps the global variables: released handles must not be used again
   ObjectsDeleteAll(0,"TA_"); VcReset();
   if(g_cvOk) { g_cv.Destroy(); g_cvOk=false; }
   if(g_pkOk) { g_pk.Destroy(); g_pkOk=false; }
   if(ArraySize(g_vs)>0 || ArraySize(g_vp)>0)
      Print("AysaTrade: virtual SL/TP / pending orders are active - they only work while the EA is running.");
  }

void OnTick()
  {
   ConnCheck();
   CtAnchor();                                          // record the arrival time of this tick (candle timer, news, prop day)
   ulong t0=GetMicrosecondCount(), ts=t0;
   ManageVP(); ManageVS();
   ManageBE(); ManageTrail(); ManageParts(); DS(18,"tick:Manage1",ts);
   ManageLimitTrail(); if(g_master) ManageOCO(); CheckCaps(); ManageProp(); ManageAP(); DS(19,"tick:Manage2",ts);
   // v2.5.0: the chart visuals follow the price at most 5 times a second (was: every tick - a fast symbol can send many
   // ticks a second, and each pass kept the EA busy so clicks waited in the queue). OnTimer draws every second too.
   if(GetTickCount()-g_vdrawT>=200) UpdateLines(); else g_vdrawPend=true;
   DS(20,"tick:UpdateLines",ts);
   if(InpDiag) { g_dgTicks++; uint ms=(uint)((GetMicrosecondCount()-t0)/1000); if(ms>g_dgTickMax) g_dgTickMax=ms; }
  }

// v2.6.4: keep the dashboard above other programs' chart objects (owner's report: an indicator's text was drawn over the panel).
// MT5 draws objects in the order they were added to the chart; OBJPROP_ZORDER only decides which object gets the click.
// Hiding and showing an object again (OBJPROP_TIMEFRAMES) moves it to the end of the drawing list, without flicker.
// Triggers, checked from OnTimer: the chart's object count changed (one ObjectsTotal call every 2 s, the list is never scanned)
// or a new bar started (indicators redraw their objects then; raised 1 s later). Postponed while a list, the "..." menu,
// a drag or an edit box is active, so they are not covered and the edit does not lose the keyboard.
int      g_rzObj=-1;            // chart object count at the last check
datetime g_rzBar=0;             // open time of the current bar at the last check
uint     g_rzAt=0;              // GetTickCount() at which a raise is due (0 = none)
bool     g_rzEdit=false; uint g_rzEditT=0;   // a panel edit box was clicked and has not ended its edit yet

void RaisePanel()
  {
   for(int i=0;i<g_n;i++)
     {
      if(g_vz[i]!=1) continue;                         // only shown objects (ShowPage keeps g_vz)
      ObjectSetInteger(0,g_on[i],OBJPROP_TIMEFRAMES,OBJ_NO_PERIODS);
      ObjectSetInteger(0,g_on[i],OBJPROP_TIMEFRAMES,OBJ_ALL_PERIODS);
     }
   ChartRedraw();
  }

void KeepOnTop(int cnt)
  {
   uint now=GetTickCount();
   if(cnt%2==0)
     {
      int n=ObjectsTotal(0,-1,-1);
      if(g_rzObj>=0 && n!=g_rzObj && g_rzAt==0) g_rzAt=now;
      g_rzObj=n;
     }
   datetime bt=iTime(_Symbol,_Period,0);
   if(bt>0 && bt!=g_rzBar) { if(g_rzBar>0 && g_rzAt==0) g_rzAt=now+1000; g_rzBar=bt; }
   if(g_rzEdit && now-g_rzEditT>60000) g_rzEdit=false;   // no end-of-edit event came: give up waiting after 60 s
   if(g_rzAt==0 || (int)(now-g_rzAt)<0) return;
   if(g_dd!="" || g_mk!="" || g_drag || g_vdrag || g_dw || g_rzEdit) return;   // keep it due
   g_rzAt=0;
   RaisePanel();
  }

void OnTimer()
  {
   static int cnt=0; cnt++;
   ulong t0=GetMicrosecondCount();
   if(InpDiag && cnt%3==0) DiagTick();
   ulong ts=GetMicrosecondCount();
   ChartSize(); DS(0,"ChartSize",ts);
   ConnCheck();
   InstScan(); CfgSync(); SyncData(); DS(17,"Panels",ts);
   if(g_mdown && GetTickCount()-g_mouseT>1500) g_mdown=false;
   // a drag whose mouse-up was lost (released outside the chart) must not freeze the visuals
   if(g_vdrag && GetTickCount()-g_mouseT>10000) VDragEnd(true);
   if(g_relang) { g_relang=false; Relang(); }
   if(g_psLoad>0) { int pn=g_psLoad; g_psLoad=0; PresetLoad(pn); }
   ts=GetMicrosecondCount();
   UpdateLive();     DS(1,"UpdateLive",ts);
   UpdateCandleTimer(); DS(21,"CandleTimer",ts);
   ManageTasks();    DS(2,"ManageTasks",ts);
   DocCapture();     DS(3,"DocCapture",ts);
   VPExpire(); ManageVS(); DS(4,"ManageVS",ts);
   if(g_master) ManageOCO(); DS(5,"ManageOCO",ts);
   CheckCaps();
   ManageProp();     DS(6,"ManageProp",ts);
   ManageAP();       DS(7,"ManageAP",ts);
   NewsUpdate();     DS(8,"NewsUpdate",ts);
   RecordR();        DS(9,"RecordR",ts);
   CleanDrawLines(); DS(10,"CleanDrawLines",ts);
   RefreshUnits();   DS(11,"RefreshUnits",ts);
   CheckAlerts();    DS(12,"CheckAlerts",ts);
   DrawLevels();     DS(13,"DrawLevels",ts);
   UpdateLines();    DS(14,"UpdateLines",ts);
   if(cnt%30==0) { SaveState(); DS(15,"SaveState",ts); }
   if(g_gvDirty && cnt%5==0) { g_gvDirty=false; GlobalVariablesFlush(); }
   if(cnt%60==0 && g_master) { CleanGV(); DS(16,"CleanGV",ts); }
   if(cnt%60==30 && !g_vdrag) VcCheck();
   KeepOnTop(cnt);   DS(22,"KeepOnTop",ts);
   DrawAutoOff();
   TgFlush();        DS(23,"Telegram",ts);
   if(InpDiag) { uint ms=(uint)((GetMicrosecondCount()-t0)/1000); if(ms>g_dgTmax) g_dgTmax=ms; }
  }

void OnTradeTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,const MqlTradeResult &result)
  {
   if(trans.type==TRADE_TRANSACTION_DEAL_ADD)
     {
      g_cmT=0;                                  // a new deal: learn the commission again
      ManageParts();
      long en=HistoryDealSelect(trans.deal)?HistoryDealGetInteger(trans.deal,DEAL_ENTRY):-1;
      if(en==DEAL_ENTRY_OUT || en==DEAL_ENTRY_OUT_BY)
        {
         long r=HistoryDealGetInteger(trans.deal,DEAL_REASON);
         if(r==DEAL_REASON_SL || r==DEAL_REASON_SO) { Snd("stops.wav"); ShowMsg("Stop loss hit: "+HistoryDealGetString(trans.deal,DEAL_SYMBOL)); if(g_master) TgSend(Tx("Stop loss hit: ")+HistoryDealGetString(trans.deal,DEAL_SYMBOL)+"  "+DoubleToString(HistoryDealGetDouble(trans.deal,DEAL_PROFIT),2)+" "+Cur()); }
         else if(r==DEAL_REASON_TP) { Snd("ok.wav"); ShowMsg("Take profit hit: "+HistoryDealGetString(trans.deal,DEAL_SYMBOL)); if(g_master) TgSend(Tx("Take profit hit: ")+HistoryDealGetString(trans.deal,DEAL_SYMBOL)+"  +"+DoubleToString(HistoryDealGetDouble(trans.deal,DEAL_PROFIT),2)+" "+Cur()); }
         else if(r==DEAL_REASON_EXPERT && g_master) Snd("expert.wav");   // closed by an EA (buttons, hotkey, auto pilot, partial close...): one sound, from the main panel only
        }
     }
   if(trans.type==TRADE_TRANSACTION_REQUEST && g_asyncT>0 && GetTickCount()-g_asyncT<10000 && request.action==TRADE_ACTION_DEAL &&
      result.retcode!=0 && result.retcode!=TRADE_RETCODE_DONE && result.retcode!=TRADE_RETCODE_DONE_PARTIAL && result.retcode!=TRADE_RETCODE_PLACED)
      ShowMsg("Close failed #"+(string)request.position+": "+IntegerToString((int)result.retcode),true);
   if(trans.type==TRADE_TRANSACTION_DEAL_ADD && g_master) ManageOCO();
   if(trans.type==TRADE_TRANSACTION_ORDER_ADD || trans.type==TRADE_TRANSACTION_ORDER_UPDATE ||
      trans.type==TRADE_TRANSACTION_ORDER_DELETE || trans.type==TRADE_TRANSACTION_DEAL_ADD || trans.type==TRADE_TRANSACTION_POSITION)
      UpdateLines();
  }

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
  {
   if(InpDiag) Diag(id,lparam,dparam,sparam);
   // a change made on another panel is applied first, so saving this panel's settings cannot undo it
   bool pnl=(StringFind(sparam,"TA_")==0 && StringFind(sparam,"TA_X")!=0);
   if(id==CHARTEVENT_OBJECT_CLICK && StringFind(sparam,"TA_X")==0) g_vpress=sparam;     // pressed state is cleared on the next drawing pass
   if(id==CHARTEVENT_OBJECT_CLICK)   { int ei=pnl?Find(sparam):-1; g_rzEdit=(ei>=0 && g_rl[ei]==R_EDIT); g_rzEditT=GetTickCount(); }   // v2.6.4: no raise while typing
   if(id==CHARTEVENT_OBJECT_ENDEDIT) g_rzEdit=false;
   if(id==CHARTEVENT_OBJECT_CLICK && StringFind(sparam,"TA_")==0)         { g_pkCx=lparam; g_pkCy=(long)dparam; if(pnl) CfgSync(StringSubstr(sparam,3)); OnClickObj(sparam); if(pnl) CfgBump(); }
   else if(id==CHARTEVENT_OBJECT_ENDEDIT && StringFind(sparam,"TA_")==0)  { if(pnl) CfgSync(StringSubstr(sparam,3)); OnEditEnd(sparam);  if(pnl) CfgBump(); }
   else if(id==CHARTEVENT_CHART_CHANGE)
     {
      if(!g_lvOff) g_lvOrig=(bool)ChartGetInteger(0,CHART_DRAG_TRADE_LEVELS);   // the user may have changed the option (F8)
      ChartSize(); KeepPanelInChart(); UpdateLines();
     }
   else if(id==CHARTEVENT_KEYDOWN)                                         OnKey((int)lparam);
   else if(id==CHARTEVENT_MOUSE_MOVE)
     {
      int x=UN((int)lparam), y=UN((int)dparam); uint fl=(uint)StringToInteger(sparam);   // layout pixels
      bool down=((fl&1)!=0);
      bool was=g_mdown;
      g_mdown=down; g_mouseT=GetTickCount();
      bool inPanel=(x>=g_px && x<=g_px+PWc() && y>=g_py && y<=g_py+g_panelH);
      bool inDD=(g_dd!="" && x>=g_ddx && x<=g_ddx+g_ddw && y>=g_ddy && y<=g_ddy+g_ddh);
      // MetaTrader must not drag its own SL / TP lines under the dashboard, under the EA's chart boxes or during a drag of the EA
      LvGuard(inPanel || inDD || g_drag || g_vdrag || g_dw || OverArea(x,y) || Tg("t_dentry"));
      if(down && !was && g_dd!="" && !inDD && !inPanel) CloseDD();
      if(g_dw)
        {
         datetime t1; double p1=0; int sw=0;
         if(ChartXYToTimePrice(0,SC(x),SC(y),sw,t1,p1)) { if(down) DWLine(t1,p1); else DWEnd(t1,p1); }
         else if(!down) { g_dw=false; g_dwOn=false; g_dwlOn=false; ObjectDelete(0,"TA_DW"); ObjectDelete(0,"TA_DWL"); }
        }
      else if(down && !was && Tg("t_dentry") && !inPanel && !inDD && !OverArea(x,y))   // v2.6.4: on the EA's chart boxes the drag moves the box
        {
         datetime t0; double p0=0; int sw=0;
         if(ChartXYToTimePrice(0,SC(x),SC(y),sw,t0,p0)) { g_dw=true; g_dwT0=t0; g_dwP0=p0; g_dwY0=y; ChartSetInteger(0,CHART_MOUSE_SCROLL,false); }
        }
      else if(g_vdrag)
        { if(down) VDragMove(x,y); else VDragEnd(); }
      else if(down && !g_drag)
        {
         if(!was && ((!g_cmp && x>=g_px && x<=g_px+PW-94 && y>=g_py && y<=g_py+HDR) ||
                     (g_cmp && x>=g_px && x<=g_px+PWc() && ((x<=g_px+26 && y>=g_py && y<=g_py+CHB) || (!g_min && y>g_py+CHB && y<=g_py+CH))))) { g_drag=true; g_dx=x-g_px; g_dy=y-g_py; ChartSetInteger(0,CHART_MOUSE_SCROLL,false); }
         else if(!was && !inPanel && !inDD) VDragStart(x,y);
        }
      else if(down && g_drag) { MovePanel(x-g_dx,y-g_dy); UpdateLines(); }
      else if(!down && g_drag) { g_drag=false; ChartSetInteger(0,CHART_MOUSE_SCROLL,true); SaveState(); UpdateLines(); }
     }
  }
//+------------------------------------------------------------------+
