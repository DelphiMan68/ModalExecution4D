unit ModalExecution4D.Core;

{$IFDEF FPC}
{$mode objfpc}{$H+}
{$modeswitch advancedrecords}
{$ENDIF}

{
  ModalExecution4D - shared execution state
  Author: Shaahin Ashayeri
  GitHub: https://github.com/DelphiMan68/ModalExecution4D
  License: MIT
}

interface

uses
  SysUtils, Classes, SyncObjs;

type
  TModalExecutionMode = (emSynchronous, emBackground);
  TModalExecutionProgressStyle = (epsMarquee, epsNormal);
  EModalExecutionCancelled = class(Exception);
  TModalWorkProc = procedure(AContext: TObject) of object;

  TModalExecutionOptions = record
    Mode: TModalExecutionMode;
    AllowCancel: Boolean;
    ShowProgress: Boolean;
    InitialMessage: string;
    MinDisplayTime: Cardinal;
    class function Default: TModalExecutionOptions; static;
  end;

  TModalExecutionContext = class
  private
    FLock: TCriticalSection;
    FMessageText: string;
    FProgress: Integer;
    FProgressStyle: TModalExecutionProgressStyle;
    FCancelled: Boolean;
    FOnUpdate: TNotifyEvent;
    function GetMessageText: string;
    function GetProgress: Integer;
    function GetProgressStyle: TModalExecutionProgressStyle;
    procedure NotifyUpdate;
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetMessage(const AValue: string);
    procedure SetProgress(const AValue: Integer);
    procedure SetProgressStyle(const AValue: TModalExecutionProgressStyle);
    procedure Refresh;
    procedure Cancel;
    procedure CheckCancelled;
    function IsCancelled: Boolean;
    property MessageText: string read GetMessageText;
    property Progress: Integer read GetProgress;
    property ProgressStyle: TModalExecutionProgressStyle read GetProgressStyle;
    property OnUpdate: TNotifyEvent read FOnUpdate write FOnUpdate;
  end;

implementation

class function TModalExecutionOptions.Default: TModalExecutionOptions;
begin
  Result.Mode := emBackground;
  Result.AllowCancel := False;
  Result.ShowProgress := True;
  Result.InitialMessage := 'Please wait...';
  Result.MinDisplayTime := 250;
end;

constructor TModalExecutionContext.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
  FProgress := 0;
  FProgressStyle := epsMarquee;
end;

destructor TModalExecutionContext.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

function TModalExecutionContext.GetMessageText: string;
begin
  FLock.Acquire;
  try Result := FMessageText; finally FLock.Release; end;
end;

function TModalExecutionContext.GetProgress: Integer;
begin
  FLock.Acquire;
  try Result := FProgress; finally FLock.Release; end;
end;

function TModalExecutionContext.GetProgressStyle: TModalExecutionProgressStyle;
begin
  FLock.Acquire;
  try Result := FProgressStyle; finally FLock.Release; end;
end;

procedure TModalExecutionContext.NotifyUpdate;
var
  LHandler: TNotifyEvent;
begin
  LHandler := FOnUpdate;
  if Assigned(LHandler) then LHandler(Self);
end;

procedure TModalExecutionContext.SetMessage(const AValue: string);
begin
  FLock.Acquire;
  try FMessageText := AValue; finally FLock.Release; end;
  NotifyUpdate;
end;

procedure TModalExecutionContext.SetProgress(const AValue: Integer);
var V: Integer;
begin
  V := AValue;
  if V < 0 then V := 0 else if V > 100 then V := 100;
  FLock.Acquire;
  try
    FProgress := V;
    FProgressStyle := epsNormal;
  finally FLock.Release; end;
  NotifyUpdate;
end;

procedure TModalExecutionContext.SetProgressStyle(const AValue: TModalExecutionProgressStyle);
begin
  FLock.Acquire;
  try FProgressStyle := AValue; finally FLock.Release; end;
  NotifyUpdate;
end;

procedure TModalExecutionContext.Refresh;
begin
  NotifyUpdate;
end;

procedure TModalExecutionContext.Cancel;
begin
  FLock.Acquire;
  try FCancelled := True; finally FLock.Release; end;
end;

function TModalExecutionContext.IsCancelled: Boolean;
begin
  FLock.Acquire;
  try Result := FCancelled; finally FLock.Release; end;
end;

procedure TModalExecutionContext.CheckCancelled;
begin
  if IsCancelled then
    raise EModalExecutionCancelled.Create('The operation was cancelled.');
end;

end.
