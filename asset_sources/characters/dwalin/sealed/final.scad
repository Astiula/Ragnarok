$fn = 0;
$fa = 6;
$fs = 1;

// ===== parameters =====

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

module torso_section(z, x, y, offset=0) {
    translate([0,offset,z]) scale([x,y,1]) cylinder(r=1,h=2,$fn=48);
}

module wool_fold(start, end, r) {
    hull() {
        translate(start) sphere(r=r,$fn=12);
        translate(end) sphere(r=r*0.52,$fn=12);
    }
}

module torso() {
    union() {
        for (pair=[
            [[-205,156,111,0],[-187,185,121,0]],
            [[-187,185,121,0],[-75,207,132,-3]],
            [[-75,207,132,-3],[45,244,145,-7]],
            [[45,244,145,-7],[122,245,129,-8]],
            [[122,245,129,-8],[166,200,112,-6]],
            [[166,200,112,-6],[210,84,76,0]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        hull() {
            torso_section(-205,156,111);
            torso_section(-192,174,119);
            torso_section(-179,184,122);
        }
        hull() {
            torso_section(200,88,79);
            torso_section(217,83,77);
            torso_section(220,77,73);
        }
        for (side=[-1,1]) {
            wool_fold([side*139,91,-155],[side*98,110,-115],7);
            wool_fold([side*163,-84,-145],[side*109,-111,-91],8);
            wool_fold([side*187,74,114],[side*155,88,160],6);
            wool_fold([side*187,-85,114],[side*154,-95,160],6);
        }
    }
}
module pelvis() {
    union() {
        for (pair=[
            [[-100,103,63,-4],[-83,152,95,-5]],
            [[-83,152,95,-5],[-42,182,117,-9]],
            [[-42,182,117,-9],[2,186,123,-9]],
            [[2,186,123,-9],[54,177,116,-3]],
            [[54,177,116,-3],[114,162,107,0]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        for (side=[-1,1]) {
            wool_fold([side*143,62,38],[side*158,44,-27],5);
            wool_fold([side*78,-113,-24],[side*122,-100,-50],5);
        }
    }
}
module neck() {
    union() {
        for (pair=[
            [[-35,75,68,-3],[-13,69,65,0]],
            [[-13,69,65,0],[12,62,59,3]],
            [[12,62,59,3],[35,66,62,6]],
            [[35,66,62,6],[42,60,55,7]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        for (side=[-1,1])
            wool_fold([side*43,48,-10],[side*31,55,31],7);
    }
}
module face_volume(center, radii) {
    translate(center) scale(radii) sphere(r=1,$fn=24);
}

module head() {
    union() {
        difference() {
            union() {
                face_volume([0,-6,37],[105,100,113]);
                hull() {
                    face_volume([0,24,-65],[66,67,46]);
                    face_volume([0,13,-13],[105,86,66]);
                }
                for (s=[-1,1]) {
                    face_volume([s*63,62,-8],[43,40,40]);
                    face_volume([s*99,-3,-7],[20,23,37]);
                }
            }
            for (s=[-1,1]) {
                face_volume([s*48,91,24],[29,20,16]);
                face_volume([s*111,13,-6],[11,12,22]);
            }
        }
        hull() {
            face_volume([0,88,36],[16,18,23]);
            face_volume([0,115,-1],[26,26,21]);
        }
        face_volume([0,77,-51],[44,23,19]);
        for (s=[-1,1]) {
            face_volume([s*20,103,-9],[15,19,14]);
            face_volume([s*48,72,24],[24,18,10]);
            hull() {
                face_volume([s*25,81,39],[15,18,12]);
                face_volume([s*73,67,44],[22,17,11]);
            }
            wool_fold([s*65,88,8],[s*76,79,16],5);
        }
    }
}
module hair() {
    intersection() {
        union() {
            intersection() {
                face_volume([0,-11,39],[110,105,114]);
                rotate([-32,0,0]) translate([-140,-140,30]) cube([280,280,200]);
            }
            for (i=[-4:4]) {
                x=i*17;
                rise=sqrt(1-pow(x/112,2));
                a=[x-6,64*rise,37+75*rise];
                b=[x+5,4,36+110*rise];
                c=[x+2,-65*rise,36+87*rise];
                d=[x-6,-99*rise,39+35*rise];
                wool_fold(a,b,8);
                wool_fold(b,c,8);
                wool_fold(c,d,8);
            }
            for (s=[-1,1]) {
                wool_fold([s*90,42,82],[s*105,8,42],12);
                wool_fold([s*104,7,48],[s*99,-12,-23],9);
            }
        }
        translate([-160,-160,-110]) cube([320,320,260]);
    }
}
module beard() {
    union() {
        hull() {
            face_volume([0,-13,-56],[84,42,24]);
            face_volume([0,13,-89],[76,37,44]);
        }
        for (s=[-1,1]) {
            hull() {
                face_volume([s*84,-25,-15],[19,22,25]);
                face_volume([s*65,3,-63],[29,34,42]);
            }
            hull() {
                face_volume([s*15,23,-23],[20,15,12]);
                face_volume([s*61,18,-48],[23,21,18]);
            }
            hull() {
                face_volume([s*43,24,-103],[23,20,27]);
                face_volume([s*39,54,-198],[14,14,20]);
            }
            for (j=[0:6]) {
                t=j/6;
                translate([s*(43-4*t),27+27*t,-106-88*t])
                    rotate([0,s*32*cos(j*180),0])
                        scale([1,0.83,1.36]) sphere(r=22-6*t,$fn=16);
            }
            translate([s*39,54,-204]) scale([1,0.87,1])
                cylinder(r=20,h=13,$fn=24);
            face_volume([s*39,54,-209],[16,14,20]);
        }
    }
}
module apron_band(z,w,front,edge) {
    hull() for (s=[-1,0,1])
        translate([s*(w-5),(s==0?front:edge)-8,z])
            scale([1,1.8,0.65]) sphere(r=8,$fn=16);
}

module apron() {
    union() {
        difference() {
            union() {
                for (pair=[
                    [[-227,148,138,84],[-196,156,136,82]],
                    [[-196,156,136,82],[-103,145,126,101]],
                    [[-103,145,126,101],[-78,145,128,112]],
                    [[-78,145,128,112],[18,120,138,127]],
                    [[18,120,138,127],[135,105,141,137]],
                    [[135,105,141,137],[171,94,134,126]]
                ]) hull() for (p=pair) apron_band(p[0],p[1]-3,p[2],p[3]);
            }
            translate([0,105,-248])
                rotate([90,0,0]) linear_extrude(height=150,center=true)
                    polygon([[-15,0],[15,0],[0,72]]);
        }
        for (s=[-1,1]) {
            hull() {
                face_volume([s*77,123,160],[13,13,16]);
                face_volume([s*88,116,213],[12,8,14]);
            }
            hull() {
                face_volume([s*88,116,213],[12,8,14]);
                face_volume([s*93,105,242],[13,9,15]);
            }
            hull() {
                face_volume([s*93,105,242],[13,9,15]);
                face_volume([s*95,72,280],[13,12,12]);
            }
            hull() {
                face_volume([s*95,72,280],[13,12,12]);
                face_volume([s*94,44,292],[12,10,10]);
            }
            face_volume([s*78,138,160],[8,5,8]);
            wool_fold([s*93,94,-206],[s*87,99,-125],5);
        }
    }
}
module belt() {
    union() {
        for (pair=[[[-23,181,125,-3],[-17,190,133,-2]],[[-17,190,133,-2],[15,193,134,-2]],[[15,193,134,-2],[22,188,128,-2]]])
            hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        for (pair=[
            [[-166,79],[-138,121]],
            [[-138,121],[-75,135]],
            [[-75,135],[0,139]],
            [[0,139],[75,135]],
            [[75,135],[138,121]],
            [[138,121],[166,79]]
        ]) hull() for (p=pair) for (z=[-16,16])
            face_volume([p[0],p[1]-7,z],[8,12,5]);
        translate([0,8,0]) {
            difference() {
                hull() for (x=[-36,36],z=[-15,15])
                    face_volume([x,135,z],[8,12,8]);
                translate([-29,138,-10]) cube([58,16,20]);
            }
            wool_fold([-31,138,0],[22,144,0],5);
        }
    }
}
module left_upper_arm() {
    union() {
        face_volume([0,0,-13],[76,77,69]);
        for (pair=[
            [[-18,73,75],[-76,71,73]],
            [[-76,71,73],[-143,61,64]],
            [[-143,61,64],[-211,51,54]],
            [[-211,51,54],[-237,47,51]],
            [[-221,52,55],[-228,56,59]],
            [[-228,56,59],[-240,54,57]],
            [[-240,54,57],[-244,49,53]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2]);
        wool_fold([-49,47,-46],[-61,29,-91],7);
        wool_fold([-44,-52,-75],[-57,-28,-130],6);
        wool_fold([-26,55,-170],[-38,39,-209],6);
        wool_fold([22,-52,-156],[29,-43,-203],5);
    }
}
module left_forearm() {
    union() {
        face_volume([0,0,-12],[44,46,41]);
        for (pair=[
            [[-14,43,44],[-52,45,46]],
            [[-52,45,46],[-89,39,41]],
            [[-89,39,41],[-132,29,34]],
            [[-132,29,34],[-174,25,30]],
            [[-174,25,30],[-194,24,28]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2]);
        hull() {
            face_volume([-13,20,-55],[29,27,41]);
            face_volume([-15,13,-104],[22,22,32]);
        }
        wool_fold([7,29,-129],[7,28,-169],4);
    }
}
module left_hand() {
    union() {
        hull() {
            face_volume([0,0,1],[23,27,17]);
            face_volume([-1,-3,-35],[22,36,26]);
            face_volume([-4,-4,-57],[18,33,18]);
        }
        for (finger=[[-28,77,8],[-11,88,10],[8,89,10],[26,81,9]]) {
            y=finger[0];
            z=finger[1];
            r=finger[2];
            hull() {
                face_volume([-9,y,-54],[r+4,r,16]);
                face_volume([-13,y,-z+13],[r+3,r,13]);
            }
            hull() {
                face_volume([-13,y,-z+13],[r+3,r,13]);
                face_volume([1,y-2,-z],[r+1,r-1,10]);
            }
        }
        hull() {
            face_volume([12,18,-28],[16,18,24]);
            face_volume([17,32,-45],[12,13,16]);
        }
        hull() {
            face_volume([17,32,-45],[12,13,16]);
            face_volume([12,32,-60],[11,10,14]);
        }
    }
}
module right_upper_arm() {
    mirror([1,0,0]) left_upper_arm();
}
module right_forearm() {
    mirror([1,0,0]) left_forearm();
}
module right_hand() {
    mirror([1,0,0]) left_hand();
}
module left_thigh() {
    union() {
        for (pair=[
            [[16,58,65,-10],[-18,77,82,-9]],
            [[-18,77,82,-9],[-64,86,86,-7]],
            [[-64,86,86,-7],[-111,83,82,-4]],
            [[-111,83,82,-4],[-175,73,71,0]],
            [[-175,73,71,0],[-228,66,63,5]],
            [[-228,66,63,5],[-273,58,61,9]],
            [[-273,58,61,9],[-298,52,55,9]],
            [[-298,52,55,9],[-309,37,43,9]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        wool_fold([-45,60,-128],[-31,63,-206],7);
        wool_fold([30,61,-167],[18,57,-233],6);
        wool_fold([-42,-43,-250],[-6,-49,-268],7);
        wool_fold([-61,-44,-100],[-64,-25,-167],6);
    }
}
module left_shin() {
    union() {
        for (pair=[
            [[20,43,43,4],[1,51,54,4]],
            [[1,51,54,4],[-34,54,57,-4]],
            [[-34,54,57,-4],[-76,60,63,-12]],
            [[-76,60,63,-12],[-114,58,60,-11]],
            [[-114,58,60,-11],[-166,45,46,-7]],
            [[-166,45,46,-7],[-214,41,44,-4]],
            [[-214,41,44,-4],[-241,36,39,-4]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        wool_fold([-21,46,-42],[-14,41,-109],6);
        wool_fold([22,43,-84],[12,39,-162],6);
        wool_fold([-21,-67,-94],[-17,-49,-162],7);
        wool_fold([28,25,-171],[21,31,-212],6);
    }
}
module boot_outline(z, inset) {
    hull() {
        torso_section(z,47-inset,48-inset,-12);
        translate([-8,0,0]) torso_section(z,56-inset,59-inset,66);
    }
}

module left_boot() {
    union() {
        hull() { boot_outline(0,5); boot_outline(5,0); boot_outline(14,0); }
        hull() { boot_outline(13,1); boot_outline(18,3); }
        hull() { boot_outline(17,3); boot_outline(23,1); boot_outline(30,3); }
        hull() {
            boot_outline(27,4);
            translate([-7,0,0]) torso_section(50,45,46,57);
            torso_section(74,42,45,11);
        }
        for (pair=[
            [[29,43,47,-9],[64,46,50,-4]],
            [[64,46,50,-4],[91,44,47,0]],
            [[91,44,47,0],[132,46,49,0]],
            [[132,46,49,0],[153,49,51,0]],
            [[140,46,49,0],[145,52,54,0]],
            [[145,52,54,0],[154,53,55,0]],
            [[154,53,55,0],[160,49,51,0]]
        ]) hull() for (s=pair) torso_section(s[0],s[1],s[2],s[3]);
        wool_fold([-38,-28,43],[-38,-15,111],5);
        wool_fold([36,19,56],[39,12,100],5);
    }
}
module right_thigh() {
    mirror([1,0,0]) left_thigh();
}
module right_shin() {
    mirror([1,0,0]) left_shin();
}
module right_boot() {
    mirror([1,0,0]) left_boot();
}

// ===== assembly =====
union() {
  translate([0,0,975]) torso();
  translate([0,0,700]) pelvis();
  translate([0,0,1193]) neck();
  translate([0,8,1330]) head();
  translate([0,8,1330]) hair();
  translate([0,86,1330]) beard();
  translate([0,0,885]) apron();
  translate([0,0,782]) belt();
  translate([-225,0,1110]) rotate([0,25,0]) left_upper_arm();
  translate([-325,0,910]) rotate([0,24.5,0]) left_forearm();
  translate([-403,0,738]) rotate([0,19,0]) left_hand();
  translate([225,0,1110]) rotate([0,-25,0]) right_upper_arm();
  translate([325,0,910]) rotate([0,-24.5,0]) right_forearm();
  translate([403,0,738]) rotate([0,-19,0]) right_hand();
  translate([-105,0,646]) rotate([0,3,0]) left_thigh();
  translate([-120,5,355]) rotate([0,2,0]) left_shin();
  translate([-128,1,0]) rotate([0,0,6]) left_boot();
  translate([105,0,646]) rotate([0,-3,0]) right_thigh();
  translate([120,5,355]) rotate([0,-2,0]) right_shin();
  translate([128,1,0]) rotate([0,0,-6]) right_boot();
}
