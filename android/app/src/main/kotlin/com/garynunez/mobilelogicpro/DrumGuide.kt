package com.garynunez.mobilelogicpro

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties

/** The user guide of the drums, for a drummer who knows an acoustic kit and has not used the app. */
@Composable
fun DrumGuide(close: () -> Unit) {
    // `**` marks bold text. A line that starts with a number or "•" is a step or a point.
    class Section(val title: String, val lines: List<String>)
    val sections = listOf(
        Section(tr("Start in 2 minutes", "Empieza en 2 minutos"), listOf(
            tr("1. Plug the **kick pedal** and the **hi-hat pedal** into the jacks KICK and HI-HAT on the back of the drum pad.", "1. Conecta el **pedal del bombo** y el **pedal del hi-hat** en las entradas KICK y HI-HAT de atrás de la batería."),
            tr("2. Connect the drum pad with its USB-C cable to the hub of the phone, and switch the drum pad on.", "2. Conecta la batería con su cable USB-C al hub del teléfono, y enciende la batería."),
            tr("3. Turn the volume knob of the drum pad **fully down**. The sound comes from the app, not from the drum pad.", "3. Baja **por completo** la perilla de volumen de la batería. El sonido sale de la app, no de la batería."),
            tr("4. Press the round power button at the top of the app. The Drums card shows a green dot and the name of the drum pad.", "4. Presiona el botón redondo de encendido arriba en la app. La tarjeta Batería muestra un punto verde y el nombre de la batería."),
            tr("5. Hit a pad. Its tile lights up on the screen, and the speaker plays the drum.", "5. Golpea un pad. Su recuadro se ilumina en la pantalla, y la bocina toca el sonido."),
            tr("Now play. Everything below is for when you want to change the sound.", "Ahora toca. Todo lo de abajo es para cuando quieras cambiar el sonido."),
        )),
        Section(tr("Your kit on the screen", "Tu batería en la pantalla"), listOf(
            tr("The tiles sit like the pads in front of you:", "Los recuadros están como los pads frente a ti:"),
            tr("• Top row: crash, second crash, ride.", "• Fila de arriba: crash, segundo crash, ride."),
            tr("• Middle row: the three toms.", "• Fila de en medio: los tres toms."),
            tr("• Bottom row: snare, hi-hat, kick. The hi-hat shows **Open 46**: the hi-hat pad while the hi-hat pedal is up.", "• Fila de abajo: tarola, hi-hat, bombo. El hi-hat muestra **Abierto 46**: el pad del hi-hat con el pedal del hi-hat arriba."),
            tr("• Below: the kick pedal, **Closed 42** (the hi-hat pad while the hi-hat pedal is down) and the hi-hat pedal.", "• Abajo: el pedal del bombo, **Cerrado 42** (el pad del hi-hat con el pedal del hi-hat abajo) y el pedal del hi-hat."),
            tr("The kick pedal plays the same sound as the kick pad.", "El pedal del bombo toca el mismo sonido que el pad del bombo."),
            tr("Each tile shows the name of its sound. A tile lights up at each hit, brighter for a harder hit.", "Cada recuadro muestra el nombre de su sonido. Un recuadro se ilumina en cada golpe, más brillante en un golpe más fuerte."),
        )),
        Section(tr("What to expect", "Qué esperar"), listOf(
            tr("• The sounds are recordings of a real acoustic kit and real percussion, not the sounds of the drum pad.", "• Los sonidos son grabaciones de una batería acústica real y de percusión real, no los sonidos de la batería electrónica."),
            tr("• **Dynamics work.** A soft hit plays a soft recording, a hard hit a loud one. Ghost notes sound like ghost notes.", "• **La dinámica funciona.** Un golpe suave toca una grabación suave, un golpe fuerte una grabación fuerte. Las notas fantasma suenan como notas fantasma."),
            tr("• Repeated hits do not sound the same: each sound has several recordings that play in turn.", "• Los golpes repetidos no suenan igual: cada sonido tiene varias grabaciones que se tocan por turnos."),
            tr("• **Hi-hat:** pedal up plays the open hi-hat, pedal down the closed hi-hat. A press of the pedal plays the \"chick\" and stops an open hi-hat that still rings.", "• **Hi-hat:** con el pedal arriba suena el hi-hat abierto, con el pedal abajo el hi-hat cerrado. Al pisar el pedal suena el \"chick\" y se calla un hi-hat abierto que todavía suena."),
            tr("• Cymbals ring out like real cymbals. A pad holds two sounds at a time, so a fast ride pattern stays clean.", "• Los platillos suenan hasta el final como platillos reales. Un pad toca dos sonidos a la vez, así un ritmo rápido en el ride suena limpio."),
        )),
        Section(tr("Make the kit yours", "Haz tuya la batería"), listOf(
            tr("**Select a kit** with the four buttons at the top of the card:", "**Elige una batería** con los cuatro botones de arriba de la tarjeta:"),
            tr("• **Domingo:** acoustic kit for Sunday songs and ballads.", "• **Domingo:** batería acústica para los cantos del domingo y las baladas."),
            tr("• **Híbrido:** 808, claps, booms and a reverse cymbal for modern worship.", "• **Híbrido:** 808, aplausos, booms y un platillo en reversa para la alabanza moderna."),
            tr("• **Alabanza:** Latin percussion for fast songs of praise.", "• **Alabanza:** percusión latina para los cantos rápidos de alabanza."),
            tr("• **Acústico:** cajón and hand percussion for acoustic sets.", "• **Acústico:** cajón y percusión de mano para sets acústicos."),
            tr("**Change the sound of a pad:**", "**Cambia el sonido de un pad:**"),
            tr("1. Hit the pad on the drum, or tap its tile. The editor below the tiles opens that pad.", "1. Golpea el pad en la batería, o toca su recuadro. El editor abajo de los recuadros abre ese pad."),
            tr("2. Tap a category, for example Snare or Cymbal.", "2. Toca una categoría, por ejemplo Tarola o Platillo."),
            tr("3. Tap a sound. The pad plays it, so you hear it at once.", "3. Toca un sonido. El pad lo toca, así lo oyes enseguida."),
            tr("**Level** makes one pad louder or softer. **Tune** makes it higher or lower, up to 6 semitones. Tip: tune the toms down for a big, fat sound, and the snare up for a tight crack.", "**Nivel** hace un pad más fuerte o más suave. **Afinación** lo hace más agudo o más grave, hasta 6 semitonos. Consejo: baja la afinación de los toms para un sonido grande y gordo, y sube la tarola para un golpe seco y apretado."),
            tr("**For the whole kit:**", "**Para toda la batería:**"),
            tr("• **Drum level:** the drums against the band and the voices.", "• **Nivel de batería:** la batería contra la banda y las voces."),
            tr("• **Drum reverb:** the room around the drums.", "• **Reverb de batería:** el cuarto alrededor de la batería."),
            tr("• **Sensitivity:** how hard you must hit for the loud recordings. Above × 1.0, a softer hit sounds louder.", "• **Sensibilidad:** qué tan fuerte debes golpear para las grabaciones fuertes. Arriba de × 1.0, un golpe más suave suena más fuerte."),
            tr("The app saves each change at once. Each kit keeps its own changes. **Reset** puts the kit back to its first sounds.", "La app guarda cada cambio al momento. Cada batería guarda sus propios cambios. **Restablecer** regresa la batería a sus primeros sonidos."),
        )),
        Section(tr("Tutorial: set up your sound", "Tutorial: ajusta tu sonido"), listOf(
            tr("Do this one time before the first rehearsal. It takes about 10 minutes.", "Haz esto una vez antes del primer ensayo. Toma unos 10 minutos."),
            tr("1. Select **Domingo** and play a simple groove.", "1. Elige **Domingo** y toca un ritmo sencillo."),
            tr("2. **Sensitivity:** play your softest ghost note and your hardest backbeat. If the backbeat does not get loud, move Sensitivity up. If the ghost notes are too loud, move it down.", "2. **Sensibilidad:** toca tu nota fantasma más suave y tu golpe de tarola más fuerte. Si el golpe fuerte no suena fuerte, sube la Sensibilidad. Si las notas fantasma suenan muy fuerte, bájala."),
            tr("3. **Balance:** hit the snare, then move its Level until it sits well with the kick. Do the same for the hi-hat, the ride and the cymbals.", "3. **Balance:** golpea la tarola, luego mueve su Nivel hasta que quede bien con el bombo. Haz lo mismo con el hi-hat, el ride y los platillos."),
            tr("4. **Toms:** hit each tom and set Tune until the toms sound good together.", "4. **Toms:** golpea cada tom y ajusta la Afinación hasta que los toms suenen bien juntos."),
            tr("5. **Hi-hat:** play eighth notes and open the pedal on the \"and\" of 4. Check that the open hi-hat stops when you close the pedal.", "5. **Hi-hat:** toca corcheas y abre el pedal en el \"y\" del 4. Revisa que el hi-hat abierto se calle cuando cierras el pedal."),
            tr("6. **Percussion:** the second crash pad plays a tambourine in Domingo. Change it to a crash if you need two crashes.", "6. **Percusión:** el pad del segundo crash toca un pandero en Domingo. Cámbialo a un crash si necesitas dos crash."),
            tr("7. Play with the band. Set **Drum level** so the voices stay on top.", "7. Toca con la banda. Ajusta el **Nivel de batería** para que las voces queden arriba."),
        )),
        Section(tr("Songs, key and tempo", "Canciones, tonalidad y tempo"), listOf(
            tr("• A song of the app selects a kit and the drum reverb. Your changes to the pads stay.", "• Una canción de la app elige una batería y el reverb de batería. Tus cambios a los pads se quedan."),
            tr("• In Híbrido, the **808**, the **boom** and the **sub drop** play in the key of the song, so they never clash with the bass. Set the key in the card Key and tempo.", "• En Híbrido, el **808**, el **boom** y el **sub drop** suenan en la tonalidad de la canción, así nunca chocan con el bajo. Elige la tonalidad en la tarjeta Tonalidad y tempo."),
            tr("• The **reverse cymbal** rises for one bar at the tempo of the song. Hit it on beat 1 of the bar before the chorus, and it ends on the chorus.", "• El **platillo en reversa** sube durante un compás al tempo de la canción. Golpéalo en el tiempo 1 del compás antes del coro, y termina justo en el coro."),
        )),
        Section(tr("Tips for worship", "Consejos para la alabanza"), listOf(
            tr("• Soft verse: play the cross-stick (the high tom pad in Domingo) and keep the cymbals for the chorus.", "• Verso suave: toca el aro (el pad del tom agudo en Domingo) y deja los platillos para el coro."),
            tr("• Big build: Híbrido, with the boom on the toms and the sub drop on the last chorus.", "• Momento grande: Híbrido, con el boom en los toms y el sub drop en el último coro."),
            tr("• Ballads sound good with more Drum reverb. Fast songs sound cleaner with less.", "• Las baladas suenan bien con más Reverb de batería. Los cantos rápidos suenan más limpios con menos."),
            tr("• To play quietly, play softer rather than turning the kit down: the soft recordings sound like a drummer who really plays soft.", "• Para tocar bajito, toca más suave en lugar de bajar el nivel: las grabaciones suaves suenan como un baterista que toca suave de verdad."),
        )),
        Section(tr("Limits", "Límites"), listOf(
            tr("• **The pedals are switches.** The kick pedal always plays at the same strength, so the kick has no dynamics from the foot. Set the strength of the kick with the Level of the kick pad.", "• **Los pedales son interruptores.** El pedal del bombo siempre toca con la misma fuerza, así que el bombo no tiene dinámica desde el pie. Ajusta la fuerza del bombo con el Nivel del pad del bombo."),
            tr("• The hi-hat pedal is up or down. There is no half-open hi-hat from the foot. Put Half-open hi-hat on a pad if you need it.", "• El pedal del hi-hat está arriba o abajo. No hay hi-hat medio abierto desde el pie. Pon Hi-hat medio abierto en un pad si lo necesitas."),
            tr("• The kick pedal and the kick pad play the same sound.", "• El pedal del bombo y el pad del bombo tocan el mismo sonido."),
            tr("• Each pad has one sound: no rimshot, no cymbal bell zone and no cymbal choke by hand.", "• Cada pad tiene un solo sonido: no hay rimshot, ni zona de campana en los platillos, ni callar un platillo con la mano."),
            tr("• Two hits of the same pad within 50 ms count as one hit. Very fast buzz rolls lose some notes.", "• Dos golpes del mismo pad en menos de 50 ms cuentan como un golpe. Los redobles de buzz muy rápidos pierden algunas notas."),
            tr("• A change of kit stops the sounds that still ring. Change kits between songs.", "• Un cambio de batería calla los sonidos que todavía suenan. Cambia de batería entre canciones."),
            tr("• The knobs and buttons of the drum pad do nothing in the app.", "• Las perillas y los botones de la batería no hacen nada en la app."),
        )),
        Section(tr("If something is wrong", "Si algo falla"), listOf(
            tr("• **\"No drum pad\":** check that the drum pad is on, that its cable is in the hub, and that the hub has its charger.", "• **\"Sin batería\":** revisa que la batería esté encendida, que su cable esté en el hub, y que el hub tenga su cargador."),
            tr("• **A tile lights up but there is no sound:** press the power button of the app, and check Volume at the bottom of the screen and Drum level.", "• **Un recuadro se ilumina pero no hay sonido:** presiona el botón de encendido de la app, y revisa Volumen abajo de la pantalla y el Nivel de batería."),
            tr("• **You hear each hit two times:** the drum pad plays its own sounds too. Turn the volume knob of the drum pad fully down.", "• **Oyes cada golpe dos veces:** la batería también toca sus propios sonidos. Baja por completo la perilla de volumen de la batería."),
            tr("• **A pad plays the wrong sound:** hit it, then select the sound that you want in the editor.", "• **Un pad toca el sonido equivocado:** golpéalo, luego elige en el editor el sonido que quieres."),
            tr("• **The sound comes late after the hit:** close other apps and start the audio again.", "• **El sonido llega tarde después del golpe:** cierra otras apps e inicia el audio otra vez."),
        )),
    )
    Dialog(close, DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        Column(Modifier.fillMaxSize().background(Theme.ground).safeDrawingPadding()) {
            Row(Modifier.fillMaxWidth().padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(tr("Drum guide", "Guía de batería"), Modifier.weight(1f), color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                Capsule(tr("Done", "Listo"), Color.White, onClick = close)
            }
            Column(Modifier.verticalScroll(rememberScrollState()).padding(horizontal = 16.dp), Arrangement.spacedBy(14.dp)) {
                Text(tr("For drummers who play an acoustic kit. Read Start in 2 minutes, then play. Come back to the rest when you want to change the sound.", "Para bateristas que tocan una batería acústica. Lee Empieza en 2 minutos, y luego toca. Regresa al resto cuando quieras cambiar el sonido."), color = Theme.secondary, fontSize = 15.sp)
                sections.forEach { section ->
                    Card {
                        Heading(section.title)
                        section.lines.forEach { line ->
                            Text(bold(line), Modifier.padding(start = if (line[0] == '•' || line[0].isDigit()) 6.dp else 0.dp), color = Color.White.copy(0.9f), fontSize = 15.sp)
                        }
                    }
                }
            }
        }
    }
}

private fun bold(line: String) = buildAnnotatedString {
    line.split("**").forEachIndexed { index, part ->
        if (index % 2 == 1) withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append(part) } else append(part)
    }
}
