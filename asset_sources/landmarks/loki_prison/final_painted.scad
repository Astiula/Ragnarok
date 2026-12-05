$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
terrace_z = 550;

// ===== modules =====
// ============================================================================
// lib/assembly.scad — production-level assembly-interface helpers
// ----------------------------------------------------------------------------
// Injected into the incremental build seed only in assembly-aware mode
// (--assembly / PROCEDURA_INCREMENTAL_ASSEMBLY). Gives the per-part generator a
// shared vocabulary of MATING FEATURES so two parts fit like a real product
// instead of merely overlapping.
//
// The one rule that makes generated parts actually assemble: every male/female
// pair is cut from ONE shared nominal dimension plus a signed FIT offset — never
// model the two halves from two independent literals. Read the neighbour's
// nominal from the SCAD-so-far buffer and reuse it here.
//
// Clearances are FDM-tuned (PROCEDURA_ASSEMBLY_PROCESS=fdm): larger than machined
// so parts don't weld solid or rattle when 3D-printed.
//
// CONVENTION
//   * MALE / additive solids  (asm_peg, asm_boss, asm_snap_tab, asm_tab)
//       -> union() them onto the part.
//   * FEMALE / negative tools  (asm_socket, asm_bolt_hole, asm_bolt_circle,
//       asm_snap_window, asm_slot)
//       -> subtract:  difference() { my_body(); asm_socket(...); }
//   * Every male tip and female mouth carries a LEAD-IN CHAMFER so the part
//     self-centres as it seats — the single cheapest thing that makes a
//     generated part assemble. Keep it; do not model bare cylinders.
//   * $fn is inherited from the build (set globally); do not override it here.
// ============================================================================

// NOTE: the fit/size FUNCTIONS live at the BOTTOM of this file, after the
// modules. OpenSCAD hoists all defs, so order is irrelevant — but keeping the
// first top-level definition a MODULE means that when this library is inlined
// into the build seed, the function bodies never land in the seed's "params"
// region (which is scanned as `name = value` globals), so nothing here is ever
// mistaken for a build parameter.

// ---- pin / peg ↔ socket ----------------------------------------------------
// MALE peg, base at origin, growing +Z, with a chamfered self-centring tip.
// Pair with asm_socket(d, ...) cut from the SAME d.
module asm_peg(d, len) {
    lead = asm_lead(d);
    union() {
        cylinder(h = max(0.01, len - lead), d = d);
        translate([0, 0, len - lead])
            cylinder(h = lead, d1 = d, d2 = max(0.2, d - 2 * lead));
    }
}

// FEMALE socket NEGATIVE tool. Bore = d + fit; mouth flares for lead-in.
// Drill downward into a body whose top face sits at z = depth.
module asm_socket(d, depth, cls = "location") {
    bore = d + 2 * asm_fit(cls);
    lead = asm_lead(bore);
    union() {
        translate([0, 0, -0.01]) cylinder(h = depth + 0.02, d = bore);
        translate([0, 0, depth - lead])
            cylinder(h = lead + 0.01, d1 = bore, d2 = bore + 2 * lead);
    }
}

// ---- fasteners -------------------------------------------------------------
// Single clearance-hole NEGATIVE tool for a metric screw, drilled downward from
// the z=0 top face to z=-depth, with a lead-in funnel and optional counterbore
// for a socket-head cap screw.
module asm_bolt_hole(m, depth, cbore = false, cbore_d = 0, cbore_depth = 0) {
    cd   = asm_bolt_clear_d(m);
    lead = 0.6;
    cbd  = cbore_d     > 0 ? cbore_d     : cd + m;   // head pocket
    cbh  = cbore_depth > 0 ? cbore_depth : m;
    union() {
        translate([0, 0, -depth]) cylinder(h = depth + 0.02, d = cd);
        // entry funnel (countersink lead-in) at the top face
        translate([0, 0, -lead]) cylinder(h = lead + 0.01, d1 = cd, d2 = cd + 2 * lead);
        if (cbore) translate([0, 0, -cbh]) cylinder(h = cbh + 0.02, d = cbd);
    }
}

