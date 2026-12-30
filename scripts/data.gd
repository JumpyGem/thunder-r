extends Node
## Static game data: militaries, ranks, jobs, weapons, vehicles, items.

const THUNDER := 0
const FACTIONS := [
	{"name": "Thunder", "leader": "Bramblestar", "deputy": "Firestar", "center": Vector2(0, 0), "col": Color("d9a520"), "camo": Color("3f5a34"), "camo2": Color("2c3f26"),
	 "land": "thick oak and pine forest", "towns": ["Fourtrees", "Sunningrocks"], "soldiers": ["Scrollflight", "Graystripe", "Sandstorm", "Cloudtail", "Brightheart", "Dustpelt", "Squirrelflight", "Leafpool", "Lionblaze", "Cinderheart"]},
	{"name": "Sky", "leader": "Leafstar", "deputy": "Hawkwing", "center": Vector2(16000, 0), "col": Color("4aa3df"), "camo": Color("b39a6b"), "camo2": Color("8d7547"),
	 "land": "dry sandstone country cut by a deep gorge", "towns": ["Gorge End", "Redcliff"], "soldiers": ["Sharpclaw", "Cherrytail", "Sparrowpelt", "Waspwhisker", "Plumwillow", "Macgyver"]},
	{"name": "Wind", "leader": "Tallstar", "deputy": "Onewhisker", "center": Vector2(-16000, 0), "col": Color("d8d8c8"), "camo": Color("8a8f55"), "camo2": Color("6b6f40"),
	 "land": "open rolling moorland", "towns": ["Moorgate", "Outlook Rock"], "soldiers": ["Crowfeather", "Ashfoot", "Tornear", "Webfoot", "Nightcloud", "Breezepelt"]},
	{"name": "River", "leader": "Mistystar", "deputy": "Reedwhisker", "center": Vector2(0, 16000), "col": Color("2f7f9f"), "camo": Color("4d7068"), "camo2": Color("35504b"),
	 "land": "river valleys and reed beds", "towns": ["Reedford", "Stepping Stones"], "soldiers": ["Mothwing", "Hawkfrost", "Mosspelt", "Blackclaw", "Willowshine", "Mintfur"]},
	{"name": "Shadow", "leader": "Blackstar", "deputy": "Russetfur", "center": Vector2(0, -16000), "col": Color("6a4c93"), "camo": Color("3d4238"), "camo2": Color("282b27"),
	 "land": "dark pine marsh", "towns": ["Marshhollow", "Carrion Cross"], "soldiers": ["Littlecloud", "Rowanclaw", "Tawnypelt", "Oakfur", "Cedarheart", "Smokefoot"]},
]
const RANKS := ["Trainee", "Soldier", "Officer", "General", "Deputy", "Commander"]
const SUFFIXES := ["heart", "claw", "pelt", "fur", "storm", "flight", "stripe", "whisker", "tail", "blaze", "foot", "wing", "fang", "leap"]
const ROLES := ["Infantry", "Medic", "Pilot", "Tank crew", "Engineer", "Spy", "Scout"]
const ROLE_INFO := {"Infantry": "Guards and fights on foot", "Medic": "Heals the wounded", "Pilot": "Flies helicopters and jets", "Tank crew": "Drives the tanks", "Engineer": "Fixes things and drives trucks", "Spy": "Sneaks into other bases", "Scout": "Explores and patrols the border"}
const JOB_GROUPS := {"Guard": ["Gate guard", "Checkpoint guard"], "Patrol and fly": ["Border patrol", "Air recon", "Scout and map", "Steal intel"], "Help people": ["Ambulance call", "Helicopter rescue", "Hospital rounds"],
	"Work on the base": ["Mess hall cook", "Mechanic", "Supply run", "Runway cleaning", "Wash vehicles", "Clean buildings", "Weapons training"]}
