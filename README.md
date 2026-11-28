<div align="center">
  <img src="Assets/banner.png" alt="ModalExecution4D — **ModalExecution4D** is a small Object Pascal library for running long operations while displaying a modal progress dialog in Delphi VCL and Free Pascal / Lazarus LCL applications." width="100%" />
</div>

# ModalExecution4D

**ModalExecution4D** is a small Object Pascal library for running long operations while displaying a modal progress dialog in Delphi VCL and Free Pascal / Lazarus LCL applications.

It provides a consistent API for:

- Running work on a dedicated background thread (`emBackground`, the default).
- Running work synchronously on the UI thread (`emSynchronous`) when an operation must use UI-thread-owned components.
- Showing a message and determinate or indeterminate progress.
- Cooperative cancellation through a Cancel button and `CheckCancelled`.
- Returning worker exceptions to the caller after the dialog closes.
- Keeping all VCL/LCL control updates on the main thread.
- Using a custom wait-form descendant.
## Source layout

```text
ModalExecution4D/
├── Source/
│   ├── ModalExecution4D.Core.pas  # Shared options, context, progress and cancellation
│   ├── ModalExecution4D.VCL.pas   # Delphi VCL adapter
│   └── ModalExecution4D.LCL.pas   # Lazarus LCL adapter
├── Demo/
│   ├── Demo.dpr
│   ├── DemoMainForm.pas
│   ├── DemoMainForm.dfm
│   └── LazarusDemo.lpr
└── Docs/
```

The VCL and LCL adapters deliberately expose the same API. Add `ModalExecution4D.Core` and the appropriate UI adapter to your project.

## Delphi VCL

```delphi
uses
  ModalExecution4D.Core,
  ModalExecution4D.VCL;

procedure TMainForm.DoWork(AContext: TObject);
var
  Context: TModalExecutionContext;
  I: Integer;
begin
  Context := TModalExecutionContext(AContext);
  for I := 1 to 100 do
  begin
    Context.CheckCancelled;
    Context.SetMessage(Format('Importing record %d of 100...', [I]));
    Context.SetProgress(I);
    // Perform one unit of background work here.
    Sleep(20);
  end;
end;

procedure TMainForm.StartButtonClick(Sender: TObject);
var
  Options: TModalExecutionOptions;
begin
  Options := TModalExecutionOptions.Default;
  Options.Mode := emBackground;
  Options.AllowCancel := True;
  Options.ShowProgress := True;
  Options.InitialMessage := 'Starting import...';
  TModalExecution.Execute(Self, DoWork, Options);
end;
```

### Delphi anonymous methods

The Delphi VCL adapter also accepts an anonymous method (`reference to procedure`). This lets the callback capture local variables without declaring a separate form method. This overload is Delphi-only; the shared method-pointer callback remains available in both Delphi and Free Pascal.

```delphi
var
  Options: TModalExecutionOptions;
  BatchSize: Integer;
begin
  BatchSize := 50;
  Options := TModalExecutionOptions.Default;
  Options.AllowCancel := True;

  TModalExecution.Execute(Self,
    procedure(AContext: TObject)
    var
      Context: TModalExecutionContext;
      I: Integer;
    begin
      Context := TModalExecutionContext(AContext);
      for I := 1 to BatchSize do
      begin
        Context.CheckCancelled;
        Context.SetMessage(Format('Processing %d of %d...', [I, BatchSize]));
        Context.SetProgress((I * 100) div BatchSize);
        Sleep(20);
      end;
    end, Options);
end;
```

The Delphi demo includes a separate button that runs this anonymous-method example.

## Free Pascal / Lazarus LCL

The LCL adapter uses the same context and options. FPC callers pass a method pointer using `@`.

```pascal
uses
  ModalExecution4D.Core,
  ModalExecution4D.LCL;

procedure TMainForm.DoWork(AContext: TObject);
var
  Context: TModalExecutionContext;
  I: Integer;
begin
  Context := TModalExecutionContext(AContext);
  for I := 1 to 100 do
  begin
    Context.CheckCancelled;
    Context.SetMessage(Format('Working on item %d...', [I]));
    Context.SetProgress(I);
    Sleep(20);
  end;
end;

procedure TMainForm.StartButtonClick(Sender: TObject);
var
  Options: TModalExecutionOptions;
begin
  Options := TModalExecutionOptions.Default;
  Options.Mode := emBackground;
  Options.AllowCancel := True;
  TModalExecution.Execute(Self, @DoWork, Options);
end;
```