// Bolt-circle pattern of clearance holes (NEGATIVE tool). `count` holes evenly
// on a circle of diameter `bcd`, rotated by `phase` degrees; drilled downward.
module asm_bolt_circle(bcd, count, m, depth, phase = 0, cbore = false) {
    for (i = [0 : max(1, count) - 1])
        rotate([0, 0, phase + i * 360 / max(1, count)])
            translate([bcd / 2, 0, 0])
                asm_bolt_hole(m, depth, cbore);
}

// MALE standoff / mounting boss (solid) with a screw bore differenced and a
// filleted base. Union onto a wall; screw drives into the bore from +Z.
module asm_boss(od, screw_d, height, cls = "press", fillet = 1) {
    difference() {
        union() {
            cylinder(h = height, d = od);
            cylinder(h = fillet, d1 = od + 2 * fillet, d2 = od);   // base fillet ring
        }
        translate([0, 0, -0.01])
            cylinder(h = height + 0.02, d = screw_d + 2 * asm_fit(cls));
    }
}

// ---- snap fit --------------------------------------------------------------
// MALE cantilever snap tab (solid). Beam of section thick(X) × width(Z=extrude)
// growing +Y (length); hook bump of `hook` faces +X near the tip, with a
// ramped lead-in so it deflects on insertion and latches behind the ledge.
module asm_snap_tab(width, length, thick, hook = 1.2) {
    linear_extrude(height = width)
        polygon([
            [0, 0],
            [thick, 0],
            [thick, length - 2 * hook],
            [thick + hook, length - hook],   // catch ledge
            [thick, length],                 // ramped tip (lead-in)
            [0, length],
        ]);
}

// FEMALE catch window (NEGATIVE tool) for a snap tab: a through pocket sized
// tab + `gap` all round so the hook clears on insertion and latches.
module asm_snap_window(width, length, thick, gap = 0.3) {
    translate([-gap, -gap, -gap])
        cube([thick + 2 * gap, length + 2 * gap, width + 2 * gap]);
}

// ---- tab / slot (planar keyed alignment) -----------------------------------
// MALE locating tab (solid): rectangular projection width(X) × thick(Y) growing
// +Z (length), with a chamfered tip that self-centres into a slot.
module asm_tab(width, thick, length, chamfer = 0.8) {
    ch = min(chamfer, min(width, thick) / 2 - 0.05);
    hull() {
        linear_extrude(height = 0.01) square([width, thick]);
        translate([ch, ch, length - 0.01])
            linear_extrude(height = 0.01) square([width - 2 * ch, thick - 2 * ch]);
    }
}

// FEMALE slot (NEGATIVE tool) sized tab + fit, with a funnel mouth at z=depth.
module asm_slot(width, thick, depth, cls = "location") {
    g    = asm_fit(cls);
    lead = 0.6;
    union() {
        translate([-g, -g, -0.01]) cube([width + 2 * g, thick + 2 * g, depth + 0.02]);
        translate([0, 0, depth - lead])
            hull() {
                translate([-g, -g, 0])
                    linear_extrude(height = 0.01) square([width + 2 * g, thick + 2 * g]);
                translate([-g - lead, -g - lead, lead])
                    linear_extrude(height = 0.01)
                        square([width + 2 * g + 2 * lead, thick + 2 * g + 2 * lead]);
            }
    }
}

// ---- fit / size functions (kept last; see NOTE at top) ---------------------
// Per-side offset in mm applied to the FEMALE feature (added to the shared
// nominal). Positive = clearance (gap); negative = interference (press).
//   clearance : free-moving slip fit (guides, shafts that must rotate/slide)
//   location  : snug hand-press register (locating pins/pegs, seams)
//   press     : interference (dowels, heat-set bushings — needs force/heat)
//   snap      : working gap for a flexing catch to clear then latch
function asm_fit(cls) =
    cls == "clearance" ? 0.25 :
    cls == "location"  ? 0.15 :
    cls == "press"     ? -0.05 :
    cls == "snap"      ? 0.20 :
    0.15;

// ISO-273-style clearance-hole diameter (normal series) for a metric screw M<m>.
function asm_bolt_clear_d(m) =
    m <= 2  ? m + 0.4 :
    m <= 3  ? m + 0.6 :
    m <= 6  ? m + 0.8 :
    m <= 12 ? m + 1.0 :
              m + 1.5;

// Lead-in chamfer size for a mouth / tip of diameter d (min 0.6 mm).
function asm_lead(d) = max(0.6, 0.15 * d);

