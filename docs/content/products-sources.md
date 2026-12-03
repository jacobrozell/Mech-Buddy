# Products catalog: sources and unchecked faces

Onboarding offers only the starter products (AGoAC, Alpha Strike Box, Beginner Box 2nd Edition, Clan Invasion) plus "Something else" and "None yet"; the full catalog is on the Force tab collection screen (sections, search, owned first). Card Size is nil on every new face.

Added 2026-11-30 to `as-box-sets.json` (boxes, ForcePacks, map packs), `as-card-library.json` (faces) and `map-catalog.json` (`sheetInches`).

Contents are chassis names only (no variants) from the ForcePack tables on <https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs> and the Sarna page of each box. Catalyst's store (store.catalystgamelabs.com) returned HTTP 429 to automated reads, so print status of each pack is **not confirmed** against the store. The Master Unit List was not read: every new face is `checked: null` with no stats, Size left empty (nil), and no MUL id.

Not added / not confirmed: Clan Battle Star (no source found), Beginner Box 1st Edition (Griffin, Wolverine; superseded), Beginner Box 40th Anniversary and the 2026 ilClan Starter Box (contents not read), Alpha Strike / Commander's Edition map sets and MapPack Alpine, Lowlands, Hills/Ruins (no such products found), BattleMat map packs other than the Grassland Collection size, Aces: Scouring Sands, the Clan Invasion Elemental bonus points. Aces: Snowblind’s eight plastic ’Mechs were added 2026-12-02 from its Sarna contents list. Its vehicle and infantry tokens are not minis in that list, so they are not in the box. Variants in the Sarna tables (record-sheet variants) are not the printed minis, so they were left out.

## Products

| id | Product | Minis | Status | Source |
|---|---|---|---|---|
| beginner-box-2e | Beginner Box (2nd Edition) | 2 | confirmed (Sarna) | https://www.sarna.net/wiki/BattleTech_Beginner_Box,_Second_Edition |
| clan-invasion-box | Clan Invasion | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/BattleTech:_Clan_Invasion |
| aces-snowblind | Aces: Snowblind | 8 | confirmed (Sarna), plastic ’Mechs only | https://www.sarna.net/wiki/BattleTech_Aces:_Snowblind |
| fp-is-command | Inner Sphere Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-battle | Inner Sphere Battle Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-direct-fire | Inner Sphere Direct Fire Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-fire | Inner Sphere Fire Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-heavy-battle | Inner Sphere Heavy Battle Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-heavy | Inner Sphere Heavy Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-striker | Inner Sphere Striker Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-support | Inner Sphere Support Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-urban | Inner Sphere Urban Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-recon | Inner Sphere Recon Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-pursuit | Inner Sphere Pursuit Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-security | Inner Sphere Security Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-assault | Inner Sphere Assault Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-heavy-recon | Inner Sphere Heavy Recon Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-is-battle-armor | Inner Sphere Battle Armor Platoon | 0 | UNCONFIRMED: list empty, add by hand | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-command | Clan Command Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-heavy-striker | Clan Heavy Striker Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-ad-hoc | Clan Ad Hoc Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-fire | Clan Fire Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-heavy-battle | Clan Heavy Battle Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-heavy | Clan Heavy Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-striker | Clan Striker Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-support | Clan Support Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-cavalry | Clan Cavalry Star | 6 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-direct-fire | Clan Direct Fire Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-clan-elemental | Clan Elemental Star | 5 | UNCONFIRMED: list empty, add by hand | https://www.nobleknight.com/P/2147876198/Forcepack---Clan-Elemental-Star |
| fp-comstar-battle | ComStar Battle Level II | 6 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-comstar-command | ComStar Command Level II | 6 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-wolfs-dragoons-assault-star | Wolf's Dragoons Assault Star | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-eridani-light-horse-hunter | Eridani Light Horse Hunter Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-hansens-roughriders-battle | Hansen's Roughriders Battle Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-northwind-highlanders-command | Northwind Highlanders Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-kell-hounds-striker | Kell Hounds Striker Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-gray-death-legion-heavy-battle | Gray Death Legion Heavy Battle Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-snords-irregulars-assault | Snord's Irregulars Assault Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-mccarrons-armored-cavalry-assault | McCarron's Armored Cavalry Assault Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-black-remnant-command | Black Remnant Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-21st-centauri-lancers-command | 21st Centauri Lancers Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-illician-lancers-command | Illician Lancers Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-merc-somerset-strikers | Somerset Strikers | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-sl-first-command | First Star League Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-sl-second-assault | Second Star League Assault Lance | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-sl-third-strike | Third Star League Strike Team | 6 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-sl-third-battle | Third Star League Battle Group | 6 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-davion-cavalry | House Davion Cavalry Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-davion-heavy-battle | House Davion Heavy Battle Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-kurita-ranger | House Kurita Ranger Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-kurita-command | House Kurita Command Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-assault-cavalry | Battlefield Support: Assault & Cavalry | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-recon-hunter | Battlefield Support: Recon & Hunter | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-battle-fire | Battlefield Support: Battle & Fire | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-objectives | Battlefield Support: Objectives | 3 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-rifle-command | Battlefield Support: Rifle & Command | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-heavy-battle-sweep | Battlefield Support: Heavy Battle & Sweep | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bfs-emplacements | Battlefield Support: Emplacements | 5 | UNCONFIRMED: list empty, add by hand | https://www.sarna.net/wiki/Battlefield_Support:_Emplacements |
| fp-legendary-1 | Legendary MechWarriors Pack | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-legendary-2 | Legendary MechWarriors II Pack | 5 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-legendary-3 | Legendary MechWarriors III Pack | 6 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-proliferation-cycle | Proliferation Cycle Pack | 7 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-urbanmech-lance | UrbanMech Lance | 4 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| fp-bug-mech-company | Bug 'Mech Company | 12 | UNCONFIRMED: list empty, add by hand | https://www.catalystgamelabs.com/news/whats-coming-from-battletech |
| fp-aero-steiner | House Steiner Squadron | 0 | UNCONFIRMED: list empty, add by hand | https://www.bigbadtoystore.com/product/battletech-house-steiner-squadron-aerospace-miniature-forcepack-195618 |
| fp-aero-clan-wolf | Clan Wolf Fighter Points | 0 | UNCONFIRMED: list empty, add by hand | https://www.sarna.net/wiki/ForcePack |
| salvage-urbanmech | Salvage Box: UrbanMech | 1 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| salvage-urbanmech-lam | Salvage Box: UrbanMech LAM | 1 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| salvage-shilone | Salvage Box: Shilone | 1 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| salvage-visigoth | Salvage Box: Visigoth | 1 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| salvage-savannah-master | Salvage Box: Savannah Master | 1 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |
| salvage-blood-asp | Salvage Box: Blood Asp (Star Adder) | 1 | confirmed (Sarna) | https://www.sarna.net/wiki/Miniatures_-_Catalyst_Game_Labs |