## Execution modes

### Background (default)

`emBackground` runs the callback on a dedicated `TThread`. The calling thread displays the modal dialog and continues processing UI messages. Context updates are synchronously marshalled to the main thread before touching controls.

Use this mode for CPU work, file operations and background I/O that do not depend on UI-thread-owned objects.

### Synchronous

`emSynchronous` runs the callback on the UI thread. The dialog processes pending UI messages when the callback updates the context. This is useful when existing components must remain on the UI thread, but a long blocking call between context updates can still make the application appear unresponsive.

## Cancellation

Cancellation is cooperative. The Cancel button sets a thread-safe flag; it never forcibly terminates a thread. Your work method must check that flag at safe points:

```delphi
Context.CheckCancelled;
```

If cancellation is requested, `CheckCancelled` raises `EModalExecutionCancelled`. The exception is propagated to the caller after the worker has stopped. If your operation uses resources, release them with `try..finally` blocks.

## Progress API

- `SetMessage(const AValue: string)` updates the status text.
- `SetProgress(0..100)` switches to a normal progress bar and updates its percentage.
- `SetProgressStyle(epsMarquee)` selects indeterminate progress.
- `SetProgressStyle(epsNormal)` selects determinate progress.
- `Refresh` requests a UI refresh without changing the state.
- `Cancel` requests cancellation programmatically.
- `IsCancelled` checks the cancellation flag.
- `CheckCancelled` raises `EModalExecutionCancelled` when cancellation was requested.

The context protects its state with a critical section. UI updates are marshalled by the VCL/LCL adapter.

## Options

| Property | Meaning |
|---|---|
| `Mode` | `emBackground` or `emSynchronous` |
| `AllowCancel` | Shows the Cancel button |
| `ShowProgress` | Shows or hides the progress bar |
| `InitialMessage` | Initial status text |
| `MinDisplayTime` | Minimum time, in milliseconds, to keep the dialog visible |

`TModalExecutionOptions.Default` selects background execution, enables the progress bar, disables cancellation, sets the initial message to `Please wait...`, and uses a 250 ms minimum display time.

## Threading rules

- In `emBackground`, the callback runs on a worker thread. Do not access VCL/LCL controls from it.
- Do not share UI-thread-owned FireDAC, ADO, SQLDB or other database connection/query objects with the worker. Create and use a separate connection inside the worker, or select `emSynchronous` when the component must stay on the main thread.
- Context methods are thread-safe. Their UI notifications are synchronously marshalled to the main thread.
- Cancellation cannot interrupt a blocking API call. Check cancellation between calls, or use cancellable APIs where available.
- In `emSynchronous`, context updates process pending messages. This can cause message-loop re-entrancy; keep application state consistent before calling context update methods.

## Custom wait dialog

Create a descendant of `TModalWaitForm` in the matching adapter and pass its class to `Execute`:

```delphi
TModalExecution.Execute(Self, DoWork, Options, TMyModalWaitForm);
```

For Delphi, derive from `ModalExecution4D.VCL.TModalWaitForm`. For Lazarus, derive from `ModalExecution4D.LCL.TModalWaitForm`.

## Demo projects

- Open `Demo/Demo.dpr` or `Demo/DelphiDemo.dpr` in Delphi.
- Open `Demo/LazarusDemo.lpr` in Lazarus.

The Delphi demo uses a matching `DemoMainForm.pas` and `DemoMainForm.dfm`. The form unit, class and global form variable intentionally have distinct names.

## Compatibility and validation

The shared Core API and Free Pascal/Lazarus adapter avoid Delphi anonymous-method dependencies. The Delphi VCL adapter additionally provides an anonymous-method overload. Compiler and LCL/VCL versions differ; compile the demo with the exact compiler versions targeted by your application before production deployment.

## License

MIT. See [LICENSE](LICENSE).
