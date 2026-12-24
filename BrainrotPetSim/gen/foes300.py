"""The 300 enemies: 5 worlds x 4 zones x 15.  title | body | colours (skin, second, accent, eyes) | hat | back | how it ends
python foes300.py [zone like 1.2 ...] -> game/foes/<Name>.txt and game/data/Foes2.json"""
import sys,os,json
T='''
1.1
Stud Cow|quad(hd='bull',ear='fold',hrn='bull',tl='tuft')|fff6ea 3a2a30 2fae4e ffd23a|flower||burst
Clover Rabbit|biped(hd='cat',ear='long',tl='ball',H=.9)|8a6a4a c89a6a 2fc95a ff4a6a|leaf||eaten
Lily Frog|quad(hd='frog',ear=None,tl=None,foot='paw',H=.7,fur='scale',L=.8,G=1.1)|3fbf4a 8ae05a ff7ab0 ffd23a|flower||splat
Brick Snail|snail(shell='house')|b8d86a e23b3a ffb81c ffd23a|cap||crumble
Honey Bee|floater('bee')|ffc21a fff0b0 3a2a20 ff5a2a|crown||spores
Garden Mole|biped(hd='mole',ear=None,arm='claw',H=.7,G=1.1)|5a4658 8a6a80 ffb81c 7aff5a|miner||topple
Thorn Hedgehog|quad(hd='rat',ear='round',H=.6,L=.85,G=1.1,tl=None,foot='paw')|7a5230 c89a62 3a2618 ff5a3a|leaf|spikes|curl
Puddle Duck|bird(hd='duck',crest=None,tl='fan',foot='web',H=.7)|fff6d8 ffd84a ff9a1a 3a9aff|straw||feathers
Meadow Mare|quad(hd='horse',ear='point',tl='fluff',mn=2,H=1.15,neck=1.4)|a8623a 7a3e22 fff0c8 5affc0|flower||collapse
Grumpy Stump|thing('stump')|8a5a32 5e3a20 4fc24a ffd23a|shroom||deflate
Mad Sunflower|thing('flower')|ffc21a ff8a1a 4fae3a e8322a|||disco
Lucky Ladybug|crawler('beetle')|e8322a 2a2030 1a1018 ffe03a|leaf||party
Barn Goat|quad(hd='goat',ear='flop',hrn='goat',tl='ball',H=.95)|d8c8a8 a08a68 3aae4a ffb03a|||freeze
Stud Tortoise|quad(hd='lizard',ear=None,tl='croc',foot='pad',H=.45,fur='scale',ts=.6,G=1.1)|7ac24a 4a8a3a 2f7ae0 ffd23a||shell|vanish
Haystack Bull|quad(hd='bull',ear='fold',hrn='bull',G=1.15,mn=1)|e8bf4a c08a2a 8a5a22 ff4a2a|straw||hammer
1.2
Linguine Lobster|crawler('lobster')|e8402a ff8a4a ffe0a0 3affe0|chef||eaten
Coconut Crusher|thing('coconut')|7a4a2a 5a3420 fff4e0 7affa0|umbrella_||topple
Farfalle Flutter|floater('butterfly')|f2c84a ffe08a ff7a3a 3a8aff|||feathers
Penne Pelican|bird(hd='toucan',neck=1.,crest='tufts',foot='web')|fff4dc ffd27a ff9a2a 2aa8ff|cap||party
Sandcastle King|thing('castle')|f0d08a d8ae5a e8463a 3ae0ff|||crumble
Ravioli Ray|floater('ray')|ffdc8a f0b84a e8462a 3affc0|shell||rain
Noodle Squid|floater('squid')|ffb08a ff7a5a ffe9b0 5affe0|chef||splat
Conch Crawler|snail(shell='cone')|ff9a7a ffe0b0 ff6a9a 3affe0|||collapse
Surfing Shark|fishwalk('shark')|4a9ae0 2a6ab0 ffb414 ffe03a|cap||vanish
Lasagna Lizard|quad(hd='lizard',ear='fin',tl='croc',foot='claw',H=.55,fur='scale',L=1.15)|f0a83a d8602a ffe6a0 5aff7a||plates|curl
Beach Hippo|biped(hd='hippo',ear='round',G=1.2,H=.7,fur=None,shorts=True)|9a7ab8 7a5a98 ff5a7a ffe03a|straw||deflate
Spaghetti Yak|quad(hd='bull',ear='fold',hrn='bull',mn=1,G=1.1)|ffd86a f0b03a d8382a 3affa0||strands|spores
Pineapple Punk|thing('pineapple')|f0b02a c8821a 4fae3a ff3a5a|||burst
Parrot Pirate|bird(hd='hook',crest=None,tl='fan')|e8382a 2a8aff ffd23a 5affa0|pirate||disco
Pufferfish Pasta|floater('fish')|ffd04a ff9a3a fff0c0 3ad0ff||spikes|freeze
1.3
Coin Cabinet|thing('arcade')|7a2ae0 3a1a70 ff3ac0 3affe0|||glitch
Static TV|thing('tv')|5a4a8a 3a2a5a ff4ad0 5affff|antenna||disco
Button Masher|thing('gamepad')|e8e4f8 4a3a7a ff3a7a 3affc0|||crumble
Joystick Jester|thing('joystick')|2a2048 c02bff ff3a5a ffe03a|jester||party
Angry Cortex|thing('brain')|ff8ac0 e85a9a c02bff 5affe0|gear||splat
Cassette Crab|crawler('lobster')|3a2a70 c02bff 3affd0 ff4a8a|phones||collapse
Pixel Cube|slime('cube')|3ad0ff 7a5aff ff4ac0 fff05a|propeller||implode
Cable Cobra|snake(hood=True)|2a2250 6a3ae0 3affc0 ff4a5a|||curl
Neon Lynx|quad(hd='cat',ear='point',tl='long',foot='claw',H=.9,stripe=1)|2a2050 5a3ab0 ff3ad0 3affe0|phones||vanish
Circuit Beetle|crawler('beetle')|1f8a6a 2ae0a0 ffd23a ff4ac0|antenna||deflate
Score Bat|floater('bat')|5a2ab0 8a4ae0 ff5ac0 fff05a|||float
Token Tortoise|quad(hd='lizard',ear=None,tl='croc',foot='pad',H=.45,fur='scale',ts=.6)|8a5ae0 5a3aa8 ffd23a 3affe0|cap|coins|topple
Arcade Ape|biped(hd='bear',ear='round',arm='big',G=1.15,H=.75)|4a2a8a 7a4ae0 ff3ac0 ffe03a|phones||hammer
Robo Player|golem(kind='robot')|c8c4e8 6a5aa8 ff3ac0 3affe0|antenna||burst
Mixtape|thing('cassette')|3a3a48 ff8a2a 3ad0ff ff4ac0|phones||rain
1.4
Boiling Pot|thing('pot')|5a6070 3a3e4a ff6a14 ffe03a|||rain
Flying Pan|thing('pan')|3a3a44 5a5a68 ff6a14 ff3a2a|||eaten
Toaster Terror|thing('toaster')|c8ccd8 8a909e ff6a14 ff3a2a|||burst
Kettle Screamer|thing('kettle')|d8382a a82018 ffb81c 5affe0|||deflate
Oven Ogre|thing('oven')|4a4450 2e2a34 ff6a14 ffd23a|chef||crumble
Pizza Slicer|thing('pizza')|ffc84a d8862a d8301a 3affa0|||splat
Chili Devil|thing('pepper')|e8281a b01a10 3fae3a ffe03a|flame||burn
Teacup Tantrum|thing('cup')|fff4e6 c8542a ff8a2a 3ab0ff|||topple
Chef Boar|biped(hd='pig',ear='fold',G=1.15,shorts=True,H=.8)|f0987a c8604a fff4e6 ffd23a|chef||hammer
Pepperoni Panther|quad(hd='cat',ear='point',tl='long',foot='claw')|c8381a 8a2010 ffc84a 5affa0||drops|vanish
Lava Rat|quad(hd='rat',ear='round',tl='long',foot='claw',H=.65,L=.9)|4a3038 7a3a34 ff6a14 ffe03a|bucket|flames|curl
Salsa Scorpion|crawler('scorpion')|d83a1a ff7a2a 5ac83a ffe03a|||collapse
Molten Drop|slime('drop')|ff6a14 ffb02a c8280a fff05a|||implode
Oven Mitt Croc|biped(hd='croc',ear=None,arm='glove',tl='croc',fur='scale',H=.8)|5a9a3a 3a6a2a ff5a3a ffe03a|chef||spores
Smoked Rooster|bird(hd='beak',crest='comb',tl='fan')|8a3a20 e8742a ffc81a 5affe0|||feathers
2.1
Orbit Burger|thing('burger')|e8a04a 8a4a22 e8322a 3affe0|||eaten
Rocket Dog|thing('hotdog')|f0b060 d8502a ffd23a 5affff|antenna||burst
Cosmic Fries|thing('fries')|ffd04a e8a02a e8322a 3ad0ff|||collapse
Astro Shake|thing('icecream')|ff9ac8 fff0f8 7a5aff 3affe0|cherry||rain
Crater Moon|thing('moon')|d8dce8 9aa2b8 7a8aff ffd23a|miner||crumble
Waiter Walrus|biped(hd='hippo',ear=None,G=1.2,H=.65,fur=None,arm='glove')|8a92b0 6a7294 e8322a 3affe0|bow||deflate
Diner Dingo|quad(hd='wolf',ear='point',tl='fluff',foot='claw')|c9ced8 8a94b0 e8322a 5affff|cap||vanish
Moon Moth|floater('butterfly')|d8d4f0 a8b0e0 8a7aff ffe03a|||feathers
Space Pug|quad(hd='bear',ear='fold',tl='curl',foot='pad',H=.65,L=.8)|e0c8a0 6a5a68 5a8aff 3affc0|antenna|tank|float
Milkshake Moo|quad(hd='bull',ear='fold',hrn='bull',tl='tuft')|f4f0ff ff9ac8 5a8aff ffd23a|cherry||splat
Ketchup Cadet|slime('drop')|e8281a ff6a4a fff0e0 3affe0|||party
Dustbunny|slime('pile')|c8cce0 e8eaf6 7a8aff ff5a8a|antenna||freeze
Crater Crab|crawler('lobster')|a8aec8 7a82a4 ff5a5a 3affe0|||topple
Moonwalk Moose|quad(hd='horse',ear='fold',hrn='antler',H=1.15,neck=.6)|8a8ea8 5e6484 ffd23a 5affe0|||disco
Lunar Penguin|biped(hd='beak',ear=None,arm='wing',fur='feather',H=.6,foot='claw')|3a4468 f4f6ff ffa02a 3affe0|chef||implode
2.2
Shopping Bag|thing('bag')|ff8a2a d8602a fff0d8 3affe0|||deflate
Snack Vendor|thing('vending')|e85a2a a83a1a 5ad0ff ffe03a|||glitch
Meteor Bull|quad(hd='bull',ear='fold',hrn='bull',G=1.15)|5a4a58 3a2e3c ff8a2a ffd23a||flames|hammer
Magma Mannequin|golem(kind='stone')|6a5866 4a3c48 ff8a2a ffe03a|tophat||crumble
Escalator Eel|snake(hood=False,hd='shark')|7a6a88 ff8a2a ffd23a 5affff|cap||curl
Comet Cat|quad(hd='cat',ear='point',tl='fluff',foot='claw')|ff9a3a ffd08a 7a3aff 3affe0||rocket|vanish
Discount Dino|biped(hd='lizard',ear=None,tl='croc',arm='claw',fur='scale',foot='claw')|6a5aa8 8a7ad0 ff8a2a ffe03a|bow|plates|party
Trolley Rhino|quad(hd='rhino',ear='round',tl='tuft',foot='pad',fur='scale')|8a7e90 6a5e72 ff8a2a 5affe0||chest|topple
Asteroid Snail|snail(shell='swirl')|c89ab8 5a4c5c 8a7488 ffd23a|antenna||collapse
Guard Gorilla|biped(hd='bear',ear='round',arm='big',G=1.2,H=.7)|4a4258 6a5e7c ff8a2a 5affff|cap|tank|burst
Coupon Crow|bird(hd='beak',crest='spikes')|4a3e5a 7a5a88 ff9a3a ffe03a|bow||feathers
Balloon Hound|quad(hd='wolf',ear='flop',tl='long',fur=None,H=.9)|ff5a5a ff8a7a ffd23a 5affff|||float
Starlight Scorpion|crawler('scorpion')|5a3a6a 8a4a8a ffb03a 5affff|||burn
Perfume Drop|slime('drop')|ff9ac8 ffd0e8 ffb03a 7a3aff|bow||spores
Meteor Meerkat|biped(hd='rat',ear='round',tl='long',G=.85,H=1.)|d8a05a a87038 ff6a2a 5affe0|miner||eaten
2.3
Mirror Ball|thing('ufo')|c8d0f0 7a8ac8 ff4fc4 3affe0|||disco
Bass Speaker|thing('speaker')|3a2a58 5a3a88 ff4fc4 5affff|||burst
Vinyl Vandal|thing('vinyl')|2a2438 4a3a68 ff4fc4 ffe03a|phones||collapse
Lava Lamp Larry|thing('lavalamp')|ff4fc4 7a3aff 5affd0 ffe03a|||rain
Groovy Gator|biped(hd='croc',ear=None,tl='croc',fur='scale',arm='glove',H=.9)|2ac8a0 1a8a7a ff4fc4 ffe03a|tophat||topple
DJ Jellyfish|floater('jelly')|b05aff 7a3ae0 ff7ad6 5affe0|phones||float
Alien Eye|floater('eye')|5ae07a 2aa85a ff4fc4 ff3a7a|antenna||implode
Disco Peacock|bird(hd='beak',neck=1.,crest='fan',ts=1.25)|3a5af0 7a3ae0 3affd0 ff4fc4|||feathers
Glitter Poodle|quad(hd='wolf',ear='flop',tl='ball',mn=1,H=1.05)|ffb0e8 ff7ad0 7a5aff 3affe0|bow||party
Roller Panther|quad(hd='cat',ear='point',tl='long',foot='pad',stripe=1)|3a1a5a 6a2a9a ff4fc4 5affff|star||vanish
Laser Lizard|quad(hd='lizard',ear='fin',tl='spike',foot='claw',fur='scale',H=.7)|3ad88a 1fa06a ff4fc4 fff05a||tank|glitch
Funky Flamingo|bird(hd='hook',neck=2.4,H=1.35,G=.85,crest='tufts',tl='fan')|ff6ac0 ff9ad8 7a3aff 3affe0|||freeze
Abductor Ant|crawler('ant')|7a4ae0 5affa0 ff4fc4 fff05a|||curl
Beat Beetle|crawler('beetle')|ff4fc4 5a2a9a 5affff ffe03a|phones|speaker|crumble
Jazz Hippo|biped(hd='hippo',ear='round',G=1.2,H=.7,fur=None,shorts=True)|7a6ad8 5a4ab0 ff4fc4 ffe03a|fez||deflate
2.4
Anchor Tyrant|thing('anchor')|5a5a98 3a3a70 7affff ff4ac0|||hammer
Deep Sub|thing('sub')|7a3cff 4a1fb0 ffd23a 5affff|||implode
Starfish Stomper|thing('star')|c05aff 8a3ae0 ff8ae0 ffe03a|||disco
Void Shark|fishwalk('shark')|2a1f60 4a3a9a a45cff 5affff|||vanish
Gravity Ray|floater('ray')|3a2a80 7a3cff 5affff ff5ac0|||float
Singularity Squid|floater('squid')|5a2ac0 8a5aff 3affe0 ffe03a|crown||splat
Nebula Seahorse|snake(hood=False,hd='horse')|8a4aff ff7ae0 5affff ffe03a|||curl
Abyss Angler|floater('fish')|241a50 5a3ab0 5affe0 ffe03a|miner||eaten
Event Horizon Eye|floater('eye')|3a1a80 1a1040 ff9a3a ffb03a|||glitch
Dockside Walrus|biped(hd='elephant',ear='round',G=1.2,H=.7,fur=None)|6a62a8 4a4288 a45cff 5affff|pirate||deflate
Star Barnacle|snail(shell='cone')|9a8af0 5a3ad0 ff9ae0 5affe0|||crumble
Tentacle Toad|quad(hd='frog',ear=None,tl=None,foot='paw',H=.7,fur='scale',L=.85,G=1.15)|5a3ab8 8a6af0 5affd0 ff5ac0|pirate|drops|spores
Dark Matter Drop|slime('drop')|1f1648 4a2ab0 a45cff 5affff|||rain
Harbor Heron|bird(hd='beak',neck=2.4,H=1.4,G=.85,crest='tufts')|8a9af0 5a5ac8 ffb03a ff4ac0|cap||feathers
Wormhole Worm|snake(kind='cater',hd='none')|7a3cff c05aff 5affff ffe03a|antenna||collapse
3.1
Snowball Bear|biped(hd='bear',ear='round',G=1.2,arm='claw')|f4faff c8e4f8 4fa8e8 ff5a3a|beanie||thaw
Lost Mitten|thing('mitten')|e23b5a b02040 f4faff 5affff|||deflate
Shaken Globe|thing('snowglobe')|bfeaff e8f8ff c8843a ff4a5a|||burst
Frost Fox|quad(hd='wolf',ear='point',tl='fluff',foot='claw')|e8f4ff a8d0f0 4fa8e8 5affe0|||vanish
Sled Husky|quad(hd='wolf',ear='point',tl='fluff',foot='pad',G=1.05)|6a7a98 f0f6ff e23b5a 5ad0ff|beanie||topple
Shovel Penguin|biped(hd='beak',ear=None,arm='wing',fur='feather',H=.6,foot='claw')|2a3a58 f4faff ffa02a ffe03a|miner||eaten
Yard Yeti|biped(hd='bear',ear='fold',hrn='goat',arm='big',G=1.2,mn=1)|d8f0ff 8ac8f0 5a7ab8 ffd23a|||freeze
Snow Hare|quad(hd='cat',ear='long',tl='ball',foot='paw',H=.75,L=.85)|ffffff d0e8f8 ff8aa8 4fa8e8|||feathers
Icebox Ox|quad(hd='bull',ear='fold',hrn='bull',G=1.15,mn=2)|9ab8d0 6a8aa8 f4faff ffb03a||ice|hammer
Drift Snail|snail(shell='swirl')|d8ecff 7ab8e8 f4faff ff5a7a|beanie||crumble
Frosty Lump|slime('pile')|f8fcff d0e8f8 e8742a ff5a2a|bucket||collapse
Puffin Pest|bird(hd='toucan',crest=None,foot='web',H=.7)|2a3448 f4faff ff7a2a 5ad0ff|beanie||party
Caribou Crash|quad(hd='horse',ear='fold',hrn='antler',H=1.1,neck=.6)|a88a78 f0e6dc 4fa8e8 5affff|||disco
Snowcap Shroom|thing('stump')|8a92a8 5e6880 bfeaff ff5a3a|shroom||spores
Chill Seal|quad(hd='bear',ear=None,tl='fish',foot='pad',H=.4,fur=None,L=1.1)|a8c0d8 e8f2fa 4fa8e8 ffd23a|cap||float
3.2
Runaway Cart|thing('minecart')|7a6a5a 4a4a58 5affff ffd23a|||collapse
Blue Crystal|thing('crystal')|5ab8f8 a8e8ff 3a6ad8 ffe03a|||freeze
Hanging Lantern|thing('lantern')|5a6070 3a4050 ffb03a ffe03a|||burn
Pickaxe Mole|biped(hd='mole',ear=None,arm='claw',H=.7,G=1.1)|4a5a78 7a94b8 5ad0ff ffd23a|miner||hammer
Ice Tunneler|snake(kind='cater',hd='mole')|8ad0f0 5a9ad8 e8f8ff ffb03a|miner||splat
Cave Bat|floater('bat')|3a5a88 5a8ac0 a8ecff ffe03a|||vanish
Glacier Golem|golem(kind='crystal')|7ac0e8 a8dcf8 5affff ff5a3a|||crumble
Shard Scorpion|crawler('scorpion')|3a7ac0 6ab0e8 bff4ff ffd23a|||thaw
Mine Mammoth|quad(hd='elephant',ear='big',tl='tuft',foot='pad',G=1.15,mn=1)|6a88a8 8ab0d0 5affff ffd23a||ice|topple
Geode Tortoise|quad(hd='lizard',ear=None,tl='croc',foot='pad',H=.45,fur='scale',ts=.6)|5a90b8 3a6a98 7a5aff ffe03a||gems|burst
Coal Cat|quad(hd='cat',ear='point',tl='long',foot='claw',stripe=1)|2a3448 4a5a78 5ad0ff 5affff|miner||rain
Frost Ant|crawler('ant')|4fa8e8 a8dcff f4faff ff5a3a|miner||curl
Dynamite Rat|quad(hd='rat',ear='round',tl='long',foot='claw',H=.7,L=.9)|7a8aa0 a8b8cc e23b3a ffd23a||barrel|implode
Icicle Drop|slime('drop')|8adcff d8f6ff 3a8ad8 ffe03a|ice||deflate
Quarry Goat|quad(hd='goat',ear=None,hrn='ram',tl='ball')|c8d8e8 8aa0b8 4fa8e8 ffb03a|||eaten
3.3
Angry Present|thing('gift')|e23b5a b82040 ffd23a 5affff|||party
Marching Drum|thing('drum')|e23b5a fff0d8 ffc81a 3ad0ff|||burst
Jack Springs|thing('jackbox')|5a5ae0 e23b5a ffd23a 5affa0|jester||disco
Nutcracker Captain|thing('nutcracker')|e23b5a 2a3a78 ffd23a 5affff|||crumble
Toy Train|thing('train')|e23b5a 2a8a5a ffd23a 5affff|||collapse
Sour Candy|thing('candy')|ff5a8a ffb0cc 5ad0ff ffe03a|||eaten
Teddy Tyrant|biped(hd='bear',ear='round',G=1.1,arm='paw')|c88a4a e8b87a e23b5a 5affff|bow||deflate
Rocking Horse|quad(hd='horse',ear='point',tl='fluff',mn=2,neck=1.2,fur=None)|e8b070 e23b5a ffd23a 3ad0ff|||topple
Wind-Up Mouse|quad(hd='rat',ear='round',tl='long',foot='pad',H=.6,L=.9,fur=None)|b8bcd0 8a90a8 e23b5a 5affff||key|glitch
Ribbon Snake|snake(hood=True)|e23b5a ff8aa0 ffd23a 5affff|bow||curl
Button Bunny|biped(hd='cat',ear='long',tl='ball',G=.95)|ffd0dc ff9ab4 5a8aff 3affc0|bow||feathers
Toy Robot|golem(kind='robot')|d83a4a 8a94a8 ffd23a 5affff|gear||hammer
Block Bot|golem(kind='brick')|ff5a5a 5a8aff ffd23a 5affa0|cap||float
Parcel Pelican|bird(hd='toucan',crest=None,foot='web',H=.8)|f8f0e0 d84a5a ffb03a 3a8aff|cap|gift|rain
Gumdrop|slime('blob')|5ad87a a8f0b8 e23b5a ffe03a|party||splat
3.4
Aurora Wolf|quad(hd='wolf',ear='point',tl='fluff',foot='claw',mn=1)|2a5a78 39d8a8 39ffb0 ffe03a|||vanish
Peak Ram|quad(hd='goat',ear=None,hrn='ram',tl='ball',G=1.05)|e8f0f8 5a8aa8 39ffb0 ff5ad0|||hammer
Glow Jelly|floater('jelly')|39e0b0 2a8ac8 c07aff ffe03a|||float
Summit Eagle|bird(hd='hook',crest='tufts',fly=1.15)|2a6a88 5ab0c8 39ffb0 ffe03a|||feathers
Spirit Moose|quad(hd='horse',ear='fold',hrn='antler',H=1.2,neck=.7,mn=1)|3a5a80 39c8a8 39ffb0 ff5ad0|||heaven
Star Bear|biped(hd='bear',ear='round',G=1.2,arm='claw')|2a4a70 5a8ab8 39ffb0 ffe03a|star|gems|disco
Aurora Serpent|snake(hood=True)|2ab89a 7a5ae0 39ffb0 ff5ad0|||curl
Northern Moth|floater('butterfly')|4ad8b8 8a6af0 39ffb0 ffe03a|||spores
Peak Prism|thing('crystal')|39ffb0 a8ffe0 8a5aff ff4a8a|||implode
Snow Leopard|quad(hd='cat',ear='round',tl='fluff',foot='claw')|dce8f0 9ab0c4 2a8a9a 39ffb0||drops|freeze
Wandering Star|thing('star')|7af0d0 39c8b0 ff8ae0 ffe03a|||rain
Climber Goat|biped(hd='goat',ear='flop',hrn='goat',arm='paw')|f0f4f8 a0b8c8 ff7a3a 39ffb0|beanie|barrel|topple
Frozen Phoenix|bird(hd='beak',neck=1.,crest='fan',ts=1.25)|5ac8f0 39e0c0 c07aff ffe03a|||thaw
Borealis Beetle|crawler('beetle')|1f7a88 39d8a8 c07aff ffe03a|||collapse
Night Lynx|quad(hd='cat',ear='point',tl='ball',foot='claw',mn=1)|2a3a68 5a6ab0 39ffb0 ff5ad0|halo||glitch
4.1
Coal Lump|thing('coal')|3a3438 2a2428 ff5a14 ffb03a|||burn
Wax Candle|thing('candle')|e8dcc0 c8b898 ff6a14 ff3a2a|||deflate
Iron Gate|thing('gate')|4a4450 6a6470 ff5a14 ffb03a|||collapse
Cinder Hound|quad(hd='wolf',ear='point',tl='long',foot='claw')|4a4046 2e262c ff6a2a ffe03a||flames|vanish
Ember Rat|quad(hd='rat',ear='round',tl='long',foot='claw',H=.65,L=.9)|6a5a5a 8a7472 ff6a2a ffe03a|candle||curl
Ash Bear|biped(hd='bear',ear='round',G=1.15,arm='claw')|5a5054 8a7a7a ff5a2a ffd23a|||topple
Smoke Cat|quad(hd='cat',ear='point',tl='fluff',foot='claw',mn=1)|7a7076 4a4248 ff7a3a 7affe0|||float
Soot Mole|biped(hd='mole',ear=None,arm='claw',H=.7,G=1.1)|3a3036 6a5a60 ff8a3a ffe03a|bucket||crumble
Gatekeeper Goat|biped(hd='goat',ear='flop',hrn='goat',arm='big',G=1.1)|6a5e60 3a3234 ff5a14 ffd23a||key|hammer
Charred Log|golem(kind='log')|3a2c2a 5a4540 ff6a14 ffb03a|flame||burst
Cinder Snail|snail(shell='cone')|7a6664 4a3a3a ff6a14 ffe03a|||splat
Ash Moth|floater('butterfly')|8a7c7a 5a4c4c ff7a3a ffe03a|||feathers
Dust Devil|slime('twist')|8a7a76 6a5a58 ff6a2a ff3a2a|||rain
Smog Drop|slime('drop')|4a4448 6a6268 ff7a2a ffd23a|||implode
Burnt Beetle|crawler('beetle')|2e2628 5a4a4a ff5a14 ffd23a|miner||spores
4.2
Grinning Skull|thing('skull')|f0e6cc c8b898 7a3ae0 ff5a2a|crown||crumble
Bargain Chest|thing('chest')|8a5a32 5a3a22 ffc81a ff5a2a|||party
Curio Jar|thing('jar')|a8c8a0 6a8a68 e8dcc0 ff5a2a|||burst
Tomb Trader|thing('tombstone')|8a8478 6a6458 7affa0 ff5a2a|tophat||collapse
Bone Hound|quad(hd='wolf',ear='point',tl='long',foot='claw',fur=None)|efe4ca c0ae8a e8463a 7affa0||bones|vanish
Bazaar Camel|quad(hd='horse',ear='round',tl='tuft',foot='pad',neck=1.4,bump=1,H=1.1)|d8a868 a87a42 a83a5a 7affe0|fez||topple
Fossil Raptor|biped(hd='lizard',ear=None,tl='croc',arm='claw',fur='scale',foot='claw')|e0d0a8 a8946a ff5a2a 7affe0||bones|curl
Marrow Vulture|bird(hd='hook',neck=1.8,crest=None,tl='fan',mn=1)|4a3e44 e8dcc0 e8463a ffe03a|||feathers
Rug Merchant Rat|biped(hd='rat',ear='round',tl='long',G=.95)|9a8468 c8b090 a83a5a ffe03a|fez|books|eaten
Haunted Jester|biped(hd='none',ear=None,arm='glove',shorts=True,fur=None)|efe4ca 7a3ae0 e8463a 7affa0|jester||disco
Lamp Snake|snake(hood=True)|c8a030 7a5a1a a83a5a 7affe0|fez||glitch
Relic Scorpion|crawler('scorpion')|d0bc90 8a7650 a83a5a 7affe0|||freeze
Skeleton Fish|floater('fish')|f0e6cc c0b08e 5a8aa8 ff5a2a||bones|float
Bone Ram|quad(hd='goat',ear=None,hrn='ram',tl='ball',foot='hoof')|b8a888 f0e6cc e8463a 7affa0|||hammer
Mummy Mutt|quad(hd='bear',ear='flop',tl='curl',foot='pad',stripe=1,fur=None,H=.8)|e8dcc0 c8b890 a8946a ff5a2a|||deflate
4.3
Grumbling Anvil|thing('anvil')|4a4e5a 6a707e ff5a14 ffe03a|||hammer
Fuse Bomb|thing('bomb')|2e2c36 4a4854 ff5a14 ff3a2a|||burst
Battle Shield|thing('shield')|8a909e c83a1a ffc81a 5affff|||topple
Steam Gearbox|thing('gearbox')|a8743a 6a4a2a ff5a14 5affe0|||collapse
Smith Bull|biped(hd='bull',ear='fold',hrn='bull',arm='big',G=1.2,shorts=True)|a8482a 6a2a1a 5a4a42 ffe03a|||crumble
Forge Rhino|quad(hd='rhino',ear='round',tl='tuft',foot='pad',fur='scale',G=1.1)|5a5660 3a3640 ff5a14 ffd23a||anvil|glitch
Bellows Toad|quad(hd='frog',ear=None,tl=None,foot='paw',H=.7,fur='scale',L=.85,G=1.15)|a8562a d88a4a ff5a14 5affe0|miner||deflate
Iron Boar|quad(hd='pig',ear='point',tl='curl',mn=1)|5a4e54 8a7a7e ff5a14 ffe03a||spikes|burn
Slag Scorpion|crawler('scorpion')|4a3e44 8a4a2a ff6a14 ffe03a|||curl
Rivet Robot|golem(kind='robot')|8a6a4a 5a4a42 ff5a14 5affff|gear||implode
Chain Cobra|snake(hood=True)|5a606e 8a92a2 ff5a14 ffe03a|viking||vanish
Furnace Ape|biped(hd='bear',ear='round',arm='glove',G=1.2,H=.75)|4a2e2a 7a4a3a ff6a14 ffe03a||tank|eaten
Sparks Sparrow|bird(hd='beak',crest='spikes',H=.8,G=.92)|8a4a2a d87a2a ffd23a 5affff|goggles_||feathers
Molten Cube|slime('cube')|ff5a14 ffa02a 4a2a24 fff05a|||splat
Hammer Hippo|biped(hd='hippo',ear='round',G=1.2,H=.7,fur=None,shorts=True)|7a5a62 5a3e48 ff5a14 ffe03a|viking||disco
4.4
Living Throne|thing('throne')|a81a1a 6a1010 ffc81a ffe03a|||collapse
Royal Imp|biped(hd='cat',ear='point',hrn='devil',tl='long',G=.95,arm='claw')|e8322a a81a14 ffc81a ffe03a|crown||vanish
Fire Drake|quad(hd='lizard',ear='fin',hrn='goat',tl='spike',foot='claw',fur='scale',neck=.6)|c8281a 7a140e ff8a1a ffe03a||flames|burn
Infernal Stag|quad(hd='horse',ear='fold',hrn='antler',neck=.8,H=1.15,mn=1)|5a1a1a a82a1a ff8a1a ffe03a|||hammer
Crown Cobra|snake(hood=True)|a81a2a ffb81c ff5a14 5affe0|crown||curl
Hot Pepper Knight|biped(hd='wolf',ear='point',arm='claw',tl='fluff')|a82a1a e8642a 5a606e ffe03a|viking|cape|topple
Magma Jelly|floater('jelly')|ff4a1a c81a14 ffb03a fff05a|crown||splat
Hellfire Bat|floater('bat')|8a1414 c82a1a ff9a2a ffe03a|||float
Red Phoenix|bird(hd='hook',neck=1.,crest='fan',ts=1.25)|e83a1a ff8a1a ffd84a 5affff|||feathers
Lava Gladiator|golem(kind='stone')|6a2a24 8a3a2a ff6a14 ffe03a|viking||crumble
Tyrant Tiger|quad(hd='cat',ear='round',tl='long',foot='claw',stripe=1,G=1.1)|ff6a1a ffb05a 3a1210 ffe03a|crown||eaten
Demon Pig|quad(hd='pig',ear='point',hrn='devil',tl='curl',G=1.1)|d83a3a 8a1a1a ff9a2a ffe03a|||burst
Flame Lion|quad(hd='cat',ear='round',tl='tuft',foot='claw',mn=2)|d8782a ff5a1a ffb81c 5affff|||rain
Fire Beetle|crawler('beetle')|e8281a 4a1010 ffb03a ffe03a|flame||spores
Royal Cannon|thing('chalice')|ffc81a a81a1a ff5a14 5affff|||implode
5.1
Grumpy Cloud|thing('cloud')|f4f8ff c8dcf4 8ab8ff ffb81c|||rain
Runaway Balloon|thing('balloon')|ff8ab0 ffd0e0 ffd84a 5ab8ff|||float
Pegasus Colt|quad(hd='horse',ear='point',tl='fluff',mn=2,neck=1.2)|f8faff c8dcff 8ac0ff ffb81c|laurel||heaven
Cloud Sheep|quad(hd='goat',ear=None,hrn='ram',tl='ball',H=.8)|ffffff d8e4f4 8ab0ff ff8a5a|||deflate
Sky Whale|floater('fish')|8ac0f0 5a98d8 e8f4ff ffd23a|sailor_||splat
Stair Stork|bird(hd='beak',neck=2.4,H=1.4,G=.85,crest='tufts')|ffffff c0d8f4 ff9a3a 5ab8ff|cap|gift|feathers
Breeze Bunny|biped(hd='cat',ear='long',tl='ball',G=.95)|e8f2ff b0d0f8 ffb8d8 ffb81c|propeller||vanish
Thunder Ram|quad(hd='goat',ear=None,hrn='ram',tl='tuft',G=1.1)|a8b8d8 6a80b0 ffe03a ffe03a|||hammer
Kite Ray|floater('ray')|ff9a5a ffd08a 5ab8ff 3a6aff|bow||curl
Puff Penguin|biped(hd='beak',ear=None,arm='wing',fur='feather',H=.6,foot='claw')|a8c8f0 ffffff ffb03a ff6a8a|halo||party
Marble Lion|quad(hd='cat',ear='round',tl='tuft',foot='claw',mn=1)|f0ecf4 c8c4d8 ffc81a 5ab8ff|laurel||crumble
Raindrop Rascal|slime('drop')|7ac0ff c0e4ff ffffff ffb81c|||burst
Sky Snail|snail(shell='swirl')|f0f4ff ffb8d8 8ac8ff ffb81c|propeller||topple
Fluffy Caterpillar|snake(kind='cater',hd='none')|ffffff c8e0ff ffb8e0 5ab8ff|bow||eaten
Sunray Sphinx|quad(hd='cat',ear='point',tl='long',foot='claw',neck=.4)|f8d890 e0b060 5ab8ff ff8a3a|laurel||freeze
5.2
Golden Harp|thing('harp')|ffc84a d89a2a 8fe8a0 5ab8ff|||collapse
Thorny Rose|thing('rose')|ff5a7a 4fae5a 3a8a48 ffe03a|||feathers
Watering Can|thing('wateringcan')|8fd8a8 5aa878 ffc84a ff6a8a|||rain
Bronze Trumpet|thing('trumpet')|f0b03a c8842a 8fe8a0 5ab8ff|||deflate
Tulip Deer|quad(hd='horse',ear='fold',hrn='antler',neck=.8,H=1.1,tl='ball')|e8b88a fff0d8 ff8ab0 5ac8a0||flowers|heaven
Nectar Hummingbird|bird(hd='beak',crest='tufts',H=.85,G=.88,fly=1.1)|3ac898 8af0c0 ff6a9a ffe03a|||vanish
Vine Viper|snake(hood=True)|4aa85a 8fe08a ff8ac0 ffe03a|leaf||curl
Petal Butterfly|floater('butterfly')|ff9ac8 ffd0e8 8fe8a0 5a8aff|flower||spores
Hedge Hog|quad(hd='pig',ear='fold',tl='curl')|5ab86a 8fe08a ff8ab0 ffe03a|flower|flowers|eaten
Melody Mouse|biped(hd='rat',ear='round',tl='long',G=.92)|f4e8d8 d8b898 8fe8a0 5ab8ff|laurel|harp|party
Greenhouse Gecko|quad(hd='lizard',ear='fin',tl='croc',foot='paw',fur='scale',H=.6)|7ad86a c0f08a ff8a5a 5a8aff|flower||splat
Orchard Bear|biped(hd='bear',ear='round',G=1.1)|c89a5a f0d8a8 e8463a 5ac8a0|straw|nest|topple
Fountain Swan|bird(hd='duck',neck=2.,crest=None,tl='fan',foot='web',H=.65)|ffffff dcecf8 ffb03a 5ab8ff|crown||disco
Bloom Beetle|crawler('beetle')|ff8ac0 5ab86a ffe07a 5a5aff|flower||burst
Topiary Golem|golem(kind='log')|5aa85a 3f8a48 ff9ac8 ffe03a|leaf||crumble
5.3
Burnt Loaf|thing('bread')|d8964a a8622a ffe0a0 ff4a3a|||crumble
Frosted Cupcake|thing('cupcake')|ff9ad0 c88a4a ffe07a 5ab8ff|cherry||splat
Sprinkle Donut|thing('donut')|ff8ac0 e0a860 5ad8ff ffe03a|||disco
Pancake Stack|thing('pancake')|e8b060 c8843a ffd84a ff5a3a|||collapse
Honey Pot|thing('honey')|ffb81c d8862a fff0c0 ff5a3a|||burst
Birthday Cake|thing('cake')|fff0e0 ff9ac8 ffc84a 5ab8ff|candle||party
Baker Bear|biped(hd='bear',ear='round',G=1.15,shorts=True)|e0a860 fff0d8 ffffff 5ab8ff|chef||hammer
Croissant Crab|crawler('lobster')|e8a84a c8782a ffe6a8 ff4a5a|chef||curl
Baguette Hound|quad(hd='wolf',ear='flop',tl='long',foot='pad',L=1.3,H=.6)|d8a058 f4d8a0 a8622a 5ac8ff|beret||eaten
Waffle Tortoise|quad(hd='lizard',ear=None,tl='croc',foot='pad',H=.45,fur='scale',ts=.6)|f0c070 c88a3a ff8ac0 5ab8ff||cake|topple
Cinnamon Snail|snail(shell='swirl')|f8e0b8 a8622a e0a060 ff5a8a|||deflate
Cookie Cat|quad(hd='cat',ear='point',tl='curl',foot='paw')|e0b070 f4dcb0 5a3420 5affe0|bow|drops|vanish
Muffin Mouse|biped(hd='rat',ear='round',tl='long',G=.92,H=.8)|c8986a f0d8b8 ff8ac0 ffe03a|shroom||feathers
Dough Blob|slime('pile')|f8e4bc e8cc98 ff9a5a 5a8aff|chef||float
Jam Jelly|slime('blob')|e83a6a ff8aa8 ffe07a fff05a|cherry||rain
5.4
Ringing Bell|thing('bell')|ffc84a d89a2a 5ab8ff ff5a3a|halo||disco
Marble Column|thing('column')|f8f4ec d8d0c0 ffc84a 5ab8ff|laurel||collapse
Holy Chalice|thing('chalice')|ffd46a e0a83a ff5a7a 5ab8ff|||rain
Halo Hippo|biped(hd='hippo',ear='round',G=1.2,H=.7,fur=None)|f0e4f8 c8b0e0 ffc84a 5ab8ff|halo||deflate
Golden Griffin|quad(hd='hook',ear='point',tl='tuft',foot='claw',mn=1)|f0b83a fff0c0 5ab8ff ff5a3a|crown||feathers
Heaven Unicorn|quad(hd='horse',ear='point',hrn='uni',tl='fluff',mn=2,neck=1.2,H=1.1)|ffffff ffd8f0 ffc84a 8a5aff|||heaven
Temple Elephant|quad(hd='elephant',ear='big',tl='tuft',foot='pad',G=1.15,fur=None)|f8f0e0 d8c8a8 ffc84a 5ab8ff|laurel|house|topple
Seraph Eye|floater('eye')|ffd46a fff0c0 5ab8ff 5a8aff|halo||implode
Angel Ape|biped(hd='bear',ear='round',arm='big',G=1.15)|fff4dc e8d0a0 ffc84a 5ab8ff|halo||hammer
Sun Serpent|snake(hood=True)|ffc84a fff0b0 ff8a3a 5a8aff|crown||curl
Choir Cat|biped(hd='cat',ear='point',tl='long',H=.9)|ffffff f0e0c0 ffc84a 5ac8ff|halo|books|vanish
Royal Peacock|bird(hd='beak',neck=1.,crest='fan',ts=1.25)|f8f0ff ffd46a 5ac8ff ff5ab0|||party
Halo Beetle|crawler('beetle')|ffd46a fff8e8 ffffff 5a8aff|halo||burst
Star Jelly|floater('jelly')|fff0c0 ffc84a ffb8e8 5a8aff|halo||float
Golden Tortoise|quad(hd='lizard',ear=None,tl='croc',foot='pad',H=.45,fur='scale',ts=.6)|f8e0a0 e0b050 ffc84a 5ab8ff|crown|shell|crumble
'''
Z={}; k=None
for l in T.strip().split('\n'):
    if '|' not in l: k=l; Z[k]=[]; continue
    t,b,c,h,w,d=l.split('|'); Z[k].append((t,b,c,h if h.strip('_')==h else '',w,d.strip('_')))
