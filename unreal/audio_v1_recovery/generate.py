import csv,json,sys,subprocess,io,zlib
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.io.wavfile import read,write
from scipy.signal import butter,sosfilt,resample_poly
root=Path(sys.argv[1]);root.mkdir(parents=True,exist_ok=False)
profiles='''odin|Odyn|27|137|m3|stary, głęboki|Za Asgard!|For Asgard!
thor|Thor|35|158|m2|grzmiący|Młot nie zawiedzie!|My hammer will not fail!
heimdall|Heimdall|43|149|m1|donośny|Strzegę bram!|I guard the gates!
frey|Frey|54|148|m1|ciepły|Niech życie zwycięży!|Let life prevail!
magni|Magni|33|164|m4|silny|Mam siłę!|I have the strength!
modi|Modi|46|177|m2|porywczy|Bez wahania!|Without hesitation!
tyr|Tyr|42|145|m3|twardy|Za honor!|For honor!
vidar|Vidar|24|120|m3|niski|Cisza przed ciosem.|Silence before the strike.
dwalin|Dwalin|31|170|m5|chropowaty|Na stal i kamień!|By steel and stone!
forseti|Forseti|51|135|m2|spokojny|Sprawiedliwość zwycięży.|Justice will prevail.
sif|Sif|53|147|f2|ciepła|Nie poddam się!|I will not yield!
uller|Uller|60|164|m1|precyzyjny|Cel jest mój.|The target is mine.
walkirie|Walkiria|57|160|f3|donośna|Za poległych!|For the fallen!
einheriar|Einheriar|45|168|m4|żołnierz|Za Walhallę!|For Valhalla!
loki|Loki|62|176|m5|złośliwy|Zaufaj mi, jeśli śmiesz.|Trust me, if you dare.
hela|Hela|36|121|f2|zimna|Czeka na was cisza.|Silence awaits you.
vili|Wili|49|143|m2|opanowany|Niech wola zwycięży.|Let will prevail.
ve|We|55|132|m1|uroczysty|Niech świat się odrodzi.|Let the world be reborn.
freke|Freke|44|175|m3|wilczy|Biegnę z tobą!|I run with you!
gere|Gere|30|153|m4|wilczy|Nie opuszczę cię.|I will not leave you.
fenris|Fenris|19|126|m3|potworny bas|Zerwę więzy!|I will break the chains!
garm|Garm|24|145|m4|gardłowy|Brama jest moja!|The gate is mine!
audhumla|Audhumla|31|112|f3|łagodna|Życie powraca.|Life returns.
fire_giant|Ognisty olbrzym|22|143|m4|żar|Wszystko stanie w ogniu!|All shall burn!
frost_giant|Lodowy olbrzym|18|123|m3|zimny|Lód nie ustąpi!|The ice will not yield!
surtur|Surtur|15|113|m3|potężny|Świat zapłonie!|The world will burn!
thrym|Thrym|20|132|m5|władczy|Za królestwo mrozu!|For the realm of frost!
ymir|Ymir|10|103|m3|pradawny|Z pierwotnego lodu.|From the ancient ice.
jormungandr|Jormungandr|33|119|m5|syczący|Morza są moje.|The seas are mine.
yggdrasill|Yggdrasill|26|111|m1|szept drzewa|Korzenie trwają.|The roots endure.'''
P=[s.split('|') for s in profiles.splitlines()]
raw='''attack|Naprzód!;Teraz mój cios!;@|Forward!;Now my strike!;@
defend|Trzymam pozycję!;Nie przejdziesz!;Przyjmę cios.|Hold the line!;You shall not pass!;Ready for the blow.
death|Mój czas nadszedł.;Niech inni trwają.;To już koniec.|My time has come.;Let the others endure.;This is the end.
victory|Zwycięstwo!;Walka skończona.;Przetrwaliśmy.|Victory!;The battle is over.;We survived.
heal|Siły wracają.;Rany się goją.;Jeszcze mogę walczyć.|My strength returns.;The wounds are healing.;I can still fight.
rest|Chwila ciszy.;Muszę odzyskać siły.;Niech odpocznę.|A moment of silence.;I must regain my strength.;Let me rest.
wounded|Ach, rana!;Jeszcze stoję!;To boli!|Ah, wounded!;I still stand!;That hurts!
critical|Tracę siły.;Potrzebuję pomocy!;Niewiele mi zostało.|My strength is fading.;I need help!;Little strength remains.
select|Słucham.;Co rozkażesz?;Czekam na rozkaz.|I hear you.;Your command?;Awaiting orders.
move|W drogę.;Ruszam.;Tam właśnie pójdę.|Onward.;Moving.;That is where I go.
retreat|Muszę się wycofać!;Cofamy się!;Jeszcze powrócę.|I must retreat!;Fall back!;I shall return.
ability|Czas na moją moc.;Niech się stanie!;Uwolnię siłę.|Time for my power.;Let it be!;I unleash my strength.
bridge_warning|Most się rozpada!;Uciekaj z mostu!;Ziemia znika pod stopami!|The bridge is breaking!;Get off the bridge!;The ground is vanishing!
blocked|Nie tędy.;Droga jest zamknięta.;Muszę znaleźć inną drogę.|Not this way.;The path is blocked.;I need another way.'''
lines={e:(pl.split(';'),en.split(';')) for e,pl,en in map(lambda x:x.split('|'),raw.splitlines())}
nb={'attack':'Til kamp!','defend':'Hold stand!','victory':'Seier!','move':'Fremad!','rest':'Hvil nå.'}
SR=32000
def rng(s):return np.random.default_rng(zlib.crc32(s.encode()))
def filt(x,f,typ='lowpass',sr=SR):return sosfilt(butter(2,f,typ,fs=sr,output='sos'),x)
def save(rel,x,sr=SR,peak=.76):
 p=root/rel;p.parent.mkdir(parents=True,exist_ok=True);x=np.asarray(x);x=x*peak/max(np.max(np.abs(x)),1e-10);write(p,sr,(np.clip(x,-1,1)*32767).astype(np.int16))
