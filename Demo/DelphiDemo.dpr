program ModalExecution4DDelphiDemo;

uses
  Vcl.Forms,
  DemoMainForm in 'DemoMainForm.pas' {MainFormInstance: TDemoMainForm},
  ModalExecution4D.Core in '..\Source\ModalExecution4D.Core.pas',
  ModalExecution4D.VCL in '..\Source\ModalExecution4D.VCL.pas';

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TDemoMainForm, MainFormInstance);
  Application.Run;
end.
