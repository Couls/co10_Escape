# Escape 2.0: what a human has to check

A server and a headless client cannot see the screen, hear a sound or feel whether a fight is fair. Play one
round without mods and one with LAMBS. Set `EOT_traceInput = true` in `Code/EOT/config.sqf` first, and afterwards
run `Tests/eot/run_server.py --read-input <your .rpt>` to see which menu entries were really used.

**Menu and keys**
- [ ] Every entry appears in the ordinary action menu, without holding Ctrl, and shows its key.
- [ ] Raise hands: menu, Ctrl+H, and Ctrl+E during a challenge. Answers: [1] and [2].
      In a vehicle that stands still it works too: the guard walks to your door, without stopping and starting, and pulls you
      out. Try a car, a truck and the seat on the far side, and a car parked against a wall.
- [ ] Hold actions show their icon and key, fill up while you hold it, and break off when you let go: changing clothes,
      working on the cuffs, the terminal, and a call for pickup by radio. The last one also from a driver's seat.

**Radio window**
- [ ] "Radio >" and Ctrl+Shift+O open it, Esc and the key close it. It fits on the screen at every interface size.
- [ ] Search a soldier who has just died: his channel is in the list. Listen to both warnings. Neither should reveal the replacement channel. After the change,
      your radio hears nothing any more, and neither does one from a soldier who died before. One from a soldier who dies now
      does. So does a stolen army vehicle. There is no scan: no button, no Ctrl+Shift+R.
- [ ] After that change, open the inventory of a soldier who has died since: the row of his radio is yellow and ends with
      [NEW CHANNEL]. It stays so while you move the mouse, take other things, and go back and forth between the body and the
      ground. Nothing is marked on a body from before the change, or once you have the channel. Take it: you hear them again.
- [ ] The same with a guard who is knocked out, with a radio that a teammate has put on the ground, and with one he puts into a
      box. With ACE also after choosing a filter in the inventory. Dragging the marked row works as usual.
- [ ] A double click or Tune changes the channel, and the mode that is on is lit.
- [ ] The lower part speaks: what, as whom, where, send. All of it fits above the edge of the screen. When they ask for the
      word, the radio opens by itself with the three answers.
- [ ] The last four messages are all there in full: the newest is on top, and the mouse wheel reaches the end of the oldest. Try
      it after long reports, at 4:3 too. The list stays where you scrolled it until a new message comes.
- [ ] The bars on its screen match those of the strip, and a message shows up in it while it is open.
- [ ] Being arrested or knocked out closes it. So does losing the radio.
- [ ] After a call for pickup it offers two landing zones, also to a player without a radio.

**Clothes**
- [ ] Everybody starts in civilian clothes that differ, without armour or a helmet. So does somebody who joins late. After a
      respawn he still wears what he had on, with what was in its pockets. With and without ACE.
- [ ] In an army uniform without armour, helmet and weapon you walk past a squad. A cap and a plain chest rig change nothing.
      Put on a plate carrier, then a helmet, then a rifle: each alone makes them shoot. The same with the gear of RHS, also
      with soft caps and with helmets that are no armour.
- [ ] Prison: unarmed inside the walls nobody shoots. Walk out in view of a guard: he shoots. Slip out unseen: nobody does, and
      soldiers further away stop you for a check.
- [ ] Get hunted, break the line of sight for 5 seconds and change, or take off armour and helmet: the message says that they
      have lost you, the squad stops shooting and searches the last place, and does not come straight to the new one. The same
      with a helicopter overhead, and with a second player who keeps his clothes: they go on hunting him.
- [ ] The same in view of a soldier: the message says so, and they keep shooting. Change back and forth: it works only once.
- [ ] Put a rifle away with 0. Changing clothes with empty hands no longer flags the gun. Draw the rifle again in sight of a guard and confirm the disguise breaks.
- [ ] Change while a patrol car comes, and while a car rams yours: get out, change, and let them drive past.
- [ ] Change from a pile in a village, from a dead civilian, from a dead soldier and from a box. The old clothes lie on the
      ground.
