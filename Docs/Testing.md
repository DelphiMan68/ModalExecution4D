# Validation checklist

Run this checklist with each supported Delphi and Lazarus version before tagging a release.

## Build checks

- [ ] Compile `Demo/Demo.dpr` in Delphi VCL.
- [ ] Compile `Demo/LazarusDemo.lpi` in Lazarus LCL.
- [ ] Confirm the VCL and LCL adapters expose the same options and context methods.

## Runtime checks

- [ ] Background operation completes and closes the wait dialog.
- [ ] Status text updates while the worker is running.
- [ ] Determinate progress reaches 100.
- [ ] Indeterminate progress can be selected with `SetProgressStyle(epsMarquee)`.
- [ ] Cancel requests cancellation and `CheckCancelled` raises `EModalExecutionCancelled`.
- [ ] A callback exception is propagated to the caller after the worker stops.
- [ ] Synchronous mode executes the callback on the UI thread.
- [ ] Background mode executes the callback on a non-UI thread.
- [ ] A custom wait-form descendant can be supplied.
- [ ] Repeated executions do not leave worker threads or forms alive.

## Important limitation

This source package has not been compiled or run with RAD Studio or Lazarus in the environment used to prepare it. Complete the checklist on the actual supported compiler versions before production use.