const PERSONALITY := {
	"Firestar": ["Loyalty first. Thunder looks after its own.", "I'll take the dawn patrol myself if we're short.", "Keep your head. Courage without sense gets people hurt."],
	"Scrollflight": ["I wrote it all down. Someone has to.", "Did you hear? Border's been quiet. Too quiet."],
	"Graystripe": ["Is the mess hall open yet?", "Firestar and I go way back. Best friend a soldier could have."],
	"Sandstorm": ["Stand up straight. You're on duty.", "I could outshoot you half asleep."],
	"Cloudtail": ["Rules, rules, rules. Fine, I'm going.", "Don't tell me you believe the old stories."],
	"Brightheart": ["Scars heal. Come and see me if yours don't.", "Train to your strengths, not theirs."],
	"Dustpelt": ["Who left this kit out? Unbelievable.", "Hmph. You'll do."],
	"Squirrelflight": ["Race you to the gate!", "Orders are more like suggestions, right?"],
	"Leafpool": ["You look tired. Eat something, then sleep.", "The medics always have a bed for you."],
	"Lionblaze": ["Put me at the front. I can take it.", "Sky won't try anything while I'm on the wall."],
	"Cinderheart": ["Slow is smooth, smooth is fast.", "Need a hand with that?"],
}
## People made for this game. Captains lead their military's border squad.
const CAST := [
	{"fac": 0, "name": "Captain Idris Vane", "rank": 2, "role": "Scout", "squad": true, "look": {"skin": "8d5a3b", "hair": "17130f", "style": "crop", "eyes": "3a2a1c", "hat": "cap"}, "lines": ["Twelve years on this border. I know every tree by name.", "If the birds go quiet, so do we.", "Bring a warm coat next time. The track doesn't care how brave you are."]},
	{"fac": 0, "name": "Nova Kestrel", "rank": 2, "role": "Pilot", "look": {"skin": "e6b48c", "hair": "c23b6b", "style": "ponytail", "eyes": "3f7a4a", "hat": "cap"}, "lines": ["Everything looks peaceful from ten thousand feet.", "Give me a runway and a coffee. In that order.", "I don't crash. I land with enthusiasm."]},
	{"fac": 0, "name": "Doc Halloway", "rank": 3, "role": "Medic", "look": {"skin": "f0c9a4", "hair": "b9bcc0", "style": "bun", "eyes": "2f5f86", "hat": "none"}, "lines": ["Sit. Stay. You're no use to anyone bleeding.", "I've stitched up half this base. The other half is overdue.", "Eat a vegetable. That's a medical order."]},
	{"fac": 0, "name": "Rook Tanner", "rank": 1, "role": "Engineer", "look": {"skin": "a9714b", "hair": "5a3a20", "style": "braid", "eyes": "6a6f74", "hat": "cap"}, "lines": ["If it has an engine, I can make it louder.", "Who's been riding the clutch on truck two?", "Don't touch that. Or that. Hands in pockets, actually."]},
	{"fac": 1, "name": "Captain Sable Orrin", "rank": 2, "role": "Scout", "squad": true, "look": {"skin": "7a4c30", "hair": "2b1d14", "style": "braid", "eyes": "3a2a1c"}, "lines": ["The gorge has eyes. Most of them are mine.", "You have some nerve coming here."]},
	{"fac": 1, "name": "Major Dray Vex", "rank": 3, "role": "Infantry", "look": {"skin": "e6b48c", "hair": "d8d8d8", "style": "crop", "eyes": "6a6f74"}, "lines": ["Thunder has gone soft. Everyone can see it.", "One day that forest will fly our flag."]},
	{"fac": 2, "name": "Captain Perrin Holt", "rank": 2, "role": "Scout", "squad": true, "look": {"skin": "f0c9a4", "hair": "b8863c", "style": "short", "eyes": "2f5f86"}, "lines": ["You can see trouble coming for miles up here. That's the point.", "Try to keep up."]},
	{"fac": 3, "name": "Captain Maren Tull", "rank": 2, "role": "Scout", "squad": true, "look": {"skin": "d9a47a", "hair": "2b1d14", "style": "long", "eyes": "3f7a4a"}, "lines": ["The river remembers who crosses it.", "Mind the reeds. They're deeper than they look."]},
	{"fac": 4, "name": "Captain Corvin Ash", "rank": 2, "role": "Scout", "squad": true, "look": {"skin": "f0c9a4", "hair": "17130f", "style": "ponytail", "eyes": "6a6f74"}, "lines": ["You didn't hear me. Good. Neither will they.", "Allies, for now. Let's both enjoy it."]},
]
## slot: 0 rifle, 1 sidearm, 2 melee. v = muzzle velocity m/s, rec = recoil degrees.
const WEAPONS := {
	"M4A1": {"price": 1400, "dmg": 34, "rpm": 780, "mag": 30, "v": 880.0, "rec": 0.75, "spread": 0.25, "auto": true, "reload": 2.2, "zoom": 45.0, "len": 0.75, "slot": 0},
	"AK-47": {"price": 1100, "dmg": 42, "rpm": 600, "mag": 30, "v": 715.0, "rec": 1.25, "spread": 0.45, "auto": true, "reload": 2.5, "zoom": 48.0, "len": 0.8, "slot": 0},
	"MP5": {"price": 900, "dmg": 24, "rpm": 800, "mag": 30, "v": 400.0, "rec": 0.45, "spread": 0.6, "auto": true, "reload": 2.0, "zoom": 52.0, "len": 0.55, "slot": 0, "snd": "smg"},
	"M249": {"price": 3200, "dmg": 34, "rpm": 850, "mag": 100, "v": 915.0, "rec": 0.9, "spread": 0.7, "auto": true, "reload": 5.5, "zoom": 50.0, "len": 0.95, "slot": 0},
	"M24": {"price": 2800, "dmg": 95, "rpm": 45, "mag": 5, "v": 790.0, "rec": 3.5, "spread": 0.03, "auto": false, "reload": 3.6, "zoom": 12.0, "len": 1.05, "slot": 0, "snd": "sniper", "scope": true, "single": true},
	"M9": {"price": 450, "dmg": 26, "rpm": 350, "mag": 15, "v": 380.0, "rec": 1.1, "spread": 0.5, "auto": false, "reload": 1.6, "zoom": 60.0, "len": 0.2, "slot": 1},
	"Glock 17": {"price": 500, "dmg": 25, "rpm": 400, "mag": 17, "v": 375.0, "rec": 1.0, "spread": 0.55, "auto": false, "reload": 1.5, "zoom": 60.0, "len": 0.19, "slot": 1},
	"SCAR-H": {"price": 3900, "dmg": 48, "rpm": 600, "mag": 20, "v": 800.0, "rec": 1.15, "spread": 0.22, "auto": true, "reload": 2.4, "zoom": 45.0, "len": 0.85, "slot": 0},
	"P90": {"price": 2600, "dmg": 25, "rpm": 900, "mag": 50, "v": 715.0, "rec": 0.42, "spread": 0.5, "auto": true, "reload": 2.6, "zoom": 50.0, "len": 0.5, "slot": 0, "snd": "smg"},
	"M1014": {"price": 2100, "dmg": 15, "rpm": 190, "mag": 7, "v": 400.0, "rec": 3.0, "spread": 0.3, "auto": false, "reload": 3.6, "zoom": 58.0, "len": 0.9, "slot": 0, "snd": "shotgun", "pellets": 9, "single": true},
	"M82": {"price": 9500, "dmg": 150, "rpm": 85, "mag": 10, "v": 850.0, "rec": 4.6, "spread": 0.03, "auto": false, "reload": 4.0, "zoom": 10.0, "len": 1.3, "slot": 0, "snd": "heavy", "scope": true, "armour": 3.5},
	"Desert Eagle": {"price": 1900, "dmg": 58, "rpm": 230, "mag": 7, "v": 470.0, "rec": 2.4, "spread": 0.4, "auto": false, "reload": 1.8, "zoom": 58.0, "len": 0.27, "slot": 1, "snd": "magnum"},
	"Sword": {"price": 600, "dmg": 60, "rpm": 85, "mag": 0, "v": 0.0, "rec": 0.0, "spread": 0.0, "auto": false, "reload": 0.0, "zoom": 75.0, "len": 0.85, "slot": 2},
}
const ITEMS := {
	"Bandage": {"price": 25, "heal": 35}, "Grenade": {"price": 120}, "Ammo box": {"price": 60},
	"Sandwich": {"price": 8, "food": 30}, "Apple": {"price": 2, "food": 10}, "Ready meal": {"price": 14, "food": 50}, "Coffee": {"price": 4, "food": 3, "rest": 12},
	"Repair kit": {"price": 90},
}
## One plain sentence about everything you can carry.
const ABOUT := {
	"Bandage": "Heals 35 health. Press H at any time to use one.", "Grenade": "Throw it with G, then get behind something. It goes off after a few seconds.", "Ammo box": "Tops up the ammunition for every gun you carry. Used as soon as you buy it.",
	"Sandwich": "A good meal. Fills 30 food.", "Apple": "A quick snack. Fills 10 food.", "Ready meal": "Army food. Fills 50 food.", "Coffee": "Wakes you up. Gives 12 rest.", "Repair kit": "Fixes a damaged vehicle. Stop, sit in it and hold E.",
	"M4A1": "The army's standard rifle. Good at everything.", "AK-47": "Hits harder than the M4 but kicks more.", "MP5": "Light and steady. Best up close.", "M249": "A machine gun with a huge belt. Slow to reload.", "M24": "A quiet, careful sniper rifle. Loads one round at a time.",
	"M9": "The standard pistol.", "Glock 17": "A quick pistol with a big magazine.", "Sword": "Silent, for close up.", "SCAR-H": "A heavy rifle that hits hard. Small magazine.", "P90": "50 rounds and very fast. Best up close.",
	"M1014": "A shotgun. Deadly close up, weak far away.", "M82": "A giant sniper rifle. Good against vehicles too.", "Desert Eagle": "Slow but very powerful pistol.",
	"Hopper": "Small, cheap and easy to park.", "Marlowe Estate": "A roomy family car.", "Vantiro GT": "A curvy supercar with the engine behind you.", "Corsa Nera S": "Low, sharp and very fast.", "Toro Furia": "All angles, with a giant wing.", "Manta 427": "A classic with a long bonnet and stripes.", "Kestrel 600": "A quick road bike.",
	"Pip": "Tiny, round and cheerful. The cheapest car there is.", "Taxi": "Bright yellow, with a sign on the roof.", "Volta": "Electric. Quiet, smooth and surprisingly quick.", "Regent": "Long, grand and made for being driven around in.", "Hopper RS": "The little Hopper with a wing and a lot more power.",
	"Cielo Spyder": "Open top, for sunny days.", "Brawler 70": "A muscle car. Loves burnouts.", "Astore V12": "Twelve cylinders under glass, and a cabin in cream leather.", "Zenith": "The fastest car money can buy.", "Ridgeback": "Goes anywhere. Hardly slows down off the road.", "Drover": "A tough pickup with a load bed.", "Sandflea": "A dune buggy. No doors, no windows, lots of sliding.",
	"Trailhand quad": "Four fat tyres and no roof.", "Dash 50": "A little town scooter.", "Mudlark 250": "A dirt bike that is happy on grass and sand.", "Outrider": "A long, low cruiser for the open road.", "Streak 1000": "A racing bike for the road. Hold on tight.",
	"Parcel van": "Shelves of parcels in the back.", "Ice cream van": "Yes, that is a giant cone on the roof.", "Hauler lorry": "A big box lorry.", "City bus": "Room for you and 15 friends.", "Fire engine": "Ladder, hoses and flashing lights. Seats six.",
	"Rug": "A warm rug for the floor.", "Television": "For the living room wall.", "Bookshelf": "Full of books.", "Plant": "A bit of green.", "Armchair": "The best seat in the house.", "Guitar": "Looks good in a corner.",
}
const FURNISHINGS := {"Rug": 150, "Television": 600, "Bookshelf": 260, "Plant": 60, "Armchair": 320, "Guitar": 280}
## kind: car, bike, tank, heli, jet, boat. top speed in m/s.
const VEHICLES := {
	"Hopper": {"cls": "Everyday cars", "kind": "car", "price": 6500, "top": 38.0, "acc": 6.0, "size": Vector3(1.7, 1.45, 3.8), "hp": 220, "seats": 4, "col": Color("b8483c")},
	"Marlowe Estate": {"cls": "Everyday cars", "kind": "car", "price": 14000, "top": 46.0, "acc": 7.5, "size": Vector3(1.85, 1.5, 4.7), "hp": 260, "seats": 4, "col": Color("5d7183")},
	"Vantiro GT": {"cls": "Sports and supercars", "kind": "car", "v10": "road", "gears": 6, "price": 95000, "top": 85.0, "acc": 11.5, "size": Vector3(2.01, 1.22, 4.64), "hp": 260, "seats": 2, "col": Color("c8161d"), "sport": true},
	"Corsa Nera S": {"cls": "Sports and supercars", "kind": "car", "v10": "smooth", "gears": 6, "price": 160000, "top": 96.0, "acc": 13.0, "size": Vector3(2.04, 1.16, 4.76), "hp": 260, "seats": 2, "col": Color("1c1c22"), "sport": true},
	"Toro Furia": {"cls": "Sports and supercars", "kind": "car", "v10": "scream", "gears": 7, "price": 340000, "top": 100.0, "acc": 13.5, "size": Vector3(2.04, 1.16, 4.76), "hp": 260, "seats": 2, "col": Color("7ed321"), "sport": true},
	"Manta 427": {"cls": "Sports and supercars", "kind": "car", "v10": "deep", "gears": 6, "price": 78000, "top": 80.0, "acc": 11.0, "size": Vector3(1.97, 1.25, 4.56), "hp": 260, "seats": 2, "col": Color("0f4fb5"), "sport": true},
	"Pip": {"kind": "car", "price": 3200, "top": 31.0, "acc": 5.0, "size": Vector3(1.52, 1.42, 3.32), "hp": 180, "seats": 4, "col": Color("8fc7c0"), "cls": "Everyday cars"},
	"Taxi": {"kind": "car", "price": 15500, "top": 47.0, "acc": 7.5, "size": Vector3(1.85, 1.6, 4.7), "hp": 260, "seats": 4, "col": Color("f2b91d"), "cls": "Everyday cars"},
	"Volta": {"kind": "car", "gears": 1, "price": 42000, "top": 66.0, "acc": 12.5, "size": Vector3(1.9, 1.43, 4.76), "hp": 280, "seats": 4, "col": Color("3f5a6e"), "cls": "Everyday cars"},
	"Regent": {"kind": "car", "price": 185000, "top": 62.0, "acc": 8.5, "size": Vector3(1.96, 1.64, 5.6), "hp": 420, "seats": 4, "col": Color("3a1220"), "cls": "Everyday cars"},
	"Hopper RS": {"kind": "car", "price": 24000, "top": 62.0, "acc": 11.0, "size": Vector3(1.7, 1.52, 3.8), "hp": 240, "seats": 4, "col": Color("1f5fd0"), "sport": true, "cls": "Sports and supercars"},
	"Cielo Spyder": {"kind": "car", "price": 31000, "top": 58.0, "acc": 9.5, "size": Vector3(1.75, 1.2, 4.02), "hp": 220, "seats": 2, "col": Color("b3121d"), "sport": true, "cls": "Sports and supercars"},
	"Brawler 70": {"kind": "car", "price": 52000, "top": 70.0, "acc": 10.5, "size": Vector3(1.93, 1.32, 4.84), "hp": 320, "seats": 2, "col": Color("e8641b"), "sport": true, "cls": "Sports and supercars"},
	"Astore V12": {"kind": "car", "v10": "scream", "gears": 7, "price": 480000, "top": 106.0, "acc": 14.2, "size": Vector3(2.04, 1.12, 4.71), "hp": 260, "seats": 2, "col": Color("15606e"), "sport": true, "cls": "Sports and supercars"},
	"Zenith": {"kind": "car", "v10": "race", "gears": 7, "price": 750000, "top": 112.0, "acc": 15.0, "size": Vector3(2.04, 1.2, 4.53), "hp": 260, "seats": 2, "col": Color("8f989f"), "sport": true, "cls": "Sports and supercars"},
	"Ridgeback": {"kind": "car", "price": 38000, "top": 45.0, "acc": 7.5, "size": Vector3(1.95, 2.05, 4.7), "hp": 420, "seats": 4, "col": Color("5f6b3a"), "offroad": true, "cls": "Off-road"},
	"Drover": {"kind": "car", "price": 29000, "top": 47.0, "acc": 7.5, "size": Vector3(1.96, 1.86, 5.5), "hp": 420, "seats": 4, "col": Color("8c2f23"), "offroad": true, "cls": "Off-road"},
	"Sandflea": {"kind": "car", "price": 12500, "top": 44.0, "acc": 10.0, "size": Vector3(1.8, 1.75, 3.4), "hp": 200, "seats": 2, "col": Color("f0a51e"), "offroad": true, "sport": true, "cls": "Off-road"},
	"Trailhand quad": {"kind": "car", "price": 5400, "top": 30.0, "acc": 8.0, "size": Vector3(1.15, 1.15, 1.95), "hp": 150, "seats": 2, "col": Color("c23a22"), "offroad": true, "cls": "Off-road"},
	"Dash 50": {"kind": "bike", "price": 1900, "top": 24.0, "acc": 6.0, "size": Vector3(0.6, 1.15, 1.75), "hp": 90, "seats": 2, "col": Color("7fc4b2"), "cls": "Bikes"},
	"Mudlark 250": {"kind": "bike", "price": 4600, "top": 40.0, "acc": 12.0, "size": Vector3(0.6, 1.25, 2.1), "hp": 110, "seats": 2, "col": Color("2f9e3f"), "offroad": true, "cls": "Bikes"},
	"Outrider": {"kind": "bike", "price": 16500, "top": 54.0, "acc": 10.0, "size": Vector3(0.7, 1.15, 2.4), "hp": 150, "seats": 2, "col": Color("1b1b20"), "cls": "Bikes"},
	"Streak 1000": {"kind": "bike", "price": 21000, "top": 88.0, "acc": 17.0, "size": Vector3(0.6, 1.2, 2.1), "hp": 110, "seats": 2, "col": Color("d3222a"), "cls": "Bikes"},
	"Parcel van": {"kind": "car", "price": 22000, "top": 40.0, "acc": 6.0, "size": Vector3(2.2, 2.6, 5.6), "hp": 380, "seats": 2, "col": Color("2a6f78"), "cls": "Vans, trucks and buses"},
	"Ice cream van": {"kind": "car", "price": 26000, "top": 34.0, "acc": 5.0, "size": Vector3(2.2, 3.3, 5.6), "hp": 380, "seats": 2, "col": Color("e3cfa6"), "cls": "Vans, trucks and buses"},
	"Hauler lorry": {"kind": "car", "price": 48000, "top": 32.0, "acc": 4.5, "size": Vector3(2.5, 3.3, 7.5), "hp": 650, "seats": 2, "col": Color("2456a6"), "cls": "Vans, trucks and buses"},
	"City bus": {"kind": "car", "price": 65000, "top": 30.0, "acc": 4.0, "size": Vector3(2.5, 2.95, 9.6), "hp": 700, "seats": 16, "col": Color("b8322a"), "cls": "Vans, trucks and buses"},
	"Fire engine": {"kind": "car", "price": 90000, "top": 40.0, "acc": 6.0, "size": Vector3(2.5, 3.1, 8.0), "hp": 800, "seats": 6, "col": Color("c81e1e"), "lights": true, "cls": "Vans, trucks and buses"},
	"Executive helicopter": {"kind": "heli", "price": 0, "top": 75.0, "acc": 9.0, "size": Vector3(2.1, 3.2, 10.6), "hp": 600, "seats": 6, "col": Color("23262b"), "trim": Color("c9a24a")},
	"Kestrel 600": {"cls": "Bikes", "kind": "bike", "price": 7800, "top": 66.0, "acc": 14.0, "size": Vector3(0.6, 1.1, 2.1), "hp": 110, "seats": 2, "col": Color("2b6cb0")},
	"Patrol 4x4": {"kind": "car", "price": 0, "top": 36.0, "acc": 7.0, "size": Vector3(2.1, 2.05, 4.6), "hp": 500, "seats": 4, "mil": true, "offroad": true},
	"Supply truck": {"kind": "car", "price": 0, "top": 27.0, "acc": 4.0, "size": Vector3(2.5, 2.95, 7.2), "hp": 600, "seats": 2, "mil": true, "truck": true, "offroad": true},
	"Ambulance": {"kind": "car", "price": 0, "top": 40.0, "acc": 6.5, "size": Vector3(2.2, 2.6, 5.6), "hp": 350, "seats": 4, "mil": true, "van": true, "col": Color("e8e8e4")},
	"Police car": {"kind": "car", "price": 0, "top": 60.0, "acc": 9.0, "size": Vector3(1.85, 1.5, 4.7), "hp": 400, "seats": 4, "col": Color("e9ebee"), "police": true},
	"Main battle tank": {"kind": "tank", "price": 0, "top": 18.0, "acc": 4.0, "size": Vector3(3.6, 2.4, 7.5), "hp": 2500, "seats": 3, "mil": true, "offroad": true},
	"Light tank": {"kind": "tank", "price": 0, "top": 22.0, "acc": 5.5, "size": Vector3(2.9, 2.1, 5.8), "hp": 1400, "seats": 3, "mil": true, "offroad": true},
	"Utility helicopter": {"kind": "heli", "price": 0, "top": 70.0, "acc": 9.0, "size": Vector3(2.5, 3.7, 12.6), "hp": 700, "seats": 6, "mil": true},
	"Attack helicopter": {"kind": "heli", "price": 0, "top": 82.0, "acc": 12.0, "size": Vector3(2.6, 3.5, 11.8), "hp": 800, "seats": 2, "mil": true, "gun": true},
	"Fighter jet": {"kind": "jet", "price": 0, "top": 240.0, "acc": 24.0, "size": Vector3(9.0, 3.6, 13.0), "hp": 600, "seats": 1, "mil": true, "gun": true},
	"Viper light fighter": {"kind": "jet", "price": 0, "top": 235.0, "acc": 25.0, "size": Vector3(8.4, 3.6, 12.6), "hp": 500, "seats": 1, "mil": true, "gun": true},
	"Viper twin-seat": {"kind": "jet", "price": 0, "top": 228.0, "acc": 24.0, "size": Vector3(8.4, 3.6, 12.6), "hp": 520, "seats": 2, "mil": true, "gun": true},
	"Arrow interceptor": {"kind": "jet", "price": 0, "top": 310.0, "acc": 27.0, "size": Vector3(9.2, 3.8, 15.2), "hp": 560, "seats": 1, "mil": true, "gun": true},
	"Titan heavy fighter": {"kind": "jet", "price": 0, "top": 265.0, "acc": 24.0, "size": Vector3(12.4, 4.0, 15.4), "hp": 900, "seats": 1, "mil": true, "gun": true},
	"Shade stealth jet": {"kind": "jet", "price": 0, "top": 250.0, "acc": 23.0, "size": Vector3(9.1, 3.2, 13.0), "hp": 540, "seats": 1, "mil": true, "gun": true, "stealth": true},
	"Boar ground attacker": {"kind": "jet", "price": 0, "top": 170.0, "acc": 15.0, "size": Vector3(14.4, 3.8, 14.6), "hp": 1300, "seats": 1, "mil": true, "gun": true, "ground": true},
	"Cargo plane": {"kind": "jet", "price": 0, "top": 140.0, "acc": 13.0, "size": Vector3(20.0, 5.0, 18.0), "hp": 1200, "seats": 6, "mil": true, "cargo": true},
	"Island airliner": {"kind": "jet", "price": 0, "top": 150.0, "acc": 9.0, "size": Vector3(24.0, 6.0, 25.0), "hp": 900, "seats": 0, "col": Color("eef1f3"), "civil": true},
	"Wren two-seater": {"kind": "jet", "price": 0, "top": 60.0, "acc": 6.0, "size": Vector3(10.0, 2.6, 7.6), "hp": 200, "seats": 0, "col": Color("f3efe4"), "civil": true},
}
## Each military fields a different motor pool.
## What each armed machine carries when full.
const ARMS := {
	"Fighter jet": [["Cannon", 500], ["Missiles", 6], ["Flares", 12]],
	"Viper light fighter": [["Cannon", 450], ["Missiles", 4], ["Flares", 12]],
	"Viper twin-seat": [["Cannon", 400], ["Missiles", 4], ["Flares", 12]],
	"Arrow interceptor": [["Cannon", 300], ["Missiles", 8], ["Flares", 14]],
	"Titan heavy fighter": [["Cannon", 700], ["Missiles", 10], ["Flares", 16]],
	"Shade stealth jet": [["Cannon", 400], ["Missiles", 6], ["Flares", 12]],
	"Boar ground attacker": [["Cannon", 1100], ["Bombs", 8], ["Rockets", 28], ["Missiles", 2], ["Flares", 18]],
	"Attack helicopter": [["Cannon", 600], ["Rockets", 24], ["Missiles", 4], ["Flares", 12]],
	"Utility helicopter": [["Nose gun", 800], ["Flares", 10]],
	"Cargo plane": [["Flares", 16]],
	"Main battle tank": [["Shells", 40], ["Machine gun", 900]],
	"Light tank": [["Shells", 45], ["Machine gun", 900]],
}
## Aircraft kept at the air station: [model, which side, place along the flight line].
const STATION := [["Titan heavy fighter", 5, -190], ["Titan heavy fighter", 5, -98], ["Fighter jet", 5, 52], ["Arrow interceptor", 5, 144],
	["Viper light fighter", 5, 300], ["Viper light fighter", 5, 332], ["Arrow interceptor", 5, 364], ["Fighter jet", 5, 396], ["Viper light fighter", 5, -300], ["Titan heavy fighter", 5, -332], ["Viper twin-seat", 5, -364], ["Viper twin-seat", 5, -396],
	["Shade stealth jet", 6, -190], ["Shade stealth jet", 6, -98], ["Cargo plane", 6, 98], ["Boar ground attacker", 6, 300], ["Boar ground attacker", 6, 332], ["Boar ground attacker", 6, 364], ["Arrow interceptor", 6, -300], ["Fighter jet", 6, -332],
	["Utility helicopter", 5, 0], ["Attack helicopter", 5, 1], ["Attack helicopter", 5, 2]]
