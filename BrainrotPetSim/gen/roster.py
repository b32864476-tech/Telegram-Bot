"""Single source of truth: worlds, zones, eggs, pets and boosts -> ../game/data/Data.json. Also drives the model generator (animal, object, colours)."""
import json
# id | name | animal | object | main colour | second | neon.  4 eggs x 5 pets + 2 signature per world. '*' = hand-made model already exists
W=[('Stud Island','Where the brainrot begins','#1d8a30',[('Stud Meadow','#2fae4e'),('Pasta Beach','#ffb414'),('Brain Arcade','#c02bff'),('Lava Kitchen','#ff6a14')],'''
CapybarelloTosterino|Capybarello Tosterino|*||#a5561f|#1f7a86|#ff8a2a
GattinoCactusini|Gattino Cactusini|*||#1f7a34|#d9823a|#c7ff2e
PinguinoGelatoni|Pinguino Gelatoni|*||#1c48c8|#8a1f4a|#34e6ff
CagnolinoBurritolo|Cagnolino Burritolo|dog|burrito|#c98a3a|#e8d3a0|#7dff4a
VolpinoLampadino|Volpino Lampadino|fox|lamp|#d65a14|#2b303c|#ffe12e
ScorpionoEspressono|Scorpiono Espressono|*||#b8531a|#2b313d|#ff6a14
LupoMotorupo|Lupo Motorupo|*||#3d4763|#d4380f|#ffe12e
MurenaTrombonena|Murena Trombonena|*||#0f7a5c|#d8951a|#ff4fc4
GranchioSpaghettone|Granchio Spaghettone|crab|plate|#c22431|#f2c14a|#ffe12e
SqualoOmbrellone|Squalo Ombrellone|shark|umbrella|#3a5f86|#d63b2f|#4fe3ff
RagnoLampadagno|Ragno Lampadagno|*||#33134f|#cf921c|#b861ff
RinoceroTamburo|Rinocero Tamburo Bum Bum|*||#46506a|#5a1fb0|#ff3fa8
MammutoAspirauto|Mammuto Aspirauto|*||#7a3c18|#c4152a|#36a2ff
RanaJoystickana|Rana Joystickana|frog|joystick|#2f9a3a|#2b2458|#ff2a4a
GufoRadiolufo|Gufo Radiolufo|owl|radio|#5a4a8a|#c2a24a|#39ff88
PipistrelloOmbrellello|Pipistrello Ombrellello|*||#33265c|#8c5524|#39ff88
GorilloFrigorillo|Gorillo Frigorillo|*||#232833|#a81428|#4fe3ff
ToroMartelloro|Toro Martelloro|*||#3a1218|#7f8ba0|#ff2a1f
DragoPentolago|Drago Pentolago|dragon|pot|#7a1f1a|#2b303c|#ffb414
LeonePizzaione|Leone Pizzaione|lion|pizza|#c9822a|#b3202e|#ffe12e
TitanoStuddone|Titano Studdone|gorilla|blocks|#1d8a30|#d63b2f|#ffe12e
ReCapybarone|Re Capybarone|bear|crown|#8a4a1f|#d9981c|#ffd23a'''),
('Meteor Station','A mall on a flying meteorite','#5a2bd8',[('Moon Diner','#c9ced8'),('Meteor Mall','#ff8a2a'),('Alien Disco','#ff4fc4'),('Black Hole Bay','#7a3cff')],'''
MuccaRazzucca|Mucca Razzucca|cow|rocket|#f0f0f0|#d63b2f|#ff8a2a
ScimmiaCaschimmia|Scimmia Caschimmia|gorilla|helmet|#7a4a2a|#e8eef7|#4fe3ff
PolloSatellitollo|Pollo Satellitollo|chicken|antenna|#f1e9d8|#8d97a8|#39ff88
RanaHamburgana|Rana Hamburgana|frog|burger|#39a84a|#c98a3a|#ffe12e
PolpoDiscolpo|Polpo Discolpo|octopus|disco|#8a2be2|#c3ccda|#ff4fc4
TartarugaCarrelluga|Tartaruga Carrelluga|turtle|cart|#2f8a5a|#8d97a8|#ffe12e
RiccioMeteoriccio|Riccio Meteoriccio|hedgehog|meteor|#6a4a3a|#3b2a2a|#ff6a14
CamaleonteScontonte|Camaleonte Scontonte|lizard|bag|#2fae8a|#ff4fc4|#c7ff2e
ProcioneMonetone|Procione Monetone|fox|coins|#59606f|#ffc21a|#ffe12e
CoccodrilloCassillo|Coccodrillo Cassillo|croc|register|#2f7a3a|#2b303c|#39ff88
LlamaLuminama|Llama Luminama|llama|disco|#f0d8f0|#8a2be2|#ff4fc4
ApeDiscoape|Ape Discoape|bee|record|#ffc21a|#1b2030|#4fe3ff
AlienoGiradischieno|Alieno Giradischieno|frog|record|#5ad84a|#1b2030|#ff4fc4
FenicotteroNeonero|Fenicottero Neonero|flamingo|lamp|#ff6fae|#2b2458|#ff4fc4
PavoneSpettrone|Pavone Spettrone|peacock|speaker|#1f56c8|#1bb8a8|#39ffb0
SqualoSpazialo|Squalo Spazialo|shark|rocket|#2a2a5a|#c3ccda|#b861ff
SerpenteGalattente|Serpente Galattente|snake|star|#3a1f7a|#ffc21a|#ff4fc4
MedusaCosmusa|Medusa Cosmusa|octopus|helmet|#7a3cff|#bfeaff|#4fe3ff
DragoOrbitago|Drago Orbitago|dragon|planet|#2b2458|#ff8a2a|#b861ff
TigreTeletrasportigre|Tigre Teletrasportigre|tiger|portal|#ff7a1a|#1b2030|#4fe3ff
BalenaBuconera|Balena Buconera|whale|portal|#14102a|#7a3cff|#ff4fc4
ReGalattone|Re Galattone|lion|crown|#3a2a8a|#ffc21a|#b861ff'''),
('Frost Factory','Floating ice islands, frozen machines','#7cc4e8',[('Snow Yard','#bfeaff'),('Icicle Mine','#4fa8e8'),('Gift Works','#e23b5a'),('Aurora Peak','#39ffb0')],'''
OrsoSlittoso|Orso Slittoso|bear|sled|#dfe9f5|#b3202e|#4fe3ff
FocaTermosa|Foca Termosa|seal|bottle|#6f8299|#d63b2f|#7df0ff
AlceLampadalce|Alce Lampadalce|deer|lamp|#7a4a2a|#d9981c|#ffe12e
ConiglioGuantiglio|Coniglio Guantiglio|rabbit|glove|#e8eef7|#c22431|#4fe3ff
YetiFrullatini|Yeti Frullatini|gorilla|blender|#dbe8f5|#2f7bd6|#39ffb0
TalpaTrapanalpa|Talpa Trapanalpa|mole|drill|#4a3f4a|#d9981c|#ff8a2a
LinceMartellince|Lince Martellince|cat|hammer|#9aa7b8|#59606f|#4fe3ff
TrichecoIncudeco|Tricheco Incudeco|seal|anvil|#7a5a4a|#3b4356|#ff6a14
PipistrelloPicconello|Pipistrello Picconello|bat|pickaxe|#3a5a8a|#8a5226|#bfeaff
GolemGhiacciolem|Golem Ghiacciolem|gorilla|crystal|#3f7fb8|#bfeaff|#7df0ff
RennaCarillonna|Renna Carillonna|deer|bell|#8a5226|#d9981c|#ff4f6a
ElefantoRegaletto|Elefanto Regaletto|elephant|gift|#5f7a9a|#c22431|#ffe12e
GalloSvegliallo|Gallo Svegliallo|chicken|clock|#e9e2d2|#c22431|#ffb414
PandaPacchetanda|Panda Pacchetanda|bear|gift|#f0f0f0|#1b2030|#39ff88
SoldatoSchiaccianoci|Soldato Schiaccianoci|penguin|cannon|#1b2030|#b3202e|#ffe12e
AquilaPattinaquila|Aquila Pattinaquila|eagle|skate|#e8eef7|#2f7bd6|#39ffb0
LupoAuroralupo|Lupo Auroralupo|wolf|crystal|#24506a|#39ffb0|#39ffb0
CervoAntennervo|Cervo Antennervo|deer|antenna|#3a6a7a|#c3ccda|#b861ff
DragoFrigorago|Drago Frigorago|dragon|fridge|#5fa8d8|#e8eef7|#7df0ff
BalenaBufalena|Balena Bufalena|whale|cannon|#2a5f9a|#c3ccda|#39ffb0
MammutoNucleuto|Mammuto Nucleuto|elephant|engine|#dfe9f5|#2b303c|#39ffb0
ReYetissimo|Re Yetissimo|gorilla|crown|#f2f8ff|#4fa8e8|#4fe3ff'''),
('Inferno','Hell has a very hot menu','#8a1414',[('Ash Gate','#6a5a5a'),('Bone Bazaar','#e8dcc0'),('Demon Forge','#ff5a14'),('Throne of Fire','#ff2a1f')],'''
CerberoTostapanero|Cerbero Tostapanero|wolf|toaster|#2a1418|#8d97a8|#ff3a1a
CorvoCandelorvo|Corvo Candelorvo|eagle|candle|#1b1620|#e8dcc0|#ff8a2a
MaialeForcale|Maiale Forcale|pig|trident|#b83a4a|#2b303c|#ff3a1a
GattoTeschiatto|Gatto Teschiatto|cat|skull|#1b1620|#e8dcc0|#ff2a1f
CapraInfernacapra|Capra Infernacapra|goat|pot|#3a1a1a|#2b303c|#ff6a14
ScheletroXilofono|Scheletro Xilofono|gorilla|bones|#e8dcc0|#3a2a2a|#c7ff2e
RagnoTrappolagno|Ragno Trappolagno|spider|trap|#2a1a2a|#8d97a8|#ff2a1f
AvvoltoioOssoio|Avvoltoio Ossoio|eagle|bones|#4a2a2a|#e8dcc0|#ff8a2a
TopoGhigliottopo|Topo Ghigliottopo|mouse|axe|#4a4048|#8d97a8|#ff3a1a
IenaMotosiena|Iena Motosiena|tiger|chainsaw|#8a5a2a|#d63b2f|#ff8a2a
TaurinoIncudino|Taurino Incudino|cow|anvil|#4a1218|#3b4356|#ff6a14
SalamandraSaldandra|Salamandra Saldandra|lizard|torch|#d6380f|#1b1620|#ffb414
RinoceroFornacero|Rinocero Fornacero|rhino|oven|#2b2024|#7a1f1a|#ff6a14
DiavolettoTrapanetto|Diavoletto Trapanetto|bat|drill|#b3202e|#59606f|#ffb414
GolemCatenolem|Golem Catenolem|gorilla|chain|#3a2226|#59606f|#ff5a14
SerpenteFrustente|Serpente Frustente|snake|trident|#7a0f14|#d9981c|#ff2a1f
LeoneLavaone|Leone Lavaone|lion|torch|#3a1014|#ff6a14|#ff6a14
CavalloCarbonallo|Cavallo Carbonallo|horse|engine|#1b1418|#7a1f1a|#ff5a14
DragoGrigliago|Drago Grigliago|dragon|grill|#5a0a10|#2b303c|#ff3a1a
FeniceFiammice|Fenice Fiammice|eagle|flame|#ff5a14|#ffc21a|#ffe12e
CerberoTrombonero|Cerbero Trombonero|wolf|trumpet|#14080c|#d9981c|#ff2a1f
ReDiavolone|Re Diavolone|gorilla|crown|#6a0a10|#d9981c|#ff2a1f'''),
('Paradiso','The final feast above the clouds','#fff0b8',[('Cloud Steps','#f4f8ff'),('Harp Gardens','#8fe8a0'),('Golden Bakery','#ffc84a'),('Halo Throne','#fff4c0')],'''
PecoraNuvolora|Pecora Nuvolora|sheep|cloud|#f6f9ff|#8fd0ff|#7df0ff
ColombaCampanomba|Colomba Campanomba|eagle|bell|#f4f8ff|#ffc84a|#ffe98a
ConiglioAlaviglio|Coniglio Alaviglio|rabbit|wings|#fff4e6|#ffc84a|#ff9be0
CagnolinoAureolino|Cagnolino Aureolino|dog|halo|#f2d8a0|#ffffff|#ffe12e
UnicornoGelatorno|Unicorno Gelatorno|horse|cone|#fff0fa|#ff9be0|#ff4fc4
CignoArpigno|Cigno Arpigno|flamingo|harp|#ffffff|#ffc84a|#7df0ff
CervoFioritervo|Cervo Fioritervo|deer|flowers|#d8b080|#8fe8a0|#ff9be0
FarfallaFlautalla|Farfalla Flautalla|bee|flute|#7ac8ff|#ffc84a|#ff4fc4
GiraffaViolinaffa|Giraffa Violinaffa|llama|violin|#f2c86a|#8a4a1f|#39ffb0
PavoneAngelone|Pavone Angelone|peacock|halo|#8fe8d8|#ffffff|#ffe12e
OrsoMielorso|Orso Mielorso|bear|jar|#e0a850|#fff4e6|#ffb414
ElefantoTortanto|Elefanto Tortanto|elephant|cake|#e8d8ff|#ff9be0|#ff4fc4
PandaCornettanda|Panda Cornettanda|bear|croissant|#fffaf0|#d9a04a|#ffe12e
GallinaDonutina|Gallina Donutina|chicken|donut|#fff0d0|#ff8ac8|#ff4fc4
LeoneSoleone|Leone Soleone|lion|sun|#ffd06a|#fff4e6|#ffe12e
PegasoTrombaso|Pegaso Trombaso|horse|trumpet|#ffffff|#ffc84a|#7df0ff
DragoPerlago|Drago Perlago|dragon|pearl|#e8f4ff|#ffc84a|#b8a0ff
BalenaCelestena|Balena Celestena|whale|cloud|#a8d8ff|#ffffff|#7df0ff
TigreLuminigre|Tigre Luminigre|tiger|halo|#fff8e8|#ffc84a|#ffe12e
FeniceDorice|Fenice Dorice|eagle|crown|#ffd040|#ffffff|#ff9be0
SerafinoOrologino|Serafino Orologino|owl|clock|#ffffff|#ffc84a|#39ffb0
ReBrainrottone|Re Brainrottone|gorilla|halo|#ffffff|#ffc84a|#ffe12e''')]
RAR=[('Common',.50),('Uncommon',.28),('Rare',.15),('Epic',.06),('Legendary',.01)]; MUL=[1,1.8,3.5,7,20]
KIND=[('coins','Coins','{v}% more coins'),('dmg','Damage','{v}% more damage'),('luck','Egg Luck','{v}% better egg luck'),('speed','Attack Speed','{v}% faster attacks'),('gems','Gems','{v}% more gems'),('crit','Critical Hits','{v}% critical chance'),('walk','Walk Speed','{v}% faster walking'),('magnet','Magnet','{v}% wider pickup range'),('chest','Chest Hunter','{v}% more from chests'),('offline','Offline Coins','{v}% more offline coins')]
# where the boost works makes each pet unique
def build():
    worlds=[];pets=[];eggs=[];k=0
    for w,(name,tag,col,zones,txt) in enumerate(W,1):
        L=[l.split('|') for l in txt.strip().split('\n')]; assert len(L)==22,(name,len(L)); zs=[]
        for z,(zn,zc) in enumerate(zones,1):
            egg=f'W{w}E{z}'; base=5*6.5**k; price=round(100*9**k,-1 if k==0 else 0); mult=1 if k==0 else (25 if z>1 else 400)
            zs.append(dict(id=z,name=zn,color=zc,price=0 if k==0 else (price*mult if z>1 else 0),hp=10*7.5**k,reward=5*8.5**k)); ids=[]
            for i in range(5):
                p=L[(z-1)*5+i]; ids.append((p[0],RAR[i][1])); pets.append(mk(p,w,z,RAR[i][0],base*MUL[i],i,len(pets)))
            eggs.append(dict(id=egg,name=f'{zn} Egg',world=w,zone=z,price=price,pets=[dict(id=a,chance=c) for a,c in ids],color=zc)); k+=1
        for j,p in enumerate(L[20:]): pets.append(mk(p,w,4,('Secret','Mythic')[j],5*6.5**(k-1)*(60,200)[j],5+j,len(pets)))
        worlds.append(dict(id=w,name=name,tag=tag,color=col,zones=zs,price=0 if w==1 else 100*9**(k-4)*400,rebirths=(0,1,3,6,10)[w-1]))
    return dict(worlds=worlds,eggs=eggs,pets=pets,rarities=[r for r,_ in RAR]+['Secret','Mythic'])
