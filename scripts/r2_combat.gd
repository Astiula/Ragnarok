extends RefCounted
# R2 initial balance values, independent of the legacy table.
const PROFILES = {
    "Odin":[4,4,5,2,1], "Thor":[5,4,6,2,1], "Heimdall":[4,5,5,2,1],
    "Frey":[3,3,4,2,1], "Magni":[4,3,4,2,1], "Modi":[3,4,4,2,1],
    "Tyr":[4,3,5,2,1], "Vidar":[3,4,4,2,1], "Dwalin":[2,3,3,2,1],
    "Freke/Gere":[3,2,4,3,1], "Forseti":[2,4,3,2,1], "Sif":[3,5,4,2,1],
    "Uller":[3,2,3,2,2], "Walkirie":[2,3,3,3,1], "Wojownicy":[1,1,2,2,1],
    "Yggdrasill":[0,5,10,0,0], "Loki":[4,4,5,2,1], "Fenris":[5,3,6,3,1],
    "Garm":[4,4,5,2,1], "Jormungandr":[5,5,7,2,1], "Surtur":[4,3,5,2,1],
    "Thyrm":[3,5,6,2,1], "Plomienny gigant":[2,2,3,2,1], "Lodowy gigant":[2,3,3,2,1],
    "Hela":[0,0,0,0,0]
}
static func init_unit(p: Dictionary) -> void:
    var profile: Array = PROFILES.get(str(p.label),[int(p.power),int(p.power),2,2,1])
    p.merge({"power":profile[0],"defense":profile[1],"max_hp":profile[2],"hp":profile[2],
        "move":profile[3],"range":profile[4],"rest_blocked":false,"battle_healed":0},true)

static func heavy(p: Dictionary) -> bool:
    return int(p.max_hp)>2 and int(p.hp)*2<=int(p.max_hp)

static func attack(p: Dictionary, round_number: int = 0) -> int:
    var cursed := round_number > 0 and int(p.get("hela_curse_round",0)) == round_number
    return maxi(0,int(p.power)-int(heavy(p))-int(cursed))

static func defense(p: Dictionary) -> int:
    return maxi(0,int(p.defense)-int(int(p.max_hp)>2 and int(p.hp)==1))

static func movement(p: Dictionary) -> int:
    return maxi(1,int(p.move)-int(heavy(p))) if int(p.move)>0 else 0

static func resolve(score: int) -> Dictionary:
    # Damage is a pool, not damage per participant.
    if score<=0: return {"a":2,"d":0,"retreat":"a","winner":"d","heal":2}
    if score<=2: return {"a":1,"d":0,"retreat":"a","winner":"d","heal":1}
    if score<=4: return {"a":1,"d":1,"retreat":"","winner":"","heal":0}
    if score<=6: return {"a":0,"d":1,"retreat":"","winner":"a","heal":1}
    if score<=8: return {"a":0,"d":2,"retreat":"d","winner":"a","heal":1}
    if score<=10: return {"a":0,"d":3,"retreat":"d","winner":"a","heal":2}
    return {"a":0,"d":4,"retreat":"d","winner":"a","heal":2}

static func recover(p: Dictionary, amount: int, battle: bool) -> int:
    if int(p.team)==2 or p.label=="Yggdrasill" or int(p.hp)<=0:
        return 0
    var gained := mini(maxi(0,amount),maxi(0,int(p.max_hp)-int(p.hp)))
    if battle:
        gained = mini(gained,maxi(0,2-int(p.battle_healed)))
        p.battle_healed = int(p.battle_healed)+gained
    p.hp = int(p.hp)+gained
    return gained

# Existing movement behavior retained while removing the obsolete combat module.
# These compatibility rules are not a new rights or originality determination.
static func terrain_stops(name: String, terrain: String, advanced: bool) -> bool:
    if advanced:
        if name == "Walkirie":
            return false
        if terrain == "las" and name in ["Vidar","Surtur","Plomienny gigant"]:
            return false
        if terrain == "lodowiec" and name in ["Thyrm","Lodowy gigant"]:
            return false
    return terrain in ["las","lodowiec"]

static func river_limits(name: String, advanced: bool) -> bool:
    return not (advanced and name in ["Walkirie","Thyrm","Lodowy gigant"])
