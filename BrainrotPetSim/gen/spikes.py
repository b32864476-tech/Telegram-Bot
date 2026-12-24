"""python3 gen/spikes.py : run once after the pets are exported (gen/zoo.py). Flat glowing pieces have no shadow and no studs and look like a mistake:
spikes become horn, crystals become solid, zigzag lines hidden under arms, wings or wool are taken away. Eyes, lamps, fire and open lines keep their light."""
import base64,struct,re,os,collections
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../game/assets/Pets/')
HID=set('''AlienoGiradischieno ApeDiscoape AquilaPattinaquila AvvoltoioOssoio CignoArpigno ColombaCampanomba ConiglioAlaviglio ConiglioGuantiglio CorvoCandelorvo FarfallaFlautalla FeniceDorice FeniceFiammice FenicotteroNeonero GallinaDonutina GalloSvegliallo GolemCatenolem GolemGhiacciolem GranchioSpaghettone GufoRadiolufo OrsoMielorso OrsoSlittoso PandaCornettanda PandaPacchetanda PavoneAngelone PavoneSpettrone PecoraNuvolora PolloSatellitollo RanaHamburgana RanaJoystickana ReBrainrottone ReCapybarone ReDiavolone ReYetissimo ScheletroXilofono ScimmiaCaschimmia SerafinoOrologino SoldatoSchiaccianoci TalpaTrapanalpa TartarugaCarrelluga TitanoStuddone YetiFrullatini'''.split())
LIGHT=set('''AquilaPattinaquila BalenaCelestena CagnolinoAureolino CervoFioritervo CignoArpigno ColombaCampanomba ConiglioAlaviglio ConiglioGuantiglio DragoPerlago ElefantoTortanto FeniceDorice FenicotteroNeonero GallinaDonutina GalloSvegliallo GiraffaViolinaffa LeoneSoleone LinceMartellince LlamaLuminama MammutoNucleuto MuccaRazzucca OrsoSlittoso PandaCornettanda PandaPacchetanda PavoneAngelone PecoraNuvolora PegasoTrombaso PolloSatellitollo ReBrainrottone ReYetissimo ScheletroXilofono SerafinoOrologino TigreLuminigre UnicornoGelatorno YetiFrullatini'''.split())
SOLID={'GorilloFrigorillo','PinguinoGelatoni','GattinoCactusini'}
BONE,GOLD=(226,210,168),(217,152,28)
fl=lambda x:int(x//1)
def run(n,s):
    raw=base64.b64decode(s); k=struct.unpack_from('<I',raw)[0]; head=raw[4:4+k].decode(); o=4+k; body=[]; ents=re.findall(r'\{"n":"[^}]*\}',head); new=[]
    for e in ents:
        name=re.search(r'"n":"([^"]*)"',e)[1]; g=lambda q:int(re.search('"%s":(\\d+)'%q,e)[1]); v,t,c=g('v'),g('t'),g('c'); lo,sz=[[float(x) for x in re.search('"%s":\\[([^\\]]*)\\]'%q,e)[1].split(',')] for q in('lo','sz')]
        size=v*6+c*3+t*7; blob=raw[o:o+size]; o+=size; kind,_,limb=name.partition('@')
        if kind!='Neon' or limb in('O','T2') and n!='CoccodrilloCassillo' or n=='LupoMotorupo': new.append(e); body.append(blob); continue
        V=[struct.unpack_from('<3H',blob,i*6) for i in range(v)]; T=[struct.unpack_from('<3H',blob,v*6+c*3+i*6) for i in range(t)]; pal=blob[v*6+c*3+t*6:]
        first={}; par=list(range(v))
        for i,p in enumerate(V): par[i]=first.setdefault(p,i)
        def f(a):
            while par[a]!=a: a=par[a]
            return a
        for a in T:
            for b in a[1:]: par[f(b)]=f(a[0])
        C=collections.defaultdict(list)
        for i,a in enumerate(T): C[f(a[0])].append(i)
        act=[0]*t
        for ts in C.values():
            m=len(ts); I={i for q in ts for i in T[q]}; X=[V[i][0]/65535*sz[0]+lo[0] for i in I]; Y=[V[i][1]/65535*sz[1]+lo[1] for i in I]; x=(min(X)+max(X))/2; w=0
            if m in(4,5) and not(n=='FeniceFiammice' and limb=='B' and max(Y)>3.6): w=3 if n in SOLID or n=='LupoAuroralupo' or n=='GolemGhiacciolem' and limb=='H' else 2
            elif m in(15,18) and n in SOLID: w=3
            elif limb in('B','T') and 46<=m<=48 and abs(x)>.5 and n in HID: w=1
            for q in ts: act[q]=w
        if not any(act): new.append(e); body.append(blob); continue
        for w in(0,2,3):
            ts=[i for i in range(t) if act[i]==w]
            if not ts: continue
            used=sorted({i for q in ts for i in T[q]}); at={i:j for j,i in enumerate(used)}; L,Z=[],[]; Q=[]
            for a in range(3):
                P=[V[i][a]/65535*sz[a]+lo[a] for i in used]; l=fl(min(P)*1e4)/1e4; z=(fl((max(P)-l)*1e4)+1)/1e4; L.append(l); Z.append(z); Q.append([min(65535,max(0,fl((p-l)/z*65535+.5))) for p in P])
            own=blob[v*6+pal[ts[0]]*3:v*6+pal[ts[0]]*3+3]; cols=blob[v*6:v*6+c*3] if w==0 else bytes(GOLD if n in LIGHT else BONE) if w==2 else own
            new.append('{"n":"%s@%s","v":%d,"t":%d,"c":%d,"lo":[%.4f,%.4f,%.4f],"sz":[%.4f,%.4f,%.4f]}'%('Neon' if w==0 else 'Body',limb,len(used),len(ts),len(cols)//3,*L,*Z))
            body.append(b''.join(struct.pack('<3H',Q[0][i],Q[1][i],Q[2][i]) for i in range(len(used)))+cols+b''.join(struct.pack('<3H',*[at[i] for i in T[q]]) for q in ts)+bytes(pal[q] if w==0 else 0 for q in ts))
    i=head.index(ents[0]); j=head.rindex(ents[-1])+len(ents[-1]); h=(head[:i]+','.join(new)+head[j:]).encode()
    return base64.b64encode(struct.pack('<I',len(h))+h+b''.join(body)).decode()
if __name__=='__main__':
    n=0
    for f in sorted(os.listdir(R)):
        if f.endswith('.txt'):
            a=open(R+f).read(); b=run(f[:-4],a)
            if a!=b: open(R+f,'w').write(b); n+=1
    print(n,'pets changed')