module rock_mass(points, chip = 16) {
    hull() for (p = points) translate(p) cube(chip, center=true);
}

module bedrock()
{
    color([0.1608, 0.1765, 0.2])
        bedrock__paint_geom() children();
}

module bedrock__paint_geom() {
    union() {
        hull() {
            linear_extrude(18) polygon([[-4220,-2280],[-2600,-3370],[1800,-3500],[3950,-2440],[4500,-260],[4040,2640],[2540,3400],[-3260,3130],[-4500,1280]]);
            translate([0,0,290]) linear_extrude(15) polygon([[-4450,-1880],[-2800,-3090],[1750,-3290],[3800,-2590],[4390,170],[4150,2430],[2400,3330],[-3400,2900],[-4380,1380]]);
        }
        hull() {
            translate([0,0,220]) linear_extrude(20) polygon([[-4300,-1900],[-2140,-2840],[2300,-2600],[4060,-1740],[4300,800],[3500,2810],[2000,3330],[-3600,2700],[-4100,1600]]);
            translate([0,0,terrace_z-20]) linear_extrude(20) polygon([[-4030,-1550],[-2430,-2120],[1880,-2020],[3710,-1420],[4100,670],[3250,2530],[2040,2990],[-3150,2540],[-3840,1690]]);
        }
        rock_mass([[-4230,-1110,180],[-4480,510,99],[-4160,1350,433],[-3740,270,500],[-4090,-350,432]]);
        rock_mass([[3430,2100,450],[4020,2220,344],[4110,1520,100],[4190,1540,275],[3250,2730,365]]);
    }
}
module left_buttress()
{
    color([0.2627, 0.2745, 0.2902])
        left_buttress__paint_geom() children();
}

module left_buttress__paint_geom() {
    union() {
        rock_mass([[-990,-1410,15],[810,-1310,0],[1040,1650,35],[-880,1590,40],[-970,-890,1720],[-1000,1180,2440],[610,-890,2860],[930,1360,3150],[-650,-600,3310],[-430,1350,3630],[500,610,3710]],44);
        rock_mass([[-1250,-1510,70],[-520,-1740,90],[500,-1590,110],[-1040,-1640,810],[-730,-1920,1290],[-440,-1550,1770],[300,-1280,1930],[440,-600,480]],42);
        rock_mass([[-1040,630,360],[-1190,1630,670],[-780,1950,1420],[-720,1750,2670],[340,1920,2180],[630,1300,1360],[-400,830,2970]],40);
    }
}
module right_buttress()
{
    color([0.2627, 0.2745, 0.2902])
        right_buttress__paint_geom() children();
}

module right_buttress__paint_geom() {
    union() {
        rock_mass([[-970,-1150,5],[1090,-1010,30],[980,1580,25],[-860,1860,15],[-980,-520,2040],[1040,-650,1630],[720,-290,3100],[-690,-270,3350],[-850,1160,3680],[340,1700,3810],[900,1550,2860]],46);
        rock_mass([[-670,-1560,25],[250,-1890,40],[1130,-1170,90],[1120,-1070,920],[430,-1620,1170],[-760,-940,1480],[790,-380,1760]],36);
        rock_mass([[570,580,80],[1320,610,460],[1210,1330,1530],[970,1590,2540],[330,1800,2750],[230,870,2110]],38);
    }
}
module lintel()
{
    color([0.4667, 0.4863, 0.502])
        lintel__paint_geom() children();
}

module lintel__paint_geom() {
    difference() {
        union() {
            rock_mass([[-3590,-810,-190],[-3350,1210,-250],[3180,1420,-235],[3570,-630,-150],[-3650,-905,300],[-2700,-1140,440],[-810,-1010,565],[780,-960,530],[3020,-1120,465],[3560,-610,310],[3260,1330,500],[280,1540,620],[-2860,1280,545]],46);
            rock_mass([[-2840,-1150,80],[-1900,-1370,160],[-830,-1230,275],[-300,-940,380],[-2100,-710,400],[-3130,-690,310]],32);
            rock_mass([[780,-1090,-60],[1550,-1340,110],[3010,-1280,105],[3340,-670,255],[2690,-590,380],[1180,-680,285]],32);
        }
        rock_mass([[260,-1510,470],[600,-1510,700],[1030,-1390,700],[830,-790,620],[535,-990,375]],30);
        rock_mass([[-2460,1180,590],[-2190,1620,280],[-1940,1630,670],[-2100,1090,710]],28);
    }
}
module approach()
{
    color([0.349, 0.3647, 0.3686])
        approach__paint_geom() children();
}