## Map packs

| id | Product | Maps | Sheet size (in) | Source |
|---|---|---|---|---|
| mappack-tukayyid | MapPack: Battle of Tukayyid | 8 | 34x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-alien-worlds | MapPack: Alien Worlds | 4 | 34x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-deserts | MapPack: Deserts | 12 | 17x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-savannah | MapPack: Savannah | 14 | 17x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-city | MapPack: City | 18 | 17x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-volcanic | MapPack: Volcanic | 18 | 17x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-glacier | MapPack: Glacier | 18 | 17x22 | https://www.sarna.net/wiki/Mapsheet |
| mappack-grasslands | MapPack: Grasslands | 12 | UNCONFIRMED | https://www.sarna.net/wiki/Mapsheet |

Beginner Box 2nd Edition and Clan Invasion carry their maps (18x22, two double-sided sheets for Clan Invasion, one for the Beginner Box) in their own entries. Sarna's Mapsheet page also says the standard sheet is 22 x 18, while listing the paper packs as 17 x 22; sizes here are as each product is stated.

## New unchecked faces (203): read Size, variant and numbers from the card or the MUL

Adder, Akuma, Annihilator, Arctic Cheetah, Argus, Assassin, Atlas II, Avatar, Axman, Bane, Banshee, Battle Cobra, Battleaxe, Behemoth, Black Knight, Black Lanner, Black Python, Blood Asp, Bulldog, Bushwacker, Caesar, Cataphract, Centurion, Charger, Chimera, Cicada, Clint, Condor, Conjurer, Coolant Truck, Cougar, Coyotl, Crab, Crockett, Crossbow, Crusader, Cyclops, Demolisher, Dervish, Devastator, Dire Wolf, Dragon, Dragon Fire, Drillson, Ebon Jaguar, Emperor, Enforcer, Excalibur, Executioner, Exterminator, Falconer, Fire Falcon, Firebee, Firestarter, Flashman, Gargoyle, Gladiator, Goliath, Grand Dragon, Grasshopper, Griffin, Griffin IIC, Grizzly, Guillotine, Gunslinger, Gunsmith, Hammerhead, Hatamoto-Chi, Hatchetman, Havoc, Helios, Hellbringer, Hellion, Hellspawn, Hermes II, Hetzer, Highlander, Highlander IIC, Hoplite, Horned Owl, Howler, Hunchback, Hunchback IIC, Huntsman, Icarus II, Ice Ferret, Incubus, J-27 Ordnance Transport, J. Edgar, Jackalope, Jade Hawk, JagerMech, Javelin, Jenner, Jenner IIC, King Crab, Kingfisher, Kintaro, Kit Fox, Kodiak, Lament, Lancelot, Legionnaire, Linebacker, Locust IIC, Loki Mk II, Longbow, LRM Carrier, Mackie, Mad Dog, Malice, Manticore, Marauder, Marauder II, Marauder IIC, MASH Truck, Mauler, Mercury, Merlin, Mist Lynx, Mobile HQ, Mobile Long Tom, Mongoose, Mongrel, Night Gyr, Nightsky, NightStar, Nova Cat, Ontos, Orion, Ostroc, Ostscout, Ostsol, Ostwar, Pack Hunter, Panther, Patton, Peacekeeper, Pegasus, Penetrator, Phoenix Hawk IIC, Pike, Pillager, Piranha, Raven, Regent, Rifleman, Rifleman IIC, Rokurokubi, Sagittaire, Savage Wolf, Savannah Master, Savior Repair Vehicle, Scarabus, Schrek, Scorpion, Sentinel, Shadow Cat, Shadow Hawk IIC, Shilone, Shiro, Shockwave, Shogun, Skulker, SM1 Tank Destroyer, Spartan, Spector, Spider, SRM Carrier, Stalker, Starslayer, Stinger, Stormcrow, SturmFeur, Summoner, Supernova, Templar, Thanatos, Thug, Thunder Hawk, Tian-Zong, Trebuchet, Turkina, UrbanMech, UrbanMech LAM, Valkyrie, Vapor Eagle, Vedette, Venom, Victor, Vindicator, Viper, Visigoth, Von Luckner, Vulcan, Warhammer IIC, Warrior, Wendigo, White Raven, Whitworth, Wolfhound, Ymir, Zeus