const FLEETS := [
	["Patrol 4x4", "Patrol 4x4", "Supply truck", "Ambulance", "Main battle tank", "Light tank", "Utility helicopter", "Attack helicopter", "Fighter jet", "Cargo plane", "Fighter jet", "Fighter jet", "Patrol 4x4", "Supply truck", "Utility helicopter", "Cargo plane", "Viper twin-seat"],
	["Patrol 4x4", "Supply truck", "Light tank", "Attack helicopter", "Attack helicopter", "Fighter jet", "Titan heavy fighter", "Arrow interceptor", "Fighter jet"],
	["Patrol 4x4", "Patrol 4x4", "Supply truck", "Light tank", "Light tank", "Utility helicopter", "Viper light fighter", "Arrow interceptor"],
	["Patrol 4x4", "Supply truck", "Ambulance", "Light tank", "Utility helicopter", "Utility helicopter", "Cargo plane"],
	["Patrol 4x4", "Supply truck", "Main battle tank", "Main battle tank", "Attack helicopter", "Shade stealth jet", "Fighter jet"],
]
const JOBS := {
	"First day": {"pay": 150, "live": true, "desc": "Find your feet: meet the deputy, get your kit, shoot a few targets, eat."},
	"Morning briefing": {"pay": 0, "live": true, "desc": "See your deputy, then look over the airfield."},
	"Air patrol": {"pay": 200, "live": true, "desc": "Ride along in the helicopter for a loop around the base."},
	"Border drive": {"pay": 170, "live": true, "desc": "Ride along the border track with the patrol."},
	"Supply convoy": {"pay": 160, "live": true, "desc": "Ride to town and back with the supply truck."},
	"Intercept": {"pay": 600, "live": true, "desc": "Enemy planes are coming. Shoot one down."},
	"Cargo flight": {"pay": 300, "live": true, "desc": "Ride along in the cargo plane."},
	"Fighter patrol": {"pay": 350, "live": true, "desc": "Fly alongside the fighters for a minute."},
	"Squad training": {"pay": 110, "live": true, "desc": "Exercises with the squad, then ten targets on the range."},
	"Mess hall cook": {"pay": 90, "desc": "Fetch ingredients, cook, and serve."},
	"Runway cleaning": {"pay": 80, "desc": "Clear debris from four points on the runway."},
	"Wash vehicles": {"pay": 75, "desc": "Wash down the motor pool."},
	"Clean buildings": {"pay": 70, "desc": "Tidy three buildings on base."},
	"Supply run": {"pay": 160, "desc": "Drive to town, load supplies, bring them back."},
	"Border patrol": {"pay": 180, "desc": "Drive the dirt patrol track and check in at each marker."},
	"Gate guard": {"pay": 85, "desc": "Hold your post at the gate."},
	"Checkpoint guard": {"pay": 140, "desc": "Man the border checkpoint."},
	"Hospital rounds": {"pay": 95, "desc": "Check on the patients."},
	"Mechanic": {"pay": 100, "desc": "Service the vehicles in the garage."},
	"Air recon": {"pay": 260, "desc": "Fly over three points. Needs an aircraft."},
	"Ambulance call": {"pay": 220, "desc": "Someone is hurt out on the road. Treat them, load them into an ambulance and get them to the hospital."},
	"Helicopter rescue": {"pay": 380, "desc": "Fly out to a casualty in the wild, lower the rescue basket, winch them up and bring them to the helipad. Needs a helicopter."},
	"Weapons training": {"pay": 60, "desc": "Hit ten targets on the range."},
	"Steal intel": {"pay": 600, "desc": "Get into a rival command centre, take the documents, get home."},
	"Scout and map": {"pay": 320, "desc": "Chart unknown land, then hand the map in at the command centre."},
}