- [ ] Pockets: part-used magazines keep their rounds, and nothing disappears.
- [ ] Changing while a guard watches does not fool him. Changing out of sight does.

**Licence plates**
- [ ] Ctrl+E at a car opens the card with its plate: white with a blue band for civilians, green for the army. The number fits
      the plate at every interface size, and is the same as on the bumper, also for a second player.
- [ ] Steal a car in view of a guard, hear the report, and look at the plate: the card says that you have heard it.

**Radio messages**
- [ ] The strip sits above the squad bar and is readable at your interface size. Five bars, never a fraction.
- [ ] A long report ("A driver was robbed...") fills up to four lines, and the fourth is whole, inside the box. Look at 4:3 and
      at 16:9, with the smallest and the largest interface. The box touches neither the squad bar nor the amber strip, and
      the chat above it can be read.
- [ ] Get reported in the middle of a fight: the report stays until you have read it, with all its pages, and calls come after it.
      Calls are no older than eight seconds, and a report gets its turn after two calls at the latest.
- [ ] Press Ctrl+Shift+M while messages wait: the answer is the next thing on the strip. Off empties the queue.
- [ ] A message that comes just as the strip fades out is shown in full.
- [ ] The click is quieter than your own footsteps. If not, lower `EOT_squelchVolume`.
- [ ] Killing a soldier while he reports stops the report. He throws no grenade while he speaks, and has them on him afterwards.
- [ ] With the speaker on, a teammate without a radio nearby gets the message once, and a guard within 12 m reacts.

- [ ] With one channel tuned you hear reports, patrol cars and calls in a fight, and the strip keeps up with them.
- [ ] Get reported: headquarters describes you, on foot with armour and helmet if you wear them, and in a vehicle with its
      colour and direction, and sends a patrol car without weapons. The radio log has the same words.
- [ ] Get seen with a weapon near houses and near trees: the one who reports goes inside or behind something first. In an open
      field he kneels. Change clothes while he runs: the report has the old ones.
- [ ] Hide from the patrol: it answers the calls, goes home, and nothing heavier comes. Kill it: two calls without an answer,
      then backup. Burn its car and let somebody live: he asks for backup himself.
- [ ] Fight a squad while a patrol is out. After the first contact call the patrol says once that it goes there, and does. It
      stops out of your sight, 150 to 350 m short, and everybody gets out, the driver too. They go for your house with the others.
- [ ] The same while it drives home: it turns round. Headquarters asks whether it is with them, and never hears "nothing to report".
- [ ] Get away: a few minutes after the last contact they walk back, get in and drive off. Nobody is left standing by the car.
- [ ] Kill the caller in mid-sentence: nobody comes. Blow up the mast nearby: headquarters stays silent, squads close by still come.
- [ ] Drive off in their car while they fight: they find out when they come back to it, and ask for backup.
- [ ] No contact for more than two minutes before it arrives: all of them get out all the same, and the car stays parked. They look
      around the place for some minutes, check a house or two, and say "nothing so far" when asked. Then they walk back and drive
      home together. Shoot at them or be seen meanwhile, and they fight.

**Calls in a fight**
- [ ] Run sideways while aiming elsewhere. Check the spoken direction against your movement. Break sight behind a wall and enter a car. No one who lost sight of you should describe the car.
- [ ] A squad leaves five seconds between routine calls. Urgent warnings can break through. Interrupt a flank with a retreat and listen for stale orders.
- [ ] Start a fight with a squad while tuned to the army. Contact, flank and smoke calls come while it happens.
- [ ] The direction in "coming in from the west" is where the flankers turn up.
- [ ] Go into a house in view of a soldier: "He's taking cover in the house!". Go in unseen: no such call.
- [ ] Throw smoke in view of them. Kill a squad's leader in mid-sentence: no message.
- [ ] Two squads at once: calls stay readable, and you can tell the squads apart by name. If it is too much, raise `EOT_callPause`.