name=lambda t:'Foe'+''.join(ch for ch in t.title() if ch.isalnum())
def check():
    n=[name(x[0]) for z in Z.values() for x in z]; assert len(n)==300==len(set(n)),len(n)
    for k,z in Z.items(): d=[x[5] for x in z]; assert len(z)==15 and len(set(d))==15,(k,len(z),[x for x in d if d.count(x)>1])
if __name__=='__main__':
    check(); import foelib as F,pack
    os.makedirs('../game/foes',exist_ok=True); J='../game/data/Foes2.json'; D=json.load(open(J)) if os.path.exists(J) else {'kinds':{},'zones':{}}; tot=[]
    for z in (sys.argv[1:] or Z):
        D['zones'][z]=[name(x[0]) for x in Z[z]]
        for t,b,c,h,w,d in Z[z]:
            q=F.make(b,c,h,w); s,n=pack.enc(q.layers()); open(f'../game/foes/{name(t)}.txt','w').write(s); tot.append((n,len(s)//1024)); print(z,name(t),n,len(s)//1024,flush=True)
            D['kinds'][name(t)]={'title':t,'act':q.act,'die':d,'light':'#'+c.split()[2],'chip':'#'+c.split()[0],'j':{k:[round(float(v),2) for v in j] for k,j in q.J.items()}}
    json.dump(D,open(J,'w'),separators=(',',':')); print(len(tot),'models',sum(x[1] for x in tot),'KB, triangles',min(tot)[0],max(tot)[0])
