unit DemoMainForm;

{
  ModalExecution4D Delphi VCL demonstration
  Author: Shaahin Ashayeri
  License: MIT
}

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Forms, Vcl.Controls,
  Vcl.StdCtrls, Vcl.Dialogs, ModalExecution4D.Core, ModalExecution4D.VCL,
  Vcl.XPMan;

type
  TDemoMainForm = class(TForm)
    RunButton: TButton;
    RunAnonymousButton: TButton;
    procedure RunButtonClick(Sender: TObject);
    procedure RunAnonymousButtonClick(Sender: TObject);
  private
    procedure DoWork(AContext: TObject);
  end;

var
  MainFormInstance: TDemoMainForm;

implementation

{$R *.dfm}

procedure TDemoMainForm.RunButtonClick(Sender: TObject);
var
  Options: TModalExecutionOptions;
begin
  Options := TModalExecutionOptions.Default;
  Options.Mode := emBackground;
  Options.AllowCancel := True;
  Options.ShowProgress := True;
  Options.InitialMessage := 'Preparing the demonstration...';
  try
    TModalExecution.Execute(Self, DoWork, Options);
  except
    on E: EModalExecutionCancelled do ShowMessage('The operation was cancelled.');
  end;
end;

procedure TDemoMainForm.RunAnonymousButtonClick(Sender: TObject);
var
  Options: TModalExecutionOptions;
  TotalItems: Integer;
begin
  TotalItems := 80;
  Options := TModalExecutionOptions.Default;
  Options.Mode := emBackground;
  Options.AllowCancel := True;
  Options.ShowProgress := True;
  Options.InitialMessage := 'Starting anonymous-method operation...';

  // The anonymous method captures TotalItems from this local scope.
  TModalExecution.Execute(Self,
    procedure(AContext: TObject)
    var
      Context: TModalExecutionContext;
      I: Integer;
    begin
      Context := TModalExecutionContext(AContext);
      for I := 1 to TotalItems do
      begin
        Context.CheckCancelled;
        Context.SetMessage(Format('Anonymous method: item %d of %d...',
          [I, TotalItems]));
        Context.SetProgress((I * 100) div TotalItems);
        Sleep(25);
      end;
      Context.SetMessage('Anonymous-method operation completed.');
    end, Options);
end;

procedure TDemoMainForm.DoWork(AContext: TObject);
var
  Context: TModalExecutionContext;
  I: Integer;
begin
  Context := TModalExecutionContext(AContext);
  for I := 1 to 100 do
  begin
    Context.CheckCancelled;
    Context.SetMessage(Format('Processing item %d of 100...', [I]));
    Context.SetProgress(I);
    Sleep(30);
  end;
  Context.SetMessage('Operation completed.');
end;

end.
