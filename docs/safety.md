# Safety

The app sends only digital audio through USB, and iOS controls the power of the USB-C port. The app cannot put a harmful voltage on the iPhone or the interface. The risk is loud sound: feedback or a loud noise from a switch. Loud sound can damage the speaker and your hearing.

## Terms

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the iPhone.
- Feedback: the microphone hears the speaker, and the sound builds up to a loud tone.
- Channel strip: the processing chain of one input of the interface in the app.
- Limiter: the last part of the signal path of the app. It keeps the output below full level.
- +48 V: phantom power, the supply voltage that a condenser microphone needs.

## Protections in the app

- Audio starts only when the input and the output are both a USB audio interface. With the built-in microphone, the built-in speaker, a headphone adapter to a car stereo, CarPlay, or a cable to a laptop, the app shows a message and stays silent. Without this check the built-in microphone and a loudspeaker make loud feedback.
- When the USB audio interface is not a Behringer UMC202HD or UMC404HD, the app shows its name and asks before it starts. The app asks one time per app start.
- When the interface is disconnected while audio runs, audio stops.
- The app runs one channel strip for each input of the connected interface. With the UMC202HD the app hides the third and the fourth channel strip and does not run them. Their settings stay stored for the next start with the UMC404HD. So the wrong interface cannot make an unexpected sound.
- The third and the fourth channel strip are muted in a new installation and after a reset.
- Volume is 0 in a new installation and after Reset all settings.

The limiter does not stop feedback. Each open microphone lowers the speaker volume at which feedback starts, so turn off the channel strip of an input that you do not use.

## Start

Do these steps before each start:

1. Turn the speaker off, or turn its volume to the minimum.
2. Turn the OUTPUT knob and every GAIN knob of the interface to the minimum.
3. Connect all cables. Then turn on +48 V and wait 10 seconds. The +48 V switch makes a loud noise when the speaker is on.
4. Keep the microphone behind the speaker and point it away from the speaker.
5. Turn on Airplane Mode. A phone call interrupts audio, and with the interface connected the speaker can also play the notification sounds of the iPhone.
6. Open the app and press the power button. Check that the top bar shows LIVE and the name of the interface.
7. Set the volume of the iPhone to the maximum with its volume buttons. The volume of the iPhone sets the output level of the interface, and at a low value the speaker stays silent.
8. Turn on the speaker at a low volume. Raise the GAIN knobs until the meters in the app move. Then raise Volume in the app, and raise the OUTPUT knob slowly.

## Stop

1. Turn the speaker down.
2. Press the power button of the app.
3. Turn off +48 V.

## Check for direct monitoring

The interface can add the unprocessed inputs to its output. Then the speaker plays each input two times, one time without effects. To check, set Volume in the app to 0 and play. The speaker must be silent. If it is not, turn off DIRECT MONITOR on the UMC202HD, or turn the MIX knob of the UMC404HD fully to the playback side (PB).