**Squads**
- [ ] Hide in a house after being seen: some soldiers come in, the others shoot at the windows, and you hear them call it.
- [ ] They clear the rooms and don't get stuck in doors. Afterwards they move on.
- [ ] While they clear it you hear: going in, going upstairs, found or clear. The calls match where they are.
- [ ] While they push forward: "Cover us, we move up!", "Your turn!", and that they are close or get no further.
- [ ] With LAMBS: calls about soldiers who panic, run away or check a body, and "We are pinned down!" under heavy fire.
- [ ] Hide unseen: a hunting squad sometimes looks into houses where it arrives, and not always into yours.
- [ ] In the open at 50 to 200 m a squad sometimes comes closer in turns, one half shooting.
- [ ] Flankers go round in an arc and not across your front.
- [ ] Near misses send soldiers behind trees and rocks. Automatic fire brings "We are pinned down!".
- [ ] Shoot the gunner of an emplacement: in a fight somebody else takes over the gun.
- [ ] With LAMBS: flankers and entry teams don't stop half way. With two players, no more than one squad assaults at once.

- [ ] Pull the trigger of an empty gun, in a fight and unseen behind a soldier: the right call each time, and somebody comes.
      No call for the last shot of a magazine, while you reload, with the map open or the gun lowered.
- [ ] Raise your hands in front of a squad in a fight: "He's giving up!", and nobody says that he lost sight of you.
- [ ] Two or more players: calls say "one of them" or a number, and report you when you split up.

**Guards**
- [ ] Surrender with a rifle on your back, in body armour: the guard says once that you keep your hands up, comes over and
      arrests you. Shoot instead, and they shoot back.
- [ ] A challenge shows in amber at the bottom centre while radio traffic is showing at the left.
- [ ] Hands up: ID check. Standing still: last warning, then arrest. Running: one shot into the air, then real ones.
- [ ] A witness stares for about two seconds before he speaks, and stepping out of sight helps.

**Custody**
- [ ] Answer the guard with [1] or [2]: "You" and your words show first, his reply about three seconds later.
- [ ] Arrested within 150 m of a jailhouse: you can walk in cuffs, the guard stays behind you and says which way.
      Stand still, and he says it again. After 45 seconds without getting closer, the rest is skipped.
- [ ] Driven to the jailhouse: the menu offers neither the driver's nor the gunner's seat, also after the driver was shot.
      Cuffed by the roadside, you are put out of any driver's seat you take. Once it was stopped, teammates can drive it.
- [ ] The same ride with a free teammate within a kilometre: no cut. The truck drives all the way, its radio call names the
      jailhouse, and you walk the last metres. Shoot the driver, and the prisoner can be cut free by the roadside.
- [ ] Go down alone with soldiers near, several times: mostly one of them comes, gets you up and arrests you, and your
      things are in the locker. Nobody shoots you while you get up. Otherwise the mission ends as before.
- [ ] Go down while a teammate still fights: nobody comes for you until they have lost sight of him. If he shoots at them
      again, the guard leaves you. If he revives you first, the guard goes back to his squad.
- [ ] In the cell you can walk as well. Standing still, in cuffs, your hands are together behind your back. The first
      step is not delayed, you can turn round, and the pose is gone once the cuffs are off. Stand still for 20 seconds and check that the animation never restarts. Walk, stop and check for a single return to the pose. Others see the same.
- [ ] The cut to the jailhouse is short, and you arrive inside a building and not in a wall.
- [ ] The locker holds everything that was taken.
- [ ] "Work on the cuffs" shows the game's circle with the icon in the middle and the right key. It fills by a notch a
      second, keeps its notches when you let go, and goes on from there. Stop one short, wait, and fill it: you are free.
      In a fight it fills five times as fast, without letting go of the key.
- [ ] A free teammate next to you cuts them off in two seconds, on the walk too. If a guard sees that, he shoots.
- [ ] Knocked out in custody: you wake up, the view turns to the guard once, and no pose is stuck.
- [ ] Load a save with your hands up: the pose is normal again.

