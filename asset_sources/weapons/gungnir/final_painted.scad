$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
shaft_top = 2260;
grip_center = 1080;
leaf_base = shaft_top - 35;
crown_base = leaf_base - 64;
grip_half = 142;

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

module ash_shaft()
{
    color([0.6039, 0.4392, 0.2745])
        ash_shaft__paint_geom() children();
}

module ash_shaft__paint_geom() {
    rotate_extrude($fn=40)
        polygon([[0,0],[16,0],[19,4],[20,110],[20,940],[19.9,1220],[18.6,1980],[17.7,2180],[16.8,2255],[15.2,shaft_top],[0,shaft_top]]);
}
module steel_leaf()
{
    color([0.5216, 0.549, 0.5804])
        steel_leaf__paint_geom() children();
}

module steel_leaf__paint_geom() {
    stations = [[0,13,9],[42,16,12],[77,27,17],[118,50,20],[165,65,21],[210,68,20],[260,62,18],[320,51,15],[380,37,12],[430,23,9],[468,12,6],[489,5,4],[495,2.4,2.6]];
    ring = [[1,0.12],[0.68,0.52],[0.13,1],[-0.13,1],[-0.68,0.52],[-1,0.12],[-1,-0.12],[-0.68,-0.52],[-0.13,-1],[0.13,-1],[0.68,-0.52],[1,-0.12]];
    n = len(ring);
    last = len(stations)-1;
    polyhedron(
        points=[for(s=stations,p=ring) [s[1]*p[0],s[2]*p[1],s[0]]],
        faces=concat([[for(j=[0:n-1]) j]],
            [for(i=[0:last-1],j=[0:n-1]) each [
                [i*n+j,(i+1)*n+j,(i+1)*n+(j+1)%n],
                [i*n+j,(i+1)*n+(j+1)%n,i*n+(j+1)%n]]],
            [[for(j=[n-1:-1:0]) last*n+j]]),
        convexity=4);
}
module crown_socket()
{
    color([0.5608, 0.3765, 0.2078])
        crown_socket__paint_geom() children();
}

module crown_socket__paint_geom() {
    union() {
        rotate_extrude($fn=40)
            polygon([[17,0],[20,0],[22,4],[22,9],[20.7,12],[21,26],[22.5,50],[24.8,73],[24.8,85],[26,89],[26,96],[23,100],[8,100],[8,67],[15.2,62],[16.4,8]]);
        for(a=[0:60:300],b=[-1,1])
            rotate([0,0,a]) hull() {
                translate([21,-b*7,33]) sphere(r=1.6,$fn=8);
                translate([23.4,b*7,64]) sphere(r=1.6,$fn=8);
            }
    }
}
module leather_grip()
{
    color([0.2118, 0.1451, 0.1176])
        leather_grip__paint_geom() children();
}

module leather_grip__paint_geom() {
    union() {
        rotate_extrude($fn=40)
            polygon([[19,-grip_half],[22,-grip_half],[23.8,-139],[23.2,-128],[22.8,-103],[22.8,103],[23.2,128],[23.8,139],[22,grip_half],[19,grip_half]]);
        translate([0,0,-133])
            linear_extrude(height=266,twist=2520,slices=168,convexity=14)
                polygon([[21.5,-1.7],[23.2,-1.1],[23.65,0],[23.2,1.1],[21.5,1.7]]);
    }
}
module grip_binding()
{
    color([0.5608, 0.3765, 0.2078])
        grip_binding__paint_geom() children();
}

module grip_binding__paint_geom() {
    union() {
        for(s=[-1,1])
            translate([0,0,s*(grip_half-5)]) rotate_extrude($fn=40)
                polygon([[21,-8],[23.5,-8],[25,-6],[25,-4],[24.4,-3],[24.4,3],[25,4],[25,6],[23.5,8],[21,8]]);
        for(i=[0:23]) hull()
            for(j=[i,i+1])
                translate([3.8*sin(45*j),-22.15,-137+274*j/24])
                    sphere(r=1.5,$fn=8);
    }
}
module butt_cap()
{
    color([0.5608, 0.3765, 0.2078])
        butt_cap__paint_geom() children();
}

module butt_cap__paint_geom() {
    rotate_extrude($fn=40)
        polygon([[0,0],[12,0],[17,0.7],[21,2.1],[23,4],[24,7],[24,12],[23.1,14],[22,15],[22.6,18],[22.6,38],[24,41],[24,44],[22,47],[19.9,48],[18.3,44],[17.8,9],[0,9]]);
}

// ===== assembly =====
union() {
  ash_shaft();
  translate([0,0,leaf_base]) steel_leaf();
  translate([0,0,crown_base]) crown_socket();
  translate([0,0,grip_center]) leather_grip();
  translate([0,0,grip_center]) grip_binding();
  butt_cap();
}
