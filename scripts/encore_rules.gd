extends RefCounted
## Pure rule helpers based on supplied Encore transcription.
const PHASES = ["chaos_move","chaos_attack","asgard_move","asgard_attack","hela","bridge"]
const TABLE = [
["AU","AU","DRAW","DRAW","BU","BU","BP","BP","BP","BP","BP"],
["AP","AU","AU","DRAW","DRAW","BU","BU","BP","BP","BP","BP"],
["AP","AP","AU","AU","DRAW","DRAW","BU","BU","BP","BP","BP"],
["AP","AP","AP","AU","AU","DRAW","DRAW","BU","BU","BP","BP"],
["AP","AP","AP","AP","AU","AU","DRAW","DRAW","BU","BU","BP"],
["AP","AP","AP","AP","AP","AU","AU","DRAW","DRAW","BU","BU"]]
const MATCHUPS = {"Dwalin":"Surtur","Heimdall":"Loki","Thor":"Jormungandr","Tyr":"Garm","Loki":"Heimdall","Fenris":"Odin","Garm":"Tyr","Jormungandr":"Thor","Surtur":"Frey","Thyrm":"Odin"}
static func outcome(difference: int, die: int, defender: String, advanced: bool) -> String:
    if advanced and defender == "Sif":
        difference = mini(difference,3)
    var result: String = TABLE[clampi(die,1,6)-1][clampi(difference,-5,5)+5]
    if advanced and defender == "Yggdrasill" and result == "BU":
        return "DRAW"
    return result
static func attack_power(name: String, power: int, defender: String, terrain: String, crosses_river: bool, advanced: bool, adjacent_support: Array[String]) -> int:
    var value := power
    if terrain in ["las","wzgorza","lodowiec"] or crosses_river:
        value -= 1
    if advanced:
        if MATCHUPS.get(name,"") == defender:
            value += 1
        if defender in ["Forseti","Magni"]:
            value -= 1
        for supporter in adjacent_support:
            if supporter in ["Odin","Modi"] or (supporter == "Surtur" and name == "Plomienny gigant") or (supporter == "Thyrm" and name == "Lodowy gigant"):
                value += 1
    return value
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
static func attack_range(name: String, advanced: bool) -> int:
    return 2 if advanced and name == "Uller" else 1
static func movement_range(name: String, advanced: bool) -> int:
    if name == "Yggdrasill":
        return 0
    if name == "Hela":
        return 3
    return 5 if advanced and name == "Freke/Gere" else 2