func rank_name(r: int) -> String: return RANKS[clampi(r, 0, 5)]

func full_name(m: Dictionary) -> String:
	var r: int = m.rank
	if m.get("fixed", "") != "": return m.fixed
	if r == 0: return m.prefix + "paw"
	if r == 5: return m.prefix + "star"
	return m.prefix + m.get("suffix", "heart")

func emblem(f: int) -> ImageTexture:
	if _emb.has(f): return _emb[f]
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var c: Color = FACTIONS[f].col
	var polys: Array = [
		[[36, 6], [16, 36], [30, 36], [24, 58], [48, 26], [34, 26], [44, 6]],
		[[32, 10], [60, 28], [40, 30], [32, 54], [24, 30], [4, 28]],
		[[6, 22], [44, 14], [58, 22], [44, 26], [56, 38], [30, 36], [40, 50], [8, 40], [24, 32]],
		[[4, 30], [16, 18], [28, 30], [40, 18], [60, 32], [60, 44], [40, 32], [28, 44], [16, 32], [4, 44]],
		[[20, 6], [44, 14], [30, 24], [28, 38], [42, 50], [20, 58], [8, 34]]][f]
	var pv := PackedVector2Array()
	for p in polys: pv.append(Vector2(p[0], p[1]))
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length()
			if d < 31: im.set_pixel(x, y, Color(0.09, 0.1, 0.11) if d < 28 else c)
			if d < 28 and Geometry2D.is_point_in_polygon(Vector2(x, y), pv): im.set_pixel(x, y, c)
	im.generate_mipmaps()
	_emb[f] = ImageTexture.create_from_image(im)
	return _emb[f]
var _emb := {}
