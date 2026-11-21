(* Delphi Dialog
   Eingabefenster für Bildgröße mit UpDown-Tasten und dyn. Inkrement
   =================================================================
   
   © Dr. J. Rathlev, D-24222 Schwentinental (kontakt(a)rathlev-home.de)

   The contents of this file may be used under the terms of the
   Mozilla Public License ("MPL") or
   GNU Lesser General Public License Version 2 or later (the "LGPL")

   Software distributed under this License is distributed on an "AS IS" basis,
   WITHOUT WARRANTY OF ANY KIND, either express or implied. See the License for
   the specific language governing rights and limitations under the License.
      
   Vers. 1 - July 2026
   last modified: July 2026
   *)

unit ImgSizeDlg;

interface

uses Winapi.Windows, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Forms,
  Vcl.Controls, Vcl.StdCtrls, Vcl.Buttons, Vcl.ExtCtrls, Vcl.Dialogs,
  WinUtils, NumberEd, Vcl.ComCtrls, ListSelectDlg;

resourcestring
  rsWidth = 'Width';
  rsHeight = 'Height';
  rsSize = 'Size';

type
  TIncrMode = (imFixed,imDecAuto,imBinAuto);

  TfrmImageSize = class(TForm)
    OKBtn: TBitBtn;
    CancelBtn: TBitBtn;
    laDesc1: TLabel;
    laDesc2: TLabel;
    reNum1: TRangeEdit;
    udNum1: TNumUpDown;
    reNum2: TRangeEdit;
    udNum2: TNumUpDown;
    paCenter: TPanel;
    pcRatio: TPageControl;
    tsVar: TTabSheet;
    tsFixed: TTabSheet;
    rgSelect: TRadioGroup;
    sbScale2: TSpeedButton;
    bbReset: TBitBtn;
    sbHist1: TSpeedButton;
    sbHist2: TSpeedButton;
    sbScale1: TSpeedButton;
    procedure NumFeld2Change(Sender: TObject);
    procedure NumFeld1Change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure rgSelectClick(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure sbScale2Click(Sender: TObject);
    procedure sbScale1Click(Sender: TObject);
    procedure bbResetClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure sbHist2Click(Sender: TObject);
    procedure sbHist1Click(Sender: TObject);
  private
    { Private declarations }
    FWidth,FHeight : integer;
    FIniName : string;
    FIncMode1,FIncMode2 : TIncrMode;
    ScaleList1,ScaleList2,SizeList : TListSelectDialog;
    FixedSizeList,VarSizeList : TStringList;
    procedure GetScaleFactor1(n : integer);
    procedure GetScaleFactor2(n : integer);
    procedure GetFixedSize(n : integer);
    procedure GetVarSize(n : integer);
{$IFDEF HDPI}   // scale glyphs and images for High DPI
    procedure AfterConstruction; override;
{$EndIf}
  public
    { Public declarations }
    procedure LoadFromIni (const AIniName : string);
    function Execute(const APos : TPoint;
                     const Titel   : string;
                     FixedRatio    : boolean;
                     MinSz,MaxSz,Incr    : integer;
                     IncMode             : TIncrMode;
                     DefWidth,DefHeight  : integer;
                     var AWidth,AHeight : integer) : boolean;
  end;

function SizeDialog (const APos : TPoint;
                     const Titel         : string;
                     FixedRatío          : boolean;
                     MinSz,MaxSz,Incr    : integer;
                     IncMode             : TIncrMode;
                     DefWidth,DefHeight  : integer;
                     var AWidth,AHeight  : integer) : boolean;

var
  frmImageSize: TfrmImageSize;

implementation

{$R *.DFM}

uses System.IniFiles, GnuGetText, StringUtils, ListUtils;

type
  TScaleFactor = record
    Caption : string;
    Scale   : cardinal;
    end;

const
  ScaleCount = 9;
  ScaleFactors : array [0..ScaleCount-1] of TScaleFactor = (
    (Caption : '10%'; Scale : 10),(Caption : '20%'; Scale : 20),(Caption : '25%'; Scale : 25),
    (Caption : '50%'; Scale : 50),(Caption : '150%'; Scale : 150),(Caption : '200%'; Scale : 200),
    (Caption : '250%'; Scale : 250),(Caption : '400%'; Scale : 400),(Caption : '500%'; Scale : 500));

procedure TfrmImageSize.FormCreate(Sender: TObject);
var
  i : integer;
begin
  TranslateComponent (self);
  ScaleList1:=TListSelectDialog.Create(self);
  with ScaleList1 do begin
    Clear; Sorted:=false;
    for i:=0 to ScaleCount-1 do with ScaleFactors[i] do AddItem(Caption,Scale);
    OnSelect:=GetScaleFactor1;
    end;
  ScaleList2:=TListSelectDialog.Create(self);
  with ScaleList2 do begin
    Clear; Sorted:=false;
    for i:=0 to ScaleCount-1 do with ScaleFactors[i] do AddItem(Caption,Scale);
    OnSelect:=GetScaleFactor2;
    end;
  SizeList:=TListSelectDialog.Create(self);
  FixedSizeList:=TStringList.Create;
  VarSizeList:=TStringList.Create;
  FIniName:='';
  end;

const
  sFixedSekt = 'FixedSizes';
  sVarSekt = 'VarSizes';
  iniHistory = 'History';
  FMaxLen = 15;

procedure TfrmImageSize.LoadFromIni(const AIniName : string);
var
  i,nx,ny : integer;
  IniFile : TMemIniFile;
  s,t     : string;
begin
  FIniName:=AIniName;
  if FileExists(FIniName) then begin
    FixedSizeList.Clear; VarSizeList.Clear;
    IniFile:=TMemIniFile.Create(FIniName);
    for i:=0 to FMaxLen-1 do begin
      s:=IniFile.ReadString(sFixedSekt,iniHistory+IntToStr(i),'');
      if TryStrToInt(s,nx) then FixedSizeList.AddObject(s,pointer(nx));
      end;
    for i:=0 to FMaxLen-1 do begin
      s:=IniFile.ReadString(sVarSekt,iniHistory+IntToStr(i),'');
      if not s.IsEmpty then begin
        t:=ReadNxtStr(s,Comma);
        if TryStrToInt(t,nx) and TryStrToInt(s,ny) then
          VarSizeList.AddObject(t+'x'+s,pointer($4000*nx+ny));
        end;
      end;
    IniFile.Free;
    end;
  end;

procedure TfrmImageSize.FormClose(Sender: TObject; var Action: TCloseAction);
var
  i,n     : integer;
  IniFile : TMemIniFile;
begin
  if (length(FIniName)>0) then begin
    IniFile:=TMemIniFile.Create(FIniName);
    try
      IniFile.EraseSection(sFixedSekt);
      with FixedSizeList do for i:=0 to Count-1 do if i<FMaxLen then
          IniFile.WriteString(sFixedSekt,iniHistory+IntToStr(i),IntToStr(integer(Objects[i])));
      IniFile.EraseSection(sVarSekt);
      with VarSizeList do for i:=0 to Count-1 do if i<FMaxLen then begin
        n:=integer(Objects[i]);
        IniFile.WriteString(sVarSekt,iniHistory+IntToStr(i),IntToStr(n div $4000)+Comma+IntToStr(n mod $4000));
        end;
      IniFile.UpdateFile;
    finally
      IniFile.Free;
      end;
    end;
  end;

procedure TfrmImageSize.FormDestroy(Sender: TObject);
begin
  ScaleList1.Free; ScaleList2.Free; SizeList.Free;
  FixedSizeList.Free; VarSizeList.Free;
  end;

procedure TfrmImageSize.GetScaleFactor1(n : integer);
begin
  with reNum1 do Value:=MulDiv(Value,n,100);
  end;

procedure TfrmImageSize.GetScaleFactor2(n : integer);
begin
  with reNum2 do Value:=MulDiv(Value,n,100);
  end;

{$IFDEF HDPI}   // scale glyphs and images for High DPI
procedure TfrmImageSize.AfterConstruction;
begin
  inherited;
  if Application.Tag=0 then
    ScaleButtonGlyphs(self,PixelsPerInchOnDesign,Monitor.PixelsPerInch);
  end;
{$EndIf}

procedure TfrmImageSize.NumFeld1Change(Sender: TObject);
begin
  case FincMode1 of
  imDecAuto : begin
      if reNum1.Value<10 then udNum1.Increment:=1
      else if reNum1.Value<100 then udNum1.Increment:=5
      else if reNum1.Value<1000 then udNum1.Increment:=50
      else if reNum1.Value<10000 then udNum1.Increment:=500
      else udNum1.Increment:=5000;
      end;
  imBinAuto: begin
      if reNum1.Value<8 then udNum1.Increment:=1
      else if reNum1.Value<64 then udNum1.Increment:=8
      else if reNum1.Value<512 then udNum1.Increment:=64
      else if reNum1.Value<4096 then udNum1.Increment:=512
      else udNum1.Increment:=4096;
      end;
    end;
  end;

procedure TfrmImageSize.NumFeld2Change(Sender: TObject);
begin
  case FincMode2 of
  imDecAuto : begin
      if reNum2.Value<10 then udNum2.Increment:=1
      else if reNum2.Value<100 then udNum2.Increment:=5
      else if reNum2.Value<1000 then udNum2.Increment:=50
      else if reNum2.Value<10000 then udNum2.Increment:=500
      else udNum2.Increment:=5000;
      end;
  imBinAuto: begin
      if reNum2.Value<8 then udNum2.Increment:=1
      else if reNum2.Value<64 then udNum2.Increment:=8
      else if reNum2.Value<512 then udNum2.Increment:=64
      else if reNum2.Value<4096 then udNum2.Increment:=512
      else udNum2.Increment:=4096;
      end;
    end;
  end;

procedure TfrmImageSize.rgSelectClick(Sender: TObject);
var
  n : integer;
begin
  if rgSelect.ItemIndex=1 then laDesc2.Caption:=rsHeight
  else laDesc2.Caption:=rsWidth;
  n:=reNum1.Value;
  reNum1.Value:=reNum2.Value;
  reNum2.Value:=n;
  end;

procedure TfrmImageSize.sbScale1Click(Sender: TObject);
begin
  ScaleList1.ShowList(BottomLeftPos(sbScale1,0,2));
  end;

procedure TfrmImageSize.sbScale2Click(Sender: TObject);
begin
  ScaleList2.ShowList(BottomLeftPos(sbScale2,0,2));
  end;

procedure TfrmImageSize.GetFixedSize(n : integer);
begin
  reNum2.Value:=integer(FixedSizeList.Objects[n]);
  end;

procedure TfrmImageSize.GetVarSize(n : integer);
var
  j : integer;
begin
  reNum1.Value:=integer(VarSizeList.Objects[n]) div $4000;
  reNum2.Value:=integer(VarSizeList.Objects[n]) mod $4000;
  end;

procedure TfrmImageSize.sbHist1Click(Sender: TObject);
var
  sp : string;
begin
  with SizeList do begin
    Clear; Sorted:=false;
    AddList(VarSizeList,rsSize+': ');
    OnSelect:=GetVarSize;
    ShowList(BottomLeftPos(sbHist1,0,2));
    end;
  end;

procedure TfrmImageSize.sbHist2Click(Sender: TObject);
var
  sp : string;
begin
  with SizeList do begin
    Clear; Sorted:=false;
    if pcRatio.ActivePage=tsFixed then begin
      if rgSelect.ItemIndex=1 then sp:=rsHeight else sp:=rsWidth;
      AddList(FixedSizeList,sp+': ');
      OnSelect:=GetFixedSize;
      end
    else begin
      AddList(VarSizeList,rsSize+': ');
      OnSelect:=GetVarSize;
      end;
    ShowList(BottomLeftPos(sbHist2,0,2));
    end;
  end;

procedure TfrmImageSize.bbResetClick(Sender: TObject);
begin
  if pcRatio.ActivePage=tsFixed then begin
    rgSelect.ItemIndex:=0;
    reNum1.Value:=FHeight;
    reNum2.Value:=FWidth;
    end
  else begin
    reNum1.Value:=FWidth;
    reNum2.Value:=FHeight;
    end;
  end;

{ ------------------------------------------------------------------- }
function TfrmImageSize.Execute(const APos : TPoint;
                              const Titel   : string;
                              FixedRatio    : boolean;
                              MinSz,MaxSz,Incr    : integer;
                              IncMode             : TIncrMode;
                              DefWidth,DefHeight  : integer;
                              var AWidth,AHeight  : integer) : boolean;

var
  r : double;

  procedure AddValues(History : TStrings; nx,ny : integer);
  var
    n : integer;
    hs : string;
  begin
    with History do begin
      if ny>0 then hs:=IntToStr(nx)+'x'+IntToStr(ny)
      else hs:=IntToStr(nx);
      n:=IndexOf(hs);
      if n<0 then begin
        if Count>=FMaxLen then Delete (Count-1);
        Insert (0,hs);
        if ny>0 then Objects[0]:=pointer($4000*nx+ny)
        else Objects[0]:=pointer(nx);
        end
      else begin
        if n>0 then Move(n,0);
        Strings[0]:=hs;  // update string anyway, e.g. if case was changed
        end;
      end;
    end;

begin
  AdjustFormPosition(Screen,self,APos);
  Caption:=Titel;
  with reNum1 do begin
    MinValue:=MinSz; MaxValue:=MaxSz;
    end;
  udNum1.Increment:=Incr;
  with reNum2 do begin
    MinValue:=MinSz; MaxValue:=MaxSz;
    end;
  if FixedRatio then begin
    pcRatio.ActivePage:=tsFixed;
    r:=AWidth/AHeight;
    if rgSelect.ItemIndex=1 then laDesc2.Caption:=rsHeight
    else laDesc2.Caption:=rsWidth;
    reNum1.Value:=AHeight;
    reNum2.Value:=AWidth;
    ActiveControl:=reNum2;
    end
  else begin
    pcRatio.ActivePage:=tsVar;
    laDesc1.Caption:=rsWidth;
    reNum1.Value:=AWidth;
    laDesc2.Caption:=rsHeight;
    reNum2.Value:=AHeight;
    ActiveControl:=reNum1;
    end;
  udNum2.Increment:=Incr;
  if (DefWidth>0) and (DefHeight>0) then begin
    FWidth:=DefWidth; FHeight:=DefHeight;
    bbReset.Visible:=true;
    end
  else bbReset.Visible:=false;
  FIncMode1:=IncMode; FIncMode2:=IncMode;
  Result:=ShowModal=mrOK;
  if Result then begin
    if FixedRatio then  begin
      if rgSelect.ItemIndex=1 then begin
        AHeight:=reNum2.Value;
        AWidth:=round(AHeight*r);
        end
      else begin
        AWidth:=reNum2.Value;
        AHeight:=round(AWidth/r);
        end;
      AddValues(FixedSizeList,reNum2.Value,0);
      end
    else begin
      AWidth:=reNum1.Value;
      AHeight:=reNum2.Value;
      AddValues(VarSizeList, AWidth,AHeight);
      end;
    end;
  end;

{ ------------------------------------------------------------------- }
// Enter image size
function SizeDialog (const APos : TPoint;
                     const Titel         : string;
                     FixedRatío          : boolean;
                     MinSz,MaxSz,Incr    : integer;
                     IncMode             : TIncrMode;
                     DefWidth,DefHeight  : integer;
                     var AWidth,AHeight  : integer) : boolean;
begin
  if not assigned(frmImageSize) then frmImageSize:=TfrmImageSize.Create(Application);
  Result:=frmImageSize.Execute (APos,Titel,FixedRatío,MinSz,MaxSz,Incr,IncMode,DefWidth,DefHeight,AWidth,AHeight);
  FreeAndNil(frmImageSize);
  end;

end.