def mk(p,w,z,r,power,ri,n):
    zone=W[w-1][3][z-1][0]; kind=KIND[(n*7+w)%10]; scope=('everywhere',f'in {zone}',f'in {W[w-1][0]}')[0 if ri>=4 else 1 if ri<2 else 2]
    v=round((6,9,13,18,30,50,90)[ri]*(1.6 if scope==f'in {zone}' else 1.2 if ri<4 else 1)*(1+.12*(w-1))+((n*37)%5)) ; v=min(v,75) if kind[0]=='crit' else v
    return dict(id=p[0],name=p[1],animal=p[2],object=p[3],c=p[4:7],world=w,zone=z,rarity=r,power=float(f'{power:.3g}'),boost=dict(kind=kind[0],title=kind[1],value=v,scope='all' if ri>=4 else f'z{w}{z}' if ri<2 else f'w{w}',text='+'+kind[2].format(v=v)+' '+scope),how='egg' if ri<5 else ('chest' if ri==5 else 'rebirth'))
D=build(); PETS=D['pets']
if __name__=='__main__':
    assert len({p['id'] for p in PETS})==len(PETS)==110; t=[p['boost']['text'] for p in PETS]; seen={}
    for p in PETS:   # texts must differ: nudge equal ones
        while p['boost']['text'] in seen: b=p['boost']; o=b['value']; b['value']+=1; b['text']=b['text'].replace(f'+{o}%',f'+{b["value"]}%')
        seen[p['boost']['text']]=1
    json.dump(D,open('../game/data/Data.json','w'),indent=0); print(len(PETS),'pets',len(set(seen)),'different boosts',len(D['eggs']),'eggs'); print(*[f"{p['name']}: {p['power']:g} | {p['boost']['text']}" for p in PETS[:22:3]],sep='\n'); print({(p['animal']) for p in PETS}); print({(p['object']) for p in PETS})