**Towns, fuel and shops** (once without mods, and once with RHS and ACE)
- [ ] Approach the sign on foot. Ctrl+E gives the distance and direction to the seller and bus shelter. Check the ground floor or outdoor stall. Buy a meal and verify one item disappears. Leave and return. Remaining stock agrees with the display.
- [ ] At the shelter press Ctrl+E. Check routes and arrival status, then use Ctrl+E at the stopped bus to buy a ticket. Repeat with Laws of War off (transport truck) and on (passenger van). Check that a departed bus no longer shows as waiting.
- [ ] The sign of a shop can be seen from the road by day, and is lit at night. Nothing stands on a road or in a wall.
- [ ] The drawer opens with Ctrl+E at the right of the screen and fits at every interface size. Walking away closes it.
- [ ] Fill up: letting go half way charges half. Parking at a pump gives no fuel, and with ACE there is no hose on it.
- [ ] Shut off the generator: street lamps go out at once. Is its status lamp visible? Green, amber, red.
- [ ] Stop the generator outside a communications centre. A charged terminal still works for three minutes. Check that it then goes dark, the mast still serves a long-range radio, and restarting power restores the unused terminal.
- [ ] A running generator hums without a click in the loop, smokes a little, and can be heard from about 50 m. Both stop
      with it, and do not come twice after you walk away and back.
- [ ] The board of a shop faces the street.
- [ ] Fuel can: buy one, fill it at the pump, and pick it up. The inventory calls it a butane canister, and a message says so.
- [ ] Fill it half, and drop it through the inventory: a fuel can stands there once the inventory is closed, and holds what
      was in it. Pick it up, give it to a teammate, pour it into a car and into a generator. No litre appears or is lost.
- [ ] Die with a can: a teammate finds it on the body with the same fuel. Get arrested with one: it is in the locker.
- [ ] Pour a can out: it stands on the ground, empty. Fill it from a car and take it along again.
- [ ] Two half cans and ACE's "repack magazines": what happens to the fuel, also when you break it off half way? The
      repacker of the mission without ACE must not list them.
- [ ] Does a magazine without rounds stay in the inventory? The server log of the probes says so under EOT_MEASURE.
- [ ] With ACE: the can on the ground gives no free fuel through ACE's own refuel actions. Can ACE carry it?
- [ ] Hold up the owner: the till says "locked (unknown)" before. Look away, and he calls. Look back in time, and he stops.
- [ ] After a robbery or break-in, check the counter and crates. Take supplies, but expect no meal, jobs or introductions, even for a teammate. A willing shopkeeper elsewhere still serves a paid meal.
- [ ] One job of each kind, with the passenger getting in and out by himself.
- [ ] Take two delivery jobs. Stand by a stopped unlocked car and use Ctrl+Shift+I to stow one parcel. After arrest, recover one parcel from the evidence locker and one from the same car. Only deliveries made before their deadlines should pay.
- [ ] With ACE: the self-interaction menu has "Escape 2.0" with the same entries. Bought bandages are those of ACE.
- [ ] Frame rate near a large town, with and without shops awake.

- [ ] Some jobs pay with goods, clothes, a travel pass or news. Get arrested with a parcel: it is in the envelope, and the time
      runs on. A passenger and what lies in the car stay where they are.
- [ ] Some bodies have 40 to 100 euros. They are officers, about one in five squads.

**What a district does after a report**
- [ ] Rob a shop without armour and let the owner call: a call about robbers in civilian clothes. A guard stops you from further
      away, waits before he comes, and searches you if you carry a bag. The next shop wants you to leave the bag outside.
- [ ] Steal a car in front of a guard: later two soldiers stand at the shop, off the road, and do not wander about. A roadblock has
      more men. The radio repeats the car with its plate, if the guard was close enough to read it.
- [ ] Rob a fuel station: the owner is gone after you have left, the sign is dark, the pumps say why. It opens again within 30 minutes.
- [ ] Do it twice, more than two minutes apart: two soldiers at the pumps. They stop you, and find a rifle in the car.
- [ ] Wait until it is quiet: the radio says so. Stay and look at the guards: they walk away and do not vanish in front of you.

