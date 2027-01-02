# Escape Duo

A fork of [co10 Escape](https://github.com/CaptainPStar/co10_Escape) on Altis, built for RHS and ACE, with a new enemy AI. It is tuned for two players and takes up to ten. This is not the official mission, so please don't report its problems to the co10 authors.

## What is different

This is the short version. [DIFFERENCES.md](DIFFERENCES.md) compares the two point by point.

**The enemy only knows what it has seen, heard or been told.**

- A squad that spots you needs time on the radio. Kill the man calling it in and only squads within shouting distance find out.
- Gunshots carry by how loud the weapon really is. Suppressed and subsonic weapons barely carry at all.
- Bodies left in the open get found, and raise the alarm.
- The commander guesses where you went from your last heading. The guess gets worse with time, so breaking contact and changing direction works.

**Squads have roles.** One follows your trail, one gets ahead of you and lies in wait, one sweeps the other side. They search likely hiding places, not your real position.

**Patrols are already out.** A search helicopter circles the airfield between refuelling breaks. Drones and jets cross the island. After a report, the commander calls on free crews nearby first. Soldiers guarding a post stay on duty. When no suitable patrol can answer, reinforcements can come from farther away.

**A pursuit follows the reports.** A patrol car takes the first ground call. If a later sighting puts you well beyond its reach, listen for wire across the road, a car coming to ram you or an anti-tank team ahead of an armed vehicle. A reported aircraft gets an air response. A second report can bring an intercept jet. Change direction after breaking sight and they will search along the old heading.

- Aircrews can really spot you, but only in clear view. Lying down, keeping still, staying under trees and moving at night all help.
- Attack helicopters come only at the highest alert and never in the first half hour. The lobby setting "Attack helicopters" can limit them to teams of four or more, or turn them off.
- Now and then an aircraft passes on a routine flight, or a civilian car turns out to be full of enemies.
- Nobody reports a player who is down.

**Squads fight as squads.** Part of a squad pins you while the rest goes round the side that hides them best. Small squads team up. A beaten squad throws smoke, falls back and joins another.

**Clever does not mean deadly.** Aim and tactics are set separately, so a higher difficulty does not turn everyone into a sniper.

**Tuned for two, scales to ten.** More players bring bigger squads, more hunters and faster reinforcements. A team that splits up is hunted in several places. The mission adapts when somebody joins or leaves. ACE treatment is open to everybody.

**On Altis, watch the main roads.** Up to 15 squads roam on foot, and three to five military vehicles patrol the roads. Checkpoints favour through roads. Even at the start you can run into a light patrol car, an APC or a tank. The main airfield has an armoured guard. The smaller strip is more lightly defended.

**On Altis, Escape 2.0 adds more ways out and ways to hide.**

- There are three ways off the island: an aircraft from one of two guarded airfields, a boat or a scheduled ship from one of two harbours, or the allied pickup, with a choice of two landing zones. Everybody escapes for himself.
- **You start knowing nothing.** Captured papers, notes on soldiers and officers, other prisoners, talk over a meal, the radio and your own eyes bring in leads. Each one goes onto the map, orange with a question mark when you have only heard of it, and into the diary under "Opportunities / Leads". Roadblocks, depots and other posts appear once you have seen them or heard of them. Shops, fuel stations and jailhouses are on the map from the start.
- **The radio is how you read the enemy.** Take one from a soldier and listen: the whole army speaks on one channel. When they change it, yours goes quiet, and you need a fresh one: on a body, [NEW CHANNEL] marks it. A report takes eight seconds to get through, and killing the man who sends it stops it. In a fight the squads call out what they do and what they see: "Moving to flank, coming in from the west!" "He's taking cover in the house!" "They're throwing smoke!" Their friends listen too: a call that says where you are brings squads close by and the patrol car, so silence the caller or move on.
- The radio opens as a handset of its own (Ctrl+Shift+O), with a list of channels, a signal meter and the last messages.
- Count your rounds. The click of an empty gun is heard close by, and squads make use of it.
- Squads clear houses room by room, push forward in turns while the other half shoots, and go round you in an arc. Hunters look into houses on their way. You hear all of it on the radio. [LAMBS Danger](https://github.com/nk3nny/LambsDanger) is optional: with it, single soldiers react even better.
- **You start in civilian clothes.** Soldiers shoot at body armour, a helmet or a visible weapon, whatever uniform is under it. Without those you can walk past them. Guards still notice running, and some of them remember your face.
- **Change clothes to shake them off.** Get out of sight and put on other clothes from a box, a pile or a body, or take off your armour or helmet. If nobody sees it, whoever is after you loses you and searches the last place for the old outfit, and the alarm goes down a little. In front of a soldier it gains nothing, and a wanted car stays wanted.
- **Conceal weapons** with the normal inventory or press 0 to put your weapon away. Drawing a gun gives you away again. A pat-down can turn up a rifle or launcher, but misses a concealed sidearm.
- A guard who stops you wants your hands up and your papers. Use Ctrl+H to surrender, including from a stopped vehicle. Your hands stay up when you get out. Run, and there is one warning shot. Get arrested, and you end up in a jailhouse with your things in a locker outside. Loosen your cuffs bit by bit, leave the last notch of the circle for the right moment, or let a teammate cut them off. Teammates who stay near can also stop the truck that takes you there.
- **Find a shop.** Walk up to its noticeboard and press Ctrl+E for directions. Look for the owner and a table of food on the ground floor or at an outdoor stall. Press Ctrl+E at the counter to buy supplies or take work. Each meal sold takes one portion off the table. After a holdup or break-in you can grab supplies, but meals and jobs require a willing seller.
- **The island is lived in.** Every part of it has a town with a shop, work and a generator, and fuel stations sell fuel for money. A fuel can goes into your inventory, where it is called a butane canister. Earn money, find it on soldiers, or hold up the owner and keep your gun on him, because he reaches for a phone when you look away. He remembers your face. After a report the stations around shut, and soldiers stand at the shops, until it has been quiet for a while. Work pays in money, and now and then also in goods, clothes, a travel pass or news.
- **Stop a car.** Stand in the road and look at the driver, or point a gun at him. He pulls over, steps on it or turns round, and you read what he shouts. Ask him about the road ahead, or make him get out and take the car. He calls the police as soon as he finds a phone.
- **Get around without walking.** Ask a driver you have stopped for a lift, call a taxi from a payphone, or press Ctrl+E at a town's bus shelter for the timetable. Pay the driver when the bus arrives. All of them really drive, cost money, and take nobody who shows a gun, body armour or a helmet. A lift and a bus are cheap, and a taxi goes wherever you like. At a check the driver stops, and some drivers report a passenger the army is looking for.
- **No Laws of War DLC?** In the lobby, leave “Allow Laws of War DLC vehicles (including buses) and units” at No. Buses use a base-game transport truck. If you previously saved Yes, set “Parameter Load and Save” to “Use settings below and save” when changing it.
- **Use your fists.** Civilians can be knocked down without killing them, so it is no war crime. It gets you a shop without its owner, a car or a set of clothes. Hit him from behind and he can't say who it was. Others who see it call the police.
- The roads are busier, with about twice as many civilian cars. Walk along any side road or track, and every few minutes a car comes down it, to stop, rob or ride in.
- **Open wallet** with Ctrl+Shift+I to see your euros, inspect a document and choose which ID to show. A guard searching you can find the others. Wait your turn at a checkpoint or ferry desk. Ferry tickets reserve passage, with payment when you sail. Along the coast you need an ID and a ticket. To leave the island, wear a disguise and bring a travel pass too.
- **Surrendering in a vehicle.** Raise your hands when stopped, then step out. If you stay seated for five seconds, the guard can pull you out.
- **Ask to talk privately** at the head of an inspection line or through your wallet at an ID check. A willing guard can sell you his callsign or the next patrol check-in time. Wait until his colleague is out of earshot. An honest guard can report the offer.
- **Some people are only known by name.** Smugglers, the resistance and dealers remember what you did for them, and somebody else takes over when they are gone.
- **Work for a way out.** A smuggler can repay a favour with a boat passage. A resistance contact you have helped or rescued can arrange an allied pickup once you earn enough trust. Pick a landing zone and signal with smoke. Friends left behind can still find another way out.
- **Watch the coast and sky.** A guard who reports a seized introduction brings closer checks and a patrol at the local harbour. A second sighting of your aircraft can bring a jet along your last reported heading.
- **Vehicles that are reported again and again are hunted:** wire across the road, cars that ram you, launchers, patrol boats, a helicopter. All of them go by the last report, never by where you really are.
- A jet or patrol boat chasing someone else leaves your road patrol in charge. If the patrol falls behind, a later sighting can bring an anti-tank team. A pursuit car breaks off when its crew sees the driver go down.
- **Headquarters sends a patrol car first,** without weapons on it, and describes you on the radio. It calls the car now and then. When a squad calls for help over the radio, the patrol says so, drives there, and fights alongside it. Wherever it stops, all of them get out, look around on foot if nobody is fighting, check a house or two, and drive home together when it is over. If nobody answers, the heavy support comes. Leave it alone, or answer in its name.
- **Lie on the radio** in the lower part of its window. Speak for a silent post, send hunters elsewhere, answer for the registry during a teammate's check or ask for help as bait. You get two calls per name before the channel changes. When Control asks, read the word from a current codebook within 20 seconds, stall once or cut the link.
- In a jailhouse you are booked, questioned and, by day, let out into a fenced yard. Cut the wire, or knock a guard out from behind and take the key. Other prisoners run with you, and one of them may talk.
- After a transport is stopped, look beside it for the confiscated gear and envelopes. A surviving escort can call for help. If the ambush is reported, the next transfer to that district gets two armed escort vehicles. Yard time ends earlier and guards search prisoners before letting them out.
- Anything that takes time is a key you hold: cuffs, clothes, and calling for pickup. Let go and it stops.
- If the terminal at a communications centre is dark, check the generator outside. It has three minutes of backup at full charge. A long-range radio can still reach the mast without terminal power.
- For a delivery, stand beside a stopped, unlocked vehicle and press Ctrl+Shift+I to stow a parcel or take it back. Check the plate. If you are arrested, that parcel stays in the vehicle while the one on you goes into evidence. The deadline keeps running.
- Nobody runs out of breath, and by default a day lasts 45 minutes and a night 15.

**Going down works as in co10, with ACE as well.** Anything that would kill you puts you on the ground instead. You cannot be hurt there, the enemy ignores you, and you stay down until your teammate revives you, which takes 6 seconds next to you. If everybody is down, the mission is over, unless soldiers take one of you prisoner: on Altis they may do that once they have nobody left to fight. The lobby setting "View when you are down" picks co10's free camera (the default), which also circles your teammates with A and D, first person only, or first and third person.

**War-torn mode is a three-way war.** Switch it on in the lobby, and the two enemy armies fight each other as well as you.

- Each army has its own commander, alert level, mortars and reinforcements. What one of them sees or hears, the other never learns.
- They send squads to attack each other near you, hold different villages and fight over some of them.
- A squad that sees both you and its rivals goes for whoever is closer. Hunters from both armies can run into each other on your trail.
- In and around a battle your shots and the bodies you leave don't stand out. That makes it a good moment to slip past.
- Together they send one more hunting squad than in the normal mode (three more with ten players), and never more helicopters and trucks at the same time.

**Old bugs are fixed.** These came with co10's version:

- Enemies were four to five times as accurate when you came back to a place. Their aim now always follows the lobby setting.
- Squads on your trail vanished when you got about 900 m away from their village. Now they keep coming.
- The main army never patrolled villages, only the local forces did.
- Civilians ignored shots or ran towards them, never managed to report war criminals, and counted as your victims when the enemy killed them.
- Escaping with a war crime record could still end as a normal win.

- Patrol boats never appeared on Altis.

The numbers are in `Code/duo_config.sqf`, and those of Escape 2.0 in `Code/EOT/config.sqf`.

## Building

`./build.py --install` builds the missions and copies them into Arma 3's `MPMissions` folder. It needs only Python 3 and works on Mac, Windows and Linux.

`Tests/run.sh` plays an automatic scenario in the real game on a Mac and prints what the enemy did, along with any script errors.

## Playing

Everybody needs the same version of Arma 3 and, for the RHS and ACE version, the same mods from the Steam Workshop: CBA_A3, ace, RHSAFRF, RHSUSAF, RHSGREF and RHSSAF.

- **Windows:** tick the mods in the Arma 3 Launcher.
- **Mac:** there is no launcher, so the mods go in Steam's launch options as `-mod=folder;folder`. Use the Intel version of the game.

The host needs the mission file in `MPMissions`. The others download it on joining.

## Licence and credits

Released under the [APL-SA licence](https://www.bohemia.net/community/licenses/arma-public-license-share-alike), like co10 Escape: non-commercial, Arma only, same licence for anything built on it.

Original mission by Engima of Östgöta Ops. Ported to Arma 3 by Vormulac and HyperZ. co10 Escape by Captain P. Star (NeoArmageddon) and Scruffy; see `readme.md` for the full list of contributors. Some squad tactics of Escape 2.0 follow ideas of LAMBS Danger by nkenny and its contributors. None of its code is included.
