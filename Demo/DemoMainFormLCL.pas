unit DemoMainFormLCL;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Dialogs,
  ModalExecution4D.Core, ModalExecution4D.LCL;

type
  { This form is designed in DemoMainFormLCL.lfm.
    Open the .lfm in Lazarus Form Designer to edit its controls visually. }
  TDemoMainFormLCL = class(TForm)
    RunButton: TButton;
    procedure RunButtonClick(Sender: TObject);
  private
    procedure DoWork(AContext: TObject);
  end;

var
  LazarusMainFormInstance: TDemoMainFormLCL;

implementation

{$R *.lfm}

procedure TDemoMainFormLCL.RunButtonClick(Sender: TObject);
var
  Options: TModalExecutionOptions;
begin
  Options := TModalExecutionOptions.Default;
  Options.Mode := emBackground;
  Options.AllowCancel := True;
  Options.ShowProgress := True;
  Options.InitialMessage := 'Preparing the demonstration...';
  try
    TModalExecution.Execute(Self, @DoWork, Options);
  except
    on E: EModalExecutionCancelled do
      ShowMessage('The operation was cancelled.');
  end;
end;

procedure TDemoMainFormLCL.DoWork(AContext: TObject);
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