module approach__paint_geom() {
    union() {
        rock_mass([[-1440,-680,0],[-840,-825,0],[1380,-770,0],[1720,-325,0],[1550,890,30],[-1550,830,30],[-1380,-620,156],[-830,-765,162],[1080,-740,151],[1540,-422,155],[1430,790,177],[-1360,780,180]],30);
        difference() {
            rock_mass([[-1300,-300,73],[1370,-305,85],[1510,830,100],[-1450,820,103],[-1190,-274,331],[-570,-340,326],[290,-258,324],[1050,-292,319],[1380,760,310],[-1330,755,333]],34);
            rock_mass([[-940,-480,300],[-780,-490,430],[-715,-130,410],[-885,-70,385]],22);
        }
    }
}
module stone_slab()
{
    color([0.4078, 0.4118, 0.4078])
        stone_slab__paint_geom() children();
}

module stone_slab__paint_geom() {
    union() {
        rock_mass([[-1130,-390,0],[-770,-515,25],[980,-440,20],[1160,270,5],[880,480,10],[-1020,422,0],[-1100,-390,420],[960,-385,375],[1040,375,430],[-950,400,409]],34);
        difference() {
            rock_mass([[-1310,-420,372],[-810,-590,370],[850,-565,380],[1300,-300,390],[1230,380,377],[740,560,395],[-1060,480,376],[-1300,-340,604],[-843,-532,663],[1030,-430,647],[1190,-220,629],[1120,340,654],[670,519,680],[-1090,404,655]],32);
            rock_mass([[380,-670,619],[510,-666,717],[630,-230,708],[555,-325,629]],20);
        }
    }
}
module catch_bowl()
{
    color([0.4627, 0.3529, 0.2157])
        catch_bowl__paint_geom() children();
}

module catch_bowl__paint_geom() {
    scale([1,0.93,1])
        rotate_extrude($fn=32)
            polygon([[0,0],[148,0],[169,17],[169,52],[151,72],[120,78],[163,101],[224,140],[274,191],[308,251],[322,312],[332,322],[334,342],[326,355],[305,362],[288,351],[281,332],[277,311],[261,258],[230,207],[187,168],[133,139],[83,124],[0,121]]);
}

module rear_rock_face()
{
    color([0.2627, 0.2745, 0.2902])
        rear_rock_face__paint_geom() children();
}

module rear_rock_face__paint_geom() {
    union() {
        rock_mass([[-2450,-680,0],[-1320,-845,20],[-100,-730,0],[1500,-920,25],[2430,-700,0],[2020,645,27],[580,810,34],[-800,730,24],[-2290,580,22],
            [-2430,-685,2430],[-1350,-820,3030],[50,-600,3520],[1220,-735,3230],[2270,-760,2890],[2230,375,2910],[1380,560,3470],[-290,605,3570],[-1760,520,3290],[-2240,253,2910]],42);
        rock_mass([[-1730,-820,235],[-2200,-940,475],[-1390,-1130,530],[-689,-1050,1210],[-1010,-940,1640],[-400,-480,1500],[-1370,-495,385]],34);
        rock_mass([[360,-750,830],[820,-1020,1040],[1630,-1030,1870],[1790,-965,2460],[1910,-555,2580],[780,-440,2120],[280,-448,1060]],36);
        rock_mass([[-790,455,405],[400,960,640],[1370,862,1490],[820,730,2230],[-460,490,1960],[-1310,500,1080]],42);
    }
}


// ===== assembly =====
union() {
  bedrock();
  translate([-2970,380,terrace_z-160]) rotate([0,0,-5]) left_buttress();
  translate([2860,470,terrace_z-175]) rotate([0,0,6]) right_buttress();
  translate([0,710,3860]) rotate([0,0,3]) lintel();
  translate([-90,-2580,219]) rotate([0,0,-3]) approach();
  translate([-260,450,terrace_z-90]) rotate([0,0,-13]) stone_slab();
  translate([1410,60,terrace_z-32]) rotate([0,0,-12]) catch_bowl();
translate([0,2020,terrace_z-130]) rear_rock_face();
}
