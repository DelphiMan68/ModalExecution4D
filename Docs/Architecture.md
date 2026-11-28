# Architecture

ModalExecution4D is split into one shared core and two UI adapters.

## Core

`ModalExecution4D.Core` contains:

- `TModalExecutionOptions`, which selects the execution mode and dialog behavior.
- `TModalExecutionContext`, which stores message, progress style, progress percentage and cancellation state.
- `TModalWorkProc`, a method callback shared by Delphi and Free Pascal.

The context protects mutable state with `TCriticalSection`. Notifications are raised after releasing the lock so the adapter can safely marshal the UI update without holding the state lock.

## UI adapters

`ModalExecution4D.VCL` and `ModalExecution4D.LCL` implement matching `TModalExecution` and `TModalWaitForm` APIs.

Both adapters:

1. Create a per-execution context, runner and wait form.
2. Attach the context update event to the wait form.
3. Run the callback either on the UI thread or on a dedicated worker thread.
4. Marshal worker-thread UI notifications through `TThread.Synchronize`.
5. Close the modal dialog when the callback completes.
6. Wait for the worker to finish and propagate a captured exception to the caller.

## Cancellation

Cancellation is cooperative. The dialog sets a flag in the context. The callback decides where it is safe to stop by calling `CheckCancelled`. The library never terminates a thread forcibly.

## Re-entrancy

In synchronous mode, context updates call `Application.ProcessMessages` so the dialog can repaint and receive cancellation input. This permits message-loop re-entrancy. Applications should not expose partially updated shared state when calling a context update.
