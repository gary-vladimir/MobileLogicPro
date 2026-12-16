import SwiftUI

/// The user guide of the drums, for a drummer who knows an acoustic kit and has not used the app.
struct DrumGuide: View {
    @Environment(\.dismiss) private var dismiss

    private struct Section: Identifiable {
        let icon: String
        let title: String
        /// Markdown. A line that starts with a number or "•" is a step or a point.
        let lines: [String]
        var id: String { title }
    }

    private let sections: [Section] = [
        Section(icon: "bolt.fill", title: "Start in 2 minutes", lines: [
            "1. Plug the **kick pedal** and the **hi-hat pedal** into the jacks KICK and HI-HAT on the back of the drum pad.",
            "2. Connect the drum pad with its USB-C cable to the hub of the iPhone, and switch the drum pad on.",
            "3. Turn the volume knob of the drum pad **fully down**. The sound comes from the app, not from the drum pad.",
            "4. Press the round power button at the top of the app. The Drums card shows a green dot and the name of the drum pad.",
            "5. Hit a pad. Its tile lights up on the screen, and the speaker plays the drum.",
            "Now play. Everything below is for when you want to change the sound.",
        ]),
        Section(icon: "square.grid.3x3.fill", title: "Your kit on the screen", lines: [
            "The tiles sit like the pads in front of you:",
            "• Top row: crash, ride, second crash.",
            "• Middle row: the three toms.",
            "• Bottom row: hi-hat, snare, kick.",
            "• Below: **Open 46** is the hi-hat pad while the hi-hat pedal is up. **Pedal** is the sound of a press of the hi-hat pedal.",
            "The kick pedal plays the same sound as the kick pad.",
            "Each tile shows the name of its sound. A tile lights up at each hit, brighter for a harder hit.",
        ]),
        Section(icon: "ear.fill", title: "What to expect", lines: [
            "• The sounds are recordings of a real acoustic kit and real percussion, not the sounds of the drum pad.",
            "• **Dynamics work.** A soft hit plays a soft recording, a hard hit a loud one. Ghost notes sound like ghost notes.",
            "• Repeated hits do not sound the same: each sound has several recordings that play in turn.",
            "• **Hi-hat:** pedal up plays the open hi-hat, pedal down the closed hi-hat. A press of the pedal plays the \"chick\" and stops an open hi-hat that still rings.",
            "• Cymbals ring out like real cymbals. A pad holds two sounds at a time, so a fast ride pattern stays clean.",
        ]),
        Section(icon: "slider.horizontal.3", title: "Make the kit yours", lines: [
            "**Select a kit** with the four buttons at the top of the card:",
            "• **Domingo:** acoustic kit for Sunday songs and ballads.",
            "• **Híbrido:** 808, claps, booms and a reverse cymbal for modern worship.",
            "• **Alabanza:** Latin percussion for fast songs of praise.",
            "• **Acústico:** cajón and hand percussion for acoustic sets.",
            "**Change the sound of a pad:**",
            "1. Hit the pad on the drum, or tap its tile. The editor below the tiles opens that pad.",
            "2. Tap a category, for example Snare or Cymbal.",
            "3. Tap a sound. The pad plays it, so you hear it at once.",
            "**Level** makes one pad louder or softer. **Tune** makes it higher or lower, up to 6 semitones. Tip: tune the toms down for a big, fat sound, and the snare up for a tight crack.",
            "**For the whole kit:**",
            "• **Drum level:** the drums against the band and the voices.",
            "• **Drum reverb:** the room around the drums.",
            "• **Sensitivity:** how hard you must hit for the loud recordings. Above × 1.0, a softer hit sounds louder.",
            "The app saves each change at once. Each kit keeps its own changes. **Reset** puts the kit back to its first sounds.",
        ]),
        Section(icon: "graduationcap.fill", title: "Tutorial: set up your sound", lines: [
            "Do this one time before the first rehearsal. It takes about 10 minutes.",
            "1. Select **Domingo** and play a simple groove.",
            "2. **Sensitivity:** play your softest ghost note and your hardest backbeat. If the backbeat does not get loud, move Sensitivity up. If the ghost notes are too loud, move it down.",
            "3. **Balance:** hit the snare, then move its Level until it sits well with the kick. Do the same for the hi-hat, the ride and the cymbals.",
            "4. **Toms:** hit each tom and set Tune until the toms sound good together.",
            "5. **Hi-hat:** play eighth notes and open the pedal on the \"and\" of 4. Check that the open hi-hat stops when you close the pedal.",
            "6. **Percussion:** the second crash pad plays a tambourine in Domingo. Change it to a crash if you need two crashes.",
            "7. Play with the band. Set **Drum level** so the voices stay on top.",
        ]),
        Section(icon: "music.note.list", title: "Songs, key and tempo", lines: [
            "• A song of the app selects a kit and the drum reverb. Your changes to the pads stay.",
            "• In Híbrido, the **808**, the **boom** and the **sub drop** play in the key of the song, so they never clash with the bass. Set the key in the card Key and tempo.",
            "• The **reverse cymbal** rises for one bar at the tempo of the song. Hit it on beat 1 of the bar before the chorus, and it ends on the chorus.",
        ]),
        Section(icon: "lightbulb.fill", title: "Tips for worship", lines: [
            "• Soft verse: play the cross-stick (the high tom pad in Domingo) and keep the cymbals for the chorus.",
            "• Big build: Híbrido, with the boom on the toms and the sub drop on the last chorus.",
            "• Ballads sound good with more Drum reverb. Fast songs sound cleaner with less.",
            "• Bring the level of the whole kit down rather than playing softer: the soft recordings sound like soft playing, not like a quiet loud kit.",
        ]),
        Section(icon: "exclamationmark.triangle.fill", title: "Limits", lines: [
            "• **The pedals are switches.** The kick pedal always plays at the same strength, so the kick has no dynamics from the foot. Set the strength of the kick with the Level of the kick pad.",
            "• The hi-hat pedal is up or down. There is no half-open hi-hat from the foot. Put Half-open hi-hat on a pad if you need it.",
            "• The kick pedal and the kick pad play the same sound.",
            "• Each pad has one sound: no rimshot, no cymbal bell zone and no cymbal choke by hand.",
            "• Two hits of the same pad within 50 ms count as one hit. Very fast buzz rolls lose some notes.",
            "• A change of kit stops the sounds that still ring. Change kits between songs.",
            "• The knobs and buttons of the drum pad do nothing in the app.",
        ]),
        Section(icon: "wrench.and.screwdriver.fill", title: "If something is wrong", lines: [
            "• **\"No drum pad\":** check that the drum pad is on, that its cable is in the hub, and that the hub has its charger.",
            "• **A tile lights up but there is no sound:** press the power button of the app, and check Volume at the bottom of the screen and Drum level.",
            "• **You hear each hit two times:** the drum pad plays its own sounds too. Turn the volume knob of the drum pad fully down.",
            "• **A pad plays the wrong sound:** hit it, then select the sound that you want in the editor.",
            "• **The sound comes late after the hit:** close other apps and start the audio again.",
        ]),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("For drummers who play an acoustic kit. Read Start in 2 minutes, then play. Come back to the rest when you want to change the sound.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondary)
                    ForEach(sections) { section in
                        VStack(alignment: .leading, spacing: 10) {
                            Label(section.title, systemImage: section.icon)
                                .font(.headline)
                            ForEach(section.lines, id: \.self) { line in
                                Text(LocalizedStringKey(line))
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.leading, line.first == "•" || line.first?.isNumber == true ? 6 : 0)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }
                }
                .padding(16)
            }
            .background(Theme.ground)
            .navigationTitle("Drum guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
