# Design notes

## Why a method callback?

The callback type is `procedure(AContext: TObject) of object`. This keeps the public callback shape compatible with both Delphi and Free Pascal without requiring anonymous-method support. The context is passed as `TObject` to keep the callback type simple; cast it to `TModalExecutionContext` inside the method.

## Background versus synchronous execution

Background execution is the default. The callback runs on a dedicated worker thread and must not access VCL/LCL controls or UI-thread-owned database components. UI notifications are marshalled to the main thread.

Synchronous execution is provided for legacy components that must be used on the main thread. The wait dialog remains responsive between context updates, but a blocking operation cannot be made non-blocking by the library.

## Error handling

Exceptions raised by the callback are captured by the runner. The dialog is closed, the worker is joined, and a new exception of the same class with the original message is raised in the caller's thread. Exception object identity and the original stack trace are not preserved.

## Cancellation

The Cancel button only sets a flag. Work methods must check it at safe points. This avoids unsafe forced thread termination and lets each operation release its own resources.
