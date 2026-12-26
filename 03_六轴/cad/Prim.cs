using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using SolidWorks.Interop.sldworks;
using SolidWorks.Interop.swconst;
// one sketch segment in (u,v) mm: a line, or a true arc about (Cu,Cv) from (U0,V0) to (U1,V1), Dir +1 = counter-clockwise
public class Seg {
 public bool Arc; public double U0, V0, U1, V1, Cu, Cv; public int Dir;
 public static Seg L(double u0, double v0, double u1, double v1) { return new Seg { U0 = u0, V0 = v0, U1 = u1, V1 = v1 }; }
 public static Seg A(double cu, double cv, double u0, double v0, double u1, double v1, int dir) { return new Seg { Arc = true, Cu = cu, Cv = cv, U0 = u0, V0 = v0, U1 = u1, V1 = v1, Dir = dir }; }
}
// Primitive-based part builder. All geometry in mm in the part (= body) frame; converted to m.
// Every boss/cut is a mid-plane extrusion from an offset start plane, so only the offset sign matters;
// the part bounding box is checked against the bosses' own extents after building.
public class PartBuilder {
 public const double MM = 0.001;
 ISldWorks sw; IModelDoc2 m; IMathUtility mu; StreamWriter log; string name;
 IFeature[] planes = new IFeature[3]; int[] planeSign = new int[3];
 public double[] box = { 1e9, 1e9, 1e9, -1e9, -1e9, -1e9 }; // expected, mm
 int nFeat = 0;
 public double[] Rgb;   // part colour r,g,b,specular (0..1), applied after the material
 public List<object[]> FaceRgb = new List<object[]>();   // {Func<IFace2,bool> pick, double[] rgb, int expected faces, string label}
 public void FaceColour(Func<IFace2, bool> pick, double[] rgb, int expect, string what) { FaceRgb.Add(new object[] { pick, rgb, expect, what }); }
 // cylindrical faces of radius r (mm) about 'axis' through (u,v)
 public static Func<IFace2, bool> CylFaces(int axis, double u, double v, double r) {
  return f => {
   ISurface s = (ISurface)f.GetSurface(); if (!s.IsCylinder()) return false;
   double[] cp = (double[])s.CylinderParams;
   if (Math.Abs(cp[6] / MM - r) > 1e-4 || Math.Abs(Math.Abs(cp[3 + axis]) - 1) > 1e-9) return false;
   double[] p = P3(axis, u, v); for (int k = 0; k < 3; k++) if (k != axis && Math.Abs(cp[k] / MM - p[k]) > 1e-4) return false;
   return true;
  };
 }
 public IModelDoc2 Doc { get { return m; } }
 public PartBuilder(ISldWorks s, string partName, StreamWriter lg) {
  sw = s; name = partName; log = lg;
  string tpl = sw.GetUserPreferenceStringValue((int)swUserPreferenceStringValue_e.swDefaultTemplatePart);
  m = (IModelDoc2)sw.NewDocument(tpl, 0, 0, 0);
  if (m == null) throw new Exception("NewDocument failed for " + name + " template=" + tpl);
  mu = (IMathUtility)sw.GetMathUtility();
  IFeature f = (IFeature)m.FirstFeature();
  while (f != null) {
   if (f.GetTypeName2() == "RefPlane") {
    double[] t = (double[])((IRefPlane)f.GetSpecificFeature2()).Transform.ArrayData;
    for (int a = 0; a < 3; a++)
     if (Math.Abs(Math.Abs(t[6 + a]) - 1) < 1e-9 && Math.Abs(t[9 + a]) < 1e-12) { planes[a] = f; planeSign[a] = Math.Sign(t[6 + a]); }
   }
   f = (IFeature)f.GetNextFeature();
  }
  for (int a = 0; a < 3; a++) if (planes[a] == null) throw new Exception(name + ": base plane with normal axis " + a + " not found");
  log.WriteLine(name + ": plane normal signs X/Y/Z = " + planeSign[0] + "/" + planeSign[1] + "/" + planeSign[2]);
 }
 // 2D (u,v) in a plane normal to 'axis' -> 3D model point with axis coordinate 0
 static double[] P3(int axis, double u, double v) {
  if (axis == 2) return new double[] { u, v, 0 };       // normal Z: (x,y)
  if (axis == 1) return new double[] { u, 0, v };       // normal Y: (x,z)
  return new double[] { 0, u, v };                      // normal X: (y,z)
 }
 void Grow(int axis, double u, double v, double a0, double a1) {
  double[] p = P3(axis, u, v);
  for (int k = 0; k < 3; k++) {
   double lo = k == axis ? a0 : p[k], hi = k == axis ? a1 : p[k];
   box[k] = Math.Min(box[k], lo); box[3 + k] = Math.Max(box[3 + k], hi);
  }
 }
 void GrowArc(int axis, Seg s, double a0, double a1) {   // exact extents of a true arc
  double r = Math.Sqrt((s.U0 - s.Cu) * (s.U0 - s.Cu) + (s.V0 - s.Cv) * (s.V0 - s.Cv));
  double t0 = Math.Atan2(s.V0 - s.Cv, s.U0 - s.Cu), t1 = Math.Atan2(s.V1 - s.Cv, s.U1 - s.Cu);
  if (s.Dir < 0) { double t = t0; t0 = t1; t1 = t; }   // sweep counter-clockwise from t0 to t1
  double sweep = t1 - t0; while (sweep <= 1e-12) sweep += 2 * Math.PI;
  Grow(axis, s.U0, s.V0, a0, a1); Grow(axis, s.U1, s.V1, a0, a1);
  for (int k = -4; k <= 4; k++) { double t = k * Math.PI / 2, d = t - t0; while (d < 0) d += 2 * Math.PI; if (d <= sweep) Grow(axis, s.Cu + r * Math.Cos(t), s.Cv + r * Math.Sin(t), a0, a1); }
 }
 // loops: a circle {cu,cv,r} (double[3]), a polyline {u0,v0,u1,v1,...} (double[]) or a line/arc loop (Seg[])
 public void Feature(bool cut, int axis, List<double[]> loops, double a0, double a1) { Feature(cut, axis, loops.ConvertAll(l => (object)l), a0, a1); }
 public void Feature(bool cut, int axis, List<object> loops, double a0, double a1) {
  m.ClearSelection2(true);
  if (!planes[axis].Select2(false, 0)) throw new Exception(name + ": plane select failed");
  ISketchManager sm = m.SketchManager;
  sm.InsertSketch(true);
  ISketch sk = sm.ActiveSketch;
  MathTransform xf = sk.ModelToSketchTransform;
  double[] o = ToSk(xf, axis, 0, 0), eu = ToSk(xf, axis, 1, 0), ev = ToSk(xf, axis, 0, 1);
  int hand = Math.Sign((eu[0] - o[0]) * (ev[1] - o[1]) - (eu[1] - o[1]) * (ev[0] - o[0]));   // (u,v) -> sketch handedness
  sm.AddToDB = true; sm.DisplayWhenAdded = false;
  foreach (object lo in loops) {
   Seg[] S = lo as Seg[];
   if (S != null) {
    foreach (Seg s in S) {
     double[] p = ToSk(xf, axis, s.U0, s.V0), q = ToSk(xf, axis, s.U1, s.V1);
     if (s.Arc) {
      double[] c = ToSk(xf, axis, s.Cu, s.Cv);
      if (sm.CreateArc(c[0], c[1], 0, p[0], p[1], 0, q[0], q[1], 0, (short)(s.Dir * hand)) == null) throw new Exception(name + ": arc failed");
      if (!cut) GrowArc(axis, s, a0, a1);
     } else {
      if (sm.CreateLine(p[0], p[1], 0, q[0], q[1], 0) == null) throw new Exception(name + ": line failed");
      if (!cut) { Grow(axis, s.U0, s.V0, a0, a1); Grow(axis, s.U1, s.V1, a0, a1); }
     }
    }
    continue;
   }
   double[] L = (double[])lo;
   if (L.Length == 3) {
    double[] c = ToSk(xf, axis, L[0], L[1]);
    if (sm.CreateCircleByRadius(c[0], c[1], 0, L[2] * MM) == null) throw new Exception(name + ": circle failed");
    if (!cut) { Grow(axis, L[0] + L[2], L[1] + L[2], a0, a1); Grow(axis, L[0] - L[2], L[1] - L[2], a0, a1); }
   } else {
    int n = L.Length / 2;
    for (int i = 0; i < n; i++) {
     int j = (i + 1) % n;
     double[] p = ToSk(xf, axis, L[2 * i], L[2 * i + 1]), q = ToSk(xf, axis, L[2 * j], L[2 * j + 1]);
     if (sm.CreateLine(p[0], p[1], 0, q[0], q[1], 0) == null) throw new Exception(name + ": line failed");
     if (!cut) Grow(axis, L[2 * i], L[2 * i + 1], a0, a1);
    }
   }
  }
  sm.AddToDB = false; sm.DisplayWhenAdded = true;
  sm.InsertSketch(true);
  IFeature sketchFeat = (IFeature)m.FeatureByPositionReverse(0);
  m.ClearSelection2(true);
  if (!sketchFeat.Select2(false, 0)) throw new Exception(name + ": sketch select failed");
  double mid = 0.5 * (a0 + a1) * planeSign[axis] * MM, depth = (a1 - a0) * MM;
  int t0 = Math.Abs(mid) < 1e-12 ? (int)swStartConditions_e.swStartSketchPlane : (int)swStartConditions_e.swStartOffset;
  bool flip = mid < 0; double off = Math.Abs(mid);
  int mp = (int)swEndConditions_e.swEndCondMidPlane;
  IFeature f = cut
   ? (IFeature)m.FeatureManager.FeatureCut4(true, false, false, mp, 0, depth, 0, false, false, false, false, 0, 0, false, false, false, false, false, true, true, false, false, false, t0, off, flip, false)
   : (IFeature)m.FeatureManager.FeatureExtrusion3(true, false, false, mp, 0, depth, 0, false, false, false, false, 0, 0, false, false, false, false, true, true, true, t0, off, flip);
  if (f == null) throw new Exception(name + ": " + (cut ? "cut" : "boss") + " #" + nFeat + " failed (axis " + axis + ", " + a0 + ".." + a1 + ")");
  nFeat++;
 }
 double[] ToSk(MathTransform xf, int axis, double u, double v) {
  double[] p = P3(axis, u * MM, v * MM);
  MathPoint pt = (MathPoint)mu.CreatePoint(p);
  return (double[])((MathPoint)pt.MultiplyTransform(xf)).ArrayData;
 }
 // ---- primitives (mm) ----
 static List<double[]> One(double[] l) { return new List<double[]> { l }; }
 public void Cyl(int axis, double cu, double cv, double r, double a0, double a1) { Feature(false, axis, One(new[] { cu, cv, r }), a0, a1); }
 public void CutCyl(int axis, double cu, double cv, double r, double a0, double a1) { Feature(true, axis, One(new[] { cu, cv, r }), a0, a1); }
 public void Tube(int axis, double cu, double cv, double ri, double ro, double a0, double a1) {
  Feature(false, axis, new List<double[]> { new[] { cu, cv, ro }, new[] { cu, cv, ri } }, a0, a1);
 }
 public void Box(double x0, double x1, double y0, double y1, double z0, double z1) {
  Feature(false, 2, One(new[] { x0, y0, x1, y0, x1, y1, x0, y1 }), z0, z1);
 }
 public void CutBox(double x0, double x1, double y0, double y1, double z0, double z1) {
  Feature(true, 2, One(new[] { x0, y0, x1, y0, x1, y1, x0, y1 }), z0, z1);
 }
 public void Poly(int axis, double[] uv, double a0, double a1) { Feature(false, axis, One(uv), a0, a1); }
 public void Loops(int axis, List<double[]> loops, double a0, double a1) { Feature(false, axis, loops, a0, a1); }
 public void Prof(int axis, Seg[] loop, double a0, double a1) { Feature(false, axis, new List<object> { loop }, a0, a1); }
 public void CutProf(int axis, Seg[] loop, double a0, double a1) { Feature(true, axis, new List<object> { loop }, a0, a1); }
 public void Ring(int axis, Seg[] outer, Seg[] inner, double a0, double a1) { Feature(false, axis, new List<object> { outer, inner }, a0, a1); }
 public void Prof(int axis, List<object> loops, double a0, double a1) { Feature(false, axis, loops, a0, a1); }
 // ---- true-arc profiles (mm) ----
 // outline of two circles joined by their outer tangents, counter-clockwise
 public static Seg[] Hull2(double u1, double v1, double r1, double u2, double v2, double r2) {
  double d = Math.Sqrt((u2 - u1) * (u2 - u1) + (v2 - v1) * (v2 - v1)), g = Math.Atan2(v2 - v1, u2 - u1), b = Math.Acos((r1 - r2) / d);
  Func<double, double, double, double, double[]> P = (cu, cv, r, t) => new[] { cu + r * Math.Cos(t), cv + r * Math.Sin(t) };
  double[] a1m = P(u1, v1, r1, g - b), a1p = P(u1, v1, r1, g + b), a2m = P(u2, v2, r2, g - b), a2p = P(u2, v2, r2, g + b);
  return new[] { Seg.A(u2, v2, a2m[0], a2m[1], a2p[0], a2p[1], 1), Seg.L(a2p[0], a2p[1], a1p[0], a1p[1]),
                 Seg.A(u1, v1, a1p[0], a1p[1], a1m[0], a1m[1], 1), Seg.L(a1m[0], a1m[1], a2m[0], a2m[1]) };
 }
 // polygon (counter-clockwise vertices u0,v0,u1,v1,...) with a fillet radius per vertex (0 = sharp)
 public static Seg[] RoundPoly(double[] uv, double[] rad) {
  int n = uv.Length / 2; var t1 = new double[n][]; var t2 = new double[n][]; var arcs = new Seg[n];
  for (int i = 0; i < n; i++) {
   int ip = (i + n - 1) % n, inx = (i + 1) % n; double px = uv[2 * i], py = uv[2 * i + 1];
   if (rad[i] <= 0) { t1[i] = t2[i] = new[] { px, py }; continue; }
   double ax = uv[2 * ip] - px, ay = uv[2 * ip + 1] - py, bx = uv[2 * inx] - px, by = uv[2 * inx + 1] - py;
   double la = Math.Sqrt(ax * ax + ay * ay), lb = Math.Sqrt(bx * bx + by * by); ax /= la; ay /= la; bx /= lb; by /= lb;
   double half = 0.5 * Math.Acos(Math.Max(-1, Math.Min(1, ax * bx + ay * by))), t = rad[i] / Math.Tan(half);
   double sx = ax + bx, sy = ay + by, ls = Math.Sqrt(sx * sx + sy * sy), h = rad[i] / Math.Sin(half);
   t1[i] = new[] { px + ax * t, py + ay * t }; t2[i] = new[] { px + bx * t, py + by * t };
   int dir = (-ax) * by - (-ay) * bx > 0 ? 1 : -1;   // left turn = convex corner of a ccw polygon
   arcs[i] = Seg.A(px + sx / ls * h, py + sy / ls * h, t1[i][0], t1[i][1], t2[i][0], t2[i][1], dir);
  }
  var L = new List<Seg>();
  for (int i = 0; i < n; i++) {
   int ip = (i + n - 1) % n;
   L.Add(Seg.L(t2[ip][0], t2[ip][1], t1[i][0], t1[i][1]));
   if (arcs[i] != null) L.Add(arcs[i]);
  }
  return L.ToArray();
 }
 public static Seg[] RoundRect(double u0, double u1, double v0, double v1, double r) {
  return RoundPoly(new[] { u0, v0, u1, v0, u1, v1, u0, v1 }, new[] { r, r, r, r });
 }
 // ---- fillets on edges picked by geometry (mm) ----
 static double[] CircleOf(IEdge e) { ICurve c = (ICurve)e.GetCurve(); return c.IsCircle() ? (double[])c.CircleParams : null; }
 static double[] LineOf(IEdge e) { ICurve c = (ICurve)e.GetCurve(); return c.IsLine() ? (double[])c.LineParams : null; }
 // circular edges of radius r (mm) about 'axis' whose centre has axis coordinate 'at' (mm); NaN = any
 public static Func<IEdge, bool> Circles(int axis, double r, double at) {
  return e => { double[] c = CircleOf(e); return c != null && Math.Abs(c[6] / MM - r) < 1e-4 && Math.Abs(Math.Abs(c[3 + axis]) - 1) < 1e-9 && (double.IsNaN(at) || Math.Abs(c[axis] / MM - at) < 1e-4); };
 }
 // straight edges parallel to 'axis' through (u,v) in the plane normal to it (mm)
 public static Func<IEdge, bool> LinesAt(int axis, double u, double v) {
  return e => {
   double[] l = LineOf(e); if (l == null || Math.Abs(Math.Abs(l[3 + axis]) - 1) > 1e-9) return false;
   double[] p = P3(axis, u, v); for (int k = 0; k < 3; k++) if (k != axis && Math.Abs(l[k] / MM - p[k]) > 1e-4) return false;
   return true;
  };
 }
 IBody2 Body() { return (IBody2)((object[])((IPartDoc)m).GetBodies2((int)swBodyType_e.swSolidBody, true))[0]; }
 public List<IEdge> BodyEdges() { var L = new List<IEdge>(); foreach (object eo in (object[])Body().GetEdges()) L.Add((IEdge)eo); return L; }
 // edges of the planar faces normal to 'axis' lying at coordinate 'at' (mm)
 public List<IEdge> FaceEdges(int axis, double at) {
  var L = new List<IEdge>();
  foreach (object fo in (object[])Body().GetFaces()) {
   ISurface s = (ISurface)((IFace2)fo).GetSurface(); if (!s.IsPlane()) continue;
   double[] pp = (double[])s.PlaneParams;
   if (Math.Abs(Math.Abs(pp[axis]) - 1) > 1e-9 || Math.Abs(pp[3 + axis] / MM - at) > 1e-4) continue;
   foreach (object eo in (object[])((IFace2)fo).GetEdges()) L.Add((IEdge)eo);
  }
  return L;
 }
 public static Func<IEdge, bool> Not(Func<IEdge, bool> f) { return e => !f(e); }
 public static Func<IEdge, bool> Any(params Func<IEdge, bool>[] fs) { return e => { foreach (var f in fs) if (f(e)) return true; return false; }; }
 public void Fillet(double r, List<IEdge> cand, Func<IEdge, bool> pick, int expect, string what) {
  m.ClearSelection2(true); int n = 0;
  foreach (IEdge e in cand) if (pick == null || pick(e)) { if (!((IEntity)e).Select4(true, null)) throw new Exception(name + ": edge select failed (" + what + ")"); n++; }
  if (n != expect) throw new Exception(name + ": fillet " + what + " picked " + n + " edges, expected " + expect);
  int opt = (int)(swFeatureFilletOptions_e.swFeatureFilletPropagate | swFeatureFilletOptions_e.swFeatureFilletUniformRadius | swFeatureFilletOptions_e.swFeatureFilletAttachEdges | swFeatureFilletOptions_e.swFeatureFilletKeepFeatures);
  IFeature f = (IFeature)m.FeatureManager.FeatureFillet3(opt, r * MM, 0, 0, 0, 0, 0, null, null, null, null, null, null, null);
  if (f == null) throw new Exception(name + ": fillet " + what + " r=" + r + " failed on " + n + " edges");
  log.WriteLine(name + ": fillet " + what + " r=" + r + " mm on " + n + " edges");
  nFeat++;
 }
 // equal-distance chamfer on edges picked by geometry (mm)
 public void Chamfer(double d, List<IEdge> cand, Func<IEdge, bool> pick, int expect, string what) {
  m.ClearSelection2(true); int n = 0;
  foreach (IEdge e in cand) if (pick == null || pick(e)) { if (!((IEntity)e).Select4(true, null)) throw new Exception(name + ": edge select failed (" + what + ")"); n++; }
  if (n != expect) throw new Exception(name + ": chamfer " + what + " picked " + n + " edges, expected " + expect);
  int opt = (int)(swFeatureChamferOption_e.swFeatureChamferTangentPropagation | swFeatureChamferOption_e.swFeatureChamferKeepFeature);
  IFeature f = (IFeature)m.FeatureManager.InsertFeatureChamfer(opt, (int)swChamferType_e.swChamferEqualDistance, d * MM, Math.PI / 4, 0, 0, 0, 0);
  if (f == null) throw new Exception(name + ": chamfer " + what + " d=" + d + " failed on " + n + " edges");
  log.WriteLine(name + ": chamfer " + what + " d=" + d + " mm on " + n + " edges");
  nFeat++;
 }
 // cylindrical faces of radius r (mm) with axis parallel to 'axis', anywhere (bolt heads)
 public static Func<IFace2, bool> CylFacesR(int axis, double r) {
  return f => {
   ISurface s = (ISurface)f.GetSurface(); if (!s.IsCylinder()) return false;
   double[] cp = (double[])s.CylinderParams;
   return Math.Abs(cp[6] / MM - r) < 1e-4 && Math.Abs(Math.Abs(cp[3 + axis]) - 1) < 1e-9;
  };
 }
 // n socket-head bolt heads (radius hr, height hh) on a circle of radius pcd about (cu,cv), standing on the face at a0 towards s
 public void BoltCircle(int axis, double cu, double cv, double pcd, int n, double phase, double hr, double a0, int s, double hh) {
  var heads = new List<double[]>(); var sockets = new List<double[]>();
  for (int k = 0; k < n; k++) {
   double t = phase + 2 * Math.PI * k / n, u = cu + pcd * Math.Cos(t), v = cv + pcd * Math.Sin(t);
   heads.Add(new[] { u, v, hr });
   var hex = new double[12]; for (int j = 0; j < 6; j++) { hex[2 * j] = u + 0.45 * hr * Math.Cos(j * Math.PI / 3); hex[2 * j + 1] = v + 0.45 * hr * Math.Sin(j * Math.PI / 3); }
   sockets.Add(hex);
  }
  double b0 = Math.Min(a0, a0 + s * hh), b1 = Math.Max(a0, a0 + s * hh);
  Feature(false, axis, heads, b0, b1);
  double c0 = s > 0 ? b1 - 0.8 : b0, c1 = s > 0 ? b1 : b0 + 0.8;
  Feature(true, axis, sockets, c0, c1);
 }
 // planar faces normal to 'axis' at coordinate 'at' (mm)
 public static Func<IFace2, bool> PlaneFaces(int axis, double at) {
  return f => {
   ISurface s = (ISurface)f.GetSurface(); if (!s.IsPlane()) return false;
   double[] pp = (double[])s.PlaneParams;
   return Math.Abs(Math.Abs(pp[axis]) - 1) < 1e-9 && Math.Abs(pp[3 + axis] / MM - at) < 1e-4;
  };
 }
 // part colour (RGB 0..1), with fixed lighting values
 public void Colour(double r, double g, double b, double specular) {
  // part-level appearance on every configuration (IModelDoc2.MaterialPropertyValues did not read back)
  m.Extension.SetMaterialPropertyValues(new double[] { r, g, b, 1.0, 1.0, specular, 0.4, 0.0, 0.0 }, (int)swInConfigurationOpts_e.swAllConfiguration, null);
  double[] got = (double[])m.Extension.GetMaterialPropertyValues((int)swInConfigurationOpts_e.swThisConfiguration, null);
  double q = 0.5 / 255 + 1e-9;   // SolidWorks stores colours as 8-bit RGB
  if (got == null || Math.Abs(got[0] - r) > q || Math.Abs(got[1] - g) > q || Math.Abs(got[2] - b) > q)
   throw new Exception(name + ": colour readback failed, got " + (got == null ? "null" : string.Join(",", got)));
 }
 // ---- profile helpers (mm) ----
 public static double[] Star(double cu, double cv, double rRoot, double rTip, int n) {
  double[] p = new double[4 * n];
  for (int i = 0; i < 2 * n; i++) {
   double a = Math.PI * i / n, r = (i % 2 == 0) ? rTip : rRoot;
   p[2 * i] = cu + r * Math.Cos(a); p[2 * i + 1] = cv + r * Math.Sin(a);
  }
  return p;
 }
 // trapezoidal teeth: n teeth between rRoot and rTip (rTip < rRoot for an internal gear)
 public static double[] Gear(double cu, double cv, double rRoot, double rTip, int n) {
  double[] p = new double[8 * n]; double pitch = 2 * Math.PI / n;
  double[] fr = { 0.0, 0.15, 0.45, 0.6 }; double[] rr = { rRoot, rTip, rTip, rRoot };
  int k = 0;
  for (int i = 0; i < n; i++) for (int j = 0; j < 4; j++) {
   double a = pitch * (i + fr[j]); p[k++] = cu + rr[j] * Math.Cos(a); p[k++] = cv + rr[j] * Math.Sin(a);
  }
  return p;
 }
 // convex hull of two circles (r1 at p1, r2 at p2), arcs as polylines
 public static double[] Hull(double u1, double v1, double r1, double u2, double v2, double r2, int seg) {
  double ang = Math.Atan2(v2 - v1, u2 - u1); var L = new List<double>();
  for (int i = 0; i <= seg; i++) { double a = ang + Math.PI / 2 + Math.PI * i / seg; L.Add(u1 + r1 * Math.Cos(a)); L.Add(v1 + r1 * Math.Sin(a)); }
  for (int i = 0; i <= seg; i++) { double a = ang - Math.PI / 2 + Math.PI * i / seg; L.Add(u2 + r2 * Math.Cos(a)); L.Add(v2 + r2 * Math.Sin(a)); }
  return L.ToArray();
 }
 // ---- finish: material, checks, save ----
 public string Finish(string dir, string matDb, string matName, StreamWriter csv) {
  m.ForceRebuild3(false);
  IPartDoc pd = (IPartDoc)m;
  pd.SetMaterialPropertyName2("", matDb, matName);
  string db2; string got = pd.GetMaterialPropertyName2("", out db2);
  if (got != matName) throw new Exception(name + ": material readback '" + got + "' != '" + matName + "'");
  if (Rgb != null) { Colour(Rgb[0], Rgb[1], Rgb[2], Rgb[3]); log.WriteLine(name + ": colour " + string.Join(",", Rgb)); }
  foreach (object[] fr in FaceRgb) {   // accent faces, after the part colour
   var pick = (Func<IFace2, bool>)fr[0]; double[] fcol = (double[])fr[1]; int n = 0;
   foreach (object fo in (object[])Body().GetFaces()) {
    IFace2 f = (IFace2)fo; if (!pick(f)) continue;
    f.MaterialPropertyValues = new double[] { fcol[0], fcol[1], fcol[2], 1.0, 1.0, fcol[3], 0.4, 0.0, 0.0 };
    double[] fc = (double[])f.MaterialPropertyValues; double q = 0.5 / 255 + 1e-9;
    if (fc == null || Math.Abs(fc[0] - fcol[0]) > q || Math.Abs(fc[1] - fcol[1]) > q || Math.Abs(fc[2] - fcol[2]) > q) throw new Exception(name + ": face colour readback failed (" + fr[3] + ")");
    n++;
   }
   if (n != (int)fr[2]) {   // list the cylinders so a mismatch can be diagnosed from the log
    var cyl = new SortedSet<string>();
    foreach (object fo in (object[])Body().GetFaces()) {
     ISurface su = (ISurface)((IFace2)fo).GetSurface(); if (!su.IsCylinder()) continue;
     double[] cp = (double[])su.CylinderParams;
     cyl.Add("r" + (cp[6] / MM).ToString("0.###") + " dir(" + cp[3].ToString("0.##") + "," + cp[4].ToString("0.##") + "," + cp[5].ToString("0.##") + ") at(" + (cp[0] / MM).ToString("0.#") + "," + (cp[1] / MM).ToString("0.#") + "," + (cp[2] / MM).ToString("0.#") + ")");
    }
    log.WriteLine(name + ": cylinders: " + string.Join("; ", cyl)); log.Flush();
    throw new Exception(name + ": face colour " + fr[3] + " matched " + n + " faces, expected " + fr[2]);
   }
   log.WriteLine(name + ": face colour " + fr[3] + " on " + n + " faces");
  }
  object[] bodies = (object[])pd.GetBodies2((int)swBodyType_e.swSolidBody, true);
  if (bodies == null || bodies.Length != 1) throw new Exception(name + ": expected 1 solid body, got " + (bodies == null ? 0 : bodies.Length));
  IBody2 body = (IBody2)bodies[0]; double[] b = new double[6];   // exact extents via extreme points
  for (int k = 0; k < 3; k++) for (int s = 0; s < 2; s++) {
   double[] d = new double[3]; d[k] = s == 0 ? -1 : 1; double ex, ey, ez;
   if (!body.GetExtremePoint(d[0], d[1], d[2], out ex, out ey, out ez)) throw new Exception(name + ": GetExtremePoint failed");
   b[k + 3 * s] = new[] { ex, ey, ez }[k];
  }
  double err = 0; for (int k = 0; k < 6; k++) err = Math.Max(err, Math.Abs(b[k] / MM - box[k]));
  log.WriteLine(name + ": features=" + nFeat + " bbox_mm=(" + F(b[0]) + "," + F(b[1]) + "," + F(b[2]) + ")-(" + F(b[3]) + "," + F(b[4]) + "," + F(b[5]) + ") expected max dev=" + err.ToString("0.000") + " mm");
  if (err > 0.05) throw new Exception(name + ": bounding box deviates " + err + " mm from the primitives (offset/direction error)");
  IMassProperty mp = (IMassProperty)m.Extension.CreateMassProperty(); mp.UseSystemUnits = true;
  double[] c = (double[])mp.CenterOfMass; double[] I = (double[])mp.GetMomentOfInertia(0);
  var row = new StringBuilder(name + "," + matName + "," + mp.Density + "," + mp.Mass + "," + mp.Volume);
  for (int k = 0; k < 3; k++) row.Append("," + c[k].ToString("R"));
  for (int k = 0; k < 9; k++) row.Append("," + I[k].ToString("R"));
  csv.WriteLine(row.ToString());
  int e = 0, w = 0; string path = Path.Combine(dir, name + ".SLDPRT");
  m.ClearSelection2(true);
  if (!m.Extension.SaveAs3(path, 0, 1, null, null, ref e, ref w) || e != 0) throw new Exception(name + ": save failed e=" + e);
  if (!m.Extension.SaveAs3(Path.Combine(dir, name + ".STEP"), 0, 1 | 2, null, null, ref e, ref w) || e != 0) throw new Exception(name + ": STEP failed e=" + e);
  log.WriteLine(name + ": mass=" + mp.Mass.ToString("0.0000") + " kg density=" + mp.Density + " saved");
  return path;
 }
 static string F(double v) { return (v / MM).ToString("0.###"); }
}
