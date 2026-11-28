program LazarusDemo;

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, DemoMainFormLCL;

begin
  Application.Initialize;
  Application.CreateForm(TDemoMainFormLCL, LazarusMainFormInstance);
  Application.Run;
end.
