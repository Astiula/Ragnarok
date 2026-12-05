$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
rock_core_x = -380;
rock_companion_x = rock_core_x + 1120;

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

module stone_hull(points) {
    hull() for (p = points) translate(p) cube(2, center=true);
}

module main_boulder()
{
    color([0.4549, 0.4667, 0.4824])
        main_boulder__paint_geom() children();
}

module main_boulder__paint_geom() {
    intersection() {
        translate([-2500,-2500,0]) cube([5000,5000,1600]);
        union() {
            stone_hull([
                [-720,-540,-5], [440,-690,-5], [830,-290,-5], [720,490,-5],
                [230,830,-5], [-630,690,-5], [-850,260,-5],
                [-990,-340,480], [-585,-880,410], [180,-905,520], [760,-610,390],
                [990,-90,490], [840,505,530], [410,860,610], [-390,890,550],
                [-815,540,690], [-980,130,745],
                [-720,-320,1090], [-290,-620,1005], [340,-470,920],
                [605,-40,890], [495,475,1010], [100,655,1160],
                [-460,510,1390], [-650,211,1360], [-167,330,1320]
            ]);
            stone_hull([
                [-625,-650,240], [-295,-860,260], [210,-850,310],
                [630,-695,395], [365,-722,480], [-110,-911,394],
                [-560,-828,346], [-670,-743,274], [-400,-620,500]
            ]);
        }
    }
}
module right_boulder()
{
    color([0.5294, 0.502, 0.4706])
        right_boulder__paint_geom() children();
}

module right_boulder__paint_geom() {
    intersection() {
        translate([-2500,-2500,0]) cube([5000,5000,1000]);
        stone_hull([
            [-620,-380,-8], [250,-515,-8], [575,-180,-8],
            [520,300,-8], [105,410,-8], [-545,295,-8],
            [-650,-395,330], [-200,-607,255], [380,-474,214],
            [660,-190,235], [613,220,170], [320,468,257],
            [-240,486,385], [-530,215,541], [-401,-182,694],
            [-110,45,641], [185,-264,488], [342,180,405],
            [-105,312,511]
        ]);
    }
}
module front_spall()
{
    color([0.4549, 0.4667, 0.4824])
        front_spall__paint_geom() children();
}

module front_spall__paint_geom() {
    intersection() {
        translate([-800,-800,0]) cube([1600,1600,500]);
        stone_hull([
            [-443,-121,-6], [-254,-218,-6], [185,-163,-6], [321,-37,-6],
            [276,241,-6], [-330,218,-6], [-474,-26,79], [-278,-223,86],
            [38,-185,103], [295,-86,117], [330,47,145], [158,104,197],
            [-133,53,291], [-259,-26,260], [-370,112,198], [-96,231,214]
        ]);
    }
}
module right_spall()
{
    color([0.5294, 0.502, 0.4706])
        right_spall__paint_geom() children();
}

module right_spall__paint_geom() {
    intersection() {
        translate([-500,-500,0]) cube([1000,1000,400]);
        stone_hull([
            [-240,-80,-7], [-115,-220,-7], [129,-161,-7], [205,-72,-7],
            [144,91,-7], [-80,198,-7], [-203,107,-7],
            [-188,-63,144], [-111,-195,102], [116,-163,126],
            [157,-54,203], [83,52,244], [-45,115,223], [-153,135,156]
        ]);
    }
}
module back_spall()
{
    color([0.3725, 0.3765, 0.3843])
        back_spall__paint_geom() children();
}

module back_spall__paint_geom() {
    intersection() {
        translate([-800,-800,0]) cube([1600,1600,600]);
        stone_hull([
            [-277,-260,-9], [164,-228,-9], [372,-49,-9], [300,165,-9],
            [18,284,-9], [-216,179,-9], [-312,-30,112],
            [-225,197,143], [23,304,97], [284,170,123], [391,-16,108],
            [224,-159,278], [85,-78,345], [-193,-167,298], [-64,137,231]
        ]);
    }
}

// ===== assembly =====
union() {
  translate([rock_core_x,25,0]) main_boulder();
  translate([rock_companion_x,-45,0]) rotate([0,0,13]) right_boulder();
  translate([rock_core_x-220,-772,0]) rotate([0,0,9]) front_spall();
  translate([rock_companion_x+328,-486,0]) rotate([0,0,-24]) right_spall();
  translate([rock_core_x+440,733,0]) rotate([0,0,-12]) back_spall();
}
