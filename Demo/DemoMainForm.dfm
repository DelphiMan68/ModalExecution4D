object DemoMainForm: TDemoMainForm
  Left = 0
  Top = 0
  Caption = 'ModalExecution4D - Delphi Demo'
  ClientHeight = 220
  ClientWidth = 500
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object RunButton: TButton
    Left = 24
    Top = 24
    Width = 180
    Height = 36
    Caption = 'Run background operation'
    TabOrder = 0
    OnClick = RunButtonClick
  end
  object RunAnonymousButton: TButton
    Left = 224
    Top = 24
    Width = 250
    Height = 36
    Caption = 'Run anonymous-method operation'
    TabOrder = 1
    OnClick = RunAnonymousButtonClick
  end
end