def tts(task):
 p,lang,e,k,txt=task;ident,_,pitch,speed,variant,*_=p;rel=f'voices/{lang}/{ident}/{e}_{k:02}.wav';r=rng(rel);voice={'pl':'pl','en':'en','nb':'no'}[lang]+'+'+variant
 buf=subprocess.check_output(['espeak','-v',voice,'-p',str(int(pitch)+int(r.integers(-3,4))),'-s',str(int(speed)+int(r.integers(-4,5))),'--stdout',txt],stderr=subprocess.DEVNULL);sr,x=read(io.BytesIO(buf));x=x.astype(float)/32768
 if ident in ('fenris','garm','freke','gere','ymir','surtur','thrym','fire_giant','frost_giant','hela','yggdrasill','jormungandr','audhumla'):
  x=.8*x+.4*filt(x,1000,sr=sr);d=int(sr*.047);x[d:]+=.13*x[:-d].copy()
 if e=='death':x*=np.linspace(1,.55,len(x))
 if e in ('wounded','critical'):x*=.82+.18*np.sin(np.arange(len(x))/sr*2*np.pi*7)
 x=resample_poly(x,24000,sr);save(rel,x,24000,.67);return [rel,lang,ident,e,k,txt,round(len(x)/24000,3)]
tasks=[]
for p in P:
 for e,(pl,en) in lines.items():
  for l,phr,motto in [('pl',pl,p[6]),('en',en,p[7])]:
   for k,v in enumerate(phr,1):tasks.append((p,l,e,k,motto if v=='@' else v))
 for e,v in nb.items():tasks.append((p,'nb',e,1,v))
with ThreadPoolExecutor(max_workers=1) as pool:rows=list(pool.map(tts,tasks))
with (root/'voice_lines.csv').open('w',newline='',encoding='utf-8-sig') as f:
 w=csv.writer(f);w.writerow(['path','locale','character','event','variant','text','duration_s']);w.writerows(rows)