**Stopping cars**
- [ ] Stand in the road in front of a civilian car, without and with body armour: it pulls over, speeds up or turns
      round, and the driver's words show at the bottom. It does not stop for somebody who only crosses the road.
- [ ] It really stops at the roadside and stays there, and drives on after a while. Ask the driver about the road.
- [ ] Turning round: it does not get stuck. Speeding up: it does not aim at you.
- [ ] Point a gun at it, far away and close by. Once it stands, everybody gets out with raised hands, and runs when you lower
      the gun. The car starts for you, and is still there after you have driven 2 km.
- [ ] The report comes over the radio half a minute later, with the plate. Keep the gun on the driver, and it does not.

**Rides, fists and traffic**
- [ ] Stop a car without armour and weapon and pay for a lift. With a helmet the driver refuses and says why.
      The driver really gets there, without standing around for minutes.
- [ ] Payphone: a yellow car comes in a minute or two, waits, and takes two players to a fuel station. Without power the
      line is dead.
- [ ] Bus stop: the shelter stands free beside the road. The bus comes at the time the timetable says. Two players with
      different towns both get there. Somebody without the DLC can ride in it.
- [ ] Ride past a guard who stops you: the car halts, the check works, and it goes on. Nobody counts as running away.
- [ ] Put a weapon in your hands during a ride: you are put out. "Let me out here" works.
- [ ] Knock down a shop owner, a passer-by and a driver who has got out, without mods and with ACE: nobody dies, no war crime
      message, they get up again. From behind the radio call has no description.
- [ ] Take the clothes of somebody who is knocked out.
- [ ] Walk along a main road for ten minutes: how many cars pass? Frame rate with all of them around.
- [ ] Alone, run along a side road and then along a track for ten minutes each: a car should come past every two to three
      minutes, on that road, from the front and from behind. Turn off at a crossing while one is coming. Note how many came,
      and whether any stood still, left the road or took the main road instead.
- [ ] Watch the road through binoculars from a hill and in flat country: does a car appear or vanish in plain sight?
- [ ] Stand in front of such a car on a track: it stops, can be robbed and gives a lift. Run in its lane with your back to
      it, and lie in the road: it slows down and hits nobody.
- [ ] Walk along a dead end, and through the wild without a road: a car comes now and then, and then none.
- [ ] Fire at somebody next to the road: no new cars drive into the fight. Two players 2 km apart each get their own.

**Papers, ferries and people**
- [ ] Open wallet with Ctrl+Shift+I and through ACE. Check the tucked banknote, document sleeve, legible details, scrolling and two selectable IDs at 4:3 and 16:9. With no display, cash and details reach chat and choices reach the action menu.
- [ ] At a staffed roadblock and a ferry desk, watch two to four civilians, join, step out and cut in twice. Check that a known face can still be recognised.
- [ ] Raise hands in a stopped car. Check engine shutdown, the five-second exit warning, voluntary exit with hands up, then the door pull-out on a second try. Check the RPT for an undefined hands flag.
- [ ] Repeat both exits with a pistol selected and then a rifle. Confirm empty hands and the raised-hands pose locally and on a second client, including during the ID check. Lower hands immediately or fire and confirm that no delayed animation overrides that choice.
- [ ] Use the normal inventory or 0 to conceal a weapon. A holstered or packed pistol passes a pat-down. Drawing it attracts attention. A stowed rifle is found during the search. No extra action appears in the wheel or ACE menu.
- [ ] At the checkpoint, ferry and jail, watch the guard check high and low. Break sight, step away or interrupt the hold. The guard must stop and the player must still control movement.
- [ ] Reserve a ferry, miss departure, then board the next sailing of that kind. Only boarding and sailing costs cash. Lose the ferry en route and verify one refund.
- [ ] At a check [3] shows your papers and [4] offers money. Running still works while a guard searches you.
- [ ] Kill the guard who asks for a number: nobody answers. Let a teammate answer by radio instead.
- [ ] Ferry: wait in line, board, and escape without doing anything else. The trip along the coast ends on dry land.
- [ ] A dealer's weapon lies at your feet and has a fitting magazine. With RHS it is one of RHS.
- [ ] At the head of an inspection line or through the wallet at an ID check, ask privately. Buy an active post name and check it appears in the radio window. Buy a patrol time while Dispatch is waiting to make its next call. An officer within 12 m blocks payment. Search the paid officer after death.
- [ ] Expose two bribes in one district. Check the second guard, extra searches, change of inspector and new location for an exposed dealer's successor. No change should follow an interrupted report.
- [ ] Check that back-room goods run out, sales stop on a blackout, and a robbed dealer can draw only a pistol still in stock.
- [ ] Be reported twice and three times in the same car: wire on the road that can be seen in time, then cars that ram.

