$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
trunk_height = 3420;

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

module trunk_ring(x,y,z,r) {
    translate([x,y,z]) linear_extrude(2) polygon([
        for(i=[0:15]) let(a=i*22.5, d=r*(1+0.07*sin(5*a+20)+0.04*cos(7*a)))
            [d*cos(a),d*sin(a)]
    ]);
}

module trunk()
{
    color([0.3961, 0.3412, 0.298])
        trunk__paint_geom() children();
}

module trunk__paint_geom() {
    rings = [[0,0,0,130],[2,-3,180,105],[-12,8,780,84],
        [12,4,1410,64],[22,-15,2120,43],[-10,9,2770,25],[24,4,trunk_height-2,7]];
    for(i=[0:len(rings)-2]) hull() {
        for(j=[i:i+1]) trunk_ring(rings[j][0],rings[j][1],rings[j][2],rings[j][3]);
    }
}
module root_collar()
{
    color([0.3176, 0.2667, 0.2275])
        root_collar__paint_geom() children();
}

module root_collar__paint_geom() {
    hull() {
        trunk_ring(0,0,0,147);
        trunk_ring(1,-2,125,106);
    }
    for (root=[[17,275,45],[143,215,32],[254,249,39]])
        rotate([0,0,root[0]]) {
            hull() {
                trunk_ring(64,0,3,68);
                trunk_ring(64,0,144,36);
                trunk_ring(163,14,24,root[2]);
            }
            hull() {
                trunk_ring(163,14,24,root[2]);
                trunk_ring(163,14,4,root[2]+3);
                trunk_ring(root[1],-12,1,13);
            }
        }
}
module spruce_pad(p,s) {
    translate(p) scale(s) polyhedron(
        points=[[1,0,0],[0,1,0],[-1,0,0],[0,-1,0],[0,0,1],[0,0,-1]],
        faces=[[0,4,1],[1,4,2],[2,4,3],[3,4,0],[0,1,5],[1,2,5],[2,3,5],[3,0,5]]);
}

module spruce_spray(length, width, droop, bias) {
    hull() {
        spruce_pad([0,0,80],[90,115,130]);
        spruce_pad([length*.36,0,20],[120,width,135]);
        spruce_pad([length*.70,bias,-droop],[120,width*.60,77]);
    }
    hull() {
        spruce_pad([length*.61,bias,-droop+8],[128,width*.64,84]);
        spruce_pad([length*.89,bias*1.25,-droop+18],[69,53,48]);
        spruce_pad([length-10,bias*1.8,-droop+60],[10,12,16]);
    }
    for (side=[-1,1]) {
        hull() {
            spruce_pad([length*.38,0,18],[125,width*.75,100]);
            spruce_pad([length*.61,side*width*.91,-droop*.62],[107,60,67]);
            spruce_pad([length*.76,side*width*1.27,-droop*.70+side*22],[15,11,26]);
        }
    }
}

module lower_boughs()
{
    color([0.251, 0.3451, 0.2471])
        lower_boughs__paint_geom() children();
}

module lower_boughs__paint_geom() {
    hull() {
        spruce_pad([0,0,85],[130,145,172]);
        spruce_pad([8,0,345],[98,90,90]);
    }
    for(b=[[5,920,196,100,23,22],[72,852,202,123,-26,64],
            [146,823,191,82,16,6],[213,912,212,143,-27,34],[295,874,232,99,29,-17]])
        translate([0,0,b[5]]) rotate([0,0,b[0]]) spruce_spray(b[1],b[2],b[3],b[4]);
}
module middle_boughs()
{
    color([0.2627, 0.3725, 0.2863])
        middle_boughs__paint_geom() children();
}

module middle_boughs__paint_geom() {
    hull() {
        spruce_pad([-4,12,-198],[92,93,115]);
        spruce_pad([0,0,85],[167,148,185]);
        spruce_pad([5,-9,435],[92,100,102]);
    }
    for(b=[[38,818,198,177,-26,-48],[108,770,203,143,18,3],
            [177,804,224,193,21,59],[254,740,187,154,-22,-9],
            [331,776,199,155,33,76]])
        translate([0,0,b[5]]) rotate([0,0,b[0]]) spruce_spray(b[1],b[2],b[3],b[4]);
    for(b=[[20,530,121,94,18,284],[132,565,163,91,-18,302],
            [232,509,144,82,-23,255],[302,539,164,108,14,314]])
        translate([0,0,b[5]]) rotate([0,0,b[0]]) scale([1,1,.73])
            spruce_spray(b[1],b[2],b[3],b[4]);
}
module upper_boughs()
{
    color([0.2941, 0.4, 0.3137])
        upper_boughs__paint_geom() children();
}

module upper_boughs__paint_geom() {
    hull() {
        spruce_pad([9,-9,-124],[79,85,110]);
        spruce_pad([0,0,92],[114,105,143]);
        spruce_pad([-12,6,467],[53,57,90]);
    }
    for(b=[[53,474,134,118,-19,-36],[123,448,118,123,17,28],
            [198,478,130,171,-19,-12],[274,460,141,121,20,-42],
            [339,429,124,138,-14,50]])
        translate([0,0,b[5]]) rotate([0,0,b[0]]) scale([1,.87,.94])
            spruce_spray(b[1],b[2],b[3],b[4]);
    for(b=[[15,330,119,72,17,258],[109,310,115,93,-10,293],
            [202,318,121,87,-13,268],[310,298,114,67,13,310]])
        translate([-8,4,b[5]]) rotate([0,0,b[0]]) scale([.92,.74,.72])
            spruce_spray(b[1],b[2],b[3],b[4]);
}
module crown_leader()
{
    color([0.3412, 0.4549, 0.3451])
        crown_leader__paint_geom() children();
}

module crown_leader__paint_geom() {
    hull() {
        spruce_pad([-11,7,-105],[47,50,91]);
        spruce_pad([0,0,124],[85,78,158]);
        spruce_pad([13,5,344],[45,45,95]);
    }
    hull() {
        spruce_pad([13,5,344],[45,45,95]);
        spruce_pad([35,-7,516],[13,13,74]);
        spruce_pad([44,-17,596],[2,2,4]);
    }
    for(b=[[42,198,58,77,11,30],[139,214,65,56,-10,55],[248,221,68,67,13,10],[329,166,63,46,-7,95]])
        translate([0,0,b[5]]) rotate([0,0,b[0]]) scale([.92,.72,.69])
            spruce_spray(b[1],b[2],b[3],b[4]);
    for(b=[[84,150,52,55,7,212],[209,130,50,49,-9,223],[310,124,51,43,8,247]])
        translate([7,3,b[5]]) rotate([0,0,b[0]]) scale([.73,.65,.59])
            spruce_spray(b[1],b[2],b[3],b[4]);
}

// ===== assembly =====
union() {
  trunk();
  root_collar();
  translate([5,3,1240]) lower_boughs();
  translate([15,-7,1810]) middle_boughs();
  translate([7,-3,2410]) upper_boughs();
  translate([1,0,3000]) crown_leader();
}
