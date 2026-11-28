# MobileLogicPro

A private iPhone app for live gigs. It replaces a MacBook that runs Logic Pro. The app takes a microphone and a guitar from a USB audio interface, adds effects, and sends the mix to a speaker.

## Layout

- `DSP/`: Swift package with the audio processing code. It has no Apple dependencies, so its tests run in Docker.
- `.devcontainer/`: Docker development container (image `swift:6.2`).
- `about.md`: the original goal and hardware description.
- `agents.md`: rules for LLM sessions.

## Test

Run the DSP tests in Docker from the repository root:

```bash
docker run --rm -v "$PWD":/workspace -w /workspace/DSP swift:6.2 swift test
```

## Status

| Part | State |
| --- | --- |
| EQ filter (`Biquad`) | done |
| Compressor, reverb, limiter | done |
| Pitch correction | done |
| Channel strips, presets, mixer | done |
| iOS app | not started |
