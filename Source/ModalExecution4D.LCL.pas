unit ModalExecution4D.LCL;

{
  ModalExecution4D - Lazarus LCL adapter
  Author: Shaahin Ashayeri
  GitHub: https://github.com/DelphiMan68/ModalExecution4D
  License: MIT
}

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ComCtrls, ExtCtrls,
  ModalExecution4D.Core;

type
  TModalWaitForm = class(TForm)
  private
    FMessageLabel: TLabel;
    FProgressBar: TProgressBar;
    FCancelButton: TButton;
    FContext: TModalExecutionContext;
    procedure CancelClick(Sender: TObject);
    procedure ContextUpdate(Sender: TObject);
    procedure UpdateView;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AttachContext(AContext: TModalExecutionContext;
      AAllowCancel, AShowProgress: Boolean);
    property Context: TModalExecutionContext read FContext;
  end;

  TModalWaitFormClass = class of TModalWaitForm;

  TModalExecution = class
  public
    class procedure Execute(AOwner: TComponent; AWork: TModalWorkProc); overload;
    class procedure Execute(AOwner: TComponent; AWork: TModalWorkProc;
      const AOptions: TModalExecutionOptions;
      AWaitFormClass: TModalWaitFormClass = nil); overload;
  end;

implementation

type
  TExecutionRunner = class
  public
    Work: TModalWorkProc;
    Context: TModalExecutionContext;
    ErrorClass: ExceptClass;
    ErrorMessage: string;
    WaitForm: TModalWaitForm;
    procedure RunSynchronous(Sender: TObject);
    procedure FinishBackground;
  end;

  TExecutionWorker = class(TThread)
  private
    FRunner: TExecutionRunner;
  protected
    procedure Execute; override;
  public
    constructor Create(ARunner: TExecutionRunner);
  end;

constructor TModalWaitForm.Create(AOwner: TComponent);
var
  P: TPanel;
begin
  inherited CreateNew(AOwner, 1);
  BorderStyle := bsDialog;
  BorderIcons := [];
  Position := poMainFormCenter;
  Caption := 'Please wait';
  Width := 430;
  Height := 175;
  P := TPanel.Create(Self);
  P.Parent := Self;
  P.Align := alClient;
  P.BevelOuter := bvNone;
  P.Caption := '';
  FMessageLabel := TLabel.Create(Self);
  FMessageLabel.Parent := P;
  FMessageLabel.SetBounds(18, 18, 390, 24);
  FMessageLabel.Caption := 'Please wait...';
  FProgressBar := TProgressBar.Create(Self);
  FProgressBar.Parent := P;
  FProgressBar.SetBounds(18, 55, 390, 20);
  FProgressBar.Min := 0;
  FProgressBar.Max := 100;
  FCancelButton := TButton.Create(Self);
  FCancelButton.Parent := P;
  FCancelButton.SetBounds(318, 100, 90, 30);
  FCancelButton.Caption := 'Cancel';
  FCancelButton.OnClick := @CancelClick;
  FCancelButton.Visible := False;
end;

procedure TModalWaitForm.AttachContext(AContext: TModalExecutionContext;
  AAllowCancel, AShowProgress: Boolean);
begin
  FContext := AContext;
  FCancelButton.Visible := AAllowCancel;
  FProgressBar.Visible := AShowProgress;
  FContext.OnUpdate := @ContextUpdate;
  UpdateView;
end;

procedure TModalWaitForm.ContextUpdate(Sender: TObject);
begin
  if GetCurrentThreadID = MainThreadID then
  begin
    UpdateView;
    Application.ProcessMessages;
  end
  else
    TThread.Synchronize(nil, @UpdateView);
end;

procedure TModalWaitForm.UpdateView;
begin
  if not Assigned(FContext) then Exit;
  FMessageLabel.Caption := FContext.MessageText;
  if FContext.ProgressStyle = epsMarquee then
    FProgressBar.Style := pbstMarquee
  else
  begin
    FProgressBar.Style := pbstNormal;
    FProgressBar.Position := FContext.Progress;
  end;
end;

procedure TModalWaitForm.CancelClick(Sender: TObject);
begin
  if Assigned(FContext) then
  begin
    FContext.Cancel;
    FCancelButton.Enabled := False;
    FMessageLabel.Caption := 'Cancelling...';
  end;
end;

procedure TExecutionRunner.RunSynchronous(Sender: TObject);
begin
  try
    Work(Context);
  except
    on E: Exception do
    begin
      ErrorClass := ExceptClass(E.ClassType);
      ErrorMessage := E.Message;
    end;
  end;
  WaitForm.ModalResult := mrOk;
end;

procedure TExecutionRunner.FinishBackground;
begin
  if Assigned(WaitForm) and not (csDestroying in WaitForm.ComponentState) then
    WaitForm.ModalResult := mrOk;
end;

constructor TExecutionWorker.Create(ARunner: TExecutionRunner);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FRunner := ARunner;
end;

procedure TExecutionWorker.Execute;
begin
  try
    try
      FRunner.Work(FRunner.Context);
    except
      on E: Exception do
      begin
        FRunner.ErrorClass := ExceptClass(E.ClassType);
        FRunner.ErrorMessage := E.Message;
      end;
    end;
  finally
    TThread.Synchronize(nil, @FRunner.FinishBackground);
  end;
end;

class procedure TModalExecution.Execute(AOwner: TComponent; AWork: TModalWorkProc);
begin
  Execute(AOwner, AWork, TModalExecutionOptions.Default, nil);
end;

class procedure TModalExecution.Execute(AOwner: TComponent; AWork: TModalWorkProc;
  const AOptions: TModalExecutionOptions; AWaitFormClass: TModalWaitFormClass);
var
  Ctx: TModalExecutionContext;
  WaitForm: TModalWaitForm;
  Runner: TExecutionRunner;
  Worker: TExecutionWorker;
  StartTick: QWord;
begin
  if not Assigned(AWork) then raise Exception.Create('AWork must be assigned.');
  if AWaitFormClass = nil then AWaitFormClass := TModalWaitForm;
  Ctx := TModalExecutionContext.Create;
  Runner := TExecutionRunner.Create;
  WaitForm := nil;
  Worker := nil;
  try
    Ctx.SetMessage(AOptions.InitialMessage);
    WaitForm := AWaitFormClass.Create(AOwner);
    WaitForm.AttachContext(Ctx, AOptions.AllowCancel, AOptions.ShowProgress);
    Runner.Work := AWork;
    Runner.Context := Ctx;
    Runner.WaitForm := WaitForm;
    StartTick := GetTickCount64;
    if AOptions.Mode = emBackground then
    begin
      Worker := TExecutionWorker.Create(Runner);
      Worker.Start;
      WaitForm.ShowModal;
      Worker.WaitFor;
      if Assigned(Runner.ErrorClass) then
        raise Runner.ErrorClass.Create(Runner.ErrorMessage);
    end
    else
    begin
      WaitForm.OnShow := @Runner.RunSynchronous;
      WaitForm.ShowModal;
      if Assigned(Runner.ErrorClass) then
        raise Runner.ErrorClass.Create(Runner.ErrorMessage);
    end;
    while GetTickCount64 - StartTick < AOptions.MinDisplayTime do
    begin
      Application.ProcessMessages;
      Sleep(1);
    end;
  finally
    if Assigned(Worker) then
    begin
      Worker.WaitFor;
      Worker.Free;
    end;
    if Assigned(WaitForm) then WaitForm.Free;
    Runner.Free;
    Ctx.Free;
  end;
end;

end.