print('VOICES',len(rows),flush=True)
for p in P:
 for e,dur in [('effort',.55),('pain',.48),('death_call',1.45),('victory_call',1.1),('breathing',1.7)]:
  for k in range(1,4):
   rel=f'vocalizations/{p[0]}/{e}_{k:02}.wav';r=rng(rel);d=dur*r.uniform(.85,1.15);t=np.arange(int(SR*d))/SR;n=r.normal(size=len(t));base=65+int(p[2])*1.8;f=base*(1+.3*np.sin(2*np.pi*t/d));ph=2*np.pi*np.cumsum(f)/SR;g=sum(np.sin(h*ph)/h**1.25 for h in range(1,6));env=np.sin(np.pi*t/d)**.65;x=(.6*g+.4*filt(n,1800))*env
   if e=='breathing' or p[0]=='jormungandr':x=(.65*filt(n,2500)+.08*g)*env
   save(rel,x,peak=.62)
effects={
'footsteps':'earth grass forest stone glacier snow water_shallow mud bridge armor giant wolf',
'combat':'sword_swing sword_hit axe_hit hammer_hit shield_block parry armor_hit body_hit arrow_fly arrow_hit miss weapon_draw chain_break fall corpse_fall dice_roll dice_land',
'magic':'lightning thunder frost_cast ice_crack fire_cast fire_impact healing curse teleport illusion hammer_shock hela_zone frey_storm resurrection horn bridge_warning bridge_crack bridge_tile_collapse bridge_connector_collapse abyss_fall yggdrasill_creak',
'ambient':'wind blizzard rain forest river fire_loop abyss battle_distant glacier asgard',
'ui':'select confirm invalid turn_start turn_end phase_change save load victory defeat unit_lost warning objective'}
effects={k:v.split() for k,v in effects.items()}
for cat,names in effects.items():
 for name in names:
  for k in range(1,5):
   rel=f'sfx/{cat}/{name}_{k:02}.wav';r=rng(rel);d={'footsteps':.64,'combat':1.1,'magic':2.5,'ambient':8,'ui':.75}[cat];d=5 if name in ('thunder','bridge_connector_collapse') else 3.5 if name in ('bridge_tile_collapse','abyss_fall') else d;t=np.arange(int(SR*d))/SR;n=r.normal(size=len(t));lo=filt(n,180);mid=filt(n,[300,2500],'bandpass');hi=filt(n,3000,'highpass');u=r.uniform(.87,1.13);env=np.exp(-5*t/d);fade=np.minimum(1,t/.02)*np.minimum(1,(d-t)/.06)
   tone=lambda f,dec:np.sin(2*np.pi*f*u*t)*np.exp(-dec*t)
   if cat=='footsteps':
    x=(.7*lo+.23*mid+.32*tone(65,13))*(np.exp(-16*t)+.45*np.exp(-abs(t-.13)*28))
    if name in ('glacier','snow','forest','grass'):x+=.45*hi*np.exp(-abs(t-.08)*16)*(.5+.5*np.sin(t*160)**2)
    if name in ('water_shallow','mud'):x+=.65*mid*np.exp(-abs(t-.12)*9)+.25*tone(180,9)
    if name in ('stone','bridge','armor'):x+=.22*tone(780,14)+.13*tone(1170,12)
    if name=='giant':x+=.6*tone(36,6)
   elif cat=='ambient':
    x=(.8*lo+.13*mid)*(.7+.3*np.sin(2*np.pi*t/d)**2)
    if name in ('rain','river','blizzard','fire_loop','forest'):x+=.22*hi*(.65+.35*np.sin(2*np.pi*t/d)**2)
    if name in ('abyss','glacier','asgard','battle_distant'):x+=.17*np.sin(2*np.pi*55*u*t)+.06*np.sin(2*np.pi*82.41*t)
    if name=='fire_loop':x+=.2*hi*(r.random(len(t))>.997)
   elif cat=='ui':
    fs=[440,659,880] if name not in ('invalid','defeat','unit_lost') else [330,220,165];x=sum(.3*np.sin(2*np.pi*f*u*t)*np.exp(-np.maximum(0,t-i*.07)*7)*(t>=i*.07) for i,f in enumerate(fs))
   elif cat=='combat':
    if name in ('sword_swing','arrow_fly','miss','weapon_draw'):x=(.6*mid+.28*hi)*np.sin(np.pi*t/d)**2
    elif name in ('shield_block','parry','sword_hit','armor_hit','chain_break','dice_roll','dice_land'):x=(.7*mid+sum(.15*tone(f,4/d) for f in (430,811,1270,1920)))*env
    else:x=(.8*lo+.24*mid+.5*tone(68,7/d))*env
    if name=='dice_roll':x*=.35+.65*np.sin(2*np.pi*t*13)**8
   elif name in ('thunder','lightning','bridge_tile_collapse','bridge_connector_collapse','abyss_fall','hammer_shock'):
    ph=2*np.pi*np.cumsum(70*u*np.exp(-t/d))/SR;x=(.7*lo+.4*np.sin(ph)+.23*mid)*env+.5*hi*np.exp(-t*13/d)
    if 'bridge' in name:x+=.20*mid*np.sin(2*np.pi*t*9)**10*env
   elif name in ('ice_crack','frost_cast','bridge_crack','bridge_warning','yggdrasill_creak'):x=.38*mid*env+.30*hi*np.sin(2*np.pi*t*8*u)**12*env+sum(.1*tone(f,4/d) for f in (710,1340,2020))
   elif name in ('fire_cast','fire_impact','frey_storm'):x=(.55*lo+.35*mid+.12*hi)*env+.14*hi*(r.random(len(t))>.98)*env
   else:
    fs=(196,293.66,392,587.33) if name in ('healing','resurrection','horn') else (110,130.81,185,233.08);x=sum(.20*np.sin(2*np.pi*f*u*t+.17*np.sin(2*np.pi*1.3*t))*np.sin(np.pi*t/d)**2 for f in fs)+.08*mid*env
   save(rel,x*fade)
