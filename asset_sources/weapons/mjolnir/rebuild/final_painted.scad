$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====
head_half = 106;
head_waist = 37;
head_low = -40;
haft_base = -229;
haft_rx = 14;
haft_ry = 11;
frame_center = head_half-11;
grip_start = haft_base+19;
grip_length = 125;
heel_bottom = haft_base-5;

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

module mj_slice(x,y,z,c) {
    translate([x,0,0]) rotate([90,0,90]) linear_extrude(height=0.1,center=true)
        polygon([[-y+c,-z],[y-c,-z],[y,-z+c],[y,z-c],[y-c,z],[-y+c,z],[-y,z-c],[-y,-z+c]]);
}

module head()
{
    color([0.3333, 0.349, 0.3882])
        head__paint_geom() children();
}

module head__paint_geom() {
    difference() {
        union() {
            hull() {
                mj_slice(-32,head_waist,40,9);
                mj_slice(32,head_waist,40,9);
            }
            for (s=[-1,1]) {
                hull() {
                    mj_slice(s*31,head_waist,40,9);
                    mj_slice(s*79,46,49,12);
                }
                hull() {
                    mj_slice(s*78,46,49,12);
                    mj_slice(s*98,46,49,12);
                }
                hull() {
                    mj_slice(s*97,46,49,12);
                    mj_slice(s*head_half,38,41,10);
                }
            }
        }
        for (s=[-1,1], x=[-48,-40,40,48])
            translate([x,s*(head_waist+(abs(x)-32)*9/47+0.6),13])
                rotate([0,s*21,0]) cube([1.5,4,8],center=true);
    }
}
module haft()
{
    color([0.5961, 0.4784, 0.349])
        haft__paint_geom() children();
}

module haft__paint_geom() {
    scale([1,haft_ry/haft_rx,1]) rotate_extrude($fn=24)
        polygon([[0,0],[12,0],[14,4],[12.9,25],[12,68],[13,112],
                 [15,157],[18,177],[18,189],[13,196],[0,196]]);
}
module left_frame() {
    color([0.5961,0.4392,0.2902]) {
        difference() {
            union() {
                hull() {
                    mj_slice(-11,44,47,12);
                    mj_slice(-6,51,54,15);
                }
                hull() {
                    mj_slice(-6.1,51,54,15);
                    mj_slice(6,51,54,15);
                }
                hull() {
                    mj_slice(5.9,51,54,15);
                    mj_slice(11,46,49,12);
                }
            }
            hull() {
                mj_slice(-14,31,34,8);
                mj_slice(14,32,35,8);
            }
            for (s=[-1,1])
                translate([3,s*51,0]) cube([2,4,50],center=true);
        }
    }
    color([0.7098,0.5490,0.3882]) {
        for (s=[-1,1], z=[-22,22])
            translate([-3,s*50,z]) rotate([-s*90,0,0])
                cylinder(h=3,r1=4.5,r2=2.7,$fn=8);
    }
}
module right_frame() {
    mirror([1,0,0]) left_frame();
}
module mj_trace(path,r) {
    for(i=[0:len(path)-2]) hull() {
        translate(path[i]) circle(r=r,$fn=8);
        translate(path[i+1]) circle(r=r,$fn=8);
    }
}

module front_relief() {
    color([0.9255,0.8039,0.5294]) {
        linear_extrude(height=3.1)
            polygon([[2,24],[-12,0],[-2,0],[-5,-24],[13,5],[3,5],[9,24]]);
    }
    color([0.8431,0.6745,0.3451]) {
        linear_extrude(height=2.3) {
            for(s=[-1,1]) {
                scale([s,1]) mj_trace([[0,15],[17,22],[29,10],[22,2],[13,10],[24,18]],1.25);
                scale([s,-1]) mj_trace([[0,13],[15,22],[28,10],[20,1],[12,9],[22,17]],1.25);
            }
            mj_trace([[-23,0],[0,16],[23,0],[0,-16],[-23,0]],1.1);
        }
    }
}
module grip()
{
    color([0.2235, 0.1608, 0.1333])
        grip__paint_geom() children();
}

module grip__paint_geom() {
    scale([1,haft_ry/haft_rx,1]) union() {
        rotate_extrude($fn=24)
            polygon([[10,0],[13.2,0],[15.2,3],[14,45],[14.8,87],
                     [16.4,121],[15.8,125],[10,125]]);
        for(i=[0:9]) {
            z=7+i*12.3;
            r=z<45 ? 15.6-z*0.025 : 14.45+(z-45)*0.024;
            translate([0,0,z]) rotate([0,9,0]) rotate_extrude($fn=24)
                polygon([[r-1.6,-2],[r+0.35,-1.2],[r+0.7,0],
                         [r+0.3,1.3],[r-1.6,2]]);
        }
    }
}
module heel()
{
    color([0.5961, 0.4392, 0.2902])
        heel__paint_geom() children();
}

module heel__paint_geom() {
    scale([1,0.83,1]) difference() {
        rotate_extrude($fn=24)
            polygon([[0,0],[12,0],[16,3],[17.5,6],[17.5,9],[15.8,11],
                     [16.4,18],[17.8,20],[17.8,23],[16,26],
                     [9,26],[9,9],[0,9]]);
        for(a=[0:60:300])
            rotate([0,0,a]) translate([16.8,0,14.5])
                rotate([45,0,0]) cube([3,3.8,3.8],center=true);
    }
}
module wrist_loop()
{
    color([0.3961, 0.2706, 0.2157])
        wrist_loop__paint_geom() children();
}

module wrist_loop__paint_geom() {
    path=[[-7,5],[-8,-5],[-12,-17],[-16,-30],[-15,-42],[-10,-49],
          [-2,-53],[8,-51],[17,-45],[22,-36],[22,-26],[17,-15],[10,-5],[6,5]];
    rotate([90,0,0]) union() {
        linear_extrude(height=7,center=true) mj_trace(path,2.4);
        for(s=[-1,1])
            translate([0,0,s*3.35]) linear_extrude(height=0.65,center=true)
                mj_trace(path,1.55);
    }
}

// ===== assembly =====
union() {
  head();
  translate([0,0,haft_base]) haft();
  translate([-frame_center,0,0]) left_frame();
  translate([frame_center,0,0]) right_frame();
  translate([0,-head_waist+1.15,0]) rotate([90,0,0]) front_relief();
  translate([0,0,grip_start]) grip();
  translate([0,0,heel_bottom]) heel();
  translate([1,-1,heel_bottom]) rotate([0,0,-13]) wrist_loop();
}
