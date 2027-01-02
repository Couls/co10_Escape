# Escape Duo compared with co10 Escape

What this fork changes in [co10 Escape](https://github.com/CaptainPStar/co10_Escape), and what it leaves alone. `DUO.md` is the short version for players.

Compared with co10's `master` at commit `f006a4c` (21 December 2026). "co10" below means that version. Numbers for Escape Duo come from `Code/duo_config.sqf` and `Code/EOT/config.sqf`.

## At a glance

| | co10 Escape | Escape Duo |
|---|---|---|
| Maps and mods | More than 20 maps, many mod sets | Altis, with RHS and ACE or without mods |
| Players | Up to 10 | Up to 10, tuned for 2 |
| What the enemy reacts to | Radio reports of players it has seen | Sightings, gunshots, explosions and bodies |
| Hunting squads | Sent one by one to the same kind of search | Each has a role: follow, cut off or sweep |
| Helicopters, drones, trucks | On random timers | When somebody reports you, heavier as the alert rises |
| In a fight | Arma's standard behaviour | Squads pin, flank, fall back and regroup |
| Aim and awareness | One number for both | Set separately |
| War-torn mode | The armies shoot each other but hunt you together | Two separate armies and a three-way war |
| Ways off the island | The allied pickup | Also two airfields, two harbours and a scheduled ship |
| Listening to the enemy | No | The radio of the army, with the calls between squads in a fight |
| Clothes | Military, and the enemy shoots at you whatever you wear | Civilian at the start. Armour, a helmet or a visible weapon makes you a target (Altis) |
| Being caught | No | Challenges, ID checks, jailhouses and breaking out |
| Online statistics | Sent to co10's website by default | Removed |

## What stays the same

The way through co10's mission still works: break out of the prison, find a map, call for pickup from a communications centre, reach the landing zone and throw smoke. Ammo depots, motor pools, mortar sites, crash sites, roadblocks, patrol boats, intel, traps, civilians, weather and local statistics are all still there.

On Altis the server checks all teams together every five seconds to wake nearby garrisons. Up to 15 roadblocks favour through roads 1.5 to 2 km away and at least 1.5 km apart. Military traffic favours a light patrol car and an armoured vehicle before drawing other vehicles from the loaded armies' usual lists. The main airfield has an APC and, at normal or high enemy frequency, a tank.

## How the enemy finds you

| | co10 Escape | Escape Duo |
|---|---|---|
| Radio report | 10 seconds. Kill the soldier on the radio to stop it | 8 seconds on the air. Killing him stops it, and you can overhear it. If you carry a weapon, he goes into a house or behind something within 30 m first and tells what he saw before. In the open, getting out of his sight for 3 seconds stops it too |
| Without a radio report | The sighting stays with that squad | Squads within 300 m hear the shouting and join in |
| Gunshots | Nearby soldiers may notice, but headquarters never hears of it | Heard as far as the weapon is loud, then reported with an error that grows with distance |
| Suppressors | No special handling | About a tenth of the noise: roughly 65 m instead of 650 m for a 5.56 rifle |
| Bodies | Never reported | Found and reported |
| Where it searches | A fixed circle of 400 m around the latest report | A guess based on your last heading. It widens over time, up to 450 m |
| Memory | 10 minutes | 7 minutes |
| Level of alarm | None | An alert that rises with each report and fades when nobody finds you. It decides how many squads hunt and what support comes |

No squad or aircraft is given your real position. In co10, the leaflet drone and the civilian car full of enemies were.

## Squads

**Hunting.** co10 sends the nearest roaming squad within 1,300 m to a reported position, then another about every 30 seconds while more squads patrol than search. In Escape Duo a commander hands out roles: one squad follows your trail, one waits in ambush ahead of you, one sweeps the other side. They search likely hiding places. A team that splits up is hunted in several places.

**Fighting.** co10 leaves this to Arma. In Escape Duo part of a squad pins you while the rest goes round the side that hides them best. Small squads team up, and a beaten squad throws smoke, falls back and joins another.

**Skill.** co10's "Enemy Skill" sets one number (0.1 to 0.5) for aiming, spotting and commanding. Escape Duo keeps aim low (0.06 to 0.28) while tactics stay good at every level. On "Easy", the default, aim is 0.10 instead of 0.20.

## Helicopters, drones and trucks

| Support | co10 Escape | Escape Duo |
|---|---|---|
| Airdrop | First after 5 to 65 minutes for each army, then again within 45 | High alert |
| Drone | First after 5 to 35 minutes | Medium alert |
| Truck of soldiers | First after 10 to 40 minutes, then again after up to 45 | Medium alert |
| Armoured vehicle | First after 20 to 80 minutes | High alert |
| Search helicopter | Orbits at home between assignments and refuels between searches | On Altis the commander can redirect the standing flight. A report of an aircraft can bring it immediately |
| Attack helicopter | First after 45 to 75 minutes, whatever the team size | Highest alert only, never in the first 30 minutes. The host can limit or switch it off |
| Leaflet drone | Follows a random player | Removed |
| Civilian car with enemies inside | Drives around near you | Drives ordinary roads, or towards your last reported position |
| Routine flyover | None | Now and then, without any alert |

In co10, most of these wait for a report once their time has come, and the airdrops don't even do that. In Escape Duo:

- On Altis a ground report normally goes to an unarmed car first. The commander checks military traffic and flights already on duty before calling fresh support. Groups on other orders, groups fighting, garrisons and vehicles with players aboard are unavailable. The traffic scheduler refills vacancies. Borrowed crews can resume a road patrol when a slot is free.
- Two missed replies, a lost car or a later report at least 700 m away after 35 seconds can open a 15-minute escalation window. A reported boat or aircraft releases the road patrol immediately. HQ stops checking in with the released crew.
- Each call for support goes over the radio and says what the witness saw: "Prison escapee wearing civilian clothes, with body armour and a weapon", "Escapee is driving a white pickup truck north". It also is in your radio log.
- Only one comes at a time for two players, up to three for ten.
- They search where the enemy thinks you are, follow new reports and leave when the trail is cold.
- Destroying one keeps that kind away for 30 minutes.
- Aircrews really look for you. Lying down, keeping still, trees and darkness all help you hide.

Mortar and jet strikes work as in co10: they follow once the enemy has kept track of you for a while.

## War-torn mode

Both versions have it in the lobby, off by default. In co10 the setting only makes the two armies hostile to each other. They still share one search leader, so a sighting by one sends squads from both.

In Escape Duo:

- Each army has its own headquarters, alert, mortars and reinforcements, and learns nothing from the other.
- The armies attack each other near you, hold different villages and fight over some of them.
- A squad that sees both you and its rivals turns on whoever is closer.
- Shots and bodies in or near a battle don't give you away.
- Guns and mortars are crewed by the army that holds the place.

In our test runs, 12 to 16 soldiers died in the war in 12 minutes without mods, against 5 in 10 minutes before we reworked the mode. With RHS and ACE it was 2 to 6 in 12 minutes, against 1 in 8.

## Escape 2.0

Altis only. Other maps in the repository play without it.

**Ways out.** An aircraft counts as an escape 2.5 km beyond the coast and above 40 m, a boat 1.5 km out, both in the direction named in the leads. The ship sails 45 to 60 minutes after the start, and once more as long after that. The pickup needs 25 seconds at a terminal or with a long-range radio, lets you choose between two landing zones, and arrives after 3 to 6 minutes. If it fails, another one is possible after 3 to 5 minutes at a different place. In co10, one player's escape ends the mission for all. Here the others play on.

**Leads and the map.** Nothing is known at the start. Captured papers, notes on soldiers (about every eighth) and officers (every second), prisoners, talk over a meal, contacts, the radio and the players' own eyes tell about ways out, people and posts of the army. Each lead goes into the diary and onto the map. A roadblock or depot also appears once any player has seen it from within 300 m. Shops, fuel stations and jailhouses are marked from the start. The lobby setting for markers still applies, and "Never show markers" leaves only the diary. Players and soldiers are never marked.

**Stopping cars.** A civilian driver reacts to somebody who stands still in the road within 30 m and looks at him, and to a gun that points at him within 45 m. He pulls over, speeds up or turns round. A gun close by makes him stop most of the time, and body armour or a helmet makes him suspicious. At the roadside he waits about 20 seconds. Who is robbed gets out, raises his hands, runs, and reports the place, your clothes and his plate 20 to 50 seconds later, unless somebody still has a gun on him. Who was only threatened reports that too, without the plate. In co10 civilian cars never react.

**Rides.** They only take people without body armour, a helmet or a visible weapon. Prices are in euros, by distance in a straight line.

| | Cost | How |
|---|---|---|
| Lift | 3, and 3 a kilometre | A driver who has pulled over. Towns roughly in his direction |
| Taxi | 10, and 8 a kilometre | From a payphone that still has power. The closest towns and fuel stations, and ports you have heard of |
| Bus | 4, and 1 a kilometre | Every 7 minutes at the stop of a town. The next six towns round the island |

Ctrl+E at a shop board gives directions to the counter and bus shelter. Ground-floor shops and outdoor stalls display the meals left to buy. Use Ctrl+E at the shelter for the timetable, then at the stopped bus for fares. Buses use a base-game truck unless the host enables Laws of War vehicles and units.

They drive the whole way. When a guard challenges a passenger, the driver halts and goes on after the check. A passenger who shows a weapon or is hunted is put out. Half of the drivers report a passenger the army is looking for, with the place where he got out. If a car is stuck it tries again, is put back onto the road a little further on, and in the end you get your money back.

**Knocking civilians down.** From behind it always works. From the front, with bare hands, about three in ten get away. He sleeps for two to three minutes and then calls the police, without a description if he did not see you. A civilian within 40 m who sees it calls as well.

**Traffic.** Up to 9 civilian cars drive around two players (14 around ten), where co10 has 4, and up to 3 military vehicles (5 with ten players). A third of the civilian cars (3 of 9) is kept for the road you are on, side roads and tracks included: about every two to three minutes one drives along it past you, from the front or from behind. It comes half as often more than 1.5 km from a village, and not at all when no road is within 200 m or during a fight close by. It appears at least 450 m away out of sight, or 900 m away in the open. Trucks and vans stay off tracks. Of the other civilian drivers, about two in three pick a goal beyond a player. Cars that have passed, or that come nowhere near anybody, are removed earlier than in co10, out of sight or from 1.2 km. This works on every map.

**Radio.** One channel carries all army traffic. Calls between squads carry 3.5 km. Nearby squads and a patrol can respond to a rough place, but headquarters only gets it if a patrol completes a relay. Standard reports and orders go through communications masts. Destroying a mast leaves a blind spot. A fallen soldier's radio keeps the channel it had at death. A stolen vehicle set keeps the channel it had at theft. After a change, take a fresh radio from a body, military vehicle or dealer. A yellow [NEW CHANNEL] label marks a useful set during looting. The army warns twice without revealing the replacement frequency. Speaker mode lets nearby teammates and guards within 12 m hear the set.

**What a district learns.** Each part of the island, 3 km wide, adapts to what is reported from it, and only to that. It keeps eight kinds of trouble apart: robbery and violence by people who look harmless, false papers, silent attacks and false radio calls, fights and robberies with body armour or a helmet, fuel, bribes, jailhouses, and smuggling. Each has a level from 0 to 2, rises by one with a report, and falls by one after 20 minutes without another. Reports within two minutes count as one incident. So false papers make them ask for numbers, and not search people. What nobody reports changes nothing.

| Trouble | First report | Second report |
|---|---|---|
| Robberies without armour (`loudCiv`) | Guards stop you from 60 m instead of 45 and wait before they come closer. Posts check everybody, and search people with a bag, a vest or something on the head. You have half the time to answer. Shops want to see no bags | From 75 m. Every guard within 60 m checks and searches you. Shops close at night |
| Gunfights and robberies in armour, stolen vehicles (`loudMil`) | Two soldiers at every shop, three more at every roadblock. The radio repeats what stolen vehicles look like, and they stay wanted | Twice as many, and a machine gun at every roadblock |
| Fuel (`fuel`) | The stations of the district are shut and dark for 15 to 30 minutes, or until it has calmed down. After that they turn away people with a bad name and strangers in army vehicles. More calls about them on the radio | Two soldiers at every station, who check whoever comes to the pumps and look into the vehicle. The owner has no key for the till |

Headquarters says on the radio what has changed, and also when it is over. Extra soldiers only appear and disappear where nobody sees them. When their time is up and you are watching, they walk away first. Those who have fallen do not come back.

**Calls in a fight.** They carry 3.5 km. A squad normally leaves five seconds between calls. Urgent calls can interrupt. Soldiers need a fresh sighting to describe you running, entering a house or riding in a vehicle. They call the direction you travel, even when you aim another way. They announce pinning only when someone gets the order to fire. Calls about a place also tell their friends where to look.

**Squads in a fight.** Besides pinning and flanking, a squad of four or more can:

- clear a house within 150 m where it has seen you: up to four go in and take one room after the other, and the rest shoots at the windows
- push forward in turns, at 45 to 220 m from you
- send a man to an empty gun within 60 m

Flankers take a wider way round that keeps away from your front. Hunters may search a house where they arrive. Nobody shoots through his own men on purpose. Soldiers go behind something when bullets come close. Only one squad assaults at once with two players, and three with ten. Nobody aims better than before.

Each step has its call: at the door, going upstairs, "He's in here!", clear or breaking off, "Your turn!", half way round, the gun is manned and where it aims, or the gunner is down.

**An empty gun gives you away.** Pull the trigger without ammunition, or with a gun that ACE has jammed, and soldiers within 20 m hear the click, or within 7 m through a wall. Those who already fight you call "He's empty! Get him!" and two of them rush you. Those who knew nothing ask "Did you hear that?" and one comes to look. In a battle nobody hears it, and headquarters never does.

**LAMBS Danger** is optional. Its squad tactics stay off, because every squad has one boss, and so does its radio. What its soldiers do by themselves stays on, except while they carry out one of the tactics above. Squads also call out when one of them panics, runs away or checks a body, which LAMBS reports to other scripts. The ideas for the tactics came from LAMBS, the code didn't.

**Disguise.** Everybody starts in civilian clothes, also who joins late. What makes you a target is body armour, a helmet or a visible weapon. Their protection in the game's own data decides, so a plain chest rig and a cap are harmless, and so is a uniform alone. An army vehicle is suspicious whatever you wear. The guards of the first prison know their prisoners: outside its walls they shoot when they see one of you within 45 m. In co10 everybody is a target from the moment the escape starts.

What guards remember is clothes, armour, faces and vehicles, not you. A change of clothes, or of armour or a helmet, only counts when no enemy has seen you for 5 seconds. Then squads and aircraft lose you at once. Headquarters keeps the last place and the old outfit, so the search there goes on with at least one squad, but its alert falls by 30 points, and in the districts where you were reported the levels for harmless-looking people, armed people and false papers each fall by one. Nothing is gained when they saw it, when nobody was after you, or when the new outfit is wanted or was used for this within the last 12 minutes. A guard who knows your face still knows it. A wanted vehicle stays wanted for 20 to 30 minutes. Look at a vehicle to see its licence plate, and whether your radio has mentioned it. The number on the bumper is the same one.

**Custody.** Arrest comes after a challenge, and an ID check can still get you out of it. A jailhouse within 150 m is walked to, with the guard behind you. For one farther away a vehicle comes. With a free teammate within a kilometre it drives the whole way, so that he can stop it, and otherwise the ride is cut short. Loosening the cuffs takes 24 seconds in which no guard looks, one for each notch of the circle. The notches stay when you stop, so you can leave the last one for the right moment. If teammates within 150 m start a fight, it goes five times as fast. A free teammate next to you cuts them off in two seconds.

Stopping a transport leaves the captive cuffed and the unbooked gear beside the vehicle. A completed ambush report adds two armed vehicles on later transfers into the same district for up to 20 minutes. With no surviving caller, the overdue check uses the planned route. Jailhouse reports restrict tools and bring the evening lockup forward an hour.

At handover the incoming guard checks the physical locker against its written inventory. The post log also lists booked names, flagged serials and open local alerts for that headquarters. Personal recognition stays with the outgoing guard.

A prisoner is booked for 12 seconds and asked three questions. Good papers and no evidence get him out, and a lie against something they know keeps him in the cell. By day he goes into a fenced yard without cuffs, 15 m wide, with two to four other prisoners who walk about. A hole in the wire takes 30 seconds with bare hands and 10 with a tool. The guards have the key of the gate, and one who takes money opens it. Caught at the wire, he is warned once. If he leaves it unseen, nobody reports it. Guards change at dusk and dawn from a reserve of three, which does not grow back. The gear of a prisoner travels with him in the vehicle and only reaches the locker at the jailhouse.

**Towns and fuel.** One town in each of the 43 districts of 3 km, and every fuel station. Each has one stock and one till for buying, robbing and working. Things appear at 350 m and people at 600 m, at 8 places at once and never more than 10. Fuel costs 2 euros a litre, and pumps of the map give none for free any more. A fuel can holds 20 litres and is a thing in the inventory, which can be dropped, handed over and found on a body. Arma lets a mission add no items, so it is the butane canister of the base game, and its rounds are the fuel. On the ground it stands as a fuel can. An empty one cannot be carried, only filled where it stands. Without power pumps are worked by hand, three times as slowly. Lamps and pumps go out with the generator, and phones last three more minutes. A call for help takes eight seconds on the phone and names the place and the clothes, never where you are.

**Papers and ferries.** The wallet holds euros and documents. Guards check borrowed cards by radio and tighten checks after reports about papers. A known face is never helped by papers. Queues form at staffed roadblocks and ferry desks. Up to four ports serve off-island routes every 45 to 60 minutes and coastal hops every 15 to 25 minutes. Unused tickets roll over. The fare is collected at departure and refunded if the ferry is lost.

**Contacts.** Four smugglers, three cells of the resistance and five dealers. Trust goes from -4 to 4 for each player. Dealers pay 50 percent for ordinary goods and 40 for those of the army, a fifth less when they are nervous, and nothing for army goods while the district is on alert. One guard in five takes money, never in front of another one within 12 m.

Inspectors sell their own active callsign and the next scheduled patrol check-in. The cash stays on the guard. Reports about corruption bring another guard to inspection points and can put him in charge. An exposed dealer's successor can move towns. Back-room goods depend on local power and the shop's finite stock.

A smuggler owes you a passage after a favour. At trust 3 a cell you worked for or rescued can arrange an allied pickup. A report of seized courier papers tightens local checks and sends soldiers to sweep the shore. Only a current codebook or radio can compromise the army channel.

An intercept jet can replace the search helicopter on a repeat aircraft report. The pilot sweeps ahead of the reported heading. Losing the jet rules out a replacement for 30 minutes.

An aircraft or boat report authorises pursuit of that vehicle only. A road patrol needs a later report showing it has fallen behind before the commander upgrades a ground chase. Each sector can field one anti-tank team. Losing the whole team buys 30 minutes without a replacement. A pursuit car breaks off if its crew sees that the driver is down.

**Pursuit.** Once a patrol has been outpaced or lost, the second report of a vehicle can put wire across its route. The third can bring a pursuit car. Armed and armoured vehicles can meet a launcher team. The driver aims ahead only while seeing the reported car. Losing sight leaves the last observed route. Wire and launcher teams have regional limits. Aircraft and pursuit cars have island-wide limits. Failed deployments release their reservations.

**False calls.** A living post protests. Fresh eyewitness reports contradict false sightings and clearances. Control can demand a code word, and each name allows two calls per channel across the whole team. Control answers only over the radio. In a blind spot you hear nothing. A single mast gives a bearing within 40 degrees, and two or more narrow it to 22 degrees.

**Concealment.** Guards look for a gun in your hands. Putting it away with 0 or storing it in your inventory conceals it. Pat-downs find stowed long guns but miss hidden pistols. The inspector checks high and low while the player can move or draw. Ferry inspections, checkpoint searches and searches before yard time share these rules.

**Shops after a robbery.** For 90 seconds the shelves are open for looting. A meal, a lead over dinner, paid work and personal favours require a willing owner.

**Deliveries.** A parcel can travel in your pocket or in a vehicle. Arrest puts only carried parcels in evidence. The delivery deadline still runs while you are inside.

**RHS and ACE.** Dealers sell, and pursuers drive, what the lists of the loaded version contain. ACE Refuel has a hose at every pump of the map that never runs dry, so those are closed for ACE as well. ACE would kill soldiers who are knocked out, because this mission lets no wounded ones lie around, so it is allowed for that one soldier only. Shops sell ACE's bandages and water when ACE is loaded, and the actions are also in ACE's self-interaction menu.

**Controls.** Hands can also be raised in a vehicle that stands still. The engine goes off, and the guard comes to your door and pulls you out. The radio is a window for listening and for speaking, everything else with choices is a drawer at the right, and what takes time is a key you hold.

## Going down and reviving

The idea is co10's: you go down instead of dying, a teammate revives you, and the mission ends when everybody is down. On Altis, guards may take you prisoner first.

- **With ACE it works the same way.** co10 relies on settings that current ACE versions no longer have, and threw a script error when a player went down. Here you never die of wounds or wake up by yourself. Reviving takes 6 seconds.
- **Treatment is open to everybody**, because a small team has no spare medic.
- **You may wake up as a prisoner (Altis).** Six times out of ten, soldiers want you alive. Once those near you have seen no other player for a while, one of them comes, gets you on your feet and arrests you. As long as that can happen, the mission goes on even if everybody is down.
- **Nobody reports a downed player,** so no squads or helicopters come for somebody waiting for help.
- **The view is a lobby setting** with three choices: co10's free camera (default), first person only, or first and third person. co10 has no first-person-only choice.

## Number of players

Both versions match squad size to the team by default. co10 keeps everything else fixed. Escape Duo scales it, also when somebody joins or leaves:

| | co10 | 2 players | 10 players |
|---|---|---|---|
| Roaming squads on Altis | 15 | 15 | 15 |
| Military vehicles on the roads | 3 | 3 | 5 |
| Squads hunting at once | No fixed limit | 3 | 7 |
| Places the enemy keeps track of | No limit | 3 | 5 |
| Support at once | No limit | 1 | 3 |
| Break after a fight without new roaming squads on Altis | None | None | None |
| Before armour roams on Altis | No wait | No wait | No wait |

On Altis, roaming patrols normally spawn 800 to 1,500 metres away. Villages follow the lobby density and their area. Communications centres have six squads, ammunition depots four, motor pools five and roadblocks two. Below 30 server FPS the scheduler spaces new patrols at least 15 seconds apart in each pool once two groups are out, and newly visited villages start with at most two squads. Other maps keep the smaller patrol budgets and early armour grace period.

## RHS

- Items that no longer exist in current RHS were replaced.
- RHS rifles have much lower noise values than the base game's, which left the enemy nearly deaf. Loudness now also depends on the power of the bullet.

## Lobby settings

- **New:** "Attack helicopters" (never, teams of four or more, everyone but rare).
- **Changed:** "View when you are down", with three choices. "Time Multiplier" has a new default: on Altis, 45-minute days and 15-minute nights.
- **Removed:** "Send statistics at mission end".

## Bugs of co10 fixed here

- Enemies were four to five times as accurate on your second visit to a place, whatever the lobby setting.
- Squads on your trail were deleted about 900 m from their village.
- The main army never patrolled villages.
- A squad that had been sent into a building could freeze later, in the middle of a hunt.
- Civilians ignored shots or ran towards them, and could never report war criminals.
- Civilians killed by the enemy counted as your war crimes.
- Escaping with a war crime record could still show the normal win.
- One piece of intel could be spent twice on the same place.
- Roadblocks on dead-end roads were left half built, and the roadblock settings did nothing.
- Traps could hang the game far out at sea.
- Patrol boats never appeared on Altis, because all their zones there are rectangles and the script only took ellipses.
- Two places created at the same moment could get the same number.

## Performance and code

- **Less code:** the scripts in `Code/` went from about 25,700 lines to 15,300, including the new enemy AI. Escape 2.0 adds about 11,700. Functions that nothing called are gone, and extraction, supply crates, patrols and radio reports exist once instead of in several copies.
- **Fewer things running:** one loop replaces 642 map triggers, and squads in buildings no longer leave scripts behind.
- **Faster start:** without mods, ammo depots are ready in about 1.5 seconds instead of 5.
- **Frame rate:** not compared, so we make no claim about it.
- **Building:** `build.py` runs on Mac, Windows and Linux. co10's `compile.py` is made for Windows.
- **Testing:** `Tests/run.sh` has 16 test scenarios that run in the real game, all but one of them automatic. co10 has no automatic tests. `Tests/eot/` checks Escape 2.0 and can start a dedicated server with a headless client.

## Limits of this fork

- Towns, fuel, papers, ferries, contacts, pursuit, the yard and false radio calls are new and have only been checked by reading the code and running their rules outside the game. Nobody has played them yet, with or without RHS and ACE.
- Whether fuel cans behave in the inventory as they should, and what ACE makes of them, has only been worked out from the reference. ACE's repacking may add up to a litre when it is broken off half way.
- A communications centre uses a generator wherever a safe pad exists. The terminal has three minutes of backup when charged. The mast still relays radio calls during a blackout. The dealers' lists, the ACE parts and the ground for shops in steep villages need a look in the game first.
- The earlier parts of Escape 2.0 have run on a dedicated server, with and without LAMBS, where 39 of 41 checks passed. The other two need a headless client, which didn't connect. The checks with a human player, alone and in a team, are not complete.
- Only the two Altis missions are built and tested. Files for other maps and mods are still in the repository, but haven't been played with the new code.
- As of 1 January 2027, a hosted game has been tested with one real player and the normal mode. The war-torn mode has only been tested automatically, and a game with two real players hasn't been tested.
- Later changes in co10 take more work to merge, because many shared files were rewritten.