print('SFX',sum(len(v)*4 for v in effects.values()),flush=True)
tracks=[('intro',120,[(20,'void'),(16,'ice'),(20,'creation'),(24,'asgard'),(20,'loki'),(20,'battle')]),('strategy_calm',64,[(64,'calm')]),('strategy_tension',64,[(64,'loki')]),('battle',48,[(48,'battle')]),('bridge_collapse',40,[(40,'collapse')]),('victory',16,[(16,'asgard')]),('defeat',16,[(16,'void')]),('menu',48,[(48,'creation')])]
def music(name,dur,chapters):
 r=rng(name);mix=np.zeros((int(dur*SR),2),np.float32)
 def add(at,length,note,style,amp,pan):
  lo=int(at*SR);hi=min(len(mix),lo+int(length*SR));t=np.arange(hi-lo)/SR
  if not len(t):return
  ph=2*np.pi*440*2**((note-69)/12)*t
  if style=='horn':x=np.sin(ph)+.38*np.sin(ph*2)+.18*np.sin(ph*3)
  elif style=='pluck':x=(np.sin(ph)+.5*np.sin(ph*2)+.15*np.sin(ph*3))*np.exp(-3.2*t)
  else:x=sum(np.sin(ph*h+.12*np.sin(2*np.pi*4.8*t))/h**1.4 for h in range(1,6))
  x*=amp*np.minimum(1,t/(.21 if style!='pluck' else .025))*np.minimum(1,(len(t)/SR-t)/.3);mix[lo:hi,0]+=x*np.sqrt((1-pan)/2);mix[lo:hi,1]+=x*np.sqrt((1+pan)/2)
 def drum(at,amp):
  lo=int(at*SR);hi=min(len(mix),lo+int(.5*SR));t=np.arange(hi-lo)/SR;x=amp*(np.sin(2*np.pi*np.cumsum(56*(1+.8*np.exp(-t*17)))/SR)+.25*filt(r.normal(size=len(t)),1200))*np.exp(-7*t);mix[lo:hi]+=x[:,None]
 pos=0
 for length,mood in chapters:
  beat={'void':1.05,'ice':.88,'creation':.8,'asgard':.69,'loki':.85,'battle':.52,'calm':.85,'collapse':.61}[mood];end=pos+length;chords=[[38,45,53],[34,41,50],[36,43,52],[41,48,55]] if mood not in ('void','loki','collapse') else [[38,44,50],[39,46,54],[34,40,46]];motif=[62,65,67,69,67,65,64,62] if mood not in ('void','loki','collapse') else [62,61,58,57,58,60,61,62];bar=0;at=pos
  while at<end-.04:
   ch=chords[bar%len(chords)];span=min(beat*4,end-at)
   for j,n in enumerate(ch):add(at,span,n,'bow',.085 if mood=='void' else .11,-.5+j*.5)
   add(at,span,ch[0]-12,'pad',.07,0)
   for b in range(4):
    x=at+b*beat
    if x>=end-.06:break
    if mood!='void':add(x,min(beat*.94,end-x),ch[(b+bar)%len(ch)]+12,'pluck',.08,(-.3 if b%2 else .3))
    if b%2==0 and mood in ('battle','collapse','asgard','creation'):drum(x,.19 if mood in ('battle','collapse') else .11)
    if mood in ('asgard','battle','creation','ice') and (b%2==0 or mood=='battle'):add(x,min(beat*1.65,end-x),motif[(bar*2+b)%8],'horn' if mood in ('asgard','battle') else 'bow',.12,.12)
    elif mood in ('calm','loki') and b%2==0:add(x,min(beat*1.8,end-x),motif[(bar+b)%8]-12,'pad',.07,.2)
   bar+=1;at+=beat*4
  pos=end
 dry=mix.copy();d=int(.17*SR);mix[d:,0]+=.16*dry[:-d,1];mix[d:,1]+=.16*dry[:-d,0];f=int(.75*SR);mix[:f]*=np.linspace(0,1,f)[:,None];mix[-f:]*=np.linspace(1,0,f)[:,None];save(f'music/{name}.wav',mix,peak=.82)
