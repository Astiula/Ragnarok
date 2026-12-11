extends RefCounted
## Deterministic 30x30 board resampled from the existing 16x11 prototype.
## Same data as unreal/migration/board_30x30.json. No randomized terrain.
const COLS := 30
const ROWS := 30
const SOURCE_COLS := 16
const SOURCE_ROWS := 11
const SOURCE_TERRAIN := ["PPPMMMPPPIIIIPPP","PPPMMMPPPIIIIPPP","PPPMMMPPPIIIIPPP","PPPMMMPPPPPPFFFF","PPPPRPPPPPPPFFFF","PPPFFFFPPPPPFFFF","PPRFFFFPPPPPFFFF","PPRFFFFPPPPPPPPP","PPPRPPMMMMMPPPPP","PPPRPPMMMMMBBBBB","PPPPRPMMMMMBBBBB"]
const TERRAIN_ROWS := [
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPIIIIIIIPPPPPP",
    "PPPPPPMMMMMPPPPPPPPPPPFFFFFFFF",
    "PPPPPPMMMMMPPPPPPPPPPPFFFFFFFF",
    "PPPPPPMMMMMPPPPPPPPPPPFFFFFFFF",
    "PPPPPPPRRPPPPPPPPPPPPPFFFFFFFF",
    "PPPPPPPRRPPPPPPPPPPPPPFFFFFFFF",
    "PPPPPPPRRPPPPPPPPPPPPPFFFFFFFF",
    "PPPPPPFFFFFFFPPPPPPPPPFFFFFFFF",
    "PPPPPPFFFFFFFPPPPPPPPPFFFFFFFF",
    "PPPPRRFFFFFFFPPPPPPPPPFFFFFFFF",
    "PPPPRRFFFFFFFPPPPPPPPPFFFFFFFF",
    "PPPPRRFFFFFFFPPPPPPPPPFFFFFFFF",
    "PPPPRRFFFFFFFPPPPPPPPPPPPPPPPP",
    "PPPPRRFFFFFFFPPPPPPPPPPPPPPPPP",
    "PPPPRRFFFFFFFPPPPPPPPPPPPPPPPP",
    "PPPPPPRPPPPMMMMMMMMMMPPPPPPPPP",
    "PPPPPPRPPPPMMMMMMMMMMPPPPPPPPP",
    "PPPPPPRPPPPMMMMMMMMMMPPPPPPPPP",
    "PPPPPPRPPPPMMMMMMMMMMBBBBBBBBB",
    "PPPPPPRPPPPMMMMMMMMMMBBBBBBBBB",
    "PPPPPPPRRPPMMMMMMMMMMBBBBBBBBB",
    "PPPPPPPRRPPMMMMMMMMMMBBBBBBBBB",
    "PPPPPPPRRPPMMMMMMMMMMBBBBBBBBB",
]
const TYPES := {"P":"rownina","F":"las","M":"wzgorza","I":"lodowiec","R":"rzeka","B":"most"}
const STARTS := [
    {"label":"Odin","team":0,"power":4,"q":2,"r":20},
    {"label":"Thor","team":0,"power":5,"q":6,"r":23},
    {"label":"Dwalin","team":0,"power":2,"q":4,"r":17},
    {"label":"Freke/Gere","team":0,"power":2,"q":10,"r":23},
    {"label":"Wojownicy","team":0,"power":1,"q":8,"r":25},
    {"label":"Wojownicy","team":0,"power":1,"q":2,"r":25},
    {"label":"Yggdrasill","team":0,"power":4,"q":4,"r":25},
    {"label":"Loki","team":1,"power":4,"q":25,"r":20},
    {"label":"Fenris","team":1,"power":4,"q":23,"r":23},
    {"label":"Garm","team":1,"power":4,"q":27,"r":23},
    {"label":"Lodowy gigant","team":1,"power":2,"q":23,"r":4},
    {"label":"Plomienny gigant","team":1,"power":2,"q":27,"r":17},
    {"label":"Plomienny gigant","team":1,"power":2,"q":25,"r":25},
    {"label":"Hela","team":2,"power":0,"q":15,"r":15},
]

static func valid(cell: Vector2i) -> bool:
    return cell.x >= 0 and cell.x < COLS and cell.y >= 0 and cell.y < ROWS

static func source_cell(cell: Vector2i) -> Vector2i:
    return Vector2i(floori((float(cell.x) + 0.5) * SOURCE_COLS / COLS),
        floori((float(cell.y) + 0.5) * SOURCE_ROWS / ROWS))

static func map_legacy(cell: Vector2i) -> Vector2i:
    return Vector2i(floori((float(cell.x) + 0.5) * COLS / SOURCE_COLS),
        floori((float(cell.y) + 0.5) * ROWS / SOURCE_ROWS))

static func terrain(cell: Vector2i) -> String:
    if not valid(cell):
        return "void"
    return str(TYPES[TERRAIN_ROWS[cell.y].substr(cell.x, 1)])
