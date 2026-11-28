I currently have the following hardware setup:

- 1 behringer audio interface umc202HD
- one microphone C01 condencer connected to that interface via cable input 1
- one electro-acoustic guitar connected to input 2 via cable to the interface.
- the behringer connected via USB to my macbook pro laptop.
- the behringer connected to my alto TS410 speaker via cable.

My setup works great! because i use logic pro software on my macbook pro to do the following:

- add pitch correction to a given key to my vocal track + reverb + voice preset such as clean natural. (i manually enter the key and scale)
- Add reverb and a guitar preset to my acoustic guitar track.
- added some of the already available logic pro EQ presets for my guitar and voice.
- using logic pro i properly make sure that the audio is set to mono or stereo for optimal sound in my alto speaker.
- i can also record my live playing.

This setup is fantastic, i love it. however.... i no longer want to use my macbook pro since it is not very portable, and i want to avoid carrying my laptop around. Instead i want to use my iphone 18 pro.

I searched online, and i think that this goal is possible, it is likely that i can connect my interface to my iphone using a dedicated usb-c port.

The problem is software, there is no logic pro software for mobile. (it's an overkill anyways). i have searched for alternatives, i have found some such as AUM audio mixer, vocal tune pro, zero reverb. etc etc. but i am not convinced on any one of them, i feel like most of them focus on the stuff that i am not interested right now, or i need many apps instead of a single all-in-one option.

Given this, i want to create our own software. i don't want to make this app public, i want to keep it as simple as possible, i don't want to pay to have my app up and running.

There are several development options, but we want to choose wisely, for example: we can perhaps use javascript to build a web app that runs in my iphone browser, this can work, but it might not be efficient enough, we must worry about latency.

the best options might be:
Swift + AVAudioEngine / Swift + AudioKit / C++ + Core Audio

But this is just a recomendation that must be thought about.

My goal is to have a live gig setup that replaces my old setup. same goal and functionality, but now with my iphone.
