using System;
using System.IO;
using System.Xml;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
// 03_六轴 parts (3b). Geometry in mm, each part in its kinematic body frame (SPEC_3a v2: world-aligned at q=0,
// origin on the joint axis). Body origins at q=0: b1 (0,0,0), b2 J2 (60,200,0), b3 J3 (310,200,0),
// b4 J4 foot (310,240,0), b5/b6 W (530,240,0). Crank/coupler frames: origin J2 (crank 165 deg at q=0).
public static class Robot6 {
 static ISldWorks sw; static StreamWriter log;
 const int X = 0, Y = 1, Z = 2;
 public static readonly double[] A0 = { 60 * Math.Cos(165 * Math.PI / 180), 60 * Math.Sin(165 * Math.PI / 180) };
 public static void Connect() {
  try { sw = (ISldWorks)Marshal.GetActiveObject("SldWorks.Application"); }
  catch { sw = (ISldWorks)Activator.CreateInstance(Type.GetTypeFromProgID("SldWorks.Application")); }
  sw.Visible = true; sw.UserControl = true;
 }
 static string[] FindMaterial(Func<string, double, bool> ok) {
  foreach (string db in (string[])sw.GetMaterialDatabases()) {
   var x = new XmlDocument(); try { x.Load(db); } catch { continue; }
   foreach (XmlNode n in x.SelectNodes("//material")) {
    XmlNode d = n.SelectSingleNode("physicalproperties/DENS");
    if (d == null) continue;
    string nm = n.Attributes["name"].Value; double rho = double.Parse(d.Attributes["value"].Value, System.Globalization.CultureInfo.InvariantCulture);
    if (ok(nm, rho)) return new[] { db, nm, rho.ToString() };
   }
  }
  throw new Exception("material not found");
 }
 // SPEC v3.0: crank, coupler and belt removed (direct drives); sign_probe is built for the mass-property sign test only
 static readonly string[] allParts = { "base", "turret", "m1", "m2", "m3", "upper_arm", "elbow", "m4", "forearm", "m5", "wrist", "m6", "flange", "gripper", "sign_probe" };
 public static void BuildParts(string dir) { BuildParts(dir, ""); }
 // only: comma-separated part names (empty = all); used for trial builds in a staging folder
 public static void BuildParts(string dir, string only) {
  Connect();
  string[] list = only.Length == 0 ? allParts : only.Split(',');
  Directory.CreateDirectory(dir);
  // refuse before any output file is opened (2026-10-31: the check used to run after massprops_parts.csv was truncated)
  IModelDoc2 asm0 = (IModelDoc2)sw.GetOpenDocumentByName(Path.Combine(dir, "robot6.SLDASM"));
  if (asm0 != null && asm0.GetSaveFlag()) throw new Exception("robot6.SLDASM has unsaved changes");
  foreach (string p in list) {
   IModelDoc2 o = (IModelDoc2)sw.GetOpenDocumentByName(Path.Combine(dir, p + ".SLDPRT"));
   if (o != null && o.GetSaveFlag()) throw new Exception(p + " open with unsaved changes");
  }
  using (log = new StreamWriter(Path.Combine(dir, "cad_parts_log.txt"), false, new UTF8Encoding(true)))
  using (var csv = new StreamWriter(Path.Combine(dir, "massprops_parts.csv"), false, new UTF8Encoding(true))) {
   log.WriteLine("SW " + sw.RevisionNumber() + "  " + DateTime.Now.ToString("s"));
   string[] al = FindMaterial((n, r) => n.Contains("6061") && !n.Contains("-O") && !n.Contains("-T") && Math.Abs(r - 2700) < 1e-6);
   string[] st = FindMaterial((n, r) => (n.Contains("1020") || n.Contains("普通碳钢")) && r > 7700 && r < 8000);
   log.WriteLine("aluminium: " + al[1] + " rho=" + al[2] + " db=" + al[0]);
   log.WriteLine("motor steel: " + st[1] + " rho=" + st[2] + " db=" + st[0]);
   csv.WriteLine("part,material,density,mass_kg,volume_m3,cx,cy,cz,Lxx,Lxy,Lxz,Lyx,Lyy,Lyz,Lzx,Lzy,Lzz");
   IModelDoc2 asm = (IModelDoc2)sw.GetOpenDocumentByName(Path.Combine(dir, "robot6.SLDASM"));   // parts are rebuilt in place
   if (asm != null) { if (asm.GetSaveFlag()) throw new Exception("robot6.SLDASM has unsaved changes"); sw.CloseDoc(asm.GetTitle()); log.WriteLine("closed robot6.SLDASM before rebuilding parts"); }
   foreach (string p in list) {
    string path = Path.Combine(dir, p + ".SLDPRT");
    IModelDoc2 open = (IModelDoc2)sw.GetOpenDocumentByName(path);
    if (open != null) { if (open.GetSaveFlag()) throw new Exception(p + " open with unsaved changes"); sw.CloseDoc(open.GetTitle()); }
    var b = new PartBuilder(sw, p, log);
    try {
     Define(p, b);
     string[] mat = p.StartsWith("m") && p.Length == 2 ? st : al;
     b.Finish(dir, mat[0], mat[1], csv);
    } catch {   // the half-built document was created by this run and never saved: close it, keep the error
     log.WriteLine(p + ": FAILED, closing the unsaved generated document " + b.Doc.GetTitle()); log.Flush();
     sw.CloseDoc(b.Doc.GetTitle()); throw;
    }
    sw.CloseDoc(b.Doc.GetPathName());   // by full path: a same-named part may be open from another folder
    log.Flush();
   }
   log.WriteLine("ALL PARTS OK");
  }
 }
 // v4 style (after the user's reference pictures): machined silver joints and truss links, black stepper motors,
 // gunmetal base cabin and J1 column, lime-green accent rings. Colours as 8-bit RGB (SolidWorks stores them that way).
 static double[] C8(int r, int g, int b, double spec) { return new[] { r / 255.0, g / 255.0, b / 255.0, spec }; }
 static readonly double[] Silver = C8(166, 172, 180, 0.9), Black = C8(30, 31, 34, 0.5), Gunmetal = C8(58, 62, 68, 0.45),
  Green = C8(122, 214, 30, 0.6), Rubber = C8(15, 15, 15, 0.1),
  Blue = C8(30, 90, 200, 0.5), Orange = C8(235, 110, 20, 0.5), Pcb = C8(20, 105, 55, 0.4);
 // round motor (hidden inside the J1 column): flange, body, rear cap, encoder boss along 'axis' from the mounting face a0 (s = +1/-1)
 static void RoundMotor(PartBuilder b, int axis, double cu, double cv, double a0, int s, double hw, double rb, double lb, double rc, double lc) {
  Func<double, double, double> lo = (x, y) => Math.Min(a0 + s * x, a0 + s * y), hi = (x, y) => Math.Max(a0 + s * x, a0 + s * y);
  b.Cyl(axis, cu, cv, hw, lo(0, 4), hi(0, 4));
  b.Cyl(axis, cu, cv, rb, lo(4, 4 + lb), hi(4, 4 + lb));
  b.Cyl(axis, cu, cv, rc, lo(4 + lb, 4 + lb + lc), hi(4 + lb, 4 + lb + lc));
  b.Cyl(axis, cu, cv, 6, lo(4 + lb + lc, 8 + lb + lc), hi(4 + lb + lc, 8 + lb + lc));
  double end = a0 + s * (4 + lb + lc), mid = a0 + s * (4 + lb);
  b.Fillet(3, b.BodyEdges(), PartBuilder.Circles(axis, rc, end), 1, "cap rim");
  b.Fillet(1.5, b.BodyEdges(), PartBuilder.Circles(axis, rb, mid), 1, "body rim");
 }
 // exposed stepper drive from the mounting face a0 outwards (s = +1/-1): silver planetary reducer (radius rr, length lr),
 // green ring (rr + 1.5, 2 mm), black square body (half width h, corners chamfered 4 mm, length lb), silver encoder cap (rc, lc; 0 = none)
 static void Stepper(PartBuilder b, int axis, double cu, double cv, double a0, int s, double rr, double lr, double h, double lb, double rc, double lc) {
  Func<double, double, double> lo = (x, y) => Math.Min(a0 + s * x, a0 + s * y), hi = (x, y) => Math.Max(a0 + s * x, a0 + s * y);
  double c = 4;
  b.Cyl(axis, cu, cv, rr, lo(0, lr), hi(0, lr));
  b.Cyl(axis, cu, cv, rr + 1.5, lo(lr, lr + 2), hi(lr, lr + 2));
  Func<double, double, double[]> oct = (hh, cc) => new[] { cu - hh + cc, cv - hh, cu + hh - cc, cv - hh, cu + hh, cv - hh + cc, cu + hh, cv + hh - cc, cu + hh - cc, cv + hh, cu - hh + cc, cv + hh, cu - hh, cv + hh - cc, cu - hh, cv - hh + cc };
  double b0 = lr + 2, b1 = lr + 2 + lb;
  b.Poly(axis, oct(h, c), lo(b0, b1), hi(b0, b1));
  // v6 detail: cooling grooves (1.6 wide, 1.2 deep) round the body, connector box near the rear, 4 corner bolts on the front face
  int ng = lb >= 30 ? 3 : 1;
  for (int k = 1; k <= ng; k++) {
   double g = b0 + lb * k / (ng + 1.0) - 0.8;
   b.Feature(true, axis, new List<double[]> { oct(h + 3, 0), oct(h - 1.2, c - 0.5) }, lo(g, g + 1.6), hi(g, g + 1.6));
  }
  if (lb >= 30) b.Prof(axis, PartBuilder.RoundRect(cu - 7, cu + 7, cv + h - 1, cv + h + 5, 1.5), lo(b1 - 14, b1 - 3), hi(b1 - 14, b1 - 3));
  b.BoltCircle(axis, cu, cv, (h - 4.5) * Math.Sqrt(2), 4, Math.PI / 4, 1.8, a0 + s * b0, -s, 1.5);
  if (lc > 0) b.Cyl(axis, cu, cv, rc, lo(b1, b1 + lc), hi(b1, b1 + lc));
  b.FaceColour(PartBuilder.CylFaces(axis, cu, cv, rr), Silver, 1, "reducer");
  b.FaceColour(PartBuilder.CylFaces(axis, cu, cv, rr + 1.5), Green, 1, "drive ring");
  b.FaceColour(PartBuilder.CylFacesR(axis, 1.8), Silver, 4, "body bolts");
  if (lc > 0) b.FaceColour(PartBuilder.CylFaces(axis, cu, cv, rc), Silver, 1, "encoder cap");
 }
 // v6 integrated joint drive (motor + reducer + encoder inside a short coaxial drum, as in the user's reference pictures):
 // from the mounting face a0 outwards (s = +1/-1): silver housing (radius R, length L), green ring (R + 1, 2 mm, 3 mm before the end),
 // black end cap (R - 2, 3 mm) with 6 silver bolts and a centre boss. No motor sticks out of the joint.
 static void JointDrive(PartBuilder b, int axis, double cu, double cv, double a0, int s, double R, double L) {
  Func<double, double, double> lo = (x, y) => Math.Min(a0 + s * x, a0 + s * y), hi = (x, y) => Math.Max(a0 + s * x, a0 + s * y);
  b.Cyl(axis, cu, cv, R, lo(0, L), hi(0, L));
  b.Tube(axis, cu, cv, R - 3, R + 1, lo(L - 5, L - 3), hi(L - 5, L - 3));
  b.Cyl(axis, cu, cv, R - 2, lo(L, L + 3), hi(L, L + 3));
  b.Cyl(axis, cu, cv, 0.3 * R, lo(L + 3, L + 4.5), hi(L + 3, L + 4.5));
  b.BoltCircle(axis, cu, cv, 0.68 * R, 6, Math.PI / 6, 1.6, a0 + s * (L + 3), s, 1.2);
  b.FaceColour(PartBuilder.CylFaces(axis, cu, cv, R), Silver, 2, "drive housing");
  b.FaceColour(PartBuilder.CylFaces(axis, cu, cv, R + 1), Green, 1, "drive ring");
  b.FaceColour(PartBuilder.CylFacesR(axis, 1.6), Silver, 6, "cap bolts");
 }
 static Func<IFace2, bool> AnyFace(params Func<IFace2, bool>[] fs) { return f => { foreach (var g in fs) if (g(f)) return true; return false; }; }
 static double[] Octagon(double h, double c) {   // square of half width h with 45-degree corners c, counter-clockwise
  return new[] { -h + c, -h, h - c, -h, h, -h + c, h, h - c, h - c, h, -h + c, h, -h, h - c, -h, -h + c };
 }
 static void Define(string p, PartBuilder b) {
  double ax = A0[0], ay = A0[1];
  switch (p) {
  case "base":                                  // fixed: 4 feet, faceted control cabin (top 26 mm < lowest moving part 32.9 mm), vents, green stripes,
                                                // skirt, drum (J1 mate r80), internal ring gear, bearing outer ring
   b.Feature(false, Y, new List<double[]> { new double[] { 80, 80, 9 }, new double[] { -80, 80, 9 }, new double[] { -80, -80, 9 }, new double[] { 80, -80, 9 } }, 0, 8);
   b.Poly(Y, Octagon(110, 32), 8, 26);
   b.Cyl(Y, 0, 0, 40, 10, 56);                  // v6 central core of the layered stack
   b.Chamfer(10, b.FaceEdges(Y, 26), PartBuilder.Not(PartBuilder.Circles(Y, 40, double.NaN)), 8, "cabin top facets");
   for (int k = 0; k < 5; k++) b.CutProf(X, PartBuilder.Hull2(12, -44 + 20 * k, 2.2, 12, -32 + 20 * k, 2.2), 100, 110);   // vents in the +X face
   b.Poly(Z, new double[] { 10, 8, 24, 8, 46, 16, 32, 16 }, 110, 111);     // green stripes on the side faces
   b.Poly(Z, new double[] { 10, 8, 24, 8, 46, 16, 32, 16 }, -111, -110);
   for (int k = 0; k < 3; k++) b.CutProf(X, PartBuilder.RoundRect(10, 15, -40 + 20 * k, -28 + 20 * k, 1), -110, -104);   // final pass: connector ports in the -X face
   b.Cyl(Y, 0, 0, 88, 26, 32);
   // v6 layered electronics stack (within r 85, like the old r80/r88 envelope): mounting plate, 4 standoffs, controller board
   // with 3 chips and a finned heat sink, top plate with 4 screws, J1 bearing ring (J1 mate r80)
   b.Prof(Y, PartBuilder.RoundRect(-60, 60, -60, 60, 6), 32, 36);
   b.Feature(false, Y, new List<double[]> { new double[] { 50, 50, 4.5 }, new double[] { -50, 50, 4.5 }, new double[] { -50, -50, 4.5 }, new double[] { 50, -50, 4.5 } }, 36, 54);
   b.Prof(Y, PartBuilder.RoundRect(-54, 54, -54, 54, 3), 40, 42);
   b.Prof(Y, PartBuilder.RoundRect(42, 52, -12, 12, 1), 42, 44.5);
   b.Prof(Y, PartBuilder.RoundRect(-52, -42, -12, 12, 1), 42, 44.5);
   b.Prof(Y, PartBuilder.RoundRect(-12, 12, 42, 52, 1), 42, 44.5);
   b.Prof(Y, PartBuilder.RoundRect(-20, 20, -53, -42, 1), 42, 52);
   for (int k = 0; k < 6; k++) b.Feature(true, Z, new List<double[]> { new double[] { -17 + 6 * k, 45, -14 + 6 * k, 45, -14 + 6 * k, 53, -17 + 6 * k, 53 } }, -53, -42);
   b.Prof(Y, PartBuilder.RoundRect(-60, 60, -60, 60, 6), 52, 56);
   b.BoltCircle(Y, 0, 0, 56 * Math.Sqrt(2), 4, Math.PI / 4, 3.2, 36, 1, 1.5);   // corner screws on the mounting plate (the r80 J1 ring covers the top plate)
   b.Cyl(Y, 0, 0, 80, 56, 60);
   b.Loops(Y, new List<double[]> { new double[] { 0, 0, 75 }, PartBuilder.Gear(0, 0, 66, 63, 48) }, 60, 72);
   b.Tube(Y, 0, 0, 26, 34, 60, 80);
   b.Fillet(2, b.BodyEdges(), PartBuilder.Circles(Y, 88, 32), 1, "skirt rim");
   b.Fillet(2, b.BodyEdges(), PartBuilder.Circles(Y, 80, 60), 1, "drum rim");
   b.FaceColour(AnyFace(PartBuilder.PlaneFaces(Z, 111), PartBuilder.PlaneFaces(Z, -111)), Green, 2, "side stripes");
   b.FaceColour(AnyFace(PartBuilder.CylFaces(Y, 80, 80, 9), PartBuilder.CylFaces(Y, -80, 80, 9), PartBuilder.CylFaces(Y, -80, -80, 9), PartBuilder.CylFaces(Y, 80, -80, 9)), Silver, 4, "feet");
   b.FaceColour(PartBuilder.CylFaces(Y, 0, 0, 88), Green, 1, "J1 base ring");
   b.FaceColour(PartBuilder.PlaneFaces(Y, 42), Pcb, 1, "controller board");
   b.FaceColour(PartBuilder.PlaneFaces(Y, 44.5), Black, 3, "chips");   // 44.5: the heat-sink slot bottoms are at 45
   b.FaceColour(PartBuilder.CylFacesR(Y, 4.5), Silver, 4, "standoffs");
   b.FaceColour(PartBuilder.CylFacesR(Y, 3.2), Silver, 4, "corner screws");
   b.FaceColour(PartBuilder.CylFaces(Y, 0, 0, 80), Silver, 1, "J1 bearing ring");
   b.FaceColour(PartBuilder.CylFaces(Y, 0, 0, 40), Black, 2, "core");
   b.FaceColour(PartBuilder.PlaneFaces(X, -104), Black, 3, "connector ports");
   b.Rgb = Gunmetal;
   break;
  case "turret":                                // b1: bearing inner ring, disc (J1 mate r70), gunmetal J1 column round M1, silver column,
                                                // teardrop cheeks (J2 bore r10), J2 joint-module drums with green rings
   b.Tube(Y, 0, 0, 18, 26, 60, 80);
   b.Cyl(Y, 0, 0, 70, 80, 100);
   b.CutCyl(Y, -50, 0, 4.5, 80, 100);
   b.Prof(Y, PartBuilder.RoundRect(-25, 30, -28, 28, 10), 100, 172);
   b.Prof(Y, PartBuilder.RoundRect(-20, 25, -23, 23, 8), 172, 176);
   b.Prof(Z, PartBuilder.Hull2(60, 200, 30, 40, 160, 20), 18, 30);
   b.Prof(Z, PartBuilder.Hull2(60, 200, 30, 40, 160, 20), -30, -18);
   b.CutCyl(Z, 60, 200, 10, -30, 30);
   b.Fillet(3, b.FaceEdges(Z, 30), PartBuilder.Not(PartBuilder.Circles(Z, 10, double.NaN)), 4, "cheek +z outline");
   b.Fillet(3, b.FaceEdges(Z, -30), PartBuilder.Not(PartBuilder.Circles(Z, 10, double.NaN)), 4, "cheek -z outline");
   b.Fillet(2, b.BodyEdges(), PartBuilder.Circles(Y, 70, 100), 1, "disc rim");
   b.Tube(Y, 0, 0, 72, 76, 84, 150);            // J1 column (top 8.8 mm below the upper arm at q2 = -45)
   b.Cyl(Y, 0, 0, 76, 150, 154);
   b.Tube(Y, 0, 0, 74, 77, 138, 142);
   b.Tube(Y, 0, 0, 74, 77, 88, 92);              // v6 second green ring at the column foot
   b.BoltCircle(Y, 0, 0, 66, 16, 0, 1.8, 154, 1, 1.5);   // J1 column top bolts (upper arm at q2 = -45 still about 5 mm above)
   // v6 J2 joint modules (layered): bearing ring r40, gunmetal body r38, green ring, silver output flange r34 with 8 bolts;
   // the drives bolt on at |z| = 36 (module top y = 160 > J1 column top 154)
   foreach (int sz in new[] { 1, -1 }) {
    Func<double, double, double> zl = (p0, p1) => Math.Min(sz * p0, sz * p1), zh = (p0, p1) => Math.Max(sz * p0, sz * p1);
    b.Cyl(Z, 60, 200, 40, zl(18, 22), zh(18, 22));
    b.Cyl(Z, 60, 200, 38, zl(22, 30), zh(22, 30));
    b.Tube(Z, 60, 200, 30, 39.5, zl(30, 32), zh(30, 32));
    b.Cyl(Z, 60, 200, 34, zl(32, 36), zh(32, 36));
   }
   b.CutCyl(Z, 60, 200, 10, -36, 36);           // re-open the J2 bore (J2 mate r10) through the modules
   b.BoltCircle(Z, 60, 200, 29, 8, Math.PI / 8, 2.2, -36, -1, 1.6);
   b.Cyl(Z, 60, 200, 25, -40, -36);             // black end cap on the -Z module (SPEC v3.0 moved M3 to the elbow), centre boss
   b.Cyl(Z, 60, 200, 9, -41.5, -40);
   b.FaceColour(AnyFace(PartBuilder.CylFaces(Y, 0, 0, 76), PartBuilder.PlaneFaces(Y, 154)), Gunmetal, 4, "J1 column");
   b.FaceColour(PartBuilder.CylFaces(Z, 60, 200, 38), Gunmetal, 2, "J2 module bodies");
   b.FaceColour(AnyFace(PartBuilder.CylFaces(Z, 60, 200, 25), PartBuilder.PlaneFaces(Z, -40)), Black, 2, "J2 -Z end cap");
   b.FaceColour(PartBuilder.CylFacesR(Z, 2.2), Silver, 8, "J2 -Z flange bolts");
   b.FaceColour(PartBuilder.CylFaces(Y, 0, 0, 77), Green, 2, "J1 rings");
   b.FaceColour(PartBuilder.CylFaces(Z, 60, 200, 39.5), Green, 2, "J2 rings");
   b.Rgb = Silver;
   break;
  case "m1":                                    // b1: vertical J1 motor inside the J1 column, pinion (tip 1 mm inside ring tip)
   RoundMotor(b, Y, -50, 0, 100, 1, 20, 19, 32, 16, 8);
   b.Cyl(Y, -50, 0, 4, 72, 100);
   b.Poly(Y, PartBuilder.Gear(-50, 0, 9.5, 12, 12), 60, 72);
   b.Rgb = Black;
   break;
  case "m2":                                    // b1: J2 integrated drive, +Z side of the joint module
   JointDrive(b, Z, 60, 200, 36, 1, 34, 22);    // v6: integrated drive, flush with the J2 module flange (r34)
   b.Rgb = Black;
   break;
  case "m3":                                    // b2 (SPEC v3.0): J3 direct drive on the upper-arm end, coaxial with J3, -Z side of the elbow
   JointDrive(b, Z, 250, 0, -37, -1, 30, 20);   // v6: integrated drive from z = -37 (elbow -Z flange bolts end at -36.5)
   b.Rgb = Black;
   break;
  case "upper_arm":                             // b2 (v6): twin side plates (z 9..15 each side, half height 16: a wider taper hit the J1 column top
                                                // at q2 = -45, q3 = 0) with long windows, a spacer, blue/orange cable runs between the plates,
                                                // hubs r25 with bolt circles, J2/J3 shafts (mates r10)
   b.Cyl(Z, 0, 0, 25, -15, 15);
   b.Cyl(Z, 250, 0, 25, -15, 15);
   b.Prof(Z, PartBuilder.Hull2(0, 0, 16, 250, 0, 16), 9, 15);
   b.Prof(Z, PartBuilder.Hull2(0, 0, 16, 250, 0, 16), -15, -9);
   b.CutProf(Z, PartBuilder.Hull2(45, 0, 7.5, 108, 0, 7.5), -15, 15);
   b.CutProf(Z, PartBuilder.Hull2(142, 0, 7.5, 205, 0, 7.5), -15, 15);
   b.Cyl(Z, 125, 0, 6, -10, 10);                // spacer between the plates (overlaps them)
   b.Cyl(X, 3, 0, 2.6, 20, 230);                // cable runs (seen through the windows)
   b.Cyl(X, -3, 0, 2.4, 20, 230);
   foreach (double hx in new[] { 0.0, 250.0 }) { b.BoltCircle(Z, hx, 0, 18, 6, 0, 1.6, 15, 1, 1.2); b.BoltCircle(Z, hx, 0, 18, 6, 0, 1.6, -15, -1, 1.2); }
   b.Cyl(Z, 0, 0, 10, -30, 30);
   b.Cyl(Z, 250, 0, 10, -37, 29);               // J3 shaft (mate r10), carries the M3 drive at z = -37
   b.FaceColour(PartBuilder.CylFacesR(X, 2.6), Orange, 2, "orange cable");
   b.FaceColour(PartBuilder.CylFacesR(X, 2.4), Blue, 2, "blue cable");
   b.FaceColour(PartBuilder.CylFacesR(Z, 1.6), Gunmetal, 24, "hub bolts");
   b.Rgb = Silver;
   break;
  case "sign_probe":                            // not assembled: bar along 165 deg used by kinematics\cad_mass_model_6r.m to determine the
                                                // SolidWorks product-of-inertia sign (the v2 crank did this; SPEC v3.0 removed the crank)
   b.Prof(Z, PartBuilder.Hull2(0, 0, 6, 60 * Math.Cos(165 * Math.PI / 180), 60 * Math.Sin(165 * Math.PI / 180), 6), -4, 4);
   b.Rgb = Silver;
   break;
  case "elbow":                                 // b3 (v6): J4 housing (rounded top), J3 joint-module drums r30 round the upper-arm hub,
                                                // green rings, gunmetal output flanges with 6 bolts each side (-Z flange bolts end at -36.5, M3 at -37)
   b.Prof(X, PartBuilder.RoundPoly(new double[] { 26, -29, 64, -29, 64, 29, 26, 29 }, new double[] { 0, 12, 12, 0 }), -28, 28);
   b.Cyl(Z, 0, 0, 30, 17, 29);
   b.Cyl(Z, 0, 0, 30, -29, -17);
   b.CutCyl(Z, 0, 0, 10, -29, 29);
   b.CutCyl(X, 40, 0, 10, -28, 28);
   b.Tube(Z, 0, 0, 24, 31.5, 29, 31);
   b.Tube(Z, 0, 0, 24, 31.5, -31, -29);
   b.Tube(Z, 0, 0, 12, 27, 31, 35);
   b.Tube(Z, 0, 0, 12, 27, -35, -31);
   b.BoltCircle(Z, 0, 0, 21, 6, 0, 1.8, 35, 1, 1.5);
   b.BoltCircle(Z, 0, 0, 21, 6, 0, 1.8, -35, -1, 1.5);
   // final pass (material removal only, so no new collisions): side pockets, top pocket with 4 counterbores
   b.CutProf(Z, PartBuilder.RoundRect(-20, 20, 32, 58, 4), 27.5, 29);
   b.CutProf(Z, PartBuilder.RoundRect(-20, 20, 32, 58, 4), -29, -27.5);
   b.CutProf(Y, PartBuilder.RoundRect(-20, 20, -12, 12, 4), 62.5, 64);
   b.Feature(true, Y, new List<double[]> { new double[] { 15, 8, 1.6 }, new double[] { -15, 8, 1.6 }, new double[] { -15, -8, 1.6 }, new double[] { 15, -8, 1.6 } }, 59, 62.5);
   b.FaceColour(AnyFace(PartBuilder.PlaneFaces(Z, 27.5), PartBuilder.PlaneFaces(Z, -27.5), PartBuilder.PlaneFaces(Y, 62.5)), Gunmetal, 3, "elbow pockets");
   b.FaceColour(PartBuilder.CylFaces(Z, 0, 0, 31.5), Green, 2, "J3 rings");
   b.FaceColour(PartBuilder.CylFaces(Z, 0, 0, 27), Gunmetal, 2, "J3 output flanges");
   b.FaceColour(PartBuilder.CylFacesR(Z, 1.8), Silver, 12, "J3 bolts");
   b.Rgb = Silver;
   break;
  case "m4":                                    // b3: J4 integrated drive behind the elbow, coaxial with J4 (y=40)
   JointDrive(b, X, 40, 0, -28, -1, 22, 30);    // v6: integrated drive, r22 keeps >= 2 mm above the upper-arm plates (y <= 16) at q3 = 0
   b.Rgb = Black;
   break;
  case "forearm":                               // b4: J4 shaft (mate r10), green J4 flange ring, tube, crossbar, D-shaped J5 fork (bore r8) with green
                                                // J5 bearing rings; SPEC v3.0: no belt, cover or M5 bracket (M5 sits on the fork, coaxial with J5)
   // v6: J4 module (silver flange, green ring, 8 bolts), twin side plates with windows, spacer and cable runs instead of the tube
   b.Cyl(X, 0, 0, 10, -28, 30);
   b.Cyl(X, 0, 0, 26, 30, 34);
   b.Tube(X, 0, 0, 21, 27.5, 34, 36);
   b.Cyl(X, 0, 0, 21, 33, 44);                  // from 33: overlaps the r26 flange (the ring bore r21 only touched it along a circle)
   b.BoltCircle(X, 0, 0, 24.5, 8, Math.PI / 8, 1.6, 36, 1, 1.5);
   b.Prof(Z, PartBuilder.RoundRect(40, 168, -20, 20, 6), 9, 14);   // overlap the neck and the crossbar (end-face contact left separate bodies)
   b.Prof(Z, PartBuilder.RoundRect(40, 168, -20, 20, 6), -14, -9);
   b.CutProf(Z, PartBuilder.Hull2(58, 0, 8, 100, 0, 8), -14, 14);
   b.CutProf(Z, PartBuilder.Hull2(114, 0, 8, 150, 0, 8), -14, 14);
   b.Cyl(Z, 107, 0, 5, -10, 10);
   b.Prof(X, PartBuilder.RoundRect(-25, 25, -30, 30, 8), 164, 178);
   b.Cyl(X, 3, 0, 2.6, 40, 170);
   b.Cyl(X, -3, 0, 2.4, 40, 170);
   Seg[] fork = { Seg.L(178, -25, 220, -25), Seg.A(220, 0, 220, -25, 220, 25, 1), Seg.L(220, 25, 178, 25), Seg.L(178, 25, 178, -25) };
   b.Prof(Z, fork, 22, 30);
   b.Prof(Z, fork, -30, -22);
   b.CutCyl(Z, 220, 0, 8, -30, 30);
   b.Tube(Z, 220, 0, 12, 26.5, 30, 32);
   b.Tube(Z, 220, 0, 12, 26.5, -32, -30);
   b.Cyl(Z, 220, 0, 22, -36, -32);              // J5 bearing cap (-Z side) with 6 bolts
   b.BoltCircle(Z, 220, 0, 17, 6, 0, 1.6, -36, -1, 1.5);
   b.CutProf(Y, PartBuilder.RoundRect(166, 176, -18, 18, 2), 23.5, 25);   // final pass: crossbar side pockets (material removal only)
   b.CutProf(Y, PartBuilder.RoundRect(166, 176, -18, 18, 2), -25, -23.5);
   b.FaceColour(AnyFace(PartBuilder.PlaneFaces(Y, 23.5), PartBuilder.PlaneFaces(Y, -23.5)), Gunmetal, 2, "crossbar pockets");
   b.FaceColour(PartBuilder.CylFaces(X, 0, 0, 27.5), Green, 1, "J4 ring");
   b.FaceColour(PartBuilder.CylFaces(Z, 220, 0, 26.5), Green, 2, "J5 rings");
   b.FaceColour(PartBuilder.CylFacesR(X, 1.6), Silver, 8, "J4 bolts");
   b.FaceColour(PartBuilder.CylFacesR(Z, 1.6), Silver, 6, "J5 cap bolts");
   b.FaceColour(PartBuilder.CylFacesR(X, 2.6), Orange, 1, "orange cable");
   b.FaceColour(PartBuilder.CylFacesR(X, 2.4), Blue, 1, "blue cable");   // one face each: the r5 spacer does not split them
   b.Rgb = Silver;
   break;
  case "m5":                                    // b4 (SPEC v3.0): J5 integrated direct drive on the +Z side of the fork, coaxial with J5;
                                                // ends at z = 59 (a z = 80 stack came within 1.4 mm of the table, kinematics\m5_table_scan.m)
   JointDrive(b, Z, 220, 0, 32, 1, 22, 16);     // v6: integrated drive, ends at z = 52.5 (the 59 mm flat stepper left 19 mm above the table)
   b.Rgb = Black;
   break;
  case "wrist":                                 // b5: J5 hub/shaft (mate r8), M6 housing (J6 mate r20) with green lip (v3.0: no pulley)
   b.Cyl(Z, 0, 0, 25, -20, 20);
   b.Cyl(Z, 0, 0, 8, -30, 32);
   b.Tube(X, 0, 0, 15, 20, 22, 60);
   b.Tube(X, 0, 0, 15, 22, 55, 60);
   b.CutCyl(X, 0, 0, 11.5, 10, 25);              // M6 selection (m6_report.md): bore taken into the J5 hub, 2 mm wall to the J5 shaft
                                                 // (r 8); r 11.5 stays inside the hub (x^2 + y^2 <= 25^2 for x < 22), outer shape unchanged
   foreach (double gx in new[] { 30.0, 36.0, 42.0 }) b.Feature(true, X, new List<double[]> { new[] { 0.0, 0, 21 }, new[] { 0.0, 0, 19 } }, gx, gx + 1.5);   // v6 cooling grooves
   b.BoltCircle(Z, 0, 0, 17, 6, 0, 1.4, 20, 1, 1.2);      // hub bolts (fork cheeks start at |z| = 22)
   b.BoltCircle(Z, 0, 0, 17, 6, 0, 1.4, -20, -1, 1.2);
   b.FaceColour(PartBuilder.CylFaces(X, 0, 0, 22), Green, 1, "J6 ring");
   b.FaceColour(PartBuilder.CylFacesR(Z, 1.4), Silver, 12, "hub bolts");
   b.Rgb = Silver;
   break;
  case "m6":                                    // b5: inside the wrist housing, coaxial with J6. Selected drive (m6_report.md):
                                                // maxon ECX FLAT 22 L + GPX 22 2-stage 21:1, D 22, length 47.6 mm (longest motor
                                                // variant), front face at the housing end x = 60, output shaft to the flange
   b.Cyl(X, 0, 0, 11, 12.4, 60);
   b.Cyl(X, 0, 0, 4, 60, 62);
   b.Rgb = Black;
   break;
  case "flange":                                // b6: tool flange (J6 mate r25), 6 bolt holes on r18
   b.Cyl(X, 0, 0, 25, 62, 70);
   var holes = new List<double[]>(); for (int k = 0; k < 6; k++) holes.Add(new[] { 18 * Math.Cos(k * Math.PI / 3), 18 * Math.Sin(k * Math.PI / 3), 2.5 });
   b.Feature(true, X, holes, 62, 70);
   b.Fillet(1.5, b.BodyEdges(), PartBuilder.Any(PartBuilder.Circles(X, 25, 62), PartBuilder.Circles(X, 25, 70)), 2, "rims");
   b.Rgb = Silver;
   break;
  case "gripper":                               // b6: linkage parallel gripper: adaptor disc, palm, parallel links on both sides, pins,
                                                // finger carriages and tapered fingers with green pads; TCP at x=170, within the v1 envelope
   b.Cyl(X, 0, 0, 22, 70, 76);
   b.Prof(Z, PartBuilder.RoundRect(76, 104, -25, 25, 4), -16, 16);
   foreach (int sy in new[] { 1, -1 }) {
    b.Prof(Z, PartBuilder.Hull2(90, 6 * sy, 4, 120, 16 * sy, 4), 16, 20);
    b.Prof(Z, PartBuilder.Hull2(100, 6 * sy, 4, 130, 16 * sy, 4), -20, -16);
    foreach (double[] pin in new[] { new double[] { 90, 6 }, new double[] { 100, 6 }, new double[] { 120, 16 }, new double[] { 130, 16 } }) {
     b.Cyl(Z, pin[0], pin[1] * sy, 2.5, -20, 20);
     b.Cyl(Z, pin[0], pin[1] * sy, 3.5, 20, 21.5);              // v6 silver pin caps
     b.Cyl(Z, pin[0], pin[1] * sy, 3.5, -21.5, -20);
    }
   }
   b.Prof(Z, PartBuilder.RoundPoly(new double[] { 112, 12, 165, 12, 165, 17, 140, 20, 135, 24, 112, 24 }, new double[] { 0, 2, 2, 0, 0, 0 }), -10, 10);
   b.Prof(Z, PartBuilder.RoundPoly(new double[] { 112, -24, 135, -24, 140, -20, 165, -17, 165, -12, 112, -12 }, new double[] { 0, 0, 0, 2, 2, 0 }), -10, 10);
   foreach (int sy in new[] { 1, -1 }) {        // v6 serrated green pads: 6 teeth (tops at |y| = 9), 5 gaps (|y| = 10.5)
    var pad = new List<double>(); pad.AddRange(new double[] { 138, 12 * sy });
    for (int k = 0; k < 6; k++) { double x0 = 138 + 4.5 * k; pad.AddRange(new[] { x0, 9.0 * sy, x0 + 2.5, 9.0 * sy }); if (k < 5) pad.AddRange(new[] { x0 + 2.5, 10.5 * sy, x0 + 4.5, 10.5 * sy }); }
    pad.AddRange(new double[] { 163, 12 * sy });
    b.Poly(Z, pad.ToArray(), -8, 8);
   }
   b.FaceColour(AnyFace(PartBuilder.PlaneFaces(Y, 9), PartBuilder.PlaneFaces(Y, -9), PartBuilder.PlaneFaces(Y, 10.5), PartBuilder.PlaneFaces(Y, -10.5)), Green, 22, "serrated pads");
   b.CutProf(Y, PartBuilder.RoundRect(80, 100, -11, 11, 2), 23.5, 25);    // final pass: palm side pockets (material removal only)
   b.CutProf(Y, PartBuilder.RoundRect(80, 100, -11, 11, 2), -25, -23.5);
   b.FaceColour(AnyFace(PartBuilder.PlaneFaces(Y, 23.5), PartBuilder.PlaneFaces(Y, -23.5)), Green, 2, "palm accents");
   b.FaceColour(PartBuilder.CylFacesR(Z, 3.5), Silver, 16, "pin caps");
   b.FaceColour(PartBuilder.CylFaces(X, 0, 0, 22), Silver, 1, "adaptor");
   b.Rgb = Gunmetal;
   break;
  // Pick-and-place demo only (control\arm6_demo.slx): the 'gripper' above split into moving parts with the same geometry,
  // all in the gripper body frame. Not in allParts, not in the assembly; built with -Mode parts -Arg1 demo_gripper -Arg2 <list>.
  // Parallelogram: links A (palm pin 90,6 -> finger pin 120,16; z 16..20) and B (100,6 -> 130,16; z -20..-16) per side,
  // the finger translates; pins belong to the palm or the finger, the links have matching bores (no double volume).
  case "grip_palm":
   b.Cyl(X, 0, 0, 22, 70, 76);
   b.Prof(Z, PartBuilder.RoundRect(76, 104, -25, 25, 4), -16, 16);
   foreach (int sy in new[] { 1, -1 })
    foreach (double px in new[] { 90.0, 100.0 }) { b.Cyl(Z, px, 6 * sy, 2.5, -20, 20); b.Cyl(Z, px, 6 * sy, 3.5, 20, 21.5); b.Cyl(Z, px, 6 * sy, 3.5, -21.5, -20); }
   b.CutProf(Y, PartBuilder.RoundRect(80, 100, -11, 11, 2), 23.5, 25);
   b.CutProf(Y, PartBuilder.RoundRect(80, 100, -11, 11, 2), -25, -23.5);
   b.Rgb = Gunmetal;
   break;
  case "grip_link_ap": case "grip_link_an": case "grip_link_bp": case "grip_link_bn": {
   int sy = p.EndsWith("p") ? 1 : -1; bool a = p[10] == 'a'; double x0 = a ? 90 : 100, z0 = a ? 16 : -20;
   b.Prof(Z, PartBuilder.Hull2(x0, 6 * sy, 4, x0 + 30, 16 * sy, 4), z0, z0 + 4);
   b.CutCyl(Z, x0, 6 * sy, 2.5, z0, z0 + 4); b.CutCyl(Z, x0 + 30, 16 * sy, 2.5, z0, z0 + 4);
   b.Rgb = Silver;
   break; }
  case "grip_finger_p": case "grip_finger_n": {
   int sy = p.EndsWith("p") ? 1 : -1;
   if (sy > 0) b.Prof(Z, PartBuilder.RoundPoly(new double[] { 112, 12, 165, 12, 165, 17, 140, 20, 135, 24, 112, 24 }, new double[] { 0, 2, 2, 0, 0, 0 }), -10, 10);
   else b.Prof(Z, PartBuilder.RoundPoly(new double[] { 112, -24, 135, -24, 140, -20, 165, -17, 165, -12, 112, -12 }, new double[] { 0, 0, 0, 2, 2, 0 }), -10, 10);
   foreach (double px in new[] { 120.0, 130.0 }) { b.Cyl(Z, px, 16 * sy, 2.5, -20, 20); b.Cyl(Z, px, 16 * sy, 3.5, 20, 21.5); b.Cyl(Z, px, 16 * sy, 3.5, -21.5, -20); }
   b.Rgb = Gunmetal;
   break; }
  case "grip_pad_p": case "grip_pad_n": {
   int sy = p.EndsWith("p") ? 1 : -1;
   var pad = new List<double>(); pad.AddRange(new double[] { 138, 12 * sy });
   for (int k = 0; k < 6; k++) { double x0 = 138 + 4.5 * k; pad.AddRange(new[] { x0, 9.0 * sy, x0 + 2.5, 9.0 * sy }); if (k < 5) pad.AddRange(new[] { x0 + 2.5, 10.5 * sy, x0 + 4.5, 10.5 * sy }); }
   pad.AddRange(new double[] { 163, 12 * sy });
   b.Poly(Z, pad.ToArray(), -8, 8);
   b.Rgb = Green;
   break; }
  default: throw new Exception("unknown part " + p);
  }
 }
}