**Jailhouse and false calls**
- [ ] Booking, three questions, then the yard without cuffs by day. Leave it unseen: no report. Leave it seen: alarm.
- [ ] The fence of the yard has no gap, also on a slope, and does not cut into a house. The gate does not open by itself.
- [ ] Check the west gate in person. The locked wire leaf blocks passage. Unlock it with the key, cross the opening, and verify the next booking restores the barrier.
- [ ] At handover, check the replacement rechecks a flagged serial and notices one missing item from a stack. The old guard alone should recognise a face he personally saw.
- [ ] Out through a hole in the wire, with a guard's key, and with a bribe. After each, the other prisoners follow through the same gap.
- [ ] The other prisoners stand and walk, also after shots nearby, and stop when you talk to them.
- [ ] Knock out a guard from behind, without mods and with ACE. He lies there, lives, and gets up again.
- [ ] Wreck the transport. Surviving captives are out and cuffed, unbooked gear and envelopes are beside the wreck once, booked gear stays at the jailhouse. Check both vanilla and ACE.
- [ ] Let the escort call finish. The next transfer to that district gets two armed vehicles. Interrupt the call or leave no crew alive. Only a delayed search of the expected route should follow.
- [ ] A reported breakout shortens yard hours, removes unattended tools and adds a pre-yard search. During questioning, break sight or start a fight and verify the answer timer pauses.
- [ ] Speak for a silenced post, and for one that lives. Answer the question for the word with and without a codebook.
- [ ] In both modes, use all four actions in the lower radio window. Check [CODE] and [STALE?], try one stall, cut the link, and try the word after 20 seconds. No belief notification appears. Without a working mast Control stays silent.
- [ ] Have a second player use the same callsign. After two completed calls neither player can send a third until a channel shift. Walk a guard within 12 m during transmission and check for a reaction.
- [ ] Try a false sighting against a squad in contact and a false clearance during a teammate's serial check. Confirm only the original check can be cleared and a delayed objection from the registry still comes over the radio.

**Leads and the map**
- [ ] At the start the diary has no leads. The map shows shops, fuel stations and jailhouses, also for somebody who joins
      later, and the names are readable.
- [ ] Search soldiers, talk to a prisoner, eat a meal, pick up papers: a note and an orange mark with "?". Go there and look:
      it turns green. A click on the place in the diary moves the map.
- [ ] Drive up to a roadblock and a depot: each is marked once you see it, and not before. Any player can find it.
- [ ] Take a job and finish it, and miss a boat: their marks go away.
- [ ] Earn trust with a cell. Gifts alone leave the handover locked. Finish a favour or rescue the contact, then ask for an allied pickup, choose the zone and signal with smoke. Only the players aboard leave.
- [ ] Get caught with an introduction. Interrupt the guard's report and check that nothing changes. Let it finish and check serials, vehicle searches and patrols by the local port. Only a current codebook or radio warrants a channel change.
- [ ] Let the army report a stolen aircraft twice. Listen for the jet order, watch for the intercept ahead of the reported heading and break sight. Destroying the jet buys thirty minutes without another one.

**Ways out**
- [ ] The aircraft at the main airfield stands free and can take off. Boats float.
- [ ] One player escapes by boat: he watches, the other plays on, and the mission ends properly afterwards.
- [ ] Call for pickup, choose a zone, and let the helicopters be shot down. A second call works after a few minutes.