for n,d,c in tracks:music(n,d,c)
print('MUSIC',len(tracks),flush=True)
manifest={'schema':1,'status':'synthetic_prototype_not_engine_validated','locales':['pl','en'],'norwegian_flavor':'nb','voice_events':list(lines),'voice_variants':3,'norwegian_phrases':nb,'characters':[{'id':p[0],'name':p[1],'pitch':int(p[2]),'speed':int(p[3]),'voice':p[4],'direction':p[5]} for p in P],'aliases':{'dvalin':'dwalin','valkyries':'walkirie','walkiria':'walkirie','einherjar':'einheriar','wojownicy':'einheriar','forsetti':'forseti','jormangandr':'jormungandr','yggdrasil':'yggdrasill','freke/gere':['freke','gere'],'fire giants':'fire_giant','frost giants':'frost_giant'},'vocalizations':['effort','pain','death_call','victory_call','breathing'],'vocalization_variants':3,'sfx':effects,'sfx_variants':4,'music':[{'id':n,'duration_seconds':d,'chapters':c,'loop_candidate':n in ('strategy_calm','strategy_tension','battle','bridge_collapse','menu')} for n,d,c in tracks],'locale_policy':{'use_game_locale':True,'fallback':'en','unsupported_locale':'report missing localization; do not silently claim coverage','norwegian_probability':.08,'norwegian_optional':True,'norwegian_allowed_events':list(nb),'critical_warnings_localized':True,'avoid_repeat':True},'limitations':['Synthetic eSpeak voices, procedural SFX and original synthesized score; not final actor or orchestral recordings.','Norwegian Bokmal flavor only, not full Norwegian localization.','Creature speech optional fantasy interpretation; use nonverbal vocalizations where appropriate.','Engine import, language review, mix, loop transitions and GPU validation pending.']}
(root/'audio_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8');print('DONE',flush=True)